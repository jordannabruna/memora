require "rails_helper"

RSpec.describe "Albums", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  it "redirects to the login screen when signed out" do
    memory = create(:memory)

    get edit_memory_album_path(memory)
    expect(response).to redirect_to(login_path)

    patch memory_album_path(memory), params: { album: { layout: "single_strip" } }
    expect(response).to redirect_to(login_path)
  end

  describe "with a signed-in person" do
    before { sign_in_via_google }

    let(:memory) { create(:memory, user:, title: "Viagem a Pirenópolis") }

    it "shows the editor with the layouts, the current one marked, and the photos under it" do
      create(:media, album: memory.album)

      get edit_memory_album_path(memory)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Editar álbum", "Viagem a Pirenópolis", "Duas colunas", "Mosaico", "Faixa", "Fotos (1)")
      expect(response.body).to include(%(aria-pressed="true"), %(data-layout="two_columns"))
    end

    it "says how to see the layouts when the album has no photos yet" do
      get edit_memory_album_path(memory)

      expect(response.body).to include("O álbum ainda não tem fotos.")
    end

    it "saves the chosen layout at once and redraws the editor in place" do
      patch memory_album_path(memory), params: { album: { layout: "highlight_mosaic" } }, as: :turbo_stream

      expect(memory.album.reload).to be_layout_highlight_mosaic
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body).to include(%(<turbo-stream action="replace" target="album-editor">))
    end

    it "goes back to the editor without Turbo" do
      patch memory_album_path(memory), params: { album: { layout: "single_strip" } }

      expect(memory.album.reload).to be_layout_single_strip
      expect(response).to redirect_to(edit_memory_album_path(memory))
    end

    it "refuses a layout that doesn't exist, changing nothing" do
      patch memory_album_path(memory), params: { album: { layout: "free_canvas" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(memory.album.reload).to be_layout_two_columns
    end

    it "shows the photos in the chosen layout on the memory's screen, with the way into the editor" do
      memory.album.update!(layout: :highlight_mosaic)
      create(:media, album: memory.album)

      get memory_path(memory)

      expect(response.body).to include(%(data-layout="highlight_mosaic"), %(href="#{edit_memory_album_path(memory)}"), "Editar álbum")
    end

    it "answers 404 for someone else's album" do
      others = create(:memory)

      get edit_memory_album_path(others)
      expect(response).to have_http_status(:not_found)

      patch memory_album_path(others), params: { album: { layout: "single_strip" } }
      expect(response).to have_http_status(:not_found)
      expect(others.album.reload).to be_layout_two_columns
    end
  end
end
