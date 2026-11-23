require "rails_helper"

RSpec.describe Analytics do
  let(:user) { create(:user) }

  it "sends only the internal id as distinct_id" do
    client = instance_double(PostHog::Client, capture: true)
    allow(described_class).to receive(:client).and_return(client)

    described_class.capture(user, "signed_in")

    expect(client).to have_received(:capture).with(distinct_id: user.id.to_s, event: "signed_in")
  end

  it "sends properties describing the event when given" do
    client = instance_double(PostHog::Client, capture: true)
    allow(described_class).to receive(:client).and_return(client)

    described_class.capture(user, "filter_applied", filters: %w[category])

    expect(client).to have_received(:capture)
      .with(distinct_id: user.id.to_s, event: "filter_applied", properties: { filters: %w[category] })
  end

  it "is a silent no-op outside production, where the client has no key" do
    expect(described_class.capture(user, "signed_in")).to be(false)
  end

  describe ".forget" do
    let(:bulk_delete) { URI("https://us.posthog.com/api/projects/12345/persons/bulk_delete/") }
    let(:configuration) do
      { "POSTHOG_PERSONAL_API_KEY" => "phx_secret", "POSTHOG_PROJECT_ID" => "12345", "POSTHOG_API_HOST" => "https://us.i.posthog.com" }
    end

    def in_production(env = configuration)
      allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:fetch).and_call_original
      env.each do |name, value|
        allow(ENV).to receive(:[]).with(name).and_return(value)
        allow(ENV).to receive(:fetch).with(name, anything).and_return(value)
      end
    end

    def answer(response_class, code, body = { deletion_errors: [] })
      response_class.new("1.1", code, "").tap do |response|
        allow(response).to receive(:body).and_return(body.to_json)
      end
    end

    it "asks PostHog's private API to delete the person, with their events and recordings" do
      in_production
      allow(Net::HTTP).to receive(:post).and_return(answer(Net::HTTPAccepted, "202"))

      described_class.forget("42")

      expect(Net::HTTP).to have_received(:post).with(
        bulk_delete,
        { distinct_ids: [ "42" ], delete_events: true, delete_recordings: true }.to_json,
        "Authorization" => "Bearer phx_secret", "Content-Type" => "application/json"
      )
    end

    it "fails, to be retried, when PostHog refuses or reports the person wasn't deleted" do
      in_production
      allow(Net::HTTP).to receive(:post).and_return(answer(Net::HTTPInternalServerError, "500"))
      expect { described_class.forget("42") }.to raise_error(Analytics::ForgetFailed, /500/)

      allow(Net::HTTP).to receive(:post).and_return(answer(Net::HTTPAccepted, "202", deletion_errors: [ { distinct_id: "42" } ]))
      expect { described_class.forget("42") }.to raise_error(Analytics::ForgetFailed, /couldn't delete/)
    end

    it "logs and skips, never blocking the erasure, when the private API isn't configured" do
      in_production(configuration.merge("POSTHOG_PERSONAL_API_KEY" => nil))
      allow(Net::HTTP).to receive(:post)
      allow(Rails.logger).to receive(:warn)

      described_class.forget("42")

      expect(Net::HTTP).not_to have_received(:post)
      expect(Rails.logger).to have_received(:warn).with(/posthog_forget_skipped/)
    end

    it "calls nothing outside production, where ids belong to local accounts" do
      allow(Net::HTTP).to receive(:post)

      described_class.forget("42")

      expect(Net::HTTP).not_to have_received(:post)
    end
  end
end
