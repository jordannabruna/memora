require "rails_helper"

RSpec.describe "Sessions", type: :request do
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

  it "creates the account on first login and signs the user in" do
    expect {
      get "/auth/google_oauth2/callback"
    }.to change(User, :count).by(1)

    user = User.last
    expect(user).to have_attributes(
      google_uid: "108234567890123456789",
      name: "Ana Souza",
      email: "ana@example.com",
      avatar_url: "https://lh3.googleusercontent.com/a/photo.jpg"
    )
    expect(session[:user_id]).to eq(user.id)
    expect(response).to redirect_to(root_path)
  end

  it "recognizes the existing account on a later login, refreshing name and avatar" do
    existing = create(:user, google_uid: "108234567890123456789", name: "Nome antigo", avatar_url: "https://old/avatar.jpg")

    expect {
      get "/auth/google_oauth2/callback"
    }.not_to change(User, :count)

    existing.reload
    expect(existing.name).to eq("Ana Souza")
    expect(existing.avatar_url).to eq("https://lh3.googleusercontent.com/a/photo.jpg")
    expect(session[:user_id]).to eq(existing.id)
  end
end
