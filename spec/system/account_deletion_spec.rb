require "rails_helper"

RSpec.describe "Account deletion", type: :system do
  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "108234567890123456789", info: { name: "Ana Souza", email: "ana@example.com" }
    )
    visit root_path
    click_button "Fazer login com o Google"
    expect(page).to have_current_path(root_path)
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  it "says what's missing in Memora's own words under the field, never in the browser's bubble" do
    visit new_account_deletion_path

    click_button "Apagar daqui a 30 dias"
    expect(page).to have_css("#confirmation_error[role='alert']", text: "Digite APAGAR para apagar a conta.")
    expect(find_field("confirmation")["aria-invalid"]).to eq("true")
    expect(page).to have_current_path(new_account_deletion_path)

    fill_in "confirmation", with: "apaga"
    click_button "Apagar agora"
    expect(page).to have_css("#confirmation_error", text: "Digite APAGAR para apagar a conta.")
    expect(page).to have_no_css("dialog[open]")

    fill_in "confirmation", with: "apagar"
    expect(page).to have_no_css("#confirmation_error")
    expect(find_field("confirmation")["aria-invalid"]).to be_nil
    expect(User.sole).not_to be_pending_deletion
  end
end
