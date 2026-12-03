require "rails_helper"

RSpec.describe "Albums", type: :request do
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
      expect(response.body).to include("Personalizar álbum", "Viagem a Pirenópolis", "Duas colunas", "Mosaico", "Faixa", "Fotos (1)")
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

      expect(response.body).to include(%(data-layout="highlight_mosaic"), %(href="#{edit_memory_album_path(memory)}"), "Personalizar álbum")
    end

    it "answers 404 for someone else's album" do
      others = create(:memory)

      get edit_memory_album_path(others)
      expect(response).to have_http_status(:not_found)

      patch memory_album_path(others), params: { album: { layout: "single_strip" } }
      expect(response).to have_http_status(:not_found)
      expect(others.album.reload).to be_layout_two_columns

      patch memory_album_path(others), params: { album: { brightness: 40 } }
      expect(response).to have_http_status(:not_found)
      expect(others.album.reload).not_to be_adjusted
    end

    describe "adjustments" do
      include ActiveJob::TestHelper

      it "shows the sliders at the album's values" do
        memory.album.update!(brightness: 25, saturation: -10)

        get edit_memory_album_path(memory)

        expect(response.body).to include("Ajustes", "Brilho", "Contraste", "Saturação", "Aplicar", "Restaurar original")
        expect(response.body).to include(%(name="album[brightness]"), %(value="25"), "+25", "−10")
      end

      it "saves the values applied, has the derivatives generated in the background and redraws the editor" do
        expect do
          patch memory_album_path(memory), params: { album: { brightness: "30", contrast: "-15", saturation: "0" } }, as: :turbo_stream
        end.to have_enqueued_job(ReprocessAlbumVariantsJob).with(memory.album)

        expect(memory.album.reload.slice(:brightness, :contrast, :saturation)).to eq("brightness" => 30, "contrast" => -15, "saturation" => 0)
        expect(response.body).to include(%(<turbo-stream action="replace" target="album-editor">), "+30", "−15")
      end

      it "goes back to the photos as uploaded" do
        memory.album.update!(contrast: 50)

        patch memory_album_path(memory), params: { album: { brightness: 0, contrast: 0, saturation: 0 } }, as: :turbo_stream

        expect(memory.album.reload).not_to be_adjusted
      end

      it "refuses values out of range, changing nothing and saying why" do
        memory.album.update!(saturation: 20)

        expect do
          patch memory_album_path(memory), params: { album: { brightness: "150", contrast: "-20" } }
        end.not_to have_enqueued_job(ReprocessAlbumVariantsJob)

        expect(response).to have_http_status(:unprocessable_content)
        expect(memory.album.reload.slice(:brightness, :contrast, :saturation)).to eq("brightness" => 0, "contrast" => 0, "saturation" => 20)
        expect(response.body).to include("Brilho deve ser menor ou igual a 100")
        expect(response.body).to include(%(id="album_brightness"), %(value="0"))
      end

      it "saves a preset as the values it put on the sliders, its tone included" do
        expect do
          patch memory_album_path(memory), params: { album: { filter: "sepia", brightness: "0", contrast: "0", saturation: "0" } }, as: :turbo_stream
        end.to have_enqueued_job(ReprocessAlbumVariantsJob).with(memory.album)

        expect(memory.album.reload).to be_filter_sepia
        expect(memory.album.preset).to eq(:sepia)
        expect(response.body).to include(%(<turbo-stream action="replace" target="album-editor">))
        expect(Nokogiri::HTML(response.body).at_css("input[name=album_preset][checked]")[:value]).to eq("sepia")
      end

      it "takes the tone off with the original look" do
        memory.album.update!(filter: "sepia", saturation: 20)

        patch memory_album_path(memory), params: { album: { filter: "original", brightness: 0, contrast: 0, saturation: 0 } }, as: :turbo_stream

        expect(memory.album.reload).not_to be_adjusted
      end

      it "refuses a filter that isn't one, black and white included, saying why" do
        patch memory_album_path(memory), params: { album: { filter: "black_and_white" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(memory.album.reload).to be_filter_original
        expect(response.body).to include("Filtro não está entre as opções")
      end

      it "doesn't let someone else's album take a filter" do
        others = create(:memory)

        patch memory_album_path(others), params: { album: { filter: "sepia" } }

        expect(response).to have_http_status(:not_found)
        expect(others.album.reload).to be_filter_original
      end

      it "refuses a value that isn't a whole number" do
        patch memory_album_path(memory), params: { album: { contrast: "muito" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Contraste não é um número")
      end

      it "costs no query per photo wherever the album is shown, adjusted or not" do
        add_photo = lambda do
          photo = create(:media, album: memory.album)
          photo.file.variant(:grid).processed
          photo.derivative.processed
        end
        memory.album.update!(contrast: -30)
        add_photo.call

        counts = -> { [ edit_memory_album_path(memory), memory_path(memory), edit_memory_path(memory) ].map { |path| count_queries { get path } } }
        one = counts.call
        3.times { add_photo.call }

        expect(counts.call).to eq(one)
      end

      it "serves an adjusted photo's derivative already generated, without generating it again" do
        photo = create(:media, album: memory.album)
        memory.album.update!(brightness: 40)
        perform_enqueued_jobs(only: ReprocessAlbumVariantsJob)

        get edit_memory_album_path(memory)
        src = Nokogiri::HTML(response.body).at_css("turbo-frame#media_#{photo.id} img")[:src]

        expect { get src }.not_to change(ActiveStorage::VariantRecord, :count)
        expect(response).to have_http_status(:found)
      end
    end
  end
end
