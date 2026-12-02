require "rails_helper"

RSpec.describe "config/initializers/sentry.rb" do
  let(:sampler) { Sentry.configuration.traces_sampler }

  it "never traces Render's health check" do
    expect(sampler.call(env: { "PATH_INFO" => "/up" })).to eq(0.0)
  end

  it "traces a share of everything else" do
    expect(sampler.call(env: { "PATH_INFO" => "/memories/1" })).to be_between(0.01, 1.0)
    expect(sampler.call(transaction_context: { name: "GenerateExportJob" })).to be_between(0.01, 1.0)
  end

  it "keeps names and emails out of what it sends" do
    expect(Sentry.configuration.send_default_pii).to be(false)
  end
end
