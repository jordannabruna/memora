require "rails_helper"

RSpec.describe "Login", type: :system do
  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "108234567890123456789",
      info: {
        name: "Ana Souza",
        email: "ana@example.com",
        image: "https://lh3.googleusercontent.com/a/photo.jpg"
      }
    )
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  it "shows the sign-in CTA on the first slide, hides it on the middle one, and brings it back on the last" do
    visit login_path

    expect(page).to have_text("Guarde o que o tempo não pode levar.")
    expect(page).to have_button("Próximo")
    expect(page).to have_text("Já tem uma conta?")
    expect(page).to have_button("Fazer login com o Google")

    click_button "Próximo"
    expect(page).to have_text("Cada momento merece ser lembrado.")
    expect(page).not_to have_text("Já tem uma conta?")
    expect(page).not_to have_button("Fazer login com o Google")

    click_button "Próximo"
    expect(page).to have_text("Reviva quando quiser.")
    expect(page).not_to have_button("Próximo")
    expect(page).not_to have_text("Já tem uma conta?")
    expect(page).to have_button("Fazer login com o Google")

    click_button "Fazer login com o Google"

    # A brand-new account starts on the first-use tutorial (tutorial_spec.rb).
    expect(page).to have_current_path(tutorial_path)
    expect(User.find_by(google_uid: "108234567890123456789")).to be_present
    click_button "Pular"
    expect(page).to have_current_path(root_path)

    find("a[aria-label='Perfil']").click
    click_button "Sair"
    expect(page).to have_current_path(login_path)
  end

  it "keeps the primary button in one fixed position, and puts the Google button there on the last slide" do
    visit login_path
    primary_top = top_of("[data-onboarding-carousel-target=nextButton]")

    click_button "Próximo"
    expect(page).to have_text("Cada momento merece ser lembrado.")
    expect(top_of("[data-onboarding-carousel-target=nextButton]")).to eq(primary_top)

    click_button "Próximo"
    expect(page).to have_text("Reviva quando quiser.")
    expect(top_of("[data-onboarding-carousel-target=signInButton]")).to eq(primary_top)
  end

  it "keeps the content in a phone-width column on a desktop screen" do
    page.current_window.resize_to(1440, 900)
    visit login_path

    google_button = page.evaluate_script(
      "(() => { const r = document.querySelector('[data-onboarding-carousel-target=signInButton]').getBoundingClientRect(); return { left: r.left, right: r.right } })()"
    )
    viewport_width = page.evaluate_script("window.innerWidth")

    expect(google_button["right"] - google_button["left"]).to be <= 430
    expect(google_button["left"] + google_button["right"]).to be_within(2).of(viewport_width)
  ensure
    page.current_window.resize_to(390, 844)
  end

  private

  # Viewport-relative top edge of the element, in CSS pixels.
  def top_of(selector)
    page.evaluate_script("document.querySelector('#{selector}').getBoundingClientRect().top")
  end
end
