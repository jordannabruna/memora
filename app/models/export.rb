# == Schema Information
#
# Table name: exports
#
#  id             :bigint           not null, primary key
#  expires_at     :datetime
#  memories_done  :integer          default(0), not null
#  memories_total :integer          default(0), not null
#  status         :string           default("requested"), not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  user_id        :bigint           not null
#
# Indexes
#
#  index_exports_on_user_id  (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#

# A person's request for a package of everything they kept — the data portability the product
# promises (and the LGPD asks for). Building it never happens in the request: a collection of
# hundreds of photos would run past the free instance's time and memory, so the request only
# records the wish and a background job does the work, walking the status from requested through
# processing to completed or failed. Each change is pushed to the profile screen over Turbo, since
# there is no email provider: the person sees it there, with the tab open.
#
# A failure is never silent. A job that raises marks the export failed; one that dies with the
# instance (Render restarts and suspends free instances at will) stops touching the record, and
# after STALLED_AFTER without progress the export counts as failed too, so the person can ask again
# instead of waiting for something that won't come.
#
# A finished package is the most sensitive thing the product makes — everything a person kept, in
# one file — so it doesn't stay around: it can be downloaded for AVAILABLE_FOR, then it counts as
# expired and a recurring job removes it from the bucket (PurgeExpiredExportsJob). The record stays,
# so the profile can tell the person their package expired instead of silently going blank.
class Export < ApplicationRecord
  # How long an export may go without progress before it counts as dead. The job touches the
  # record after every memory, so this is the time one memory's photos may take, with room to spare.
  STALLED_AFTER = 15.minutes

  # How long a finished package can be downloaded (decision recorded in sc-287): a week leaves room
  # for someone who comes back days later — there is no email telling them it's ready — while
  # bounding how long the whole collection sits in the bucket. Google Takeout uses the same window.
  AVAILABLE_FOR = 7.days

  belongs_to :user

  # The .zip. Purged with the export, and so with the account.
  has_one_attached :package

  enum :status, { requested: "requested", processing: "processing", completed: "completed", failed: "failed" },
    validate: true

  after_create_commit :generate_later
  after_update_commit :broadcast_status

  # Finished exports whose window to download has closed, whether or not the file is gone yet.
  scope :expired, -> { completed.where(expires_at: ..Time.current) }

  # A new export for the person, unless one is already on its way — asking twice doesn't build two
  # packages. Returns the export that is in progress either way.
  def self.request_for(user)
    latest = user.exports.order(:id).last
    latest&.in_progress? ? latest : user.exports.create!
  end

  # Whether the package is still being built and is expected to arrive.
  def in_progress?
    (requested? || processing?) && !stalled?
  end

  # Whether an export that should be moving stopped touching its record long enough ago to be
  # considered dead with its job.
  def stalled?
    (requested? || processing?) && updated_at < STALLED_AFTER.ago
  end

  # Whether the person should see this export as a failure: it failed, or it stalled.
  def failed_or_stalled?
    failed? || stalled?
  end

  # Whether the package was ready but can no longer be downloaded. True from the moment the window
  # closes, before the recurring job gets to remove the file, so access never depends on that job.
  def expired?
    completed? && expires_at.present? && expires_at <= Time.current
  end

  # Builds the package and attaches it: in a temporary file on local disk, removed as soon as the
  # file is in the storage service (decision recorded in sc-276). Runs only from requested, so a
  # retried job never builds it twice. Any error marks the export failed before going up, so the
  # screen shows it and the error still reaches the error tracker.
  def generate!
    return unless requested?

    update!(status: :processing, memories_total: user.memories.count)

    Tempfile.create([ "memora-export", ".zip" ]) do |file|
      ExportPackage.new(user).write(file.path) { |done| update!(memories_done: done) }
      File.open(file.path) do |io|
        package.attach(io:, filename: package_filename, content_type: "application/zip", identify: false)
      end
    end

    update!(status: :completed, expires_at: AVAILABLE_FOR.from_now)
  rescue StandardError
    update!(status: :failed)
    raise
  end

  private

  # Hands the work to the background job, once the request is safely saved.
  def generate_later
    GenerateExportJob.perform_later(self)
  end

  # Shows the new status on the person's profile screen, if it's open.
  def broadcast_status
    broadcast_replace_to [ user, :exports ], target: "export_status", partial: "exports/status", locals: { export: self }
  end

  # "memora-2026-11-15.zip": the day the package was asked for.
  def package_filename
    "memora-#{created_at.to_date.iso8601}.zip"
  end
end
