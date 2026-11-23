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

  it "puts the reordering control on each photo only where asked" do
    selected = memory.album.media.first

    render_inline(described_class.new(memory:, reorderable: true, selected:))
    expect(page).to have_link("Foto 1 selecionada. Toque de novo para desmarcar")
    expect(page).to have_css("button", text: "Trocar de lugar com a foto", count: 2)

    render_inline(described_class.new(memory:))
    expect(page).to have_no_css("li a, li form")
  end
end
