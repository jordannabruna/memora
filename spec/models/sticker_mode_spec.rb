require "rails_helper"

RSpec.describe StickerMode do
  let(:album) { create(:memory).album }
  let!(:photos) { Array.new(2) { create(:media, album:) } }

  def mode(params)
    described_class.from_params(album.reload, params)
  end

  it "is off without ?stickers=, with one it doesn't know, or on an album without photos" do
    expect(mode({})).to be_nil
    expect(mode(stickers: "canvas")).to be_nil
    expect(described_class.from_params(create(:memory).album, stickers: "photos")).to be_nil
  end

  it "decorates the photos or the album, with no slot chosen to begin with" do
    expect(mode(stickers: "photos")).to be_photos.and(have_attributes(slot_chosen?: false))
    expect(mode(stickers: "album")).to be_album.and(have_attributes(slot_chosen?: false))
  end

  it "chooses a photo's slot" do
    chosen = mode(stickers: "photos", photo: photos[1].id.to_s, slot: "bottom_right")

    expect(chosen).to be_slot_chosen
    expect(chosen.chosen?(photos[1], "bottom_right")).to be(true)
    expect(chosen.chosen?(photos[0], "bottom_right")).to be(false)
    expect(chosen.chosen?(photos[1], "center")).to be(false)
  end

  it "chooses one of the album's own slots, never a photo's" do
    chosen = mode(stickers: "album", photo: photos[0].id, slot: "center")

    expect(chosen.photo).to be_nil
    expect(chosen.chosen?(nil, "center")).to be(true)
  end

  it "ignores a slot that doesn't exist, or a photo that isn't the album's" do
    expect(mode(stickers: "photos", photo: photos[0].id, slot: "middle")).not_to be_slot_chosen
    expect(mode(stickers: "photos", photo: create(:media).id, slot: "center")).not_to be_slot_chosen
    expect(mode(stickers: "photos", slot: "center")).not_to be_slot_chosen
  end

  it "finds the sticker already at the chosen slot" do
    sticker = create(:sticker, media: photos[0], position: :top_left)
    create(:sticker, album:, position: :top_left)

    expect(mode(stickers: "photos", photo: photos[0].id, slot: "top_left").chosen_sticker).to eq(sticker)
    expect(mode(stickers: "photos", photo: photos[1].id, slot: "top_left").chosen_sticker).to be_nil
  end

  it "builds the editor's params for itself and for each slot" do
    photos_mode = mode(stickers: "photos")

    expect(photos_mode.to_params).to eq(stickers: "photos")
    expect(photos_mode.params_for(photos[0], "center")).to eq(stickers: "photos", photo: photos[0].id, slot: "center")
    expect(mode(stickers: "album").params_for(nil, "top_right")).to eq(stickers: "album", slot: "top_right")
  end
end
