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

    expect(page).to have_current_path(root_path)
    expect(User.find_by(google_uid: "108234567890123456789")).to be_present

    click_button "Sair"
    expect(page).to have_current_path(login_path)
  end
end
