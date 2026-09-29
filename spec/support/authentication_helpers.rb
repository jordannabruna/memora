# Signs in through the real OmniAuth test-mode callback, so request specs get a genuine,
# cookie-backed session instead of stubbing Current.user.
module AuthenticationHelpers
  # Runs the Google callback for a profile with the given uid, creating the account if needed.
  def sign_in_via_google(google_uid: "108234567890123456789")
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: google_uid,
      info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
    )

    get "/auth/google_oauth2/callback"
  ensure
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end
end

RSpec.configure do |config|
  config.include AuthenticationHelpers, type: :request
end
