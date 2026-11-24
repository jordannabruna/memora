require "rails_helper"

RSpec.describe "Photo reordering", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  it "redirects to the login screen when signed out, moving nothing" do
    memory = create(:memory)
    first, second = create(:media, album: memory.album), create(:media, album: memory.album)

    get edit_memory_album_path(memory, selected: second.id)
    expect(response).to redirect_to(login_path)

    patch memory_media_position_path(memory, second), params: { to: "start" }
    expect(response).to redirect_to(login_path)
    expect(memory.album.media.reload).to eq([ first, second ])
  end

  describe "with a signed-in person" do
    before { sign_in_via_google }

    let(:memory) { create(:memory, user:) }
    let!(:photos) { Array.new(3) { create(:media, album: memory.album) } }

    describe "the album editor" do
      it "makes each photo a link that selects it, with no selection to begin with" do
        get edit_memory_album_path(memory)

        expect(response.body).to include("Toque em uma foto para mudar a ordem.")
        photos.each do |photo|
          expect(response.body).to include(%(href="#{edit_memory_album_path(memory, selected: photo.id)}"))
        end
        expect(response.body).not_to include("selecionada", "Mover para o início")
      end

      it "switches to selection mode with ?selected=, offering the swap, both ends and a way out" do
        selected = photos[1]

        get edit_memory_album_path(memory, selected: selected.id)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Foto 2 selecionada", "Toque em outra foto para trocar de lugar.")
        expect(response.body).to include(%(action="#{memory_media_position_path(memory, selected)}"), "Mover para o início", "Mover para o fim")
        expect(response.body).to include(%(name="swap_with" value="#{photos[0].id}"), %(name="swap_with" value="#{photos[2].id}"))
        expect(response.body).not_to include(%(name="swap_with" value="#{selected.id}"))
        expect(response.body).to include(%(href="#{edit_memory_album_path(memory)}"), "Cancelar")
      end

      it "asks Turbo to morph the editor in place, keeping the scroll" do
        get edit_memory_album_path(memory, selected: photos[0].id)

        expect(response.body).to include(%(<meta name="turbo-refresh-method" content="morph">), %(<meta name="turbo-refresh-scroll" content="preserve">))
        expect(response.body).to include(%(data-turbo-action="replace"))
      end

      it "ignores a selection that isn't one of the album's photos" do
        stranger = create(:media)

        get edit_memory_album_path(memory, selected: stranger.id)

        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include("selecionada", "Mover para o início", %(name="swap_with"))
      end

      it "offers no reordering for a lone photo" do
        lone = create(:memory, user:)
        photo = create(:media, album: lone.album)

        get edit_memory_album_path(lone, selected: photo.id)

        expect(response.body).not_to include("Toque em uma foto para mudar a ordem.", "selected=", "selecionada")
      end
    end

    describe "PATCH /memories/:memory_id/media/:media_id/position" do
      it "swaps two photos and goes back to the editor, out of selection mode" do
        patch memory_media_position_path(memory, photos[2]), params: { swap_with: photos[0].id }

        expect(response).to redirect_to(edit_memory_album_path(memory))
        expect(response).to have_http_status(:see_other)
        expect(memory.album.media.reload).to eq([ photos[2], photos[1], photos[0] ])
      end

      it "takes the photo to the start, pushing the others along" do
        patch memory_media_position_path(memory, photos[2]), params: { to: "start" }

        expect(memory.album.media.reload).to eq([ photos[2], photos[0], photos[1] ])
      end

      it "takes the photo to the end, pulling the others back" do
        patch memory_media_position_path(memory, photos[0]), params: { to: "end" }

        expect(memory.album.media.reload).to eq([ photos[1], photos[2], photos[0] ])
      end

      it "answers a Turbo submission with the same redirect, for Turbo to morph the editor" do
        patch memory_media_position_path(memory, photos[1]), params: { to: "start" },
          headers: { "Accept" => "#{Mime[:turbo_stream]}, text/html, application/xhtml+xml" }

        expect(response).to redirect_to(edit_memory_album_path(memory))
        expect(memory.album.media.reload.first).to eq(photos[1])
      end

      it "keeps the cover where it was" do
        patch memory_media_position_path(memory, photos[0]), params: { to: "end" }

        expect(memory.album.reload.cover).to eq(photos[0])
      end

      it "refuses a move it doesn't know, moving nothing" do
        patch memory_media_position_path(memory, photos[2]), params: { to: "middle" }
        expect(response).to have_http_status(:bad_request)

        patch memory_media_position_path(memory, photos[2])
        expect(response).to have_http_status(:bad_request)

        expect(memory.album.media.reload).to eq(photos)
      end

      it "responds 404 for another user's memory, moving nothing" do
        other = create(:memory)
        theirs = Array.new(2) { create(:media, album: other.album) }

        patch memory_media_position_path(other, theirs[1]), params: { to: "start" }

        expect(response).to have_http_status(:not_found)
        expect(other.album.media.reload).to eq(theirs)
      end

      it "responds 404 for a photo of another album, even through the person's own memory" do
        stranger = create(:media)

        patch memory_media_position_path(memory, stranger), params: { to: "start" }
        expect(response).to have_http_status(:not_found)

        patch memory_media_position_path(memory, photos[0]), params: { swap_with: stranger.id }
        expect(response).to have_http_status(:not_found)

        expect(memory.album.media.reload).to eq(photos)
        expect(stranger.reload.position).to eq(1)
      end
    end
  end
end
