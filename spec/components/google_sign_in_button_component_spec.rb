require "rails_helper"

RSpec.describe GoogleSignInButtonComponent, type: :component do
  it "posts to the Google OAuth request phase" do
    render_inline(described_class.new)

    expect(page).to have_css("form[action='/auth/google_oauth2'][method='post']")
    expect(page).to have_button("Fazer login com o Google")
  end
end
