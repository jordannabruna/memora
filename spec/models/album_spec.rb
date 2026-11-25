require "rails_helper"

# == Schema Information
#
# Table name: albums
#
#  id         :bigint           not null, primary key
#  brightness :integer          default(0), not null
#  contrast   :integer          default(0), not null
#  curated_at :datetime
#  filter     :string           default("original"), not null
#  layout     :string           default("two_columns"), not null
#  saturation :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  memory_id  :bigint           not null
#
# Indexes
#
#  index_albums_on_memory_id  (memory_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (memory_id => memories.id)
#
RSpec.describe Album, type: :model do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:album) { create(:memory).album }

  it "belongs to exactly one memory" do
    expect { Album.create!(memory: album.memory) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "accepts only the known layouts" do
    album.layout = "carousel"

    expect(album).not_to be_valid
  end

  it "accepts only the known filters" do
    album.filter = "vintage"

    expect(album).not_to be_valid
  end

  it "keeps Active Record's own .none, with original as the neutral filter" do
    expect(Album.none).to be_a(ActiveRecord::Relation)
    expect(album).to be_filter_original
  end

  it "lists its photos in position order" do
    first, second = create(:media, album:), create(:media, album:)
    first.update_column(:position, 3)

    expect(album.reload.media).to eq([ second, first ])
  end

  it "has no cover while empty, and its first photo as cover afterwards" do
    expect(album.cover).to be_nil

    first = create(:media, album:)
    create(:media, album:)

    expect(album.reload.cover).to eq(first)
  end

  it "destroys its photos, and purges their files, with it" do
    blob = create(:media, album:).file.blob

    expect { perform_enqueued_jobs { album.destroy } }.to change(Media, :count).by(-1)

    expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
  end

  describe "#add_media" do
    it "turns the uploaded files into photos, in the order received" do
      blobs = [ uploaded_blob("photo.jpg", filename: "a.jpg"), uploaded_blob("photo.png", filename: "b.png", content_type: "image/png") ]

      result = album.add_media(blobs)

      expect(result.added.map { |photo| photo.file.filename.to_s }).to eq(%w[a.jpg b.png])
      expect(result.rejected).to be_empty
      expect(album.media.map(&:position)).to eq([ 1, 2 ])
      expect(album.media.map(&:cover)).to eq([ true, false ])
    end

    it "continues the positions of the photos already in the album" do
      create(:media, album:)

      album.add_media([ uploaded_blob ])

      expect(album.media.map(&:position)).to eq([ 1, 2 ])
      expect(album.media.count(&:cover)).to eq(1)
    end

    it "refuses a PNG over the resolution limit and purges it, keeping the rest" do
      huge = uploaded_blob("over_25_megapixels.png", content_type: "image/png")

      result = album.add_media([ uploaded_blob, huge ])

      expect(result.added.size).to eq(1)
      expect(result.rejected.first.reason).to eq("tem mais de 25 megapixels, o máximo para PNG. Salve em JPEG para enviar")
      expect(ActiveStorage::PurgeJob).to have_been_enqueued.with(huge)
    end

    it "keeps the valid files of an upload and purges the refused one" do
      refused = uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf")

      result = perform_enqueued_jobs { album.add_media([ uploaded_blob, refused, uploaded_blob ]) }

      expect(result.added.size).to eq(2)
      expect(result.rejected.map(&:filename)).to eq(%w[documento.pdf])
      expect(result.rejected.first.reason).to eq("não é uma imagem JPEG, PNG ou WebP")
      expect(album.media.map(&:position)).to eq([ 1, 2 ])
      expect(ActiveStorage::Blob.exists?(refused.id)).to be(false)
      expect(refused.service.exist?(refused.key)).to be(false)
    end

    it "refuses the whole upload, purging every file, when it has more than 10" do
      blobs = Array.new(11) { uploaded_blob }

      result = perform_enqueued_jobs { album.add_media(blobs) }

      expect(result.added).to be_empty
      expect(result.rejected.size).to eq(11)
      expect(result.rejected.first.reason).to eq("o limite é de 10 fotos por envio")
      expect(album.media).to be_empty
      expect(ActiveStorage::Blob.count).to eq(0)
    end

    it "accepts exactly 10 files" do
      result = album.add_media(Array.new(10) { uploaded_blob })

      expect(result.added.size).to eq(10)
    end

    it "tells when the upload put the first photo in the album, and only then" do
      expect(album.add_media([ uploaded_blob ]).first_photo).to be(true)
      expect(album.add_media([ uploaded_blob ]).first_photo).to be(false)
    end

    it "doesn't count a fully refused upload as the first photo" do
      refused = uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf")

      expect(album.add_media([ refused ]).first_photo).to be(false)
    end
  end

  describe "adjustments" do
    it "start neutral, the photos as they were uploaded" do
      expect(album).not_to be_adjusted
      expect(album.adjustment).to be_nil
      expect([ album.brightness, album.contrast, album.saturation ]).to eq([ 0, 0, 0 ])
    end

    it "go from -100 to 100, in whole steps" do
      %i[brightness contrast saturation].each do |name|
        accepts = lambda do |value|
          album[name] = value
          album.valid?
        end

        expect([ -100, -1, 1, 100 ].map(&accepts)).to all(be(true)), name.to_s
        expect([ -101, 101, 2.5, "muito", nil ].map(&accepts)).to all(be(false)), name.to_s
        album[name] = 0
      end
    end

    it "make the album adjusted when any of them leaves neutral" do
      album.contrast = -5

      expect(album).to be_adjusted
    end

    it "are turned into the factors the vips pipeline applies, 1 where nothing changes" do
      album.assign_attributes(brightness: 20, contrast: -50, saturation: -100)

      expect(album.adjustment).to eq(brightness: 1.1, contrast: 0.75, saturation: 0.0)

      album.assign_attributes(brightness: -100, contrast: 100, saturation: 100)
      expect(album.adjustment).to eq(brightness: 0.5, contrast: 1.5, saturation: 2.0)

      album.assign_attributes(brightness: 30, contrast: 0, saturation: 0)
      expect(album.adjustment).to eq(brightness: 1.15, contrast: 1.0, saturation: 1.0)
    end

    it "have the photos' derivatives generated again in the background when they change" do
      expect { album.update!(brightness: 30) }.to have_enqueued_job(ReprocessAlbumVariantsJob).with(album)
      expect { album.update!(brightness: 0, contrast: 0, saturation: 0) }.to have_enqueued_job(ReprocessAlbumVariantsJob)
    end

    it "wait a few seconds before being generated, so changes made in a row reach the job as one" do
      freeze_time do
        expect { album.update!(contrast: 10) }
          .to have_enqueued_job(ReprocessAlbumVariantsJob).with(album).at(Album::REPROCESSING_DELAY.from_now)
      end
    end

    it "leave the derivatives alone when something else changes" do
      expect { album.update!(layout: :single_strip) }.not_to have_enqueued_job(ReprocessAlbumVariantsJob)
      expect { album.update!(brightness: 0) }.not_to have_enqueued_job(ReprocessAlbumVariantsJob)
    end

    it "have a new photo of an adjusted album prepared with the adjustment too" do
      album.update!(saturation: -100)

      expect { album.add_media([ uploaded_blob ]) }.to have_enqueued_job(ReprocessAlbumVariantsJob).with(album)
      expect { create(:memory).album.add_media([ uploaded_blob ]) }.not_to have_enqueued_job(ReprocessAlbumVariantsJob)
    end
  end

  describe "filter" do
    it "starts original and is otherwise sepia, the one tone the sliders can't make" do
      expect(album).to be_filter_original

      expect(described_class.filters.keys).to eq(%w[original sepia])
      album.filter = "black_and_white"
      expect(album).not_to be_valid
      expect(album.errors[:filter]).to be_present
    end

    it "makes the album adjusted on its own, its tone laid before the sliders' factors" do
      album.filter = "sepia"

      expect(album).to be_adjusted
      expect(album.adjustment).to eq(sepia: 1.0, brightness: 1.0, contrast: 1.0, saturation: 1.0)

      album.assign_attributes(brightness: 20, saturation: -50)
      expect(album.adjustment).to eq(sepia: 1.0, brightness: 1.1, contrast: 1.0, saturation: 0.5)
    end

    it "adds nothing to the adjustment while original, which stays the shape it always had" do
      album.brightness = 20

      expect(album.adjustment).to eq(brightness: 1.1, contrast: 1.0, saturation: 1.0)
      expect(album.adjustment.keys).to eq(%i[brightness contrast saturation])
    end

    it "has the photos' derivatives generated again when it changes, and not otherwise" do
      expect { album.update!(filter: "sepia") }.to have_enqueued_job(ReprocessAlbumVariantsJob).with(album)
      expect { album.update!(filter: "sepia") }.not_to have_enqueued_job(ReprocessAlbumVariantsJob)
      expect { album.update!(filter: "original") }.to have_enqueued_job(ReprocessAlbumVariantsJob).with(album)
    end
  end

  describe "presets" do
    it "are a short list, each a valid set of values of the fields a person sets by hand" do
      expect(described_class::PRESETS.keys).to eq(%i[black_and_white sepia vivid soft])

      described_class::PRESETS.each do |name, values|
        expect(values.keys).to contain_exactly(:filter, :brightness, :contrast, :saturation)
        album.assign_attributes(values)
        expect(album).to be_valid, name.to_s
        expect(album).to be_adjusted, name.to_s
      end
    end

    it "make black and white with saturation alone, and sepia with the tone alone" do
      expect(described_class::PRESETS[:black_and_white]).to eq(filter: "original", brightness: 0, contrast: 0, saturation: -100)
      expect(described_class::PRESETS[:sepia]).to eq(filter: "sepia", brightness: 0, contrast: 0, saturation: 0)
      expect(described_class::PRESETS.values.count { |values| values[:filter] != "original" }).to eq(1)
    end

    it "are applied as the values they name, without saving" do
      album.update!(brightness: 35, contrast: -10)

      album.apply_preset(:sepia)

      expect(album.slice(:filter, :brightness, :contrast, :saturation))
        .to eq("filter" => "sepia", "brightness" => 0, "contrast" => 0, "saturation" => 0)
      expect(album).to be_changed
      expect(described_class.find(album.id).brightness).to eq(35)

      album.apply_preset("vivid")
      expect(album.slice(:filter, :brightness, :contrast, :saturation))
        .to eq("filter" => "original", "brightness" => 0, "contrast" => 20, "saturation" => 40)
    end

    it "refuse a name that is no preset" do
      expect { album.apply_preset(:noir) }.to raise_error(KeyError)
    end

    it "are saved and reprocessed like any other values" do
      album.apply_preset(:black_and_white)

      expect { album.save! }.to have_enqueued_job(ReprocessAlbumVariantsJob).with(album)
      expect(album.reload.saturation).to eq(-100)
    end

    it "name the album's look only while its values are exactly one of them, whoever set them" do
      expect(album.preset).to be_nil

      album.apply_preset(:soft)
      expect(album.preset).to eq(:soft)

      album.brightness += 1
      expect(album.preset).to be_nil

      album.assign_attributes(filter: "original", brightness: 0, contrast: 0, saturation: -100)
      expect(album.preset).to eq(:black_and_white)

      album.filter = "sepia"
      expect(album.preset).to be_nil
    end
  end

  describe ".adjusted" do
    it "finds exactly the albums #adjusted? says are adjusted, in SQL" do
      looks = [ {}, { brightness: 10 }, { contrast: -5 }, { saturation: -100 }, { filter: "sepia" },
                { filter: "sepia", brightness: 20 } ]
      albums = looks.map { |values| create(:memory).album.tap { |album| album.update_columns(values) if values.any? } }

      expect(Album.adjusted).to match_array(albums.select(&:adjusted?))
      expect(Album.adjusted).not_to include(albums.first)
    end
  end

  describe "#reprocess_variants" do
    it "generates every photo's derivative under the album's adjustment" do
      photos = Array.new(2) { create(:media, album:) }
      album.update!(brightness: 40)

      album.reprocess_variants

      photos.each do |photo|
        expect(Media.find(photo.id).thumbnail).to be_present
        expect(Media.find(photo.id).unadjusted_thumbnail).to be_nil
      end
    end

    it "leaves a derivative already generated as it is" do
      photo = create(:media, album:)
      album.update!(brightness: 40)
      album.reprocess_variants

      expect { album.reprocess_variants }.not_to change { photo.file.blob.variant_records.pluck(:id) }
    end

    it "goes on with the rest of the album when one photo can't be processed" do
      broken, fine = create(:media, album:), create(:media, album:)
      broken.file.blob.update_column(:key, "missing-#{SecureRandom.hex}")
      album.update!(contrast: 25)

      album.reprocess_variants

      expect(Media.find(broken.id).thumbnail).to be_nil
      expect(Media.find(fine.id).thumbnail).to be_present
    end

    describe "purging the derivatives of earlier values" do
      let!(:photos) { Array.new(3) { create(:media, album:) } }

      before { perform_enqueued_jobs(only: ActiveStorage::TransformJob) }

      # The digests of the derivatives each photo has, :grid and the album's current one expected.
      def derivatives_left
        photos.map { |photo| ActiveStorage::VariantRecord.where(blob_id: photo.file.blob_id).pluck(:variation_digest).sort }
      end

      def derivatives_wanted
        photos.map { |photo| [ photo.file.variant(:grid), Media.find(photo.id).derivative ].map { |v| v.variation.digest }.uniq.sort }
      end

      # How many photos libvips processed while the block ran.
      def transformations
        count = 0
        ActiveSupport::Notifications.subscribed(->(*) { count += 1 }, "transform.active_storage") { yield }
        count
      end

      # The keys, in the storage service, of every derivative's file there is now.
      def derivative_keys
        ActiveStorage::VariantRecord.includes(image_attachment: :blob).map { |record| record.image.blob.key }
      end

      it "leaves each photo with :grid and the current derivative alone, and no file behind, after any number of changes" do
        keys = derivative_keys
        [ { brightness: 30 }, { saturation: -100 }, { brightness: 0, saturation: 0 }, { contrast: 45 }, { contrast: -20 } ].each do |values|
          perform_enqueued_jobs { album.update!(values) }
          keys |= derivative_keys
        end

        purged = keys - derivative_keys

        expect(derivatives_left).to eq(derivatives_wanted)
        expect(derivatives_left.map(&:size)).to all(eq(2))
        expect(purged.size).to eq(photos.size * 3)
        expect(purged.map { |key| ActiveStorage::Blob.service.exist?(key) }).to all(be(false))
        expect(derivative_keys.map { |key| ActiveStorage::Blob.service.exist?(key) }).to all(be(true))
        expect(ActiveStorage::Blob.count).to eq(photos.size * 3)
        expect(ActiveStorage::Blob.unattached).to be_empty
      end

      it "generates the album once for changes made in a row, under the values left at the end" do
        perform_enqueued_jobs { album.update!(brightness: 30) }
        album.update!(brightness: 50)
        album.update!(contrast: -40)
        album.update!(saturation: 60)
        expect(ReprocessAlbumVariantsJob).to have_been_enqueued.exactly(3).times

        generated = transformations { perform_enqueued_jobs(only: ReprocessAlbumVariantsJob) }

        expect(generated).to eq(photos.size)
        expect(ActiveStorage::PurgeJob).to have_been_enqueued.exactly(photos.size).times
        expect(derivatives_left).to eq(derivatives_wanted)
      end

      it "follows a change saved while it runs from the next photo on, the change's own job doing only those before" do
        perform_enqueued_jobs { album.update!(brightness: 30) }
        album.update!(brightness: 60)
        clear_enqueued_jobs
        midway = ->(*) { Album.find(album.id).update!(brightness: -20) if Album.find(album.id).brightness == 60 }

        first_run = ActiveSupport::Notifications.subscribed(midway, "transform.active_storage") do
          transformations { album.reprocess_variants }
        end
        second_run = transformations { perform_enqueued_jobs(only: ReprocessAlbumVariantsJob) }

        expect([ first_run, second_run ]).to eq([ photos.size, 1 ])
        expect(derivatives_left).to eq(derivatives_wanted)
      end
    end
  end

  describe "#choose_cover" do
    it "makes the photo the cover, taking it from the previous one" do
      first, second = create(:media, album:), create(:media, album:)

      album.choose_cover(second)

      expect(album.cover).to eq(second)
      expect(first.reload).not_to be_cover
      expect(album.media.where(cover: true)).to contain_exactly(second)
    end

    it "keeps things as they are when the photo already is the cover" do
      first = create(:media, album:)
      create(:media, album:)

      album.choose_cover(first)

      expect(album.media.where(cover: true)).to contain_exactly(first)
    end

    it "refuses a photo of another album, leaving the cover alone" do
      first = create(:media, album:)
      stranger = create(:media)

      expect { album.choose_cover(stranger) }.to raise_error(ArgumentError)
      expect(first.reload).to be_cover
      expect(stranger.reload).to be_cover
    end
  end

  describe "#own_stickers" do
    it "has only the album's own stickers, not those on its photos" do
      own = create(:sticker, album:, position: :center)
      create(:sticker, media: create(:media, album:), position: :center)

      expect(album.own_stickers).to eq([ own ])
      expect(album.stickers.size).to eq(2)
    end

    it "sticks a sticker on the album itself" do
      sticker = album.own_stickers.create!(catalog_key: "star", position: :top_left)

      expect(sticker).not_to be_on_photo
      expect(sticker.album).to eq(album)
    end
  end

  describe "#curated!" do
    include ActiveSupport::Testing::TimeHelpers

    it "marks the album the first time and says so, only that time" do
      expect(album.curated_at).to be_nil

      expect(album.curated!).to be(true)
      expect(album.reload.curated_at).to be_present
      expect(album.curated!).to be(false)
    end

    it "is the first time only once, even for another copy of the album that didn't know" do
      stale = Album.find(album.id)

      expect(album.curated!).to be(true)
      expect(stale.curated!).to be(false)
    end

    it "keeps the first mark, and leaves nothing unsaved behind" do
      album.curated!
      first = album.reload.curated_at

      travel 1.day do
        album.update!(layout: :single_strip)
        album.curated!
      end

      expect(album).not_to be_changed
      expect(album.reload.curated_at).to eq(first)
    end
  end
end
