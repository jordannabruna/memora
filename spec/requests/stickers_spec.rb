require "rails_helper"

RSpec.describe "Stickers", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  # How many SQL queries the block runs, leaving out schema lookups and transaction bookkeeping.
  def count_queries(&block)
    count = 0
    counter = lambda do |*, payload|
      count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) || payload[:cached]
    end
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &block)
    count
  end

  it "redirects to the login screen when signed out, sticking nothing" do
    memory = create(:memory)
    photo = create(:media, album: memory.album)
    sticker = create(:sticker, media: photo)

    get edit_memory_album_path(memory, stickers: "photos")
    expect(response).to redirect_to(login_path)

    post memory_album_stickers_path(memory), params: { sticker: { media_id: photo.id, position: "center", catalog_key: "star" } }
    expect(response).to redirect_to(login_path)

    patch memory_album_sticker_path(memory, sticker), params: { sticker: { catalog_key: "star" } }
    expect(response).to redirect_to(login_path)

    delete memory_album_sticker_path(memory, sticker)
    expect(response).to redirect_to(login_path)

    expect(Sticker.all).to eq([ sticker ])
    expect(sticker.reload.catalog_key).to eq("heart")
  end

  describe "with a signed-in person" do
    before do
      sign_in_via_google
      allow(Analytics).to receive(:capture)
    end

    let(:memory) { create(:memory, user:) }
    let!(:photos) { Array.new(3) { create(:media, album: memory.album) } }

    describe "the album editor in sticker mode" do
      it "is reached from the photos' heading, keeping the scroll" do
        get edit_memory_album_path(memory)

        page = Nokogiri::HTML(response.body)
        link = page.at_css(%(a[href="#{edit_memory_album_path(memory, stickers: "photos")}"]))
        expect(link.text).to include("Colar adesivos")
        expect(link["data-turbo-action"]).to eq("replace")
      end

      it "offers each photo's five slots as targets, instead of moving photos" do
        get edit_memory_album_path(memory, stickers: "photos")

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Adesivos", "Concluir", "Nas fotos", "No álbum", "Toque em um + para colar um adesivo")
        photos.each do |photo|
          %w[top_left top_right bottom_left bottom_right center].each do |slot|
            expect(response.body).to include(%(href="#{ERB::Util.h(edit_memory_album_path(memory, stickers: "photos", photo: photo.id, slot:))}"))
          end
        end
        expect(response.body).to include(%(aria-label="Colar adesivo no canto superior esquerdo da foto 1"))
        expect(response.body).not_to include("Toque em uma foto para mudar a ordem.", "selected=")
      end

      it "offers the album's own slots instead, on the album" do
        get edit_memory_album_path(memory, stickers: "album")

        expect(response.body).to include(%(href="#{ERB::Util.h(edit_memory_album_path(memory, stickers: "album", slot: "center"))}"))
        expect(response.body).to include(%(aria-label="Colar adesivo no centro do álbum"))
        expect(response.body).not_to include("photo=")
      end

      it "offers the catalog for the chosen slot, each sticker saved as it is tapped" do
        photo = photos[1]

        get edit_memory_album_path(memory, stickers: "photos", photo: photo.id, slot: "bottom_left")

        expect(response.body).to include("Escolha um adesivo", "Para o canto inferior esquerdo da foto 2", "Voltar")
        expect(response.body).to include(%(action="#{memory_album_stickers_path(memory)}"))
        StickerCatalog.keys.each do |key|
          expect(response.body).to include(%(name="sticker[catalog_key]" value="#{key}"))
        end
        expect(response.body).to include(%(name="sticker[position]" value="bottom_left"), %(name="sticker[media_id]" value="#{photo.id}"))
        expect(response.body).not_to include("Remover adesivo")
      end

      it "offers to swap or remove the sticker already at the chosen slot" do
        sticker = create(:sticker, media: photos[0], position: :top_right, catalog_key: "sun")

        get edit_memory_album_path(memory, stickers: "photos", photo: photos[0].id, slot: "top_right")

        expect(response.body).to include("Trocar ou remover", "Sol no canto superior direito da foto 1", "Remover adesivo")
        expect(response.body).to include(%(action="#{memory_album_sticker_path(memory, sticker)}"))
        expect(response.body).not_to include(%(name="sticker[position]"))
      end

      it "ignores a slot that isn't one, or a photo that isn't the album's" do
        get edit_memory_album_path(memory, stickers: "photos", photo: create(:media).id, slot: "center")
        expect(response.body).not_to include("Escolha um adesivo")

        get edit_memory_album_path(memory, stickers: "photos", photo: photos[0].id, slot: "middle")
        expect(response.body).not_to include("Escolha um adesivo")
      end

      it "costs no query per photo, its stickers included, wherever the album is shown" do
        stick = lambda do |photo|
          create(:sticker, media: photo, position: :top_left)
          create(:sticker, media: photo, position: :center, catalog_key: "star")
        end
        photos.each(&stick)
        create(:sticker, album: memory.album, position: :bottom_right)

        paths = [
          memory_path(memory), edit_memory_album_path(memory),
          edit_memory_album_path(memory, stickers: "photos"), edit_memory_album_path(memory, stickers: "album"),
          edit_memory_album_path(memory, stickers: "photos", photo: photos[0].id, slot: "top_left")
        ]
        counts = -> { paths.map { |path| count_queries { get path } } }
        some = counts.call
        Array.new(4) { create(:media, album: memory.album) }.each(&stick)

        expect(counts.call).to eq(some)
      end
    end

    describe "the stickers, wherever the album is shown" do
      it "draws each photo's stickers on its tile and the album's own over the grid, on both screens" do
        create(:sticker, media: photos[1], position: :bottom_right, catalog_key: "flower")
        create(:sticker, album: memory.album, position: :top_left, catalog_key: "cloud")

        [ memory_path(memory), edit_memory_album_path(memory) ].each do |path|
          get path

          page = Nokogiri::HTML(response.body)
          tile = page.at_css("turbo-frame#media_#{photos[1].id}").parent
          expect(tile.css("img[alt=Flor]").size).to eq(1)
          expect(page.css("ul + div img[alt=Nuvem]").size).to eq(1)
          expect(page.css("turbo-frame img[alt=Flor]")).to be_empty
        end
      end
    end

    describe "POST /memories/:memory_id/album/stickers" do
      it "sticks a sticker on a photo at once, and goes back to sticker mode" do
        post memory_album_stickers_path(memory), params: { sticker: { media_id: photos[2].id, position: "center", catalog_key: "star" } }

        expect(response).to redirect_to(edit_memory_album_path(memory, stickers: "photos"))
        expect(response).to have_http_status(:see_other)
        expect(photos[2].stickers.sole).to have_attributes(catalog_key: "star", position: "center", album: memory.album)
      end

      it "sticks a sticker on the album itself" do
        post memory_album_stickers_path(memory), params: { sticker: { position: "top_right", catalog_key: "sparkles" } }

        expect(response).to redirect_to(edit_memory_album_path(memory, stickers: "album"))
        expect(memory.album.own_stickers.sole).to have_attributes(catalog_key: "sparkles", position: "top_right")
      end

      it "leaves the photo's file exactly as it was" do
        blob = photos[0].file.blob
        checksum, key = blob.checksum, blob.key

        post memory_album_stickers_path(memory), params: { sticker: { media_id: photos[0].id, position: "center", catalog_key: "heart" } }

        expect(photos[0].reload.file.blob).to have_attributes(id: blob.id, checksum:, key:)
      end

      it "refuses a slot already taken — from another tab — saying so, with the editor as it is now" do
        create(:sticker, media: photos[0], position: :center, catalog_key: "sun")

        post memory_album_stickers_path(memory), params: { sticker: { media_id: photos[0].id, position: "center", catalog_key: "star" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Esse lugar já tem um adesivo", "Trocar ou remover", "Sol no centro da foto 1")
        expect(photos[0].stickers.sole.catalog_key).to eq("sun")
      end

      it "refuses a sticker outside the catalog, or a slot that doesn't exist" do
        post memory_album_stickers_path(memory), params: { sticker: { media_id: photos[0].id, position: "center", catalog_key: "unicorn" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Adesivo não está entre as opções")

        post memory_album_stickers_path(memory), params: { sticker: { position: "middle_left", catalog_key: "star" } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Esse lugar não está entre as opções")

        expect(Sticker.count).to eq(0)
      end

      it "answers 404 for someone else's album, or for a photo of another album" do
        others = create(:memory)
        stranger = create(:media, album: others.album)

        post memory_album_stickers_path(others), params: { sticker: { media_id: stranger.id, position: "center", catalog_key: "star" } }
        expect(response).to have_http_status(:not_found)

        post memory_album_stickers_path(others), params: { sticker: { position: "center", catalog_key: "star" } }
        expect(response).to have_http_status(:not_found)

        post memory_album_stickers_path(memory), params: { sticker: { media_id: stranger.id, position: "center", catalog_key: "star" } }
        expect(response).to have_http_status(:not_found)

        expect(Sticker.count).to eq(0)
      end

      it "reports album_curated with the first sticker only" do
        post memory_album_stickers_path(memory), params: { sticker: { media_id: photos[0].id, position: "center", catalog_key: "star" } }
        post memory_album_stickers_path(memory), params: { sticker: { position: "center", catalog_key: "heart" } }

        expect(Analytics).to have_received(:capture).with(user, "album_curated", tool: "sticker").once
        expect(memory.album.reload.curated_at).to be_present
      end

      it "doesn't report album_curated for a sticker refused" do
        post memory_album_stickers_path(memory), params: { sticker: { position: "center", catalog_key: "unicorn" } }

        expect(Analytics).not_to have_received(:capture).with(anything, "album_curated", anything)
        expect(memory.album.reload.curated_at).to be_nil
      end
    end

    describe "PATCH /memories/:memory_id/album/stickers/:id" do
      it "swaps the sticker for another one, at the same slot" do
        sticker = create(:sticker, media: photos[0], position: :bottom_left, catalog_key: "leaf")

        patch memory_album_sticker_path(memory, sticker), params: { sticker: { catalog_key: "camera" } }

        expect(response).to redirect_to(edit_memory_album_path(memory, stickers: "photos"))
        expect(sticker.reload).to have_attributes(catalog_key: "camera", position: "bottom_left", media: photos[0])
      end

      it "refuses a sticker outside the catalog" do
        sticker = create(:sticker, album: memory.album, catalog_key: "leaf")

        patch memory_album_sticker_path(memory, sticker), params: { sticker: { catalog_key: "unicorn" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(sticker.reload.catalog_key).to eq("leaf")
      end

      it "answers 404 for someone else's sticker, even through the person's own album" do
        others = create(:sticker, :on_photo, catalog_key: "leaf")

        patch memory_album_sticker_path(memory, others), params: { sticker: { catalog_key: "camera" } }
        expect(response).to have_http_status(:not_found)

        patch memory_album_sticker_path(others.album.memory, others), params: { sticker: { catalog_key: "camera" } }
        expect(response).to have_http_status(:not_found)

        expect(others.reload.catalog_key).to eq("leaf")
      end
    end

    describe "DELETE /memories/:memory_id/album/stickers/:id" do
      it "removes the sticker and gives the photo back exactly as it was" do
        blob = photos[0].file.blob
        sticker = create(:sticker, media: photos[0], position: :top_left)

        delete memory_album_sticker_path(memory, sticker)

        expect(response).to redirect_to(edit_memory_album_path(memory, stickers: "photos"))
        expect(Sticker.exists?(sticker.id)).to be(false)
        expect(photos[0].reload.file.blob).to have_attributes(id: blob.id, checksum: blob.checksum)
      end

      it "removes one of the album's own stickers, back to the album's slots" do
        sticker = create(:sticker, album: memory.album, position: :center)

        delete memory_album_sticker_path(memory, sticker)

        expect(response).to redirect_to(edit_memory_album_path(memory, stickers: "album"))
        expect(memory.album.stickers).to be_empty
      end

      it "answers 404 for someone else's sticker" do
        others = create(:sticker)

        delete memory_album_sticker_path(memory, others)
        expect(response).to have_http_status(:not_found)

        delete memory_album_sticker_path(others.album.memory, others)
        expect(response).to have_http_status(:not_found)

        expect(Sticker.exists?(others.id)).to be(true)
      end
    end
  end
end
