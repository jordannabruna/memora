require "rails_helper"

RSpec.describe PhotoTileComponent, type: :component do
  let(:memory) { create(:memory, title: "Dia no parque") }
  let(:photo) { create(:media, album: memory.album) }

  it "shows the photo as being prepared, asking for the tile again, while its variant doesn't exist" do
    render_inline(described_class.new(media: photo, memory:))

    expect(page).to have_css("turbo-frame#media_#{photo.id}")
    expect(page).to have_css("[role=status]", text: "Preparando foto…")
    expect(page).to have_css("[data-controller='frame-refresh'][data-frame-refresh-src-value='/memories/#{memory.id}/media/#{photo.id}']")
    expect(page).to have_no_css("img")
  end

  it "shows the variant, never the original, once it has been generated" do
    photo.file.variant(:grid).processed

    render_inline(described_class.new(media: photo, memory:))

    image = page.find("turbo-frame#media_#{photo.id} img")
    expect(image[:src]).to include("/rails/active_storage/representations/")
    expect(image[:alt]).to eq("Foto 1 de Dia no parque")
    expect(page).to have_no_css("[data-controller='frame-refresh']")
  end
end
