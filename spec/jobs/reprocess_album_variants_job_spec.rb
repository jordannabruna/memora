require "rails_helper"

RSpec.describe ReprocessAlbumVariantsJob do
  include ActiveJob::TestHelper

  let(:album) { create(:memory).album }

  it "generates the album's photos' derivatives under its current adjustment" do
    photos = Array.new(2) { create(:media, album:) }
    album.update!(brightness: -40, saturation: 30)

    perform_enqueued_jobs(only: described_class)

    expect(photos.map { |photo| Media.find(photo.id).thumbnail }).to all(be_present)
    expect(photos.map { |photo| Media.find(photo.id) }).to all(be_derivative_ready)
  end

  it "purges the derivatives of the values the album had before, files included" do
    photo = perform_enqueued_jobs(only: ActiveStorage::TransformJob) { create(:media, album:) }
    perform_enqueued_jobs { album.update!(contrast: 50) }
    earlier = Media.find(photo.id).thumbnail.blob

    perform_enqueued_jobs { album.update!(contrast: -50) }

    expect(ActiveStorage::Blob.exists?(earlier.id)).to be(false)
    expect(earlier.service.exist?(earlier.key)).to be(false)
    expect(ActiveStorage::VariantRecord.where(blob_id: photo.file.blob_id).count).to eq(2)
  end

  it "runs one at a time per album, leaving other albums free" do
    other = create(:memory).album

    expect(described_class.concurrency_limit).to eq(1)
    expect(described_class.new(album).concurrency_key).to eq("ReprocessAlbumVariantsJob/Album/#{album.id}")
    expect(described_class.new(other).concurrency_key).not_to eq(described_class.new(album).concurrency_key)
  end

  it "is discarded when the album no longer exists" do
    described_class.perform_later(album)
    album.memory.destroy!

    expect { perform_enqueued_jobs(only: described_class) }.not_to raise_error
  end

  it "is discarded when the album goes while it runs" do
    create(:media, album:)
    album.update!(saturation: -100)
    delete_memory = ->(*) { Memory.find_by(id: album.memory_id)&.destroy! }

    ActiveSupport::Notifications.subscribed(delete_memory, "transform.active_storage") do
      expect { perform_enqueued_jobs(only: described_class) }.not_to raise_error
    end
  end
end
