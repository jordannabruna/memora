# == Schema Information
#
# Table name: users
#
#  id                    :bigint           not null, primary key
#  avatar_url            :string
#  deletion_requested_at :datetime
#  email                 :string           not null
#  google_uid            :string           not null
#  name                  :string
#  tutorial_seen_at      :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_users_on_deletion_requested_at  (deletion_requested_at)
#  index_users_on_google_uid             (google_uid) UNIQUE
#

# A person with a Memora account. Google is the only identity provider — google_uid, not email,
# is what identifies the same person across logins (see the class method below).
class User < ApplicationRecord
  # destroy, not delete_all: the cascade will reach photo attachments, and skipping callbacks
  # would leave their files billed in the bucket.
  has_many :memories, dependent: :destroy
  # destroy, so deleting the account leaves no category behind; the memories go with their own
  # cascade above.
  has_many :categories, dependent: :destroy
  # destroy, so each package's file is purged from the bucket with the account.
  has_many :exports, dependent: :destroy

  # The product's own copy of the person's Google avatar, so screens never depend on a remote link
  # that changes or disappears. Screens show this derivative, cropped square and saved without
  # metadata, generated in the background as soon as the copy is attached. Purged with the account.
  has_one_attached :avatar do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 160, 160 ], saver: { strip: true }, preprocessed: true
  end

  # The longest display name the profile accepts; it still fits the timeline's greeting on a phone.
  NAME_MAX_LENGTH = 60

  # How long a deletion request waits before the account is erased: time for someone who confirmed
  # in a bad moment to sign in again and take it back. Thirty days, the window people already know
  # from the big services, decided in sc-300 (docs/kickoff.md §16).
  DELETION_WINDOW = 30.days

  # Accounts whose deletion was requested and whose window is over — what the recurring job erases.
  scope :due_for_erasure, -> { where(deletion_requested_at: ..DELETION_WINDOW.ago) }

  normalizes :name, with: ->(name) { name.squish }

  validates :email, presence: true
  validates :google_uid, presence: true, uniqueness: true
  validates :name, length: { maximum: NAME_MAX_LENGTH }
  # Only when the person edits it on the profile: an account may arrive from Google without a
  # name, but whoever edits it can't leave it blank.
  validates :name, presence: true, on: :profile

  # Finds the account by google_uid (present since the first login) or creates it, refreshing
  # email and the avatar's URL every time so a change on Google's side is reflected here too. The
  # name comes from Google only when the account has none yet: the person can change it on the
  # profile, and whoever changed it here outranks Google on the next login. The avatar itself is
  # copied in the background, never inside the sign-in.
  def self.from_omniauth(auth)
    user = find_or_initialize_by(google_uid: auth.uid)
    user.name = auth.info.name if user.name.blank?
    user.email = auth.info.email
    user.avatar_url = auth.info.image
    user.save!
    user.copy_avatar_later
    user
  end

  # Schedules the copy of the Google avatar while the account has none of its own. That's once,
  # when the account is created — and again on a later sign-in if an earlier attempt failed, or
  # for accounts created before avatars were copied.
  def copy_avatar_later
    CopyGoogleAvatarJob.perform_later(self) if avatar_url.present? && !avatar.attached?
  end

  # Downloads the avatar from Google and attaches it, telling whether the account has its copy
  # now. A failed download leaves the account as it was, with the default avatar on screen.
  def copy_avatar_from_google
    return true if avatar.attached?

    image = GoogleAvatar.new(avatar_url).download
    return false unless image

    avatar.attach(io: image.io, filename: "avatar", content_type: image.content_type)
    true
  end

  # The avatar's derivative to show, or nil while there is no copy or its derivative is still being
  # generated — screens then show the default avatar rather than making the web process generate it.
  def avatar_thumbnail
    return unless avatar.attached?

    variant = avatar.variant(:thumb)
    variant if variant.image&.attached?
  end

  # How many memories the person has kept — the size of what they built, shown on the profile and
  # weighed by the account deletion's confirmation.
  def memories_count
    memories.count
  end

  # Whether the account is waiting out its regret window. While it is, the person sees only the
  # pending screen (PendingDeletion).
  def pending_deletion?
    deletion_requested_at.present?
  end

  # Asks for the account to be erased once the window is over; nothing is erased now. Asking again
  # while the request stands keeps its original date, so the window never stretches by accident.
  def request_deletion!
    update!(deletion_requested_at: Time.current) unless pending_deletion?
  end

  # Takes the request back by clearing the mark entirely: an account that came back is the same as
  # one that was never marked, for every screen and for the recurring job alike.
  def cancel_deletion!
    update!(deletion_requested_at: nil)
  end

  # When the window ends and the account is erased, or nil while no deletion is requested.
  def erases_at
    deletion_requested_at + DELETION_WINDOW if pending_deletion?
  end

  # Erases the account for good: every memory, album, photo, category and export goes, each file
  # purged from the bucket through the dependent: :destroy cascades above, and then the person's
  # trail at PostHog. The single path for deleting an account (CLAUDE.md): deleting right away and
  # the regret window's job both end here, so neither can drift and leave behind residue the other
  # would have cleaned. Runs in the background (EraseAccountJob), never in a request.
  #
  # Only while the deletion is still requested, checked under a row lock: the person may sign in
  # and cancel after the job was enqueued, and a job must never erase an account that came back.
  #
  # Sentry offers no way to delete one person's events. It only ever had this internal id — never
  # email or name (config/initializers/sentry.rb) — which after this points at no one, and those
  # events age out with Sentry's retention.
  def erase!
    erased = with_lock { destroy! if pending_deletion? }
    ForgetAnalyticsPersonJob.perform_later(id.to_s) if erased
  end

  # The person's most recent export, which the profile screen shows, or nil when they never asked.
  def latest_export
    exports.order(:id).last
  end

  # How many photos the person has across all their albums, in one query.
  def media_count
    Media.joins(album: :memory).where(memories: { user_id: id }).count
  end

  # Whether the person already went through the first-use tutorial, finishing or skipping it. An
  # account that hasn't is sent to it on sign-in (SessionsController#create).
  def tutorial_seen?
    tutorial_seen_at.present?
  end

  # Whether signing in should lead to the tutorial: not yet seen, and the account isn't waiting out
  # its deletion window, where the only screen is the pending one (PendingDeletion).
  def tutorial_due?
    !tutorial_seen? && !pending_deletion?
  end

  # Records that the tutorial was finished or skipped. Seeing it again from the profile keeps the
  # first date, which is the one that says when the person arrived.
  def see_tutorial!
    update!(tutorial_seen_at: Time.current) unless tutorial_seen?
  end
end
