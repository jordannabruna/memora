require "rails_helper"

RSpec.describe "PostHog", type: :request do
  # The login screen: public, and it renders the same <head> partial every layout shares.
  it "is not loaded outside production" do
    get login_path

    expect(response.body).not_to include("posthog.init")
  end

  it "is loaded in production with the key from ENV" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("POSTHOG_API_KEY").and_return("phc_test_key")

    get login_path

    expect(response.body).to include("posthog.init('phc_test_key'")
  end
end
