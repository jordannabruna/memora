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
    expect(page).to have_current_path(root_path)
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

  it "files a memory under one of the person's categories, shown on the detail and the timeline" do
    create(:category, user: User.last, name: "Viagens", color: "sage")

    click_link "Nova memória"
    fill_in "Título", with: "Viagem a Pirenópolis"
    find("label", text: "Viagens").click
    click_button "Guardar"

    expect(page).to have_css("h1", text: "Viagem a Pirenópolis")
    expect(page).to have_css("span", text: "Viagens")

    visit root_path
    expect(page).to have_css("span[title='Viagens']")
  end

  it "creates a category from the memory form, at the moment it's missing" do
    click_link "Nova memória"
    fill_in "Título", with: "Prova final"
    find("summary", text: "+ Nova categoria").click
    fill_in "Nome", with: "Faculdade"
    click_button "Guardar"

    expect(page).to have_css("h1", text: "Prova final")
    expect(page).to have_css("span", text: "Faculdade")
    expect(Memory.last.category.name).to eq("Faculdade")
  end

  it "deletes a category from the form, keeping what was typed and the category's memories" do
    category = create(:category, user: User.last, name: "Trabalho")
    memory = create(:memory, user: User.last, category:)

    click_link "Nova memória"
    fill_in "Título", with: "Ainda digitando"
    find("summary", text: "Editar categorias").click
    accept_confirm { click_button "Excluir a categoria Trabalho" }

    expect(page).to have_no_css("label", text: "Trabalho")
    expect(page).to have_no_text("Editar categorias")
    expect(page).to have_field("Título", with: "Ainda digitando")
    expect(memory.reload.category).to be_nil
  end

  it "fits a 375px phone without horizontal scrolling" do
    page.current_window.resize_to(375, 812)
    category = create(:category, user: User.last, name: "a" * Category::NAME_MAX_LENGTH)
    memory = create(:memory, user: User.last, category:, title: "Um título bem comprido para caber em duas linhas no celular")

    visit new_memory_path
    find("summary", text: "+ Nova categoria").click
    find("summary", text: "Editar categorias").click
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)

    visit memory_path(memory)
    expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
  end
end
