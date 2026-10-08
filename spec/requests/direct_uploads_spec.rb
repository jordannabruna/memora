require "rails_helper"

RSpec.describe "Direct uploads", type: :request do
  let(:blob_params) do
    { blob: { filename: "foto.jpg", byte_size: 4, checksum: Digest::MD5.base64digest("abcd"), content_type: "image/jpeg" } }
  end

  it "refuses a signed-out request, creating no blob and handing out no upload URL" do
    expect {
      post rails_direct_uploads_path, params: blob_params, as: :json
    }.not_to change(ActiveStorage::Blob, :count)

    expect(response).to have_http_status(:unauthorized)
    expect(response.body).to be_empty
  end

  it "gives a signed-in request the URL to upload straight to the storage service" do
    sign_in_via_google

    expect {
      post rails_direct_uploads_path, params: blob_params, as: :json
    }.to change(ActiveStorage::Blob, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("direct_upload", "url")).to be_present
    expect(response.parsed_body["signed_id"]).to be_present
  end
end
