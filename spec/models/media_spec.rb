require "rails_helper"

# == Schema Information
#
# Table name: media
#
#  id         :bigint           not null, primary key
#  cover      :boolean          default(FALSE), not null
#  position   :integer          not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  album_id   :bigint           not null
#
# Indexes
#
#  index_media_on_album_id_cover  (album_id) UNIQUE WHERE cover
#
# Foreign Keys
#
#  fk_rails_...  (album_id => albums.id)
#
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

    it "passes to the next photo in order when the cover is deleted" do
      first, second, third = create(:media, album:), create(:media, album:), create(:media, album:)

      first.destroy!

      expect(second.reload).to be_cover
      expect(third.reload).not_to be_cover
    end

    it "stays where it is when another photo is deleted" do
      first, second = create(:media, album:), create(:media, album:)

      second.destroy!

      expect(first.reload).to be_cover
    end

    it "leaves the album without a cover only when its last photo is deleted" do
      create(:media, album:).destroy!

      expect(album.reload.cover).to be_nil
    end

    it "isn't handed on while the whole album is being destroyed" do
      create(:media, album:)
      create(:media, album:)

      expect { album.destroy! }.not_to raise_error
      expect(Media.count).to eq(0)
    end

    it "can't be held by two photos of the same album" do
      create(:media, album:)
      second = create(:media, album:)

      expect { second.update_column(:cover, true) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "#aspect_ratio" do
    it "is the photo's width over its height, once its file has been analyzed" do
      photo = create(:media)
      photo.file.blob.update!(metadata: photo.file.blob.metadata.merge(width: 3000, height: 4000))

      expect(photo.aspect_ratio).to eq(3/4r)
    end

    it "is unknown until then" do
      photo = create(:media)
      photo.file.blob.update!(metadata: { identified: true })

      expect(photo.aspect_ratio).to be_nil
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

    describe "a PNG's resolution, since a PNG is never decoded already shrunk" do
      let(:over_the_limit) { uploaded_blob("over_25_megapixels.png", content_type: "image/png") }

      it "refuses one over 25 megapixels, already in the storage service by direct upload" do
        photo = build(:media, file: over_the_limit)

        expect(photo).not_to be_valid
        expect(photo.errors[:file]).to include("tem mais de 25 megapixels, o máximo para PNG. Salve em JPEG para enviar")
      end

      it "refuses one over 25 megapixels attached from a file still to be uploaded" do
        file = Rack::Test::UploadedFile.new(file_fixture("over_25_megapixels.png"), "image/png")

        expect(build(:media, file:)).not_to be_valid
      end

      it "reads only the header, never the whole file" do
        allow(over_the_limit).to receive(:download_chunk).and_call_original
        allow(over_the_limit).to receive(:download)

        build(:media, file: over_the_limit).valid?

        expect(over_the_limit).to have_received(:download_chunk).with(0...24)
        expect(over_the_limit).not_to have_received(:download)
      end

      it "never measures a JPEG, which is decoded already shrunk whatever its size" do
        jpeg = uploaded_blob
        allow(jpeg).to receive(:download_chunk)

        expect(build(:media, file: jpeg)).to be_valid
        expect(jpeg).not_to have_received(:download_chunk)
      end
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

    it "has its variant generated by a background job as soon as it is attached" do
      expect { create(:media) }.to have_enqueued_job(ActiveStorage::TransformJob)
    end

    it "has no thumbnail to show until that job has run" do
      photo = create(:media)
      expect(photo.thumbnail).to be_nil

      perform_enqueued_jobs(only: ActiveStorage::TransformJob)

      expect(Media.find(photo.id).thumbnail).to be_present
    end

    it "stands the right way up in the variant when the camera recorded it sideways" do
      sideways = Tempfile.new([ "sideways", ".jpg" ])
      Vips::Image.black(40, 20).copy(interpretation: :srgb)
        .mutate { |image| image.set_type!(GObject::GINT_TYPE, "orientation", 6) }
        .write_to_file(sideways.path)
      photo = create(:media, file: Rack::Test::UploadedFile.new(sideways.path, "image/jpeg"))

      variant = Vips::Image.new_from_buffer(photo.file.variant(:grid).processed.download, "")

      expect([ variant.width, variant.height ]).to eq([ 20, 40 ])
    ensure
      sideways&.close!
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
