require "rails_helper"

RSpec.describe "Photo reordering", type: :system do
  let(:memory) { create(:memory, user: User.last, title: "Viagem a Pirenópolis") }
  let(:photos) { Array.new(3) { create(:media, album: memory.album) } }

  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "108234567890123456789",
      info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
    )
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  context "with JavaScript" do
    before { sign_in }

    it "swaps two photos with two taps, then takes one to the end" do
      visit edit_memory_album_path(memory)
      expect(page).to have_text("Toque em uma foto para mudar a ordem.")

      tap_photo(photos[2])
      expect(page).to have_css("h3", text: "Foto 3 selecionada")
      expect(page).to have_text("Toque em outra foto para trocar de lugar.")
      expect(page).to have_current_path(edit_memory_album_path(memory, selected: photos[2].id))

      tap_photo(photos[0])
      expect(page).to have_no_text("selecionada")
      expect(page).to have_current_path(edit_memory_album_path(memory))
      expect(grid_order).to eq([ photos[2], photos[1], photos[0] ])

      tap_photo(photos[2])
      click_button "Mover para o fim"
      expect(page).to have_no_text("selecionada")
      expect(grid_order).to eq([ photos[1], photos[0], photos[2] ])
      expect(memory.album.media.reload).to eq([ photos[1], photos[0], photos[2] ])
    end

    it "takes a photo to the start, pushing the others along, and keeps the cover" do
      visit edit_memory_album_path(memory)

      tap_photo(photos[2])
      expect(page).to have_button("Mover para o fim", disabled: true)
      click_button "Mover para o início"

      expect(page).to have_no_text("selecionada")
      expect(grid_order).to eq([ photos[2], photos[0], photos[1] ])
      expect(memory.album.reload.cover).to eq(photos[0])
    end

    it "leaves selection mode without moving anything, from Cancelar, the scrim or the photo itself" do
      visit edit_memory_album_path(memory)

      tap_photo(photos[1])
      click_link "Cancelar"
      expect(page).to have_no_text("selecionada")

      # The scrim, tapped where it isn't under the photos: over the screen's header.
      tap_photo(photos[1])
      page.driver.browser.action.move_to_location(195, 30).click.perform
      expect(page).to have_no_text("selecionada")

      tap_photo(photos[1])
      expect(page).to have_text("Foto 2 selecionada")
      tap_photo(photos[1])
      expect(page).to have_no_text("selecionada")

      expect(grid_order).to eq(photos)
    end

    it "keeps the page where it was, so the photo stays under the finger" do
      memory.album.update!(layout: :single_strip)
      strip = photos + Array.new(9) { create(:media, album: memory.album) }
      visit edit_memory_album_path(memory)

      # Both photos whole on the screen, so the browser has no reason of its own to scroll.
      page.execute_script("window.scrollTo(0, arguments[0].getBoundingClientRect().top + window.scrollY - 40)", tile(strip[5]))
      scrolled = page.evaluate_script("window.scrollY")
      expect(scrolled).to be > 500

      tap_photo(strip[6])
      expect(page).to have_text("Foto 7 selecionada")
      expect(page.evaluate_script("window.scrollY")).to eq(scrolled)

      tap_photo(strip[5])
      expect(page).to have_no_text("selecionada")
      expect(page.evaluate_script("window.scrollY")).to eq(scrolled)
      expect(grid_order.values_at(5, 6)).to eq([ strip[6], strip[5] ])
    end
  end

  context "without JavaScript" do
    before do
      driven_by :rack_test
      sign_in
    end

    it "selects and swaps through plain links and forms" do
      visit edit_memory_album_path(memory)

      tap_photo(photos[0])
      expect(page).to have_text("Foto 1 selecionada")

      click_button "Trocar de lugar com a foto 3"

      expect(page).to have_current_path(edit_memory_album_path(memory))
      expect(page).to have_no_text("selecionada")
      expect(grid_order).to eq([ photos[2], photos[1], photos[0] ])
    end
  end

  # Signs in as the album's owner (the account comes into being here) and gives the album its
  # three photos.
  def sign_in
    visit root_path
    click_button "Fazer login com o Google"
    # A new account starts on the first-use tutorial (tutorial_spec.rb); these specs are past it.
    click_button "Pular"
    expect(page).to have_current_path(root_path)
    photos
  end

  # The grid cell holding the photo, found by the photo's frame.
  def tile(photo)
    find("ul li turbo-frame#media_#{photo.id}").ancestor("li")
  end

  # Taps the photo, wherever it is: the control covering it, whatever it does right now.
  def tap_photo(photo)
    tile(photo).find("a, button").click
  end

  # The photos in the order the grid shows them.
  def grid_order
    ids = all("ul li turbo-frame").map { |frame| frame[:id].delete_prefix("media_").to_i }
    ids.map { |id| Media.find(id) }
  end
end
