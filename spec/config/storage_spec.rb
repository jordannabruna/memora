require "rails_helper"

RSpec.describe "config/storage.yml" do
  it "configures the amazon service entirely from environment variables" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("AWS_ACCESS_KEY_ID").and_return("AKIATEST")
    allow(ENV).to receive(:[]).with("AWS_SECRET_ACCESS_KEY").and_return("secret")
    allow(ENV).to receive(:[]).with("AWS_REGION").and_return("us-east-1")
    allow(ENV).to receive(:[]).with("AWS_S3_BUCKET").and_return("memora-test-bucket")

    config = ActiveSupport::ConfigurationFile.parse(Rails.root.join("config/storage.yml"))

    expect(config["amazon"]).to eq(
      "service" => "S3",
      "access_key_id" => "AKIATEST",
      "secret_access_key" => "secret",
      "region" => "us-east-1",
      "bucket" => "memora-test-bucket"
    )
  end
end
