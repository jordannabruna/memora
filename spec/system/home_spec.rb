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

  it "renders the landing page once signed in" do
    visit root_path
    expect(page).to have_current_path(login_path)

    click_button "Fazer login com o Google"

    expect(page).to have_current_path(root_path)
    expect(page).to have_content("Memora")
  end
end
