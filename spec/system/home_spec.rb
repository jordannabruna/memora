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

  it "loads the next pages as the person scrolls, without reloading or losing the scroll position" do
    stub_const("TimelinePage::PER_PAGE", 4)
    page.current_window.resize_to(375, 812)
    sign_in
    9.times { |i| create(:memory, user: User.last, title: "Memória #{i + 1}", happened_on: Date.new(2026, 9, 20) - i.days) }

    visit root_path
    page.execute_script("window.loadedOnce = true")
    page.execute_script("window.scrollTo(0, document.body.scrollHeight)")

    expect(page).to have_text("Memória 9")
    expect(page).to have_text("Você chegou à sua memória mais antiga.")

    expect(page).to have_css("li", count: 9)
    expect(page).to have_css("h2", text: /setembro de 2026/i, count: 1)
    expect(page.evaluate_script("window.loadedOnce")).to be(true)
    expect(page.evaluate_script("window.scrollY")).to be > 0
    expect(page).to have_current_path(root_path(page: 3))
  end

  it "searches the timeline, keeps the term in the URL and clears back to every memory" do
    sign_in
    create(:memory, user: User.last, title: "Show no parque", location: "Goiânia")
    create(:memory, user: User.last, title: "Aniversário da vó", location: "Jataí")

    visit root_path
    fill_in "Buscar memórias", with: "parque"
    find_field("Buscar memórias").send_keys(:enter)

    expect(page).to have_text("1 resultado para “parque”")
    expect(page).to have_no_text("Aniversário da vó")
    expect(page).to have_current_path(root_path(q: "parque"))

    refresh
    expect(page).to have_text("Show no parque")
    expect(page).to have_no_text("Aniversário da vó")

    click_link "Limpar busca"
    expect(page).to have_text("Aniversário da vó")
    expect(page).to have_current_path(root_path)

    go_back
    expect(page).to have_current_path(root_path(q: "parque"))
    expect(page).to have_no_text("Aniversário da vó")
  end

  it "says when a search finds nothing, without the first-memory welcome" do
    page.current_window.resize_to(375, 812)
    sign_in
    create(:memory, user: User.last, title: "Férias na praia")

    visit root_path(q: "ferias de verao com a familia inteira na casa da praia")

    expect(page).to have_text("Nenhum resultado para")
    expect(page).to have_no_link("Criar primeira memória")
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
  end

  it "fits a 375px phone without horizontal scrolling" do
    page.current_window.resize_to(375, 812)
    sign_in
    2.times { create(:memory, user: User.last, title: "Um título bem comprido para caber em duas linhas no celular") }

    visit root_path

    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
  end
end
