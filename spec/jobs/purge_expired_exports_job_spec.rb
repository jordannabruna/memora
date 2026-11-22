require "rails_helper"
# Fugit (a Solid Queue dependency) is only loaded lazily, so require it for the schedule check.
require "fugit"

RSpec.describe PurgeExpiredExportsJob, type: :job do
  include ActiveJob::TestHelper

  # A finished export with its package in the storage service.
  def export_with_package(expires_at:)
    create(:export, status: :completed, expires_at:).tap do |export|
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")
    end
  end

  # Runs the sweep and the removals it enqueues.
  def sweep
    perform_enqueued_jobs { described_class.perform_later }
  end

  it "removes an expired package from the storage service, keeping the export to say it expired" do
    export = export_with_package(expires_at: 1.minute.ago)
    blob = export.package.blob

    sweep

    expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
    expect(blob.service.exist?(blob.key)).to be(false)
    expect(export.reload.package).not_to be_attached
    expect(export).to be_expired
  end

  it "keeps a package that can still be downloaded" do
    export = export_with_package(expires_at: 1.minute.from_now)

    sweep

    expect(export.reload.package).to be_attached
  end

  it "enqueues each removal instead of calling the storage service itself" do
    export = export_with_package(expires_at: 1.minute.ago)

    expect { described_class.perform_now }.to have_enqueued_job(ActiveStorage::PurgeJob).with(export.package.blob)
  end

  it "is scheduled in Solid Queue's recurring tasks for production" do
    task = Rails.application.config_for(:recurring, env: "production").fetch(:purge_expired_exports)

    expect(task[:class].constantize).to eq(described_class)
    expect(Fugit.parse(task[:schedule])).to be_a(Fugit::Cron)
  end
end
