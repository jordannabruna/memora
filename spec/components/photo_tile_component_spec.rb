require "rails_helper"

RSpec.describe PhotoTileComponent, type: :component do
  let(:memory) { create(:memory, title: "Dia no parque") }
  let(:photo) { create(:media, album: memory.album) }

  it "shows the photo as being prepared, asking for the tile again, while its variant doesn't exist" do
    render_inline(described_class.new(media: photo, memory:))

    expect(page).to have_css("turbo-frame#media_#{photo.id}")
    expect(page).to have_css("[role=status]", text: "Preparando foto…")
    expect(page).to have_css("[data-controller='frame-refresh'][data-frame-refresh-src-value='/memories/#{memory.id}/media/#{photo.id}']")
    expect(page).to have_css("[data-frame-refresh-delay-value='3000']")
    expect(page).to have_css("[data-frame-refresh-max-refreshes-value='100']")
    expect(page).to have_no_css("img")
  end

  it "says the photo couldn't be prepared, and stops asking, once its analysis found a file libvips can't open" do
    photo.file.blob.update!(metadata: { identified: true, analyzed: true })

    render_inline(described_class.new(media: Media.find(photo.id), memory:))

    expect(page).to have_css("[role=status]", text: "Não foi possível preparar esta foto.")
    expect(page).to have_no_text("Preparando foto…")
    expect(page).to have_no_css("[data-controller='frame-refresh']")
  end

  it "shows the variant's own file, never the original, once it has been generated" do
    derivative = photo.file.variant(:grid).processed

    render_inline(described_class.new(media: photo, memory:))

    image = page.find("turbo-frame#media_#{photo.id} img")
    expect(image[:src]).to include("/rails/active_storage/blobs/redirect/#{derivative.image.blob.signed_id}/")
    expect(image[:src]).not_to include(photo.file.blob.signed_id)
    expect(image[:alt]).to eq("Foto 1 de Dia no parque")
    expect(page).to have_no_css("[data-frame-refresh-delay-value], progress")
  end

  it "has a generated photo ask for itself again only if its image fails to load, a few times, waiting longer each time" do
    photo.file.variant(:grid).processed

    render_inline(described_class.new(media: photo, memory:))

    image = page.find("turbo-frame#media_#{photo.id} img")
    expect(image["data-controller"]).to eq("frame-refresh")
    expect(image["data-action"]).to eq("error->frame-refresh#retry load->frame-refresh#loaded")
    expect(image["data-frame-refresh-src-value"]).to eq("/memories/#{memory.id}/media/#{photo.id}")
    expect(image["data-frame-refresh-retry-delay-value"]).to eq("1000")
    expect(image["data-frame-refresh-max-retries-value"]).to eq("4")
    expect(image["data-frame-refresh-delay-value"]).to be_nil
  end

  describe "after the album's adjustment changes" do
    let!(:earlier) { photo.file.variant(:grid).processed }

    before { memory.album.update!(brightness: 30) }

    it "keeps the earlier look, marked as on its way, and asks for itself until the new one exists" do
      render_inline(described_class.new(media: Media.find(photo.id), memory:))

      image = page.find("turbo-frame#media_#{photo.id} img")
      expect(image[:src]).to include(earlier.image.blob.signed_id)
      expect(image[:alt]).to eq("Foto 1 de Dia no parque")
      expect(page).to have_css("progress[aria-label='Aplicando o ajuste na foto 1']")
      expect(page).to have_css("[data-controller='frame-refresh'][data-frame-refresh-delay-value='5000']")
      expect(image["data-action"]).to eq("error->frame-refresh#retry load->frame-refresh#loaded")
      expect(page).to have_no_text("Preparando foto…")
    end

    it "swaps to the new look, done asking, once it has been generated" do
      memory.album.reprocess_variants

      render_inline(described_class.new(media: Media.find(photo.id), memory:))

      image = page.find("turbo-frame#media_#{photo.id} img")
      expect(image[:src]).not_to include(earlier.image.blob.signed_id)
      expect(image[:src]).to include(Media.find(photo.id).thumbnail.blob.signed_id)
      expect(page).to have_no_css("[data-frame-refresh-delay-value], progress")
    end
  end
end
