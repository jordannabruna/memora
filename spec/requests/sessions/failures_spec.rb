require "rails_helper"

RSpec.describe "OAuth failures", type: :request do
  before { OmniAuth.config.test_mode = true }

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  it "treats a cancelled consent as the person's choice: back to login, neutral message" do
    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied

    expect { get "/auth/google_oauth2/callback" }.not_to change(User, :count)
    follow_redirect!

    expect(response).to redirect_to(login_path)
    expect(session[:user_id]).to be_nil
    follow_redirect!
    expect(response.body).to include("Login cancelado. Quando quiser, é só tentar de novo.")
  end

  it "shows a generic message, never a stack trace, when the provider fails" do
    OmniAuth.config.mock_auth[:google_oauth2] = :invalid_credentials

    get "/auth/google_oauth2/callback"
    follow_redirect!
    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Não foi possível entrar com o Google. Tente novamente.")
    expect(response.body).not_to include("invalid_credentials")
  end

  it "logs the failure type as structured data, without personal data" do
    OmniAuth.config.mock_auth[:google_oauth2] = :invalid_credentials
    allow(Rails.logger).to receive(:warn).and_call_original

    get "/auth/google_oauth2/callback"

    expect(Rails.logger).to have_received(:warn).with(satisfy { |line|
      entry = JSON.parse(line) rescue nil
      entry && entry["event"] == "oauth_failure" && entry["error_type"] == "invalid_credentials" &&
        entry["strategy"] == "google_oauth2" && !line.include?("@")
    })
  end

  it "gives a hand-typed /auth/failure the generic message" do
    get "/auth/failure", params: { message: "whatever" }
    follow_redirect!

    expect(response.body).to include("Não foi possível entrar com o Google. Tente novamente.")
  end
end
