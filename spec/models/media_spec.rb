require "rails_helper"

RSpec.describe Media, type: :model do
  include ActiveJob::TestHelper

  let(:album) { create(:memory).album }

  it "has a valid factory" do
    expect(build(:media)).to be_valid
  end

  it "belongs to an album" do
    expect(build(:media, album: nil)).not_to be_valid
  end

  describe "position" do
    it "follows the upload order within the album" do
      photos = Array.new(3) { create(:media, album:) }

      expect(photos.map(&:position)).to eq([ 1, 2, 3 ])
    end

    it "starts over in each album" do
      create(:media, album:)

      expect(create(:media).position).to eq(1)
    end
  end

  describe "cover" do
    it "is the first photo of the album by default, and only that one" do
      first, second = create(:media, album:), create(:media, album:)

      expect(first).to be_cover
      expect(second).not_to be_cover
    end

    it "can't be held by two photos of the same album" do
      create(:media, album:)
      second = create(:media, album:)

      expect { second.update_column(:cover, true) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "file" do
    it "is required" do
      photo = build(:media, file: nil)

      expect(photo).not_to be_valid
      expect(photo.errors[:file]).to include("não foi enviado")
    end

    it "accepts JPEG and PNG" do
      expect(build(:media, file: uploaded_blob("photo.jpg"))).to be_valid
      expect(build(:media, file: uploaded_blob("photo.png", content_type: "image/png"))).to be_valid
    end

    it "refuses a file that isn't an image" do
      photo = build(:media, file: uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf"))

      expect(photo).not_to be_valid
      expect(photo.errors[:file]).to include("não é uma imagem JPEG, PNG ou WebP")
    end

    it "goes by the file's content, not by the name and type the browser declared" do
      photo = build(:media, file: uploaded_blob("not_an_image.jpg", filename: "foto.jpg", content_type: "image/jpeg"))

      expect(photo).not_to be_valid
    end

    it "refuses an image over 15MB" do
      blob = uploaded_blob
      blob.update_column(:byte_size, 15.megabytes + 1)

      photo = build(:media, file: blob)

      expect(photo).not_to be_valid
      expect(photo.errors[:file]).to include("tem mais de 15 MB")
    end

    it "accepts an image of exactly 15MB" do
      blob = uploaded_blob
      blob.update_column(:byte_size, 15.megabytes)

      expect(build(:media, file: blob)).to be_valid
    end

    it "is shown through a variant that carries none of the original's metadata" do
      photo = create(:media)
      original = Vips::Image.new_from_buffer(photo.file.download, "")
      variant = Vips::Image.new_from_buffer(photo.file.variant(:grid).processed.download, "")

      expect(original.get_fields).to include("exif-data")
      expect(variant.get_fields).not_to include("exif-data")
    end

    it "is purged from the storage service when the photo is destroyed" do
      photo = create(:media)
      blob = photo.file.blob

      perform_enqueued_jobs { photo.destroy }

      expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
      expect(blob.service.exist?(blob.key)).to be(false)
    end
  end
end
