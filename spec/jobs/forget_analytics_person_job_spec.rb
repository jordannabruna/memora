require "rails_helper"

RSpec.describe ForgetAnalyticsPersonJob, type: :job do
  include ActiveJob::TestHelper

  it "deletes the person at PostHog by the id it was given" do
    allow(Analytics).to receive(:forget)

    described_class.perform_now("42")

    expect(Analytics).to have_received(:forget).with("42")
  end

  it "tries again later when PostHog fails, instead of giving up" do
    allow(Analytics).to receive(:forget).and_raise(Analytics::ForgetFailed)

    expect { described_class.perform_now("42") }.to have_enqueued_job(described_class).with("42")
  end
end
