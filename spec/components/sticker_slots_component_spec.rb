require "rails_helper"

RSpec.describe StickerSlotsComponent, type: :component do
  let(:memory) { create(:memory) }
  let(:album) { memory.album }
  let!(:photo) { create(:media, album:) }

  def mode(params)
    StickerMode.from_params(album.reload, params)
  end

  it "makes each of the photo's five slots a touch target, in reading order" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "photos"), photo:))

    labels = page.all("a").map { |link| link["aria-label"] }
    expect(labels).to eq([
      "Colar adesivo no canto superior esquerdo da foto 1", "Colar adesivo no canto superior direito da foto 1",
      "Colar adesivo no centro da foto 1",
      "Colar adesivo no canto inferior esquerdo da foto 1", "Colar adesivo no canto inferior direito da foto 1"
    ])
    expect(page).to have_link(href: "/memories/#{memory.id}/album/edit?photo=#{photo.id}&slot=center&stickers=photos")
    expect(page.all("a").map { |link| link[:class] }).to all(include("rounded-full", "w-(--slot)", "h-(--slot)", "pointer-events-auto"))
  end

  it "shows the sticker already at a slot, offering to swap or remove it" do
    photo.stickers.create!(catalog_key: "camera", position: :bottom_right)

    render_inline(described_class.new(memory:, mode: mode(stickers: "photos"), photo:))

    expect(page).to have_css(%(a[aria-label="Câmera no canto inferior direito da foto 1. Trocar ou remover"] img[src*="camera"]))
  end

  it "marks the chosen slot, which a tap lets go" do
    chosen = mode(stickers: "photos", photo: photo.id, slot: "top_right")

    render_inline(described_class.new(memory:, mode: chosen, photo:))

    link = page.find("a[aria-current=true]")
    expect(link["aria-label"]).to eq("Colar adesivo no canto superior direito da foto 1")
    expect(link[:href]).to eq("/memories/#{memory.id}/album/edit?stickers=photos")
    expect(link["data-controller"]).to eq("scroll-into-view")
    expect(page).to have_css("a[aria-current=true]", count: 1)
  end

  it "makes the album's own slots targets, at the album's scale" do
    render_inline(described_class.new(memory:, mode: mode(stickers: "album")))

    expect(page).to have_css("a", count: 5)
    expect(page).to have_link(href: "/memories/#{memory.id}/album/edit?slot=top_left&stickers=album")
    expect(page.find(%(a[aria-label="Colar adesivo no canto superior esquerdo do álbum"]))[:class]).to include("-top-3 -left-3")
    expect(page.find("div")[:class]).to include("[--sticker:clamp(44px,16cqw,64px)]")
  end
end
