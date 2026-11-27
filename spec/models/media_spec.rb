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

  describe "reordering" do
    let!(:photos) { Array.new(4) { create(:media, album:) } }
    let(:first) { photos[0] }
    let(:last) { photos[3] }

    def order
      album.media.reload.map { |photo| photos.index(photo) + 1 }
    end

    describe "#swap_with" do
      it "trades the places of the two photos, leaving the others where they are" do
        photos[3].swap_with(photos[1])

        expect(order).to eq([ 1, 4, 3, 2 ])
        expect(album.media.map(&:position)).to eq([ 1, 2, 3, 4 ])
      end

      it "swaps the first and the last photos" do
        first.swap_with(last)

        expect(order).to eq([ 4, 2, 3, 1 ])
      end

      it "changes nothing when swapping a photo with itself" do
        expect { photos[2].swap_with(photos[2]) }.not_to(change { photos.map { |photo| photo.reload.attributes } })
      end

      it "refuses a photo of another album, changing neither" do
        stranger = create(:media)

        expect { first.swap_with(stranger) }.to raise_error(ArgumentError)
        expect(order).to eq([ 1, 2, 3, 4 ])
        expect(stranger.reload.position).to eq(1)
      end

      it "refuses a photo deleted in the meantime, changing nothing" do
        Media.find(photos[2].id).destroy!

        expect { first.swap_with(photos[2]) }.to raise_error(ActiveRecord::RecordNotFound)
        expect(album.media.reload).to eq([ photos[0], photos[1], photos[3] ])
        expect(album.media.map(&:position)).to eq([ 1, 2, 3 ])
      end
    end

    describe "#move_to_start" do
      it "takes the photo to the start and pushes the others one place along" do
        last.move_to_start

        expect(order).to eq([ 4, 1, 2, 3 ])
        expect(last.position).to eq(1)
      end

      it "keeps the order when the photo already is the first" do
        first.move_to_start

        expect(order).to eq([ 1, 2, 3, 4 ])
      end
    end

    describe "#move_to_end" do
      it "takes the photo to the end and pulls the ones after it one place back" do
        photos[1].move_to_end

        expect(order).to eq([ 1, 3, 4, 2 ])
        expect(photos[1].position).to eq(4)
      end

      it "keeps the order when the photo already is the last" do
        last.move_to_end

        expect(order).to eq([ 1, 2, 3, 4 ])
      end
    end

    it "closes gaps left before deleting closed them, numbering the album 1, 2, 3 again" do
      photos[1].delete
      expect(album.media.reload.map(&:position)).to eq([ 1, 3, 4 ])

      last.move_to_start

      expect(album.media.reload).to eq([ photos[3], photos[0], photos[2] ])
      expect(album.media.map(&:position)).to eq([ 1, 2, 3 ])
    end

    it "never changes the cover" do
      expect(first).to be_cover

      first.move_to_end
      photos[2].swap_with(first)
      last.move_to_start

      expect(album.reload.cover).to eq(first)
      expect(album.media.where(cover: true)).to contain_exactly(first)
    end

    it "leaves the order of another album alone" do
      other_album = create(:memory).album
      others = Array.new(2) { create(:media, album: other_album) }

      last.move_to_start

      expect(other_album.media.reload).to eq(others)
      expect(others.map { |photo| photo.reload.position }).to eq([ 1, 2 ])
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

  describe "deleting a photo" do
    it "pulls the photos after it back one place, so the album stays numbered without gaps" do
      album = create(:memory).album
      first, second, third = create_list(:media, 3, album:)

      second.destroy!

      expect([ first.reload.position, third.reload.position ]).to eq([ 1, 2 ])
      expect(create(:media, album:).position).to eq(3)
    end
  end

  describe "#unprocessable?" do
    it "is false until the file has been analyzed" do
      photo = create(:media)
      photo.file.blob.update!(metadata: { identified: true })

      expect(Media.find(photo.id)).not_to be_unprocessable
    end

    it "is false for a file analyzed with its width and height" do
      photo = create(:media)
      photo.file.blob.update!(metadata: { identified: true, analyzed: true, width: 4, height: 3 })

      expect(Media.find(photo.id)).not_to be_unprocessable
    end

    it "is true for a file analyzed without them, one libvips couldn't open" do
      photo = create(:media)
      photo.file.blob.update!(metadata: { identified: true, analyzed: true })

      expect(Media.find(photo.id)).to be_unprocessable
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

    it "refuses plain text named and declared as a JPEG, which has no signature to identify it by" do
      photo = build(:media, file: uploaded_blob("plain_text.jpg", content_type: "image/jpeg"))

      expect(photo).not_to be_valid
      expect(photo.errors[:file]).to include("não é uma imagem JPEG, PNG ou WebP")
    end

    it "accepts WebP, told by its RIFF header" do
      expect(build(:media, file: uploaded_blob("photo.webp", content_type: "image/webp"))).to be_valid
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
        allow(jpeg).to receive(:download_chunk).and_call_original
        allow(jpeg).to receive(:download)

        expect(build(:media, file: jpeg)).to be_valid
        expect(jpeg).to have_received(:download_chunk).with(0...24).once
        expect(jpeg).not_to have_received(:download)
      end

      it "measures a PNG named and declared as a JPEG, going by its bytes" do
        disguised = uploaded_blob("over_25_megapixels.png", filename: "foto.jpg", content_type: "image/jpeg")
        photo = build(:media, file: disguised)

        expect(photo).not_to be_valid
        expect(photo.errors[:file]).to include("tem mais de 25 megapixels, o máximo para PNG. Salve em JPEG para enviar")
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

    describe "derivative, under the album's adjustment" do
      let(:photo) { create(:media, album:) }

      # The variation digests of the :grid derivatives production generated before adjustments
      # existed (the file's extension sets the variant's format, part of the digest). A neutral
      # album must keep finding them, or deploying would generate every photo's derivative again.
      it "is exactly the :grid variant every photo already has while the album is neutral" do
        { "photo.jpg" => "t3JxV8y7d87AxAjIOjbMSg4pwVA=", "photo.png" => "XOAJWK7B/NuFe4tHiD1/LTOY2oU=" }.each do |fixture, digest|
          type = Marcel::MimeType.for(extension: File.extname(fixture))
          photo = create(:media, album:, file: Rack::Test::UploadedFile.new(file_fixture(fixture), type))

          expect(photo.derivative.variation.digest).to eq(digest)
          expect(photo.derivative.variation.digest).to eq(photo.file.variant(:grid).variation.digest)
        end

        { "photo.jpeg" => "UjmmzeM//0ssU7x7K0tQ2eHo5FI=", "photo.webp" => "yi7UXtP5DlGYIijQhSnjPwqMvYc=" }.each do |filename, digest|
          blob = ActiveStorage::Blob.new(filename:, content_type: Marcel::MimeType.for(extension: File.extname(filename)))
          expect(blob.variant(Media::GRID_TRANSFORMATIONS).variation.digest).to eq(digest)
        end
      end

      it "adds the album's adjustment to the :grid pipeline, a variant of its own for each set of values" do
        album.update!(brightness: 20)
        brighter = photo.derivative
        album.update!(brightness: 40)

        expect(brighter.variation.transformations).to include(
          resize_to_limit: [ 1200, 1200 ], saver: { strip: true }, adjust: { brightness: 1.1, contrast: 1.0, saturation: 1.0 }
        )
        expect(brighter.variation.digest).not_to eq(photo.file.variant(:grid).variation.digest)
        expect(brighter.variation.digest).not_to eq(Media.find(photo.id).derivative.variation.digest)
      end

      # The variation digests of derivatives albums adjusted before filters existed already have.
      # Without a tone the adjustment must keep its shape, or deploying would generate them again.
      it "keeps the variant an album adjusted without a filter already has" do
        album.update!(brightness: 20)
        expect(photo.derivative.variation.digest).to eq("lBYYGwZClh21POC5gj+vz1KfgQk=")

        album.update!(brightness: 0, contrast: -30, saturation: -100)
        expect(Media.find(photo.id).derivative.variation.digest).to eq("dWDuKIzrxHYKk61/ekbIfxa7Zok=")
      end

      it "adds the sepia tone to the same adjustment, a variant of its own" do
        album.update!(brightness: 20)
        plain_adjusted = photo.derivative
        album.update!(filter: "sepia")
        toned = Media.find(photo.id).derivative

        expect(toned.variation.transformations).to include(
          resize_to_limit: [ 1200, 1200 ], saver: { strip: true },
          adjust: { sepia: 1.0, brightness: 1.1, contrast: 1.0, saturation: 1.0 }
        )
        expect(toned.variation.digest).not_to eq(plain_adjusted.variation.digest)
      end

      it "is found again from the address the browser asks for it by" do
        album.update!(saturation: -30)
        variation = photo.derivative.variation

        expect(ActiveStorage::Variation.wrap(variation.key).digest).to eq(variation.digest)

        album.update!(filter: "sepia")
        variation = Media.find(photo.id).derivative.variation
        expect(ActiveStorage::Variation.wrap(variation.key).transformations).to eq(variation.transformations)
      end

      it "comes out sepia from libvips, the original untouched" do
        checksum = photo.file.blob.checksum
        album.update!(filter: "sepia")
        album.reprocess_variants

        toned = Vips::Image.new_from_buffer(Media.find(photo.id).thumbnail.download, "")
        red, green, blue = toned.bandsplit.map(&:avg)

        expect(red).to be > green
        expect(green).to be > blue
        expect(Digest::MD5.base64digest(photo.file.download)).to eq(checksum)
      end

      it "is the thumbnail once generated, the plain one standing in until then, the original untouched" do
        perform_enqueued_jobs(only: ActiveStorage::TransformJob) { photo }
        checksum = photo.file.blob.checksum
        album.update!(brightness: 60)

        waiting = Media.find(photo.id)
        expect(waiting).not_to be_derivative_ready
        expect(waiting.thumbnail.blob).to eq(waiting.unadjusted_thumbnail.image.blob)

        album.reprocess_variants
        ready = Media.find(photo.id)
        adjusted = Vips::Image.new_from_buffer(ready.thumbnail.download, "")
        plain = Vips::Image.new_from_buffer(photo.file.variant(:grid).processed.download, "")

        expect(ready).to be_derivative_ready
        expect(adjusted.avg).to be > plain.avg + 10
        expect(Digest::MD5.base64digest(photo.file.download)).to eq(checksum)
      end
    end

    describe "#thumbnail" do
      let(:photo) { create(:media, album:) }

      it "is nothing while the photo has no derivative at all" do
        expect(photo.thumbnail).to be_nil
        expect(photo).not_to be_derivative_ready
      end

      it "is the file of the derivative itself, which only serves what is stored, never the variant" do
        derivative = photo.file.variant(:grid).processed

        expect(photo.reload.thumbnail).to be_a(ActiveStorage::Attached::One)
        expect(photo.thumbnail.blob).to eq(derivative.image.blob)
        expect(photo.thumbnail.blob).not_to eq(photo.file.blob)
      end

      it "stands in with the look the album had before, the most recent one, while the new one is generated" do
        photo.file.variant(:grid).processed
        album.update!(brightness: 20)
        first = photo.reload.derivative.processed
        album.update!(brightness: 40)
        second = photo.reload.derivative.processed
        album.update!(brightness: 60)

        waiting = Media.find(photo.id)
        expect(waiting).not_to be_derivative_ready
        expect(waiting.thumbnail.blob).to eq(second.image.blob)
        expect(waiting.thumbnail.blob).not_to eq(first.image.blob)
      end

      it "costs no query once the photo's variant records are loaded" do
        photo.file.variant(:grid).processed
        album.update!(contrast: 30)
        loaded = album.media.includes(Media::FILE_PRELOAD).to_a.first
        queries = 0
        counter = ->(*, payload) { queries += 1 unless payload[:name] == "SCHEMA" }

        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
          loaded.thumbnail
          loaded.derivative_ready?
        end

        expect(queries).to eq(0)
      end
    end

    describe ".with_extra_derivatives" do
      let(:photo) { create(:media, album:) }

      before { photo.file.variant(:grid).processed }

      # A derivative generated under the given look, left where it was — as when nothing purged it.
      def derivative_under(**values)
        album.update_columns(values)
        photo.reload.derivative.processed
      end

      it "leaves out the photos of a neutral album holding only :grid" do
        expect(Media.with_extra_derivatives).to be_empty
      end

      it "finds a photo of a neutral album holding anything beside :grid" do
        derivative_under(brightness: 20)
        album.update_columns(brightness: 0)

        expect(Media.with_extra_derivatives).to contain_exactly(photo)
      end

      it "leaves out the photos of an adjusted album holding :grid and one derivative more" do
        derivative_under(saturation: -100)

        expect(Media.with_extra_derivatives).to be_empty
      end

      it "finds a photo of an adjusted album holding more than that" do
        derivative_under(saturation: -100)
        derivative_under(filter: "sepia", saturation: 0)

        expect(Media.with_extra_derivatives).to contain_exactly(photo)
      end
    end

    describe "#purge_stale_derivatives" do
      let(:photo) { create(:media, album:) }
      let(:grid_digest) { photo.file.variant(:grid).variation.digest }

      def digests(photo)
        ActiveStorage::VariantRecord.where(blob_id: photo.file.blob_id).pluck(:variation_digest)
      end

      it "removes the derivatives of earlier values, and their files, keeping :grid and the current one" do
        photo.file.variant(:grid).processed
        album.update!(saturation: 50)
        stale = photo.reload.derivative.processed.image.blob
        album.update!(saturation: -50)
        current = photo.reload.derivative.processed

        perform_enqueued_jobs { photo.purge_stale_derivatives }

        expect(digests(photo)).to contain_exactly(grid_digest, current.variation.digest)
        expect(ActiveStorage::Blob.exists?(stale.id)).to be(false)
        expect(stale.service.exist?(stale.key)).to be(false)
      end

      it "keeps everything while the current derivative doesn't exist yet, the earlier look still on screen" do
        photo.file.variant(:grid).processed
        album.update!(saturation: 50)
        earlier = photo.reload.derivative.processed
        album.update!(saturation: -50)

        expect { perform_enqueued_jobs { photo.reload.purge_stale_derivatives } }.not_to change { digests(photo).sort }
        shown = Media.find(photo.id).thumbnail.blob
        expect(shown).to eq(earlier.image.blob)
        expect(shown.service.exist?(shown.key)).to be(true)
      end

      it "goes by the values the album has now, never purging the derivative a change saved meanwhile asks for" do
        photo.file.variant(:grid).processed
        album.update!(contrast: 20)
        wanted = photo.reload.derivative.processed
        album.update!(contrast: 70)
        photo.reload.derivative.processed
        # The person went back to the earlier values while the job generated these.
        Album.where(id: album.id).update_all(contrast: 20)

        photo.purge_stale_derivatives

        expect(digests(photo)).to contain_exactly(grid_digest, wanted.variation.digest)
      end

      it "leaves only :grid once the album is back to neutral" do
        photo.file.variant(:grid).processed
        album.update!(brightness: -30)
        photo.reload.derivative.processed
        album.update!(brightness: 0)

        photo.reload.purge_stale_derivatives

        expect(digests(photo)).to eq([ grid_digest ])
      end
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
