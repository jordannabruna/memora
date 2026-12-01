require "rails_helper"

RSpec.describe "Stickers", type: :system do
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

    it "sticks a sticker on a photo with two taps, swaps it and removes it, the photo untouched" do
      blob = photos[1].file.blob
      visit edit_memory_album_path(memory)

      click_link "Colar adesivos"
      expect(page).to have_css("h3", text: "Adesivos")
      expect(page).to have_current_path(edit_memory_album_path(memory, stickers: "photos"))

      tap_slot("Colar adesivo no canto superior direito da foto 2")
      expect(page).to have_css("h3", text: "Escolha um adesivo")
      click_button "Estrela"

      expect(page).to have_css("h3", text: "Adesivos")
      expect(tile(photos[1])).to have_css(%(a[aria-label^="Estrela no canto superior direito da foto 2"]))
      expect(photos[1].stickers.sole).to have_attributes(catalog_key: "star", position: "top_right")

      tap_slot("Estrela no canto superior direito da foto 2. Trocar ou remover")
      click_button "Flor"
      expect(tile(photos[1])).to have_css(%(a[aria-label^="Flor no canto superior direito da foto 2"]))

      tap_slot("Flor no canto superior direito da foto 2. Trocar ou remover")
      click_button "Remover adesivo"
      expect(tile(photos[1])).to have_css(%(a[aria-label="Colar adesivo no canto superior direito da foto 2"]))
      expect(Sticker.count).to eq(0)
      expect(photos[1].reload.file.blob).to eq(blob)
    end

    it "sticks a sticker on the album itself, then leaves sticker mode" do
      visit edit_memory_album_path(memory, stickers: "photos")

      click_link "No álbum"
      expect(page).to have_text("Os adesivos do álbum ficam nos cantos e no centro dele")
      tap_slot("Colar adesivo no centro do álbum")
      click_button "Nuvem"

      expect(page).to have_css(%(a[aria-label^="Nuvem no centro do álbum"]))
      expect(memory.album.own_stickers.sole).to have_attributes(catalog_key: "cloud", position: "center")

      click_link "Concluir"
      expect(page).to have_text("Toque em uma foto para mudar a ordem.")
      expect(page).to have_css("ul + div img[alt=Nuvem]")
    end

    it "keeps a photo's sticker inside its photo whatever the layout, on the memory's screen too" do
      photos[0].stickers.create!(catalog_key: "heart", position: :bottom_right)

      %w[two_columns highlight_mosaic single_strip].each do |layout|
        memory.album.update!(layout:)
        visit memory_path(memory)

        # Half a pixel of slack for the browser's rounding.
        sticker = find("img[alt=Coração]").native.rect
        frame = tile(photos[0]).native.rect
        expect(sticker.x + sticker.width).to be <= frame.x + frame.width + 0.5
        expect(sticker.y + sticker.height).to be <= frame.y + frame.height + 0.5
        expect(sticker.x).to be > frame.x + frame.width / 2
      end
    end

    it "closes the catalog with the scrim, staying in sticker mode" do
      visit edit_memory_album_path(memory, stickers: "photos")

      tap_slot("Colar adesivo no centro da foto 1")
      expect(page).to have_text("Escolha um adesivo")
      page.driver.browser.action.move_to_location(195, 30).click.perform

      expect(page).to have_no_text("Escolha um adesivo")
      expect(page).to have_css("h3", text: "Adesivos")
      expect(Sticker.count).to eq(0)
    end
  end

  context "without JavaScript" do
    before do
      driven_by :rack_test
      sign_in
    end

    it "sticks and removes a sticker through plain links and forms" do
      visit edit_memory_album_path(memory)

      click_link "Colar adesivos"
      tap_slot("Colar adesivo no canto inferior esquerdo da foto 3")
      click_button "Folha"

      expect(page).to have_current_path(edit_memory_album_path(memory, stickers: "photos"))
      expect(photos[2].stickers.sole.catalog_key).to eq("leaf")

      tap_slot("Folha no canto inferior esquerdo da foto 3. Trocar ou remover")
      click_button "Remover adesivo"

      expect(page).to have_css(%(a[aria-label="Colar adesivo no canto inferior esquerdo da foto 3"]))
      expect(Sticker.count).to eq(0)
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

  # Taps the slot's target, by what a screen reader hears on it.
  def tap_slot(label)
    find(%(a[aria-label="#{label}"])).click
  end
end
