require "rails_helper"

RSpec.describe AlbumAdjustmentsComponent, type: :component do
  include ActiveJob::TestHelper

  let(:memory) { create(:memory) }
  let(:album) { memory.album }

  def preview_photos
    JSON.parse(page.find("[data-controller='album-adjustments']")["data-album-adjustments-photos-value"])
  end

  it "offers a slider for each adjustment, from -100 to 100, at the album's values" do
    album.update!(brightness: 35, contrast: -20)

    render_inline(described_class.new(album:, memory:))

    expect(page).to have_css("form[action='/memories/#{memory.id}/album'] input[type=range]", count: 3)
    expect(page).to have_field("Brilho", type: "range", with: "35")
    expect(page).to have_field("Contraste", type: "range", with: "-20")
    expect(page).to have_field("Saturação", type: "range", with: "0")
    expect(page).to have_css("input#album_brightness[min='-100'][max='100'][step='1']")
    expect(page).to have_css("output[for=album_brightness]", text: "+35")
    expect(page).to have_css("output[for=album_contrast]", text: "−20")
    expect(page).to have_css("output[for=album_saturation]", text: "0")
  end

  it "applies the values from the sliders' form, with a button outside it" do
    render_inline(described_class.new(album:, memory:))

    expect(page).to have_css("button[type=submit][form='#{described_class::FORM_ID}']", text: "Aplicar")
    expect(page).to have_css("form##{described_class::FORM_ID}")
  end

  it "goes back to neutral only when the album is adjusted" do
    render_inline(described_class.new(album:, memory:))
    expect(page).to have_button("Restaurar original", disabled: true)

    album.update!(saturation: -100)
    render_inline(described_class.new(album:, memory:))

    expect(page).to have_button("Restaurar original", disabled: false)
    %w[brightness contrast saturation].each do |name|
      expect(page).to have_css("form input[type=hidden][name='album[#{name}]'][value='0']", visible: :all)
    end
  end

  it "hands the preview the steps the vips pipeline uses" do
    render_inline(described_class.new(album:, memory:))

    steps = JSON.parse(page.find("[data-controller='album-adjustments']")["data-album-adjustments-steps-value"])
    expect(steps).to eq(Album::ADJUSTMENT_STEPS.stringify_keys)
  end

  it "previews on the photos as they are shown while the album is neutral" do
    photo = create(:media, album:)

    render_inline(described_class.new(album: album.reload, memory:))

    expect(preview_photos).to eq([ { "frame" => "media_#{photo.id}" } ])
  end

  it "previews from each photo as uploaded once the album is adjusted, leaving out one not ready" do
    ready = perform_enqueued_jobs(only: ActiveStorage::TransformJob) { create(:media, album:) }
    create(:media, album:)
    album.update!(brightness: 50)

    render_inline(described_class.new(album: album.reload, memory:))

    expect(preview_photos.size).to eq(1)
    expect(preview_photos.first["frame"]).to eq("media_#{ready.id}")
    expect(preview_photos.first["src"]).to include("/rails/active_storage/representations/")
  end

  it "says why values sent were refused" do
    album.update(brightness: 300)

    render_inline(described_class.new(album:, memory:))

    expect(page).to have_css("[role=alert]", text: "Brilho deve ser menor ou igual a 100")
  end

  it "names exactly the album's adjustments" do
    expect(described_class::LABELS.keys).to eq(Album::ADJUSTMENT_STEPS.keys)
  end
end
