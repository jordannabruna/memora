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
    # A new account starts on the first-use tutorial (tutorial_spec.rb); these specs are past it.
    click_button "Pular"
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
    click_button "Excluir a categoria Trabalho"
    within("dialog[open]") do
      expect(page).to have_text("Excluir a categoria “Trabalho”?")
      click_button "Excluir"
    end

    expect(page).to have_no_css("label", text: "Trabalho")
    expect(page).to have_no_text("Editar categorias")
    expect(page).to have_field("Título", with: "Ainda digitando")
    expect(memory.reload.category).to be_nil
  end

  it "edits a memory from its detail screen, keeping the shared form's fields" do
    memory = create(:memory, user: User.last, title: "Viagem a Pirenopolis")

    visit memory_path(memory)
    find("a[aria-label='Editar memória']").click
    fill_in "Título", with: "Viagem a Pirenópolis"
    fill_in "Local", with: "Pirenópolis, Goiás"
    click_button "Guardar"

    expect(page).to have_css("h1", text: "Viagem a Pirenópolis")
    expect(page).to have_css("#toasts [role='status']", text: "Memória atualizada.")
    expect(page).to have_text("Pirenópolis, Goiás")

    within("#toasts") { click_button "Fechar aviso" }

    expect(page).to have_no_text("Memória atualizada.")
  end

  it "chooses the cover among the album's photos without losing what was typed" do
    memory = create(:memory, user: User.last, title: "Show no parque")
    create(:media, album: memory.album)
    second = create(:media, album: memory.album)

    visit edit_memory_path(memory)
    fill_in "Título", with: "Ainda digitando"
    click_button "Usar a foto 2 como capa"

    expect(page).to have_css("button[aria-pressed='true']", text: "Usar a foto 2 como capa")
    expect(page).to have_field("Título", with: "Ainda digitando")
    expect(memory.album.reload.cover).to eq(second)
  end

  it "favorites a memory from the timeline without reloading it, then filters the favorites" do
    create(:memory, user: User.last, title: "Show no parque")
    create(:memory, user: User.last, title: "Aniversário da vó")

    visit root_path
    page.execute_script("window.__sameVisit = true")
    click_button "Favoritar Show no parque"

    expect(page).to have_css("button[aria-pressed='true']", text: "Favoritar Show no parque")
    expect(page).to have_css("#toasts [role='status']", text: "Adicionada às favoritas.")
    expect(page.evaluate_script("window.__sameVisit")).to be(true)

    click_button "Favoritar Show no parque"

    expect(page).to have_css("button[aria-pressed='false']", text: "Favoritar Show no parque")
    expect(page).to have_css("#toasts [role='status']", text: "Removida das favoritas.")
    expect(page.evaluate_script("window.__sameVisit")).to be(true)
    click_button "Favoritar Show no parque"

    click_link "Favoritas"

    expect(page).to have_text("Show no parque")
    expect(page).to have_no_text("Aniversário da vó")
  end

  it "deletes a memory from its detail screen after confirming what will be lost" do
    memory = create(:memory, user: User.last, title: "Show no parque")
    create(:media, album: memory.album)

    visit memory_path(memory)
    click_button "Apagar memória"

    within("dialog[open]") do
      expect(page).to have_text("Apagar “Show no parque” e 1 foto? Não será possível recuperar depois.")
      expect(page).to have_css("button:focus", text: "Manter memória")
      click_button "Apagar"
    end
    expect(page).to have_text("Memória apagada.")
    expect(page).to have_current_path(root_path)
    expect(Memory.exists?(memory.id)).to be(false)
  end

  it "keeps the memory when the deletion is turned down, by the safe button, Esc or the backdrop" do
    memory = create(:memory, user: User.last, title: "Show no parque")

    visit memory_path(memory)
    click_button "Apagar memória"
    within("dialog[open]") { click_button "Manter memória" }

    expect(page).to have_no_css("dialog[open]")
    expect(page).to have_css("h1", text: "Show no parque")

    click_button "Apagar memória"
    find("dialog[open]").send_keys(:escape)

    expect(page).to have_no_css("dialog[open]")

    # A tap on the backdrop, at the top corner of the screen, well outside the dialog.
    click_button "Apagar memória"
    expect(page).to have_css("dialog[open]")
    page.driver.browser.action.move_to_location(8, 8).click.perform

    expect(page).to have_no_css("dialog[open]")
    expect(page).to have_current_path(memory_path(memory))
    expect(Memory.exists?(memory.id)).to be(true)
  end

  it "deletes one photo of the album, the next one taking over as cover" do
    memory = create(:memory, user: User.last)
    create(:media, album: memory.album)
    second = create(:media, album: memory.album)

    visit memory_path(memory)
    click_button "Excluir a foto 1"
    within("dialog[open]") { click_button "Excluir" }

    expect(page).to have_text("Foto excluída.")
    expect(page).to have_css("h2", text: /fotos \(1\)/i)
    expect(memory.album.reload.cover).to eq(second)
  end

  it "shows the photo about to go in the confirmation, and no picture in the next question" do
    memory = create(:memory, user: User.last)
    photo = create(:media, album: memory.album)
    photo.file.variant(:grid).processed

    visit memory_path(memory)
    click_button "Excluir a foto 1"
    within("dialog[open]") do
      expect(page).to have_css("img[src*='#{Media.find(photo.id).thumbnail.blob.signed_id}']")
      click_button "Manter foto"
    end

    click_button "Apagar memória"
    within("dialog[open]") { expect(page).to have_no_css("img", visible: :visible) }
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
