require "rails_helper"

RSpec.describe "Image access", type: :request do
  let(:owner_uid) { "108234567890123456789" }
  let(:owner) { create(:user, google_uid: owner_uid) }
  let(:photo) { create(:media, album: create(:memory, user: owner).album) }

  # Attaches an avatar to the owner and generates its derivative, as CopyGoogleAvatarJob would.
  def attach_avatar
    owner.avatar.attach(io: file_fixture("photo.jpg").open, filename: "avatar", content_type: "image/jpeg")
    owner.avatar.variant(:thumb).processed
  end

  shared_examples "a file only its owner sees" do
    it "answers 401 to a signed-out request, without a redirect to the login screen" do
      get path

      expect(response).to have_http_status(:unauthorized)
      expect(response.body).to be_empty
    end

    it "answers 404 to someone else signed in" do
      path
      sign_in_via_google(google_uid: "someone-else")

      get path

      expect(response).to have_http_status(:not_found)
    end

    it "redirects its owner to the storage service" do
      path
      sign_in_via_google(google_uid: owner_uid)

      get path

      expect(response).to have_http_status(:found)
      expect(response.location).to include("/rails/active_storage/disk/")
    end
  end

  describe "a photo's original" do
    let(:path) { rails_blob_path(photo.file) }

    it_behaves_like "a file only its owner sees"
  end

  describe "a photo's derivative, the file the screens show" do
    let(:path) do
      photo.file.variant(:grid).processed
      rails_blob_path(photo.thumbnail)
    end

    it_behaves_like "a file only its owner sees"
  end

  describe "a photo's representation, what the album editor previews on" do
    let(:path) do
      photo.file.variant(:grid).processed
      url_for(photo.unadjusted_thumbnail).then { URI(it).path }
    end

    it_behaves_like "a file only its owner sees"

    it "generates nothing for someone else" do
      path = rails_blob_representation_path(photo.file.blob.signed_id, photo.file.variant(:grid).variation.key, "photo.jpg")
      sign_in_via_google(google_uid: "someone-else")

      expect { get path }.not_to change(ActiveStorage::VariantRecord, :count)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "the avatar" do
    let(:path) do
      attach_avatar
      rails_blob_path(owner.avatar)
    end

    it_behaves_like "a file only its owner sees"
  end

  describe "the avatar's derivative" do
    let(:path) do
      attach_avatar
      url_for(owner.avatar_thumbnail).then { URI(it).path }
    end

    it_behaves_like "a file only its owner sees"
  end

  describe "through the proxy routes" do
    it "streams a photo to its owner, cached by the browser only" do
      photo.file.variant(:grid).processed
      sign_in_via_google(google_uid: owner_uid)

      get rails_storage_proxy_path(photo.thumbnail)

      expect(response).to have_http_status(:ok)
      expect(response.headers["Cache-Control"]).to include("private")
      expect(response.headers["Cache-Control"]).not_to include("public")
    end

    it "answers 404 to someone else, for the blob and the representation alike" do
      photo.file.variant(:grid).processed
      sign_in_via_google(google_uid: "someone-else")

      get rails_storage_proxy_path(photo.thumbnail)
      expect(response).to have_http_status(:not_found)

      get rails_storage_proxy_path(photo.unadjusted_thumbnail)
      expect(response).to have_http_status(:not_found)
    end

    it "answers 401 to a signed-out request" do
      get rails_storage_proxy_path(photo.file)

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "an export package" do
    it "is never served here, not even to its owner — only by its own download, which expires" do
      export = create(:export, user: owner)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")
      sign_in_via_google(google_uid: owner_uid)

      get rails_blob_path(export.package)

      expect(response).to have_http_status(:not_found)
    end
  end

  it "answers 404 for a blob attached to nothing" do
    blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture("photo.jpg").open, filename: "photo.jpg")
    sign_in_via_google

    get rails_blob_path(blob)

    expect(response).to have_http_status(:not_found)
  end
end
