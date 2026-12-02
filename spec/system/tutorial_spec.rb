require "rails_helper"

RSpec.describe "Tutorial", type: :system do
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
    click_button "Fazer login com o Google"
  end

  # Swipes sideways across the step area by the given distance (negative is to the left).
  def swipe(distance)
    page.execute_script(<<~JS, distance)
      const area = document.querySelector("[data-tutorial-target=slide]").parentElement
      area.dispatchEvent(new PointerEvent("pointerdown", { clientX: 200, bubbles: true }))
      area.dispatchEvent(new PointerEvent("pointerup", { clientX: 200 + arguments[0], bubbles: true }))
    JS
  end

  it "walks a new person through the four steps and into their first memory" do
    sign_in

    expect(page).to have_current_path(tutorial_path)
    expect(page).to have_css("h2", text: "Cada memória é um momento")
    expect(page).to have_no_css("button[aria-label=Voltar]")

    click_button "Próximo"
    expect(page).to have_css("h2", text: "Guarde as fotos dela")
    expect(page).to have_no_css("h2", text: "Cada memória é um momento")

    find("button[aria-label=Voltar]").click
    expect(page).to have_css("h2", text: "Cada memória é um momento")

    find("button[aria-label='Ir para o passo 3']").click
    expect(page).to have_css("h2", text: "Monte o álbum do seu jeito")
    expect(page).to have_css("button[aria-current=step][aria-label='Ir para o passo 3']")

    click_button "Próximo"
    expect(page).to have_css("h2", text: "Reviva quando quiser")
    expect(page).to have_no_button("Próximo")

    click_button "Criar minha primeira memória"

    expect(page).to have_current_path(new_memory_path)
    expect(User.last).to be_tutorial_seen
  end

  it "changes step with a swipe and with the arrow keys" do
    sign_in
    expect(page).to have_css("h2", text: "Cada memória é um momento")

    swipe(-120)
    expect(page).to have_css("h2", text: "Guarde as fotos dela")

    swipe(30) # too short to count
    expect(page).to have_css("h2", text: "Guarde as fotos dela")

    swipe(120)
    expect(page).to have_css("h2", text: "Cada memória é um momento")

    find("body").send_keys(:right)
    expect(page).to have_css("h2", text: "Guarde as fotos dela")
    find("body").send_keys(:left)
    expect(page).to have_css("h2", text: "Cada memória é um momento")
  end

  it "skips to the timeline and isn't shown again on the next sign-in" do
    sign_in
    click_button "Pular"

    expect(page).to have_current_path(root_path)

    find("a[aria-label='Perfil']").click
    click_button "Sair"
    click_button "Fazer login com o Google"

    expect(page).to have_current_path(root_path)
  end

  it "says on which step it was skipped" do
    allow(Analytics).to receive(:capture)
    sign_in
    click_button "Próximo"
    expect(page).to have_css("h2", text: "Guarde as fotos dela")

    click_button "Pular"

    expect(page).to have_current_path(root_path)
    expect(Analytics).to have_received(:capture).with(User.last, "tutorial_finished", skipped: true, step: 2)
  end

  it "can be seen again from the profile, ending back on the timeline" do
    sign_in
    click_button "Pular"
    create(:memory, user: User.last, title: "Viagem a Pirenópolis")

    find("a[aria-label='Perfil']").click
    click_link "Ver o tutorial"
    expect(page).to have_css("h2", text: "Cada memória é um momento")
    3.times { click_button "Próximo" }
    click_button "Ir para minhas memórias"

    expect(page).to have_current_path(root_path)
    expect(page).to have_link("Viagem a Pirenópolis")
  end

  it "fits a short 375px phone, every step's text and button on screen without scrolling" do
    page.current_window.resize_to(375, 667)
    sign_in

    4.times do |i|
      expect(page).to have_css("h2", text: [ "Cada memória", "Guarde as fotos", "Monte o álbum", "Reviva" ][i])
      expect(page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")).to be(true)
      button = i < 3 ? "[data-tutorial-target=next]" : "[data-tutorial-target=finish] button"
      expect(page.evaluate_script("document.querySelector('#{button}').getBoundingClientRect().bottom <= window.innerHeight")).to be(true)
      click_button "Próximo" if i < 3
    end
  ensure
    # The window outlives the example; the specs after this one expect the default phone size.
    page.current_window.resize_to(390, 844)
  end
end
