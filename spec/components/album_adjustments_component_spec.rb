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

  it "goes back to neutral only when the album is adjusted, taking the tone off too" do
    render_inline(described_class.new(album:, memory:))
    expect(page).to have_button("Restaurar original", disabled: true)

    album.update!(saturation: -100)
    render_inline(described_class.new(album:, memory:))

    expect(page).to have_button("Restaurar original", disabled: false)
    %w[brightness contrast saturation].each do |name|
      expect(page).to have_css("form input[type=hidden][name='album[#{name}]'][value='0']", visible: :all)
    end
    expect(page).to have_css("form input[type=hidden][name='album[filter]'][value='original']", visible: :all)

    album.update!(saturation: 0, filter: "sepia")
    render_inline(described_class.new(album:, memory:))
    expect(page).to have_button("Restaurar original", disabled: false)
  end

  it "hands the preview the steps the vips pipeline uses" do
    render_inline(described_class.new(album:, memory:))

    steps = JSON.parse(page.find("[data-controller='album-adjustments']")["data-album-adjustments-steps-value"])
    expect(steps).to eq(Album::ADJUSTMENT_STEPS.stringify_keys)
  end

  describe "presets" do
    def controller_value(name)
      page.find("[data-controller='album-adjustments']")["data-album-adjustments-#{name}-value"]
    end

    it "offers each preset as a radio of its own, outside the form that is sent" do
      render_inline(described_class.new(album:, memory:))

      expect(page).to have_css("[role=radiogroup][aria-labelledby=album-presets-label]")
      expect(page).to have_css("#album-presets-label", text: "Filtro")
      %w[Preto\ e\ branco Sépia Vívido Suave].each { |label| expect(page).to have_field(label, type: "radio", checked: false, visible: :all) }
      expect(page).to have_no_css("form input[type=radio]", visible: :all)
    end

    it "checks the preset the album's values are, and names it" do
      album.apply_preset(:vivid)
      album.save!

      render_inline(described_class.new(album:, memory:))

      expect(page).to have_field("Vívido", type: "radio", checked: true, visible: :all)
      expect(page).to have_css("input[type=radio][checked]", count: 1, visible: :all)
      expect(page).to have_css("[data-album-adjustments-target=look]", text: "Vívido")
    end

    it "checks none once a slider moved after the preset, calling the look custom" do
      album.apply_preset(:sepia)
      album.update!(contrast: 15)

      render_inline(described_class.new(album:, memory:))

      expect(page).to have_no_css("input[type=radio][checked]", visible: :all)
      expect(page).to have_css("[data-album-adjustments-target=look]", text: "Personalizado")
      expect(page).to have_css("form input[type=hidden][name='album[filter]'][value='sepia']", visible: :all)
    end

    it "calls the photos as uploaded the original look" do
      render_inline(described_class.new(album:, memory:))

      expect(page).to have_css("[data-album-adjustments-target=look]", text: "Original")
      expect(page).to have_css("form input[type=hidden][name='album[filter]'][value='original']", visible: :all)
    end

    it "hands the preview each preset's values, the tones and the filter saved" do
      album.update!(filter: "sepia")

      render_inline(described_class.new(album:, memory:))

      expect(JSON.parse(controller_value("presets"))).to eq(Album::PRESETS.deep_stringify_keys)
      expect(JSON.parse(controller_value("tones"))).to eq("sepia" => 1.0)
      expect(controller_value("saved-filter")).to eq("sepia")
    end

    it "names exactly the album's presets, in their order" do
      expect(described_class::PRESET_LABELS.keys).to eq(Album::PRESETS.keys)
    end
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
