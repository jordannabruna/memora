require "rails_helper"

RSpec.describe "Home", type: :system do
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

  def sign_in
    visit root_path
    expect(page).to have_current_path(login_path)
    click_button "Fazer login com o Google"
    expect(page).to have_current_path(root_path)
  end

  it "welcomes a new person on the timeline and takes them to their first memory" do
    sign_in

    expect(page).to have_css("h1", text: "Olá, Ana.")
    click_link "Criar primeira memória"

    expect(page).to have_current_path(new_memory_path)
  end

  it "opens a memory from the timeline" do
    sign_in
    create(:memory, user: User.last, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12))

    visit root_path
    expect(page).to have_css("h2", text: /julho de 2026/i)
    click_link "Viagem a Pirenópolis"

    expect(page).to have_css("h1", text: "Viagem a Pirenópolis")
  end

  it "fits a 375px phone without horizontal scrolling" do
    page.current_window.resize_to(375, 812)
    sign_in
    2.times { create(:memory, user: User.last, title: "Um título bem comprido para caber em duas linhas no celular") }

    visit root_path

    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
  end
end
