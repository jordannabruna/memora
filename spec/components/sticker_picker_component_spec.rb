require "rails_helper"

RSpec.describe StickerPickerComponent, type: :component do
  let(:memory) { create(:memory) }
  let(:album) { memory.album }
  let!(:photo) { create(:media, album:) }

  def mode(params)
    StickerMode.from_params(album.reload, params)
  end

  it "offers the whole catalog for an empty slot, each tap sticking that sticker there" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "photos", photo: photo.id, slot: "center")))

    expect(page).to have_css("h3", text: "Escolha um adesivo")
    expect(page).to have_text("Para o centro da foto 1")
    expect(page).to have_css("form[action='/memories/#{memory.id}/album/stickers'][method=post]", count: StickerCatalog.keys.size)
    expect(page).to have_button("Coração")
    expect(page).to have_field("sticker[catalog_key]", with: "paper_plane", type: :hidden)
    expect(page).to have_field("sticker[position]", with: "center", type: :hidden, count: StickerCatalog.keys.size)
    expect(page).to have_field("sticker[media_id]", with: photo.id.to_s, type: :hidden, count: StickerCatalog.keys.size)
    expect(page).to have_link("Voltar", href: "/memories/#{memory.id}/album/edit?stickers=photos")
    expect(page).to have_no_button("Remover adesivo")
  end

  it "sends no photo for one of the album's own slots" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "album", slot: "bottom_left")))

    expect(page).to have_text("Para o canto inferior esquerdo do álbum")
    expect(page).to have_no_field("sticker[media_id]", type: :hidden)
  end

  it "swaps the sticker already at the slot, or removes it" do
    sticker = photo.stickers.create!(catalog_key: "flower", position: :top_left)

    render_inline(described_class.new(memory:, mode: mode(stickers: "photos", photo: photo.id, slot: "top_left")))

    expect(page).to have_css("h3", text: "Trocar ou remover")
    expect(page).to have_text("Flor no canto superior esquerdo da foto 1")
    expect(page).to have_field("_method", with: "patch", type: :hidden, count: StickerCatalog.keys.size)
    expect(page).to have_button("Flor", disabled: true)
    expect(page).to have_css("button[aria-pressed=true]", count: 1)
    expect(page).to have_button("Estrela", disabled: false)
    expect(page).to have_no_field("sticker[position]", type: :hidden)
    within("form[action='/memories/#{memory.id}/album/stickers/#{sticker.id}']:has(input[value=delete])") do
      expect(page).to have_button("Remover adesivo")
    end
  end
end
