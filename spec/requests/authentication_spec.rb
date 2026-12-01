require "rails_helper"

RSpec.describe "Authentication", type: :request do
  it "redirects a signed-out request for a protected page to the login screen" do
    get root_path

    expect(response).to redirect_to(login_path)
  end

  it "serves a protected page when signed in" do
    sign_in_via_google

    get root_path

    expect(response).to have_http_status(:ok)
  end

  it "returns to the originally requested URL after signing in, only once" do
    create(:user, google_uid: "108234567890123456789") # past the first-use tutorial
    get root_path(from: "shared-link")
    sign_in_via_google

    expect(response).to redirect_to(root_url(from: "shared-link"))

    delete session_path
    sign_in_via_google

    expect(response).to redirect_to(root_url)
  end

  it "starts a brand-new session on sign-in, as a session-fixation countermeasure" do
    get root_path # writes the return-to URL, so there's a signed-out session to compare against
    session_id_before = session.id

    sign_in_via_google

    expect(session.id).not_to eq(session_id_before)
  end

  it "identifies the user to Sentry by internal id only" do
    allow(Sentry).to receive(:set_user).and_call_original

    sign_in_via_google
    get root_path

    user = User.last
    expect(Sentry).to have_received(:set_user).with({ id: user.id }).at_least(:once)
    expect(Sentry).not_to have_received(:set_user).with(hash_including(:email))
  end

  it "treats a session pointing at a deleted account as signed out" do
    sign_in_via_google
    User.destroy_all

    get root_path

    expect(response).to redirect_to(login_path)
  end
end
