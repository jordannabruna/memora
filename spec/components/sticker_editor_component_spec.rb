require "rails_helper"

RSpec.describe StickerEditorComponent, type: :component do
  let(:memory) { create(:memory) }
  let(:album) { memory.album }
  let!(:photos) { Array.new(2) { create(:media, album:) } }

  def mode(params)
    StickerMode.from_params(album.reload, params)
  end

  it "lifts the grid with the photos' slots above a scrim, the panel switching what is decorated" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "photos")))

    expect(page).to have_css(".relative.z-20[data-controller=scroll-into-view] ul li", count: 2)
    expect(page).to have_css("li a[aria-label^='Colar adesivo']", count: 10)
    expect(page).to have_no_css("li a[href*='selected=']")
    expect(page).to have_css("div.fixed.inset-0[aria-hidden=true]", visible: :all)
    expect(page).to have_no_css("a.fixed.inset-0", visible: :all)
    within("section[aria-labelledby=sticker-panel-heading]") do
      expect(page).to have_css("h3", text: "Adesivos")
      expect(page).to have_text("Toque em um + para colar um adesivo na foto")
      expect(page).to have_link("Concluir", href: "/memories/#{memory.id}/album/edit")
      expect(page).to have_link("Nas fotos", href: "/memories/#{memory.id}/album/edit?stickers=photos")
      expect(page).to have_css("a[aria-current=true]", text: "Nas fotos")
      expect(page).to have_link("No álbum", href: "/memories/#{memory.id}/album/edit?stickers=album")
      # Concluir is the one control in the brand color; the switch stays neutral.
      expect(page).to have_css("a.bg-primary", text: "Concluir")
      expect(page).to have_no_css("nav a.bg-primary")
    end
  end

  it "offers the album's own slots instead, and says where they stay" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "album")))

    expect(page).to have_css("a[aria-label$='do álbum']", count: 5)
    expect(page).to have_no_css("li a")
    expect(page).to have_css("a[aria-current=true]", text: "No álbum")
    expect(page).to have_text("Os adesivos do álbum ficam nos cantos e no centro dele")
  end

  it "opens the catalog for the chosen slot, the scrim closing it" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "photos", photo: photos[0].id, slot: "center")))

    expect(page).to have_css("h3", text: "Escolha um adesivo")
    expect(page).to have_css("a.fixed.inset-0[href='/memories/#{memory.id}/album/edit?stickers=photos']", visible: :all)
    expect(page).to have_no_link("Concluir")
  end

  it "says why the last sticker was refused" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "photos"), error: "Esse lugar já tem um adesivo"))

    expect(page).to have_css("[role=alert]", text: "Esse lugar já tem um adesivo")
  end
end
