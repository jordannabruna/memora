# == Schema Information
#
# Table name: stickers
#
#  id          :bigint           not null, primary key
#  catalog_key :string           not null
#  position    :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  album_id    :bigint
#  media_id    :bigint
#
# Indexes
#
#  index_stickers_on_album_id                           (album_id)
#  index_stickers_on_album_id_and_position_album_level  (album_id,position) UNIQUE WHERE (media_id IS NULL)
#  index_stickers_on_media_id_and_position              (media_id,position) UNIQUE WHERE (media_id IS NOT NULL)
#
# Foreign Keys
#
#  fk_rails_...  (album_id => albums.id)
#  fk_rails_...  (media_id => media.id)
#

require "rails_helper"

RSpec.describe Sticker, type: :model do
  include ActiveJob::TestHelper

  let(:album) { create(:memory).album }
  let(:photo) { create(:media, album:) }

  it "has a valid factory, on the album itself and on a photo" do
    expect(build(:sticker)).to be_valid
    expect(build(:sticker, :on_photo)).to be_valid
  end

  describe "what holds it" do
    it "may be the album alone: a sticker on the album itself" do
      sticker = create(:sticker, album:)

      expect(sticker).not_to be_on_photo
      expect(album.stickers.album_level).to eq([ sticker ])
    end

    it "may be a photo, whose album holds the sticker too" do
      sticker = create(:sticker, album: nil, media: photo)

      expect(sticker).to be_on_photo
      expect(sticker.album).to eq(album)
      expect(photo.stickers).to eq([ sticker ])
      expect(album.stickers).to eq([ sticker ])
      expect(album.stickers.album_level).to be_empty
    end

    it "may be the photo and its album, both given" do
      expect(build(:sticker, album:, media: photo)).to be_valid
    end

    it "can't be a photo of another album" do
      sticker = build(:sticker, album: create(:memory).album, media: photo)

      expect(sticker).not_to be_valid
      expect(sticker.errors).to be_added(:media, :invalid)
    end

    it "can't be nothing at all" do
      sticker = build(:sticker, album: nil, media: nil)

      expect(sticker).not_to be_valid
      expect(sticker.errors).to be_added(:album, :blank)
    end

    it "can't be nothing at all in the database either" do
      sticker = build(:sticker, album: nil, media: nil)

      expect { sticker.save(validate: false) }.to raise_error(ActiveRecord::StatementInvalid, /stickers_have_an_owner/)
    end
  end

  describe "catalog_key" do
    it "accepts every sticker of the app's catalog" do
      StickerCatalog.keys.each do |key|
        expect(build(:sticker, catalog_key: key)).to be_valid
      end
    end

    it "refuses a key outside the catalog, or none" do
      expect(build(:sticker, catalog_key: "unicorn")).not_to be_valid
      expect(build(:sticker, catalog_key: nil)).not_to be_valid
    end

    it "leads to the catalog's image and label" do
      entry = build(:sticker, catalog_key: "heart").catalog_entry

      expect(entry.asset_path).to eq("stickers/heart.svg")
      expect(entry.label).to eq("Coração")
    end
  end

  describe "position" do
    it "is one of four corners or the center, never a coordinate" do
      expect(Sticker.positions.keys).to eq(%w[top_left top_right bottom_left bottom_right center])
    end

    it "refuses any other slot, or none" do
      expect(build(:sticker, position: "middle_left")).not_to be_valid
      expect(build(:sticker, position: nil)).not_to be_valid
    end

    it "stays where it is on the photo when the album's layout changes" do
      sticker = create(:sticker, media: photo, position: :bottom_right)

      album.update!(layout: :single_strip)

      expect(sticker.reload).to have_attributes(media: photo, position: "bottom_right")
    end
  end

  describe "one sticker per slot, since stacking is out" do
    it "on a photo" do
      create(:sticker, media: photo, position: :center)
      second = build(:sticker, media: photo, position: :center, catalog_key: "star")

      expect(second).not_to be_valid
      expect(second.errors).to be_added(:position, :taken, value: "center")
    end

    it "on the album itself" do
      create(:sticker, album:, position: :top_left)

      expect(build(:sticker, album:, position: :top_left)).not_to be_valid
    end

    it "leaves the same slot free on another photo and on the album itself" do
      create(:sticker, media: photo, position: :top_left)

      expect(build(:sticker, media: create(:media, album:), position: :top_left)).to be_valid
      expect(build(:sticker, album:, position: :top_left)).to be_valid
    end

    it "even when two requests race past the validation" do
      create(:sticker, media: photo, position: :center)
      create(:sticker, album:, position: :center)

      expect { build(:sticker, media: photo, position: :center).save(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique)
      expect { build(:sticker, album:, position: :center).save(validate: false) }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "deleting" do
    it "takes a photo's stickers with the photo, and leaves the album's own" do
      on_photo = create(:sticker, media: photo)
      on_album = create(:sticker, album:)

      perform_enqueued_jobs { photo.destroy }

      expect(Sticker.exists?(on_photo.id)).to be(false)
      expect(Sticker.exists?(on_album.id)).to be(true)
    end

    it "takes every sticker of the album with the album" do
      create(:sticker, media: photo)
      create(:sticker, album:)

      expect { perform_enqueued_jobs { album.destroy } }.to change(Sticker, :count).by(-2)
    end

    it "takes every sticker of the memory with the memory" do
      create(:sticker, media: photo)
      create(:sticker, album:)

      expect { perform_enqueued_jobs { album.memory.destroy } }.to change(Sticker, :count).by(-2)
    end

    it "takes nothing else when the sticker itself goes: the photo and its file stay as they were" do
      sticker = create(:sticker, media: photo)
      blob = photo.file.blob

      perform_enqueued_jobs { sticker.destroy }

      expect(Media.exists?(photo.id)).to be(true)
      expect(photo.reload.file.blob).to eq(blob)
      expect(blob.service.exist?(blob.key)).to be(true)
      expect(blob.service.download(blob.key)).to eq(file_fixture("photo.jpg").binread)
      expect(album.reload).to be_persisted
    end
  end
end
