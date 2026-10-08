require "rails_helper"

# Temporary, like the page it covers (StorageChecksController).
RSpec.describe "Storage check", type: :request do
  it "redirects to the login screen when signed out" do
    get storage_check_path

    expect(response).to redirect_to(login_path)
  end

  it "reports that the uploaded file reached the storage service, then purges it" do
    sign_in_via_google
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("abcd"), filename: "foto.jpg", content_type: "image/jpeg")

    post storage_check_path, params: { file: blob.signed_id }
    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("foto.jpg")
    expect(response.body).not_to include("NÃO")
    expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
  end
end
