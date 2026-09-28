require "rails_helper"

RSpec.describe GoogleSignInButtonComponent, type: :component do
  it "posts to the Google OAuth request phase" do
    render_inline(described_class.new)

    expect(page).to have_css("form[action='/auth/google_oauth2'][method='post']")
    expect(page).to have_button("Fazer login com o Google")
  end

  it "opts the form out of Turbo, since the request phase redirects cross-origin to Google" do
    render_inline(described_class.new)

    expect(page).to have_css("form[data-turbo='false']")
  end
end
