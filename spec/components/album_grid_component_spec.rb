require "rails_helper"

RSpec.describe AlbumGridComponent, type: :component do
  let(:memory) { create(:memory) }

  before { 3.times { create(:media, album: memory.album) } }

  it "lays the photos out in a grid of the album's layout, rows as tall as a column is wide" do
    memory.album.update!(layout: :highlight_mosaic)

    render_inline(described_class.new(memory: memory.reload))

    expect(page).to have_css("[data-layout=highlight_mosaic] ul.grid-cols-3")
    expect(page).to have_css("li.col-span-2.row-span-2", count: 1)
    expect(page).to have_css("li.col-span-1.row-span-1", count: 2)
  end

  it "gives each photo in the strip its own proportion instead of a cell" do
    memory.album.update!(layout: :single_strip)

    render_inline(described_class.new(memory: memory.reload))

    expect(page).to have_css("ul.grid-cols-1 li", count: 3)
    expect(page).to have_no_css("li[class*=col-span]")
    expect(page).to have_css("turbo-frame div[style*='aspect-ratio']", count: 3)
  end

  it "puts a delete button on each photo only where asked" do
    render_inline(described_class.new(memory:, deletable: true))
    expect(page).to have_button("Excluir a foto 1")

    render_inline(described_class.new(memory:))
    expect(page).to have_no_button("Excluir a foto 1")
  end

  it "shows the photo's variant, never the original, in the confirmation before deleting it" do
    photo = memory.album.media.first
    photo.file.variant(:grid).processed

    render_inline(described_class.new(memory: memory.reload, deletable: true))

    image = page.find_button("Excluir a foto 1").ancestor("form")["data-confirm-image"]
    expect(image).to include(Media.find(photo.id).thumbnail.blob.signed_id)
    expect(image).not_to include(photo.file.blob.signed_id)
  end

  it "asks before deleting a photo without a picture while its variant is being prepared" do
    render_inline(described_class.new(memory:, deletable: true))

    expect(page.find_button("Excluir a foto 1").ancestor("form")["data-confirm-image"]).to be_nil
  end

  it "puts the reordering control on each photo only where asked" do
    selected = memory.album.media.first

    render_inline(described_class.new(memory:, reorderable: true, selected:))
    expect(page).to have_link("Foto 1 selecionada. Toque de novo para desmarcar")
    expect(page).to have_css("button", text: "Trocar de lugar com a foto", count: 2)

    render_inline(described_class.new(memory:))
    expect(page).to have_no_css("li a, li form")
  end

  it "keeps the delete button clear of every sticker slot, above the album's own stickers" do
    render_inline(described_class.new(memory:, deletable: true))

    expect(page.find_button("Excluir a foto 1").ancestor("form")[:class]).to include("top-0 left-1/2 -translate-x-1/2 z-[1]")
  end

  describe "stickers" do
    let(:photos) { memory.album.media }

    before do
      photos.second.stickers.create!(catalog_key: "heart", position: :top_right)
      memory.album.own_stickers.create!(catalog_key: "star", position: :center)
    end

    it "draws each photo's stickers on its own tile, outside the frame that refreshes, and the album's over the grid" do
      render_inline(described_class.new(memory: memory.reload))

      tile = page.find("turbo-frame#media_#{photos.second.id}").ancestor("li")
      expect(tile).to have_css("> div img[alt=Coração]")
      expect(page).to have_no_css("turbo-frame img[alt=Coração]")
      expect(page).to have_css("ul + div img[alt=Estrela]")
      expect(page).to have_css("img[alt=Coração]", count: 1)
    end

    it "keeps a photo's stickers on its tile whatever the layout" do
      %w[two_columns highlight_mosaic single_strip].each do |layout|
        memory.album.update!(layout:)

        render_inline(described_class.new(memory: memory.reload))

        expect(page.find("turbo-frame#media_#{photos.second.id}").ancestor("li")).to have_css("img[alt=Coração]")
      end
    end

    it "turns the photos' slots into targets in sticker mode, the album's own faded" do
      mode = StickerMode.from_params(memory.reload.album, stickers: "photos")

      render_inline(described_class.new(memory:, sticker_mode: mode))

      expect(page).to have_css("li a[aria-label^='Colar adesivo']", count: 14)
      expect(page).to have_css("li a[aria-label^='Coração no canto superior direito da foto 2']")
      expect(page).to have_css("ul + div.opacity-40 img[alt=Estrela]")
    end

    it "turns the album's own slots into targets in sticker mode on the album, the photos' faded" do
      mode = StickerMode.from_params(memory.reload.album, stickers: "album")

      render_inline(described_class.new(memory:, sticker_mode: mode))

      expect(page).to have_no_css("li a")
      expect(page).to have_css("li div.opacity-40 img[alt=Coração]")
      expect(page).to have_css("ul + div a", count: 5)
      expect(page).to have_css("ul + div a[aria-label^='Estrela no centro do álbum']")
    end
  end
end
