require "rails_helper"
require "turbo/broadcastable/test_helper"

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
RSpec.describe Export, type: :model do
  include ActiveJob::TestHelper
  include ActionCable::TestHelper
  include Turbo::Broadcastable::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }

  it "starts as requested and hands the work to the background job" do
    export = nil

    expect { export = create(:export, user:) }.to have_enqueued_job(GenerateExportJob)
    expect(export).to be_requested
  end

  describe ".request_for" do
    it "creates an export when there is none on its way" do
      expect { described_class.request_for(user) }.to change(user.exports, :count).by(1)
    end

    it "returns the export already on its way instead of creating another" do
      existing = create(:export, user:, status: :processing)

      expect(described_class.request_for(user)).to eq(existing)
      expect(user.exports.count).to eq(1)
    end

    it "creates a new one after a completed, failed or stalled export" do
      create(:export, user:, status: :completed)
      expect { described_class.request_for(user) }.to change(user.exports, :count).by(1)

      user.exports.last.update!(status: :failed)
      expect { described_class.request_for(user) }.to change(user.exports, :count).by(1)

      user.exports.last.update_columns(status: "processing", updated_at: 16.minutes.ago)
      expect { described_class.request_for(user) }.to change(user.exports, :count).by(1)
    end
  end

  describe "#stalled?" do
    it "is an export that should be moving but hasn't been touched in 15 minutes" do
      export = create(:export, user:, status: :processing)
      expect(export).not_to be_stalled
      expect(export).to be_in_progress

      export.update_columns(updated_at: 16.minutes.ago)
      expect(export).to be_stalled
      expect(export).to be_failed_or_stalled
      expect(export).not_to be_in_progress
    end

    it "never applies to a finished export" do
      export = create(:export, user:, status: :completed)
      export.update_columns(updated_at: 1.day.ago)

      expect(export).not_to be_stalled
    end
  end

  describe "#expired? and .expired" do
    it "is a finished package whose window to download has closed" do
      expired = create(:export, user:, status: :completed, expires_at: 1.minute.ago)
      available = create(:export, user:, status: :completed, expires_at: 1.minute.from_now)

      expect(expired).to be_expired
      expect(available).not_to be_expired
      expect(described_class.expired).to contain_exactly(expired)
    end

    it "never applies to an export that didn't finish" do
      failed = create(:export, user:, status: :failed, expires_at: 1.minute.ago)

      expect(failed).not_to be_expired
      expect(described_class.expired).to be_empty
    end
  end

  describe "#generate!" do
    let(:export) { create(:export, user:) }

    before do
      memory = create(:memory, user:)
      create(:media, album: memory.album)
      create(:memory, user:)
    end

    it "makes the finished package available for a week" do
      freeze_time do
        export.generate!

        expect(export.reload.expires_at).to eq(7.days.from_now)
      end
    end

    it "builds and attaches the package, counting the memories as it goes" do
      export.generate!

      export.reload
      expect(export).to be_completed
      expect(export.memories_total).to eq(2)
      expect(export.memories_done).to eq(2)
      expect(export.package).to be_attached
      expect(export.package.filename.to_s).to eq("memora-#{Date.current.iso8601}.zip")
      expect(export.package.content_type).to eq("application/zip")
    end

    it "leaves no temporary file behind — the package's or the index's thumbnails" do
      paths = []
      allow(Tempfile).to receive(:create).and_wrap_original do |original, *args, &block|
        original.call(*args) { |file| paths << file.path; block.call(file) }
      end

      export.generate!

      expect(paths).to include(a_string_ending_with(".zip"))
      expect(paths.grep(/memora-thumbnail/)).not_to be_empty
      expect(paths).to all(satisfy { |path| !File.exist?(path) })
    end

    it "marks the export failed, visibly, when something goes wrong, and lets the error go up" do
      allow_any_instance_of(ExportPackage).to receive(:write).and_raise(IOError, "boom")

      expect { export.generate! }.to raise_error(IOError)
      expect(export.reload).to be_failed
      expect(export.package).not_to be_attached
    end

    it "does nothing for an export that isn't waiting to be built" do
      export.update!(status: :completed)

      export.generate!

      expect(export.reload.package).not_to be_attached
    end

    it "pushes each change to the person's profile, ending with the package ready" do
      broadcasts = capture_turbo_stream_broadcasts([ user, :exports ]) { export.generate! }

      expect(broadcasts.map { _1["target"] }.uniq).to eq([ "export_status" ])
      expect(broadcasts.first.text).to include("Preparando seu pacote…")
      expect(broadcasts.map(&:text)).to include(a_string_including("1 de 2 memórias"))
      expect(broadcasts.last.text).to include("Seu pacote está pronto.")
    end
  end

  it "is destroyed, and its package purged, with the account" do
    export = create(:export, user:)
    export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")
    blob = export.package.blob

    perform_enqueued_jobs { user.destroy! }

    expect(described_class.exists?(export.id)).to be(false)
    expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
  end
end
