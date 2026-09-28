require "rails_helper"

RSpec.describe "PWA", type: :request do
  it "serves the manifest with Memora's branding" do
    get "/manifest.json"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")

    manifest = JSON.parse(response.body)
    expect(manifest["name"]).to eq("Memora")
    expect(manifest["display"]).to eq("standalone")
    expect(manifest["icons"]).to include(hash_including("purpose" => "maskable"))
  end

  it "serves the service worker" do
    get "/service-worker.js"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/javascript")
  end
end
