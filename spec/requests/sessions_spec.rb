require "rails_helper"

RSpec.describe "Sessions", type: :request do
  describe "GET /login" do
    it "shows the sign-in button when signed out" do
      get login_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Fazer login com o Google")
    end

    it "redirects to the home page when already signed in" do
      sign_in_via_google(google_uid: "108234567890123456789")

      get login_path

      expect(response).to redirect_to(root_path)
    end
  end

  describe "GET /auth/google_oauth2/callback" do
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
      expect(response).to redirect_to(tutorial_path)
    end

    it "schedules the avatar's copy instead of downloading it during the sign-in" do
      allow(Net::HTTP).to receive(:start)

      expect {
        get "/auth/google_oauth2/callback"
      }.to have_enqueued_job(CopyGoogleAvatarJob)

      expect(Net::HTTP).not_to have_received(:start)
      expect(response).to redirect_to(tutorial_path)
    end

    it "recognizes the existing account on a later login, refreshing email and avatar but keeping the name" do
      existing = create(:user, google_uid: "108234567890123456789", name: "Aninha", email: "antigo@example.com",
        avatar_url: "https://old/avatar.jpg")

      expect {
        get "/auth/google_oauth2/callback"
      }.not_to change(User, :count)

      existing.reload
      expect(existing.name).to eq("Aninha")
      expect(existing.email).to eq("ana@example.com")
      expect(existing.avatar_url).to eq("https://lh3.googleusercontent.com/a/photo.jpg")
      expect(session[:user_id]).to eq(existing.id)
    end

    it "fills in the name from Google when the existing account has none" do
      existing = create(:user, google_uid: "108234567890123456789", name: nil)

      get "/auth/google_oauth2/callback"

      expect(existing.reload.name).to eq("Ana Souza")
    end
  end

  describe "analytics" do
    before do
      OmniAuth.config.test_mode = true
      OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
        provider: "google_oauth2",
        uid: "108234567890123456789",
        info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
      )
      allow(Analytics).to receive(:capture)
    end

    after do
      OmniAuth.config.mock_auth[:google_oauth2] = nil
      OmniAuth.config.test_mode = false
    end

    it "reports account_created and signed_in on the first login" do
      get "/auth/google_oauth2/callback"

      user = User.last
      expect(Analytics).to have_received(:capture).with(user, "account_created").once
      expect(Analytics).to have_received(:capture).with(user, "signed_in").once
    end

    it "reports only signed_in on a later login" do
      create(:user, google_uid: "108234567890123456789")

      get "/auth/google_oauth2/callback"

      expect(Analytics).not_to have_received(:capture).with(anything, "account_created")
      expect(Analytics).to have_received(:capture).with(User.last, "signed_in").once
    end
  end

  describe "DELETE /session" do
    it "discards the session and sends the user back to the login screen" do
      sign_in_via_google

      delete session_path

      expect(response).to redirect_to(login_path)
      expect(response).to have_http_status(:see_other)
      expect(session[:user_id]).to be_nil

      get root_path
      expect(response).to redirect_to(login_path)
    end
  end
end
