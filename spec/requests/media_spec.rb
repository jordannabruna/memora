require "rails_helper"

RSpec.describe "Media", type: :request do
  include ActiveJob::TestHelper

  let(:user) { User.find_by!(google_uid: "108234567890123456789") }
  let(:memory) { create(:memory, user:) }

  describe "POST /memories/:memory_id/media" do
    it "redirects to the login screen when signed out" do
      post memory_media_index_path(create(:memory)), params: { media: { files: [ uploaded_blob.signed_id ] } }

      expect(response).to redirect_to(login_path)
      expect(Media.count).to eq(0)
    end

    context "when signed in" do
      before do
        sign_in_via_google
        allow(Analytics).to receive(:capture)
      end

      it "adds the uploaded photos to the album and returns to the memory" do
        blobs = [ uploaded_blob, uploaded_blob("photo.png", content_type: "image/png") ]

        # The empty string is the file field the person didn't use (gallery or camera).
        post memory_media_index_path(memory), params: { media: { files: [ "", *blobs.map(&:signed_id) ] } }

        expect(memory.album.media.map { |photo| photo.file.blob }).to eq(blobs)
        expect(response).to redirect_to(memory_path(memory))
        follow_redirect!
        expect(response.body).to include("2 fotos adicionadas.")
        expect(response.body).to include("Fotos (2)")
      end

      it "shows the photos on any later visit, always through the variant" do
        photo = create(:media, album: memory.album)
        photo.file.variant(:grid).processed

        get memory_path(memory)

        expect(response.body).to include("Fotos (1)")
        expect(response.body).to include(rails_blob_path(photo.thumbnail, only_path: true))
        expect(response.body).not_to include(photo.file.blob.signed_id)
        expect(response.body).not_to include("Seu álbum está esperando as fotos.")
      end

      it "links to no image at all while a photo's variant hasn't been generated" do
        create(:media, album: memory.album)

        get memory_path(memory)

        expect(response.body).to include("Fotos (1)")
        expect(response.body).to include("Preparando foto…")
        expect(response.body).not_to include("/rails/active_storage/representations/")
        expect(response.body).not_to include("/rails/active_storage/blobs/")
      end

      it "responds 404, adding nothing, for another user's memory" do
        other_memory = create(:memory)

        post memory_media_index_path(other_memory), params: { media: { files: [ uploaded_blob.signed_id ] } }

        expect(response).to have_http_status(:not_found)
        expect(other_memory.album.media).to be_empty
      end

      it "tells which file was refused and removes it from the storage service" do
        refused = uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf")

        perform_enqueued_jobs do
          post memory_media_index_path(memory), params: { media: { files: [ uploaded_blob.signed_id, refused.signed_id ] } }
        end
        follow_redirect!

        expect(memory.album.media.count).to eq(1)
        expect(response.body).to include("1 foto adicionada.")
        expect(response.body).to include("documento.pdf: não é uma imagem JPEG, PNG ou WebP")
        expect(ActiveStorage::Blob.exists?(refused.id)).to be(false)
      end

      it "refuses an upload of more than 10 photos" do
        blobs = Array.new(11) { uploaded_blob }

        post memory_media_index_path(memory), params: { media: { files: blobs.map(&:signed_id) } }
        follow_redirect!

        expect(memory.album.media).to be_empty
        expect(response.body).to include("o limite é de 10 fotos por envio")
      end

      it "ignores an id that isn't a file of this app" do
        post memory_media_index_path(memory), params: { media: { files: [ "forged", uploaded_blob.signed_id ] } }

        expect(memory.album.media.count).to eq(1)
      end

      it "reports first_photo_added only for the upload that put the first photo in" do
        post memory_media_index_path(memory), params: { media: { files: [ uploaded_blob.signed_id ] } }
        post memory_media_index_path(memory), params: { media: { files: [ uploaded_blob.signed_id ] } }

        expect(Analytics).to have_received(:capture).with(user, "first_photo_added").once
      end

      it "doesn't report first_photo_added when every file was refused" do
        refused = uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf")

        post memory_media_index_path(memory), params: { media: { files: [ refused.signed_id ] } }

        expect(Analytics).not_to have_received(:capture).with(anything, "first_photo_added")
      end
    end
  end

  describe "GET /memories/:memory_id/media/:id" do
    let(:photo) { create(:media, album: memory.album) }

    it "redirects to the login screen when signed out" do
      stranger = create(:media)

      get memory_media_path(stranger.album.memory, stranger)

      expect(response).to redirect_to(login_path)
    end

    context "when signed in" do
      before { sign_in_via_google }

      it "answers the photo's tile as being prepared until its variant exists" do
        get memory_media_path(memory, photo)

        expect(response.body).to include(%(<turbo-frame id="media_#{photo.id}"))
        expect(response.body).to include("Preparando foto…")
        expect(response.body).not_to include("/rails/active_storage/")
      end

      it "answers the tile with the image once the variant has been generated" do
        photo.file.variant(:grid).processed

        get memory_media_path(memory, photo)

        expect(response.body).to include(rails_blob_path(photo.thumbnail, only_path: true))
        expect(response.body).not_to include("Preparando foto…")
      end

      it "answers the earlier look while the album's new adjustment is generated, then the new one" do
        earlier = photo.file.variant(:grid).processed.image
        memory.album.update!(saturation: -60)

        get memory_media_path(memory, photo)

        expect(response.body).to include(rails_blob_path(earlier, only_path: true))
        expect(response.body).to include("Aplicando o ajuste")
        expect(response.body).not_to include("Preparando foto…")

        memory.album.reprocess_variants
        get memory_media_path(memory, photo)

        expect(response.body).to include(rails_blob_path(Media.find(photo.id).thumbnail, only_path: true))
        expect(response.body).not_to include(rails_blob_path(earlier, only_path: true))
        expect(response.body).not_to include("Aplicando o ajuste")
      end

      it "responds 404 for a photo in another user's memory" do
        other_photo = create(:media)

        get memory_media_path(other_photo.album.memory, other_photo)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "DELETE /memories/:memory_id/media/:id" do
    it "redirects to the login screen when signed out" do
      photo = create(:media)

      delete memory_media_path(photo.album.memory, photo)

      expect(response).to redirect_to(login_path)
      expect(Media.exists?(photo.id)).to be(true)
    end

    context "when signed in" do
      before { sign_in_via_google }

      it "removes the photo and purges its file and derivative from the storage service" do
        photo = create(:media, album: memory.album)
        photo.file.variant(:grid).processed
        blob = photo.file.blob
        variant_blob = photo.thumbnail.blob

        perform_enqueued_jobs { delete memory_media_path(memory, photo) }

        expect(response).to redirect_to(memory_path(memory))
        expect(response).to have_http_status(:see_other)
        expect(Media.exists?(photo.id)).to be(false)
        expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
        expect(ActiveStorage::Blob.exists?(variant_blob.id)).to be(false)
        expect(ActiveStorage::Blob.service.exist?(blob.key)).to be(false)

        follow_redirect!
        expect(response.body).to include("Foto excluída.")
      end

      it "hands the cover to the next photo when the cover is removed" do
        cover = create(:media, album: memory.album)
        second = create(:media, album: memory.album)

        delete memory_media_path(memory, cover)

        expect(memory.album.reload.cover).to eq(second)
      end

      it "asks before deleting, saying when the photo is the cover" do
        create(:media, album: memory.album)
        create(:media, album: memory.album)

        get memory_path(memory)

        expect(response.body).to include("Excluir a foto 1? Não será possível recuperar depois. Ela é a capa: a próxima foto do álbum passa a ser a capa.")
        expect(response.body).to include(%(data-turbo-confirm="Excluir a foto 2? Não será possível recuperar depois."))
      end

      it "responds 404 for a photo in another user's memory, deleting nothing" do
        photo = create(:media)

        delete memory_media_path(photo.album.memory, photo)

        expect(response).to have_http_status(:not_found)
        expect(Media.exists?(photo.id)).to be(true)
      end

      it "responds 404 for a photo of another album, even through the person's own memory" do
        photo = create(:media)

        delete memory_media_path(memory, photo)

        expect(response).to have_http_status(:not_found)
        expect(Media.exists?(photo.id)).to be(true)
      end
    end
  end
end
