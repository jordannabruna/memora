require "rails_helper"

RSpec.describe "Desktop layout", type: :system do
  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "108234567890123456789",
      info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
    )

    visit root_path
    click_button "Fazer login com o Google"
    expect(page).to have_current_path(root_path)
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
    page.current_window.resize_to(390, 844)
  end

  let(:user) { User.last }
  let(:desktop_widths) { [ 768, 1280, 1920 ] }

  it "spreads the timeline's cards over several columns, with the + button at the column's corner" do
    6.times { |i| create(:memory, user:, title: "Memória #{i + 1}", happened_on: Date.new(2026, 9, 20) - i.days) }

    { 768 => 3, 1280 => 5, 1920 => 5 }.each do |width, columns|
      page.current_window.resize_to(width, 900)
      visit root_path
      expect(page).to have_css("li", count: 6)

      expect(cards_in_first_row).to eq(columns)
      expect_no_horizontal_scroll

      main = rect("main")
      plus = rect("a[href='#{new_memory_path}']")
      expect(plus["right"]).to be <= main["right"]
      expect(plus["left"]).to be > (main["left"] + main["right"]) / 2
    end
  end

  it "keeps two cards a row and the + button centered on a phone" do
    3.times { |i| create(:memory, user:, title: "Memória #{i + 1}") }
    page.current_window.resize_to(375, 812)
    visit root_path

    expect(cards_in_first_row).to eq(2)
    expect(rect("main")["right"] - rect("main")["left"]).to eq(viewport_width)
    plus = rect("a[href='#{new_memory_path}']")
    expect(plus["left"] + plus["right"]).to be_within(2).of(viewport_width)
  end

  it "widens the memory's photos while keeping the text at a reading measure" do
    memory = create(:memory, user:, description: "Um fim de semana inteiro. " * 30)
    2.times { create(:media, album: memory.album) }

    desktop_widths.each do |width|
      page.current_window.resize_to(width, 900)
      visit memory_path(memory)
      expect(page).to have_css("h1", text: memory.title)

      expect_no_horizontal_scroll
      expect(rect("[data-layout]")["right"] - rect("[data-layout]")["left"]).to be > 430
      expect(rect("p.whitespace-pre-line")["right"] - rect("p.whitespace-pre-line")["left"]).to be < 700
    end
  end

  it "centers the forms in a column of a form's width" do
    memory = create(:memory, user:)

    desktop_widths.each do |width|
      page.current_window.resize_to(width, 900)

      [ new_memory_path, edit_memory_path(memory), profile_path ].each do |path|
        visit path
        expect(page).to have_css("h1")

        expect_no_horizontal_scroll
        main = rect("main")
        expect(main["right"] - main["left"]).to be <= 576
        expect(main["left"] + main["right"]).to be_within(2).of(viewport_width)
      end
    end
  end

  it "keeps the album editor's bottom sheet within the editor's column" do
    memory = create(:memory, user:)
    photos = Array.new(3) { create(:media, album: memory.album) }

    desktop_widths.each do |width|
      page.current_window.resize_to(width, 900)
      visit edit_memory_album_path(memory)
      find("ul li turbo-frame#media_#{photos.first.id}").ancestor("li").find("a, button").click
      expect(page).to have_css("h3", text: "Foto 1 selecionada")

      expect_no_horizontal_scroll
      main = rect("main")
      sheet = rect("section[aria-labelledby=reorder-panel-heading]")
      expect(sheet["left"]).to be_within(1).of(main["left"])
      expect(sheet["right"]).to be_within(1).of(main["right"])

      click_link "Cancelar"
      expect(page).to have_no_css("h3", text: "Foto 1 selecionada")
    end
  end

  it "sets the login's text and buttons side by side on a wide screen" do
    click_link href: profile_path
    click_button "Sair"
    expect(page).to have_current_path(login_path)

    [ 1280, 1920 ].each do |width|
      page.current_window.resize_to(width, 900)
      visit login_path

      expect_no_horizontal_scroll
      title = rect("[data-onboarding-carousel-target=title]")
      buttons = rect("[data-onboarding-carousel-target=signInButton]")
      expect(title["right"]).to be <= viewport_width / 2
      expect(buttons["left"]).to be >= viewport_width / 2
      expect(buttons["right"] - buttons["left"]).to be <= 430
    end

    page.current_window.resize_to(768, 900)
    visit login_path
    expect_no_horizontal_scroll
  end

  private

  # The width the page lays out in: the window's, less a vertical scrollbar if there is one.
  def viewport_width
    page.evaluate_script("document.documentElement.clientWidth")
  end

  # The element's viewport-relative edges, in CSS pixels.
  def rect(selector)
    page.evaluate_script(
      "(() => { const r = document.querySelector(#{selector.to_json}).getBoundingClientRect(); " \
      "return { left: r.left, right: r.right, top: r.top } })()"
    )
  end

  # How many of the timeline's cards share the first card's row.
  def cards_in_first_row
    page.evaluate_script(<<~JS)
      (() => {
        const tops = [...document.querySelectorAll("#timeline li")].map((li) => Math.round(li.getBoundingClientRect().top))
        return tops.filter((top) => top === tops[0]).length
      })()
    JS
  end

  def expect_no_horizontal_scroll
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
  end
end
