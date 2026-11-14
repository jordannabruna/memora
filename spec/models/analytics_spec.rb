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
end
