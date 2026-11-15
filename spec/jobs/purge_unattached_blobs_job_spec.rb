require "rails_helper"
# Fugit (a Solid Queue dependency) is only loaded lazily, so require it for the schedule check.
require "fugit"

RSpec.describe PurgeUnattachedBlobsJob, type: :job do
  include ActiveJob::TestHelper

  # Runs the sweep and the removals it enqueues.
  def sweep
    perform_enqueued_jobs { described_class.perform_later }
  end

  it "removes an upload that was never attached, record and file, once it is over 24 hours old" do
    abandoned = uploaded_blob
    abandoned.update_column(:created_at, 25.hours.ago)

    sweep

    expect(ActiveStorage::Blob.exists?(abandoned.id)).to be(false)
    expect(abandoned.service.exist?(abandoned.key)).to be(false)
  end

  it "leaves a recent unattached upload alone: it may still be on its way to an album" do
    in_progress = uploaded_blob
    in_progress.update_column(:created_at, 23.hours.ago)

    sweep

    expect(ActiveStorage::Blob.exists?(in_progress.id)).to be(true)
    expect(in_progress.service.exist?(in_progress.key)).to be(true)
  end

  it "never touches a photo in an album or its variant, however old" do
    photo = create(:media)
    variant_blob = photo.file.variant(:grid).processed.image.blob
    ActiveStorage::Blob.update_all(created_at: 30.days.ago)

    sweep

    expect(ActiveStorage::Blob.exists?(photo.file.blob.id)).to be(true)
    expect(ActiveStorage::Blob.exists?(variant_blob.id)).to be(true)
  end

  it "only enqueues the removals, leaving the storage calls to Active Storage's purge jobs" do
    abandoned = uploaded_blob
    abandoned.update_column(:created_at, 25.hours.ago)

    expect { described_class.perform_now }.to have_enqueued_job(ActiveStorage::PurgeJob).with(abandoned)
    expect(abandoned.service.exist?(abandoned.key)).to be(true)
  end

  it "is scheduled in Solid Queue's recurring tasks for production" do
    task = Rails.application.config_for(:recurring, env: "production").fetch(:purge_unattached_blobs)

    expect(task[:class].constantize).to eq(described_class)
    expect(Fugit.parse(task[:schedule])).to be_a(Fugit::Cron)
  end
end
