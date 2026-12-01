require "rails_helper"

RSpec.describe "Album adjustments", type: :system do
  include ActiveJob::TestHelper

  let(:memory) { create(:memory, user: User.last, title: "Dia no parque") }
  let(:photo) { create(:media, album: memory.album) }

  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "108234567890123456789",
      info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
    )

    visit root_path
    click_button "Fazer login com o Google"
    # A new account starts on the first-use tutorial (tutorial_spec.rb); these specs are past it.
    click_button "Pular"
    expect(page).to have_current_path(root_path)

    perform_enqueued_jobs(only: ActiveStorage::TransformJob) { photo }
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  def tile_image
    find("turbo-frame#media_#{photo.id} img")
  end

  it "previews while the slider moves, applies with libvips in the background and goes back to the original" do
    visit edit_memory_album_path(memory)
    plain_src = tile_image[:src]
    expect(page).to have_button("Aplicar", disabled: true)
    expect(page).to have_button("Restaurar original", disabled: true)

    find("#album_brightness").set(40)

    expect(page).to have_css("output[for=album_brightness]", text: "+40")
    expect(tile_image[:style]).to include("brightness(1.2) contrast(1) saturate(1)")
    expect(page).to have_button("Aplicar", disabled: false)
    expect(memory.album.reload).not_to be_adjusted

    click_button "Aplicar"

    # The photo goes on showing how it was, marked, until the new look has been generated.
    expect(page).to have_css("turbo-frame#media_#{photo.id} progress[aria-label='Aplicando o ajuste na foto 1']")
    expect(tile_image[:src]).to eq(plain_src)
    expect(tile_image[:style].to_s).not_to include("filter")
    expect(page).to have_no_text("Preparando foto…")
    expect(memory.album.reload.brightness).to eq(40)

    perform_enqueued_jobs(only: ReprocessAlbumVariantsJob)

    expect(page).to have_no_css("turbo-frame#media_#{photo.id} progress", wait: 10)
    expect(tile_image[:style].to_s).not_to include("filter")
    expect(tile_image[:src]).not_to eq(plain_src)
    expect(page).to have_css("output[for=album_brightness]", text: "+40")

    click_button "Restaurar original"

    expect(page).to have_css("output[for=album_brightness]", text: "0")
    expect(page).to have_button("Restaurar original", disabled: true)
    expect(tile_image[:src]).to eq(plain_src)
    expect(memory.album.reload).not_to be_adjusted
  end

  it "previews a preset on the sliders, unmarks it once one moves, and applies its tone with libvips" do
    visit edit_memory_album_path(memory)
    plain_src = tile_image[:src]
    look = "[data-album-adjustments-target=look]"
    expect(page).to have_css(look, text: "Original")

    find("label", text: "Vívido").click

    expect(page).to have_css(look, text: "Vívido")
    expect(page).to have_checked_field("Vívido", visible: :all)
    expect(page).to have_css("output[for=album_contrast]", text: "+20")
    expect(page).to have_css("output[for=album_saturation]", text: "+40")
    expect(tile_image[:style]).to include("brightness(1) contrast(1.1) saturate(1.4)")
    expect(memory.album.reload).not_to be_adjusted

    find("#album_brightness").set(10)

    expect(page).to have_css(look, text: "Personalizado")
    expect(page).to have_no_checked_field("Vívido", visible: :all)

    find("label", text: "Sépia").click

    expect(page).to have_css(look, text: "Sépia")
    expect(page).to have_css("output[for=album_brightness]", text: "0")
    expect(tile_image[:style]).to include("sepia(1) brightness(1) contrast(1) saturate(1)")

    click_button "Aplicar"

    # The earlier look stays on screen, with a bar, until the sepia derivative is ready.
    expect(page).to have_css("turbo-frame#media_#{photo.id} progress")
    expect(memory.album.reload).to be_filter_sepia

    perform_enqueued_jobs(only: ReprocessAlbumVariantsJob)

    expect(page).to have_no_css("turbo-frame#media_#{photo.id} progress", wait: 15)
    expect(tile_image[:style].to_s).not_to include("filter")
    expect(tile_image[:src]).not_to eq(plain_src)
    expect(page).to have_css(look, text: "Sépia")
    expect(page).to have_checked_field("Sépia", visible: :all)

    click_button "Restaurar original"

    expect(page).to have_css(look, text: "Original")
    expect(page).to have_no_checked_field("Sépia", visible: :all)
    expect(tile_image[:src]).to eq(plain_src)
    expect(memory.album.reload).not_to be_adjusted
  end

  it "previews an adjusted album from the photo as uploaded, and takes the preview back off" do
    memory.album.update!(saturation: -100)
    perform_enqueued_jobs(only: ReprocessAlbumVariantsJob)
    visit edit_memory_album_path(memory)
    adjusted_src = tile_image[:src]

    find("#album_saturation").set(20)

    expect(tile_image[:style]).to include("saturate(1.2)")
    expect(tile_image[:src]).not_to eq(adjusted_src)

    find("#album_saturation").set(-100)

    expect(tile_image[:style].to_s).not_to include("filter")
    expect(tile_image[:src]).to eq(adjusted_src)
    expect(page).to have_button("Aplicar", disabled: true)
  end
end
