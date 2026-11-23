require "rails_helper"

RSpec.describe LayoutPickerComponent, type: :component do
  let(:memory) { create(:memory) }

  it "offers every layout, each a button that saves it, with the current one marked" do
    memory.album.update!(layout: :single_strip)

    render_inline(described_class.new(album: memory.album, memory:))

    expect(page).to have_css("button", count: 3)
    expect(page).to have_css("button[aria-pressed=true]", text: "Faixa")
    expect(page).to have_css("button[aria-pressed=false]", text: "Duas colunas")
    expect(page).to have_css("button[aria-pressed=false]", text: "Mosaico")
    expect(page).to have_css("form[action='/memories/#{memory.id}/album'] input[name='album[layout]'][value=highlight_mosaic]", visible: :all)
  end

  it "offers exactly the album's layouts" do
    expect(described_class::LABELS.keys).to eq(Album.layouts.keys)
  end
end
