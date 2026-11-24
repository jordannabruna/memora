require "rails_helper"

RSpec.describe StickerLayerComponent, type: :component do
  let(:photo) { create(:media) }

  it "draws each sticker at its slot, sized by the photo it is on, never taking a tap" do
    photo.stickers.create!(catalog_key: "heart", position: :top_left)
    photo.stickers.create!(catalog_key: "sun", position: :center)

    render_inline(described_class.new(stickers: photo.stickers))

    layer = page.find("div.pointer-events-none")
    expect(layer[:class]).to include("absolute inset-0", "[container-type:size]", "[--sticker:clamp(28px,28cqmin,72px)]")
    expect(page.find("img[alt=Coração]").ancestor("span")[:class]).to include("top-0 left-0")
    expect(page.find("img[alt=Sol]").ancestor("span")[:class]).to include("top-1/2 left-1/2")
    expect(page.find("img[alt=Sol]")[:src]).to match(%r{/stickers/sun-\h+\.svg})
  end

  it "stands the album's own corner stickers out past the grid's edge, a share of its width" do
    album = photo.album
    album.own_stickers.create!(catalog_key: "star", position: :bottom_right)

    render_inline(described_class.new(stickers: album.own_stickers, scale: :album))

    expect(page.find("div.pointer-events-none")[:class]).to include("[--sticker:clamp(44px,16cqw,64px)]")
    expect(page.find("img[alt=Estrela]").ancestor("span")[:class]).to include("-bottom-3 -right-3 items-end justify-end")
  end

  it "fades the stickers that are shown but not being edited" do
    photo.stickers.create!(catalog_key: "leaf", position: :top_right)

    render_inline(described_class.new(stickers: photo.stickers, faded: true))

    expect(page).to have_css("div.opacity-40 img[alt=Folha]")
  end

  it "draws nothing at all over a photo without stickers" do
    render_inline(described_class.new(stickers: photo.stickers))

    expect(page).to have_no_css("div")
  end
end
