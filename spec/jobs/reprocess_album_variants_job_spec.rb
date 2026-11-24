require "rails_helper"

RSpec.describe ReprocessAlbumVariantsJob do
  include ActiveJob::TestHelper

  let(:album) { create(:memory).album }

  it "generates the album's photos' derivatives under its current adjustment" do
    photos = Array.new(2) { create(:media, album:) }
    album.update!(brightness: -40, saturation: 30)

    perform_enqueued_jobs(only: described_class)

    expect(photos.map { |photo| Media.find(photo.id).thumbnail }).to all(be_present)
  end

  it "is discarded when the album no longer exists" do
    described_class.perform_later(album)
    album.memory.destroy!

    expect { perform_enqueued_jobs(only: described_class) }.not_to raise_error
  end
end
