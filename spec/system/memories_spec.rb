require "rails_helper"

RSpec.describe "Memories", type: :system do
  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "108234567890123456789",
      info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
    )

    visit root_path
    click_button "Fazer login com o Google"
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  it "creates a memory with only a title and lands on its detail screen, album empty" do
    click_link "Nova memória"
    fill_in "Título", with: "Viagem a Pirenópolis"
    click_button "Guardar"

    expect(page).to have_text("Memória guardada com carinho.")
    expect(page).to have_current_path(memory_path(Memory.last))
    expect(page).to have_css("h1", text: "Viagem a Pirenópolis")
    expect(page).to have_text("Seu álbum está esperando as fotos.")
  end

  it "asks for the title, and nothing else, when the form is sent empty" do
    click_link "Nova memória"
    click_button "Guardar"

    expect(page).to have_text("Título não pode ficar em branco")
    expect(page).to have_button("Guardar", disabled: false)
  end

  it "fits a 375px phone without horizontal scrolling" do
    page.current_window.resize_to(375, 812)
    memory = create(:memory, user: User.last, title: "Um título bem comprido para caber em duas linhas no celular")

    visit new_memory_path
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)

    visit memory_path(memory)
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
  end
end
