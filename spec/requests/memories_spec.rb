require "rails_helper"

RSpec.describe "Memories", type: :request do
  include ActiveJob::TestHelper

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

  describe "GET / (the timeline)" do
    it "redirects to the login screen when signed out" do
      get root_path

      expect(response).to redirect_to(login_path)
    end

    it "welcomes someone who hasn't saved anything yet and points to the first memory" do
      sign_in_via_google

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sua primeira memória começa aqui.")
      expect(response.body).to include(%(href="#{new_memory_path}"))
    end

    it "lists only the person's memories, grouped by month, most recent happening first" do
      sign_in_via_google
      create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12))
      create(:memory, user:, title: "Aniversário da vó", happened_on: Date.new(2026, 9, 3))
      create(:memory, user:, title: "Show no parque", happened_on: Date.new(2026, 7, 28))
      create(:memory, title: "Memória de outra pessoa")

      get root_path

      body = response.body
      expect(body).not_to include("Memória de outra pessoa")
      expect(body).to include("Você tem 3 memórias guardadas.")
      expect(body.index("setembro de 2026")).to be < body.index("julho de 2026")
      expect(body.index("Aniversário da vó")).to be < body.index("Show no parque")
      expect(body.index("Show no parque")).to be < body.index("Viagem a Pirenópolis")
    end

    it "shows each cover through its variant, never the original, and a placeholder while there is none" do
      sign_in_via_google
      with_photo = create(:memory, user:)
      photo = create(:media, album: with_photo.album)
      photo.file.variant(:grid).processed
      create(:memory, user:)

      get root_path

      expect(response.body.scan("/rails/active_storage/blobs/").size).to eq(1)
      expect(response.body).to include(rails_blob_path(photo.thumbnail, only_path: true))
      expect(response.body).not_to include(photo.file.blob.signed_id)
      expect(response.body).to include("linear-gradient")
    end

    context "with more memories than fit a page" do
      before do
        stub_const("TimelinePage::PER_PAGE", 2)
        sign_in_via_google
        create(:memory, user:, title: "Aniversário da vó", happened_on: Date.new(2026, 9, 3))
        create(:memory, user:, title: "Show no parque", happened_on: Date.new(2026, 7, 28))
        create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12))
      end

      it "shows the first page with a link to the next one, and the total count" do
        get root_path

        expect(response.body).to include("Você tem 3 memórias guardadas.")
        expect(response.body).to include("Show no parque")
        expect(response.body).not_to include("Viagem a Pirenópolis")
        expect(response.body).to include(%(href="/?page=2"))
      end

      it "appends the next page as a Turbo Stream, continuing the month already on screen" do
        get root_path(page: 2), as: :turbo_stream

        expect(response.media_type).to eq("text/vnd.turbo-stream.html")
        expect(response.body).to include(%(action="append" target="month-2026-07-memories"))
        expect(response.body).to include("Viagem a Pirenópolis")
        expect(response.body).not_to include("Show no parque")
        expect(response.body).not_to include("julho de 2026")
      end

      it "opens a new section when the next page starts in another month" do
        stub_const("TimelinePage::PER_PAGE", 1)

        get root_path(page: 2), as: :turbo_stream

        expect(response.body).to include(%(action="append" target="timeline"))
        expect(response.body).to include("julho de 2026")
      end

      it "replaces the link with an end-of-list marker on the last page, linking nowhere" do
        get root_path(page: 2), as: :turbo_stream

        expect(response.body).to include(%(action="replace" target="timeline-pagination"))
        expect(response.body).to include("Você chegou à sua memória mais antiga.")
        expect(response.body).not_to include("page=3")
      end

      it "keeps the other parameters in the next page's link" do
        get root_path(q: "amigas")

        expect(response.body).to include(%(href="/?page=2&amp;q=amigas"))
      end

      it "shows every page up to the one in the URL on a full load" do
        get root_path(page: 2)

        expect(response.body).to include("Aniversário da vó")
        expect(response.body).to include("Viagem a Pirenópolis")
        expect(response.body.scan("julho de 2026").size).to eq(1)
      end
    end

    context "when searching" do
      before do
        sign_in_via_google
        allow(Analytics).to receive(:capture)
        create(:memory, user:, title: "Show no parque", description: nil, location: "Goiânia", happened_on: Date.new(2026, 7, 28))
        create(:memory, user:, title: "Aniversário da vó", description: "Bolo de fubá.", location: "Jataí", happened_on: Date.new(2026, 9, 3))
        create(:memory, title: "Parque de outra pessoa")
      end

      it "shows only the person's memories that mention the term, with the result count and the term kept in the field" do
        get root_path(q: "parque")

        body = response.body
        expect(body).to include("Show no parque")
        expect(body).not_to include("Aniversário da vó")
        expect(body).not_to include("Parque de outra pessoa")
        expect(body).to include("1 resultado para “parque”")
        expect(body).to include(%(value="parque"))
        expect(body).to include("Você tem 2 memórias guardadas.")
      end

      it "shows the search's own empty state, with the term and a way to clear it, not the welcome" do
        get root_path(q: "ferias")

        body = response.body
        expect(body).to include("Nenhum resultado para “ferias”")
        expect(body).to include("Limpar busca")
        expect(body).not_to include("Sua primeira memória começa aqui.")
      end

      it "escapes the term it shows back" do
        get root_path(q: "<script>alert(1)</script>")

        expect(response.body).not_to include("<script>alert(1)</script>")
      end

      it "pages through the search result, not the whole timeline" do
        stub_const("TimelinePage::PER_PAGE", 1)
        create(:memory, user:, title: "Piquenique no parque", happened_on: Date.new(2026, 6, 1))

        get root_path(q: "parque", page: 2), as: :turbo_stream

        expect(response.body).to include("Piquenique no parque")
        expect(response.body).not_to include("Aniversário da vó")
        expect(response.body).to include("Você chegou à sua memória mais antiga.")
      end

      it "reports search_performed without the term" do
        get root_path(q: "parque")

        expect(Analytics).to have_received(:capture).with(user, "search_performed").once
      end

      it "doesn't report a search again for more pages of the same result" do
        get root_path(q: "parque", page: 2)
        get root_path(q: "parque", page: 2), as: :turbo_stream

        expect(Analytics).not_to have_received(:capture)
      end

      it "doesn't report a search when there is no term" do
        get root_path(q: "  ")

        expect(Analytics).not_to have_received(:capture)
        expect(response.body).to include("Aniversário da vó")
      end
    end

    context "when filtering" do
      let(:viagens) { create(:category, user:, name: "Viagens") }

      before do
        sign_in_via_google
        allow(Analytics).to receive(:capture)
        create(:memory, user:, title: "Praia em julho", category: viagens, happened_on: Date.new(2026, 7, 12))
        create(:memory, user:, title: "Aniversário da vó", happened_on: Date.new(2026, 9, 3))
        create(:memory, user:, title: "Praia antiga", category: viagens, happened_on: Date.new(2025, 1, 20))
      end

      it "shows the category chips, marking the one applied" do
        get root_path(category: viagens.id)

        doc = Nokogiri::HTML(response.body)
        expect(doc.at_css('a[aria-current="true"]').text.squish).to eq("Viagens")
        expect(doc.at_css(%(a[href="/"])).text.squish).to eq("Todas")
      end

      it "combines the category, the period and the search, with the count" do
        get root_path(q: "praia", category: viagens.id, from: "2026-01")

        expect(response.body).to include("Praia em julho")
        expect(response.body).not_to include("Praia antiga")
        expect(response.body).not_to include("Aniversário da vó")
        expect(response.body).to include("1 resultado para “praia”")
      end

      it "counts memories when only filters are applied, and names the period" do
        get root_path(from: "2026-07", to: "2026-09")

        expect(response.body).to include("2 memórias")
        expect(response.body).to include("jul 2026 – set 2026")
      end

      it "keeps the search and the period in the category chips' links" do
        get root_path(q: "praia", from: "2026-01")

        expect(response.body).to include(%(href="/?category=#{viagens.id}&amp;from=2026-01&amp;q=praia"))
      end

      it "pages through the filtered result" do
        stub_const("TimelinePage::PER_PAGE", 1)

        get root_path(category: viagens.id, page: 2), as: :turbo_stream

        expect(response.body).to include("Praia antiga")
        expect(response.body).not_to include("Aniversário da vó")
        expect(response.body).to include("Você chegou à sua memória mais antiga.")
      end

      it "shows the filter's own empty state, clearing the filters but keeping the search" do
        get root_path(q: "vó", category: viagens.id)

        body = response.body
        expect(body).to include("Nenhuma memória com esses filtros")
        expect(body).to include(%(href="/?q=v%C3%B3"))
        expect(body).not_to include("Nenhum resultado para")
        expect(body).not_to include("Sua primeira memória começa aqui.")
      end

      it "reports filter_applied with the kinds of filter, not their values" do
        get root_path(category: viagens.id, from: "2026-01")

        expect(Analytics).to have_received(:capture).with(user, "filter_applied", filters: %w[category period])
      end

      it "doesn't report a filter again for more pages of the same result" do
        get root_path(category: viagens.id, page: 2)

        expect(Analytics).not_to have_received(:capture)
      end
    end

    it "shows each memory's category as a colored dot named for screen readers" do
      sign_in_via_google
      create(:memory, user:, category: create(:category, user:, name: "Viagens", color: "sage"))

      get root_path

      expect(response.body).to include("Categoria: Viagens.")
      expect(response.body).to include(Category::COLORS["sage"][:swatch])
    end

    it "costs no query per category" do
      sign_in_via_google
      create(:memory, user:, category: create(:category, user:))
      one = count_queries { get root_path }

      3.times { create(:memory, user:, category: create(:category, user:)) }
      many = count_queries { get root_path }

      expect(many).to eq(one)
    end

    it "costs the same number of queries for many memories with covers as for one" do
      sign_in_via_google
      add_memory_with_cover = lambda do
        photo = create(:media, album: create(:memory, user:).album)
        photo.file.variant(:grid).processed
      end

      add_memory_with_cover.call
      one = count_queries { get root_path }

      3.times { add_memory_with_cover.call }
      many = count_queries { get root_path }

      expect(many).to eq(one)
    end

    it "costs no query per memory when the covers carry their album's adjustment" do
      sign_in_via_google
      add_adjusted_memory = lambda do
        album = create(:memory, user:).album
        photo = create(:media, album:)
        album.update!(brightness: 30)
        photo.derivative.processed
      end

      add_adjusted_memory.call
      one = count_queries { get root_path }

      3.times { add_adjusted_memory.call }
      many = count_queries { get root_path }

      expect(many).to eq(one)
      expect(response.body.scan("/rails/active_storage/blobs/").size).to eq(4)
    end
  end

  describe "GET /memories/new" do
    it "redirects to the login screen when signed out" do
      get new_memory_path

      expect(response).to redirect_to(login_path)
    end

    it "shows the form with the date already set to today" do
      sign_in_via_google

      get new_memory_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Nova memória")
      expect(response.body).to include(%(value="#{Date.current.iso8601}"))
    end

    it "asks when the memory happened and says the date starts on today" do
      sign_in_via_google

      get new_memory_path

      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css("label[for=memory_happened_on]").text).to eq("Quando aconteceu?")
      expect(doc.at_css("#memory_happened_on")["aria-describedby"]).to eq("memory_happened_on_hint")
      expect(doc.at_css("#memory_happened_on_hint").text).to include("A data começa em hoje")
    end
  end

  describe "the category picker in GET /memories/new" do
    before { sign_in_via_google }

    it "offers no category as the default, and the person's own categories" do
      create(:category, user:, name: "Viagens")
      create(:category, name: "Categoria de outra pessoa")

      get new_memory_path

      expect(response.body).to include("Sem categoria")
      expect(response.body).to include("Viagens")
      expect(response.body).not_to include("Categoria de outra pessoa")
      none = Nokogiri::HTML(response.body).at_css('input[name="memory[category_id]"][value=""]')
      expect(none[:checked]).to be_present
    end

    it "offers creating a category but nothing to edit while there is none" do
      get new_memory_path

      expect(response.body).to include("+ Nova categoria")
      expect(response.body).not_to include("Editar categorias")
    end
  end

  describe "POST /memories" do
    before do
      sign_in_via_google
      allow(Analytics).to receive(:capture)
    end

    it "creates the memory with nothing but a title and lands on its detail screen" do
      expect {
        post memories_path, params: { memory: { title: "Viagem a Pirenópolis", description: "", happened_on: "", location: "" } }
      }.to change(user.memories, :count).by(1)

      memory = user.memories.last
      expect(memory).to have_attributes(title: "Viagem a Pirenópolis", happened_on: Date.current)
      expect(memory.album).to be_present
      expect(response).to redirect_to(memory_path(memory))
    end

    it "keeps every field the person filled in" do
      post memories_path, params: { memory: {
        title: "Viagem a Pirenópolis", description: "Fim de semana com as amigas.",
        happened_on: "2026-07-12", location: "Pirenópolis, GO"
      } }

      expect(user.memories.last).to have_attributes(
        description: "Fim de semana com as amigas.",
        happened_on: Date.new(2026, 7, 12),
        location: "Pirenópolis, GO"
      )
    end

    it "saves the memory without a category when none is picked" do
      post memories_path, params: { memory: { title: "Viagem", category_id: "" } }

      expect(user.memories.last.category).to be_nil
    end

    it "saves the category picked among the person's own" do
      viagens = create(:category, user:, name: "Viagens")

      post memories_path, params: { memory: { title: "Viagem", category_id: viagens.id } }

      expect(user.memories.last.category).to eq(viagens)
    end

    it "creates the category typed in the form together with the memory" do
      expect {
        post memories_path, params: { memory: { title: "Prova final", new_category_name: "Faculdade", new_category_color: "sage" } }
      }.to change(user.categories, :count).by(1)

      expect(user.memories.last.category).to have_attributes(name: "Faculdade", color: "sage")
    end

    it "refuses another person's category without saving the memory" do
      other = create(:category)

      expect {
        post memories_path, params: { memory: { title: "Viagem", category_id: other.id } }
      }.not_to change(Memory, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it "keeps the typed category open in the form when something else is wrong" do
      post memories_path, params: { memory: { title: "", new_category_name: "Faculdade" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(%(value="Faculdade"))
      expect(user.categories).to be_empty
    end

    it "reports memory_created to analytics" do
      post memories_path, params: { memory: { title: "Viagem a Pirenópolis" } }

      expect(Analytics).to have_received(:capture).with(user, "memory_created")
    end

    it "re-renders the form with the error, in Portuguese, when the title is blank" do
      expect {
        post memories_path, params: { memory: { title: "", location: "Pirenópolis, GO" } }
      }.not_to change(Memory, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Título não pode ficar em branco")
      expect(response.body).to include("Pirenópolis, GO")
      expect(Analytics).not_to have_received(:capture).with(anything, "memory_created")
    end

    it "never creates a memory for another user, whatever the params say" do
      other = create(:user)

      post memories_path, params: { memory: { title: "Viagem a Pirenópolis", user_id: other.id } }

      expect(other.memories).to be_empty
      expect(user.memories.count).to eq(1)
    end
  end

  describe "GET /memories/:id" do
    it "redirects to the login screen when signed out" do
      get memory_path(create(:memory))

      expect(response).to redirect_to(login_path)
    end

    it "shows the owner the memory's data and the empty album as an invitation" do
      sign_in_via_google
      memory = create(:memory, user:)

      get memory_path(memory)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Viagem a Pirenópolis")
      expect(response.body).to include("12 jul 2026")
      expect(response.body).to include("Pirenópolis, GO")
      expect(response.body).to include("Fim de semana com as amigas.")
      expect(response.body).to include("Seu álbum está esperando as fotos.")
    end

    it "says what Personalizar álbum holds until the album is first curated" do
      sign_in_via_google
      memory = create(:memory, user:)
      create(:media, album: memory.album)

      get memory_path(memory)
      expect(response.body).to include("Personalizar álbum")
      expect(response.body).to include("Arranjo da grade, ajustes de cor e adesivos ficam em Personalizar álbum.")

      memory.album.curated!
      get memory_path(memory)
      expect(response.body).to include("Personalizar álbum")
      expect(response.body).not_to include("Arranjo da grade, ajustes de cor e adesivos")
    end

    it "reports memory_revisited when the person comes back to the memory" do
      sign_in_via_google
      allow(Analytics).to receive(:capture)
      memory = create(:memory, user:)

      get memory_path(memory)

      expect(Analytics).to have_received(:capture).with(user, "memory_revisited").once
    end

    it "doesn't report memory_revisited when the page asks for itself to bring in the cover" do
      sign_in_via_google
      allow(Analytics).to receive(:capture)
      memory = create(:memory, user:)

      get memory_path(memory), headers: { "Turbo-Frame" => "memory_cover" }

      expect(Analytics).not_to have_received(:capture).with(user, "memory_revisited")
    end

    it "has the cover ask for the page again while it's being prepared, and stop once it's there" do
      sign_in_via_google
      memory = create(:memory, user:)
      photo = create(:media, album: memory.album)

      get memory_path(memory)
      expect(response.body).to match(/<turbo-frame[^>]*id="memory_cover"[\s\S]*?data-frame-refresh-src-value="#{memory_path(memory)}"/)

      photo.file.variant(:grid).processed
      get memory_path(memory)
      expect(response.body).not_to include("data-frame-refresh-src-value=\"#{memory_path(memory)}\"")
    end

    it "doesn't count landing on the memory right after saving it as a revisit" do
      sign_in_via_google
      allow(Analytics).to receive(:capture)

      post memories_path, params: { memory: { title: "Viagem a Pirenópolis" } }
      follow_redirect!

      expect(Analytics).not_to have_received(:capture).with(anything, "memory_revisited")
    end

    it "responds 404, not 403, for another user's memory" do
      sign_in_via_google
      memory = create(:memory)

      get memory_path(memory)

      expect(response).to have_http_status(:not_found)
    end

    it "responds 404 for a memory that doesn't exist" do
      sign_in_via_google

      get memory_path(0)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /memories/:id/edit" do
    it "redirects to the login screen when signed out" do
      get edit_memory_path(create(:memory))

      expect(response).to redirect_to(login_path)
    end

    it "shows the same form as creation, filled with the memory" do
      sign_in_via_google
      category = create(:category, user:, name: "Viagens")
      memory = create(:memory, user:, title: "Viagem a Pirenópolis", location: "Pirenópolis",
        happened_on: Date.new(2026, 7, 12), category:)

      get edit_memory_path(memory)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Editar memória")
      expect(response.body).not_to include("A data começa em hoje")
      expect(response.body).to include(%(value="Viagem a Pirenópolis"))
      expect(response.body).to include(%(value="Pirenópolis"))
      expect(response.body).to include(%(value="2026-07-12"))
      expect(response.body).to match(/value="#{category.id}" checked="checked"|checked="checked"[^>]*value="#{category.id}"/)
      expect(response.body).to include("+ Nova categoria")
    end

    it "offers the album's photos as covers, marking the current one, through their variants" do
      sign_in_via_google
      memory = create(:memory, user:)
      first, second = create(:media, album: memory.album), create(:media, album: memory.album)
      [ first, second ].each { |photo| photo.file.variant(:grid).processed }

      get edit_memory_path(memory)

      expect(response.body).to include(memory_media_cover_path(memory, first))
      expect(response.body).to include(memory_media_cover_path(memory, second))
      expect(response.body.scan(%(aria-pressed="true")).size).to eq(1)
      [ first, second ].each do |photo|
        expect(response.body).to include(rails_blob_path(photo.thumbnail, only_path: true))
        expect(response.body).not_to include(photo.file.blob.signed_id)
      end
    end

    it "offers no cover to choose while the album is empty" do
      sign_in_via_google
      memory = create(:memory, user:)

      get edit_memory_path(memory)

      expect(response.body).not_to include("A foto que representa esta memória")
    end

    it "responds 404, not 403, for another user's memory" do
      sign_in_via_google

      get edit_memory_path(create(:memory))

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /memories/:id" do
    let(:memory) { create(:memory, user:, title: "Viagem a Pirenopolis", happened_on: Date.new(2026, 7, 1)) }

    before { sign_in_via_google }

    it "saves the corrections and lands on the detail screen" do
      patch memory_path(memory), params: { memory: { title: "Viagem a Pirenópolis", happened_on: "2026-07-12", location: "Pirenópolis" } }

      expect(response).to redirect_to(memory_path(memory))
      memory.reload
      expect(memory.title).to eq("Viagem a Pirenópolis")
      expect(memory.happened_on).to eq(Date.new(2026, 7, 12))
      expect(memory.location).to eq("Pirenópolis")

      follow_redirect!
      expect(response.body).to include("Memória atualizada.")
    end

    it "doesn't count landing on the memory right after editing it as a revisit" do
      patch memory_path(memory), params: { memory: { title: "Outro título" } }
      allow(Analytics).to receive(:capture)

      follow_redirect!

      expect(Analytics).not_to have_received(:capture).with(anything, "memory_revisited")
    end

    it "changes the category, creates one typed in the form, or takes it away" do
      category = create(:category, user:)

      patch memory_path(memory), params: { memory: { category_id: category.id } }
      expect(memory.reload.category).to eq(category)

      patch memory_path(memory), params: { memory: { category_id: category.id, new_category_name: "Faculdade" } }
      expect(memory.reload.category.name).to eq("Faculdade")

      patch memory_path(memory), params: { memory: { category_id: "" } }
      expect(memory.reload.category).to be_nil
    end

    it "refuses another person's category, keeping the memory as it was" do
      patch memory_path(memory), params: { memory: { title: "Outro título", category_id: create(:category).id } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(memory.reload.title).to eq("Viagem a Pirenopolis")
    end

    it "re-renders the form with the error, in Portuguese, when the title is blank" do
      patch memory_path(memory), params: { memory: { title: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Editar memória")
      expect(response.body).to include("Título não pode ficar em branco")
      expect(memory.reload.title).to eq("Viagem a Pirenopolis")
    end

    it "responds 404 for another user's memory, changing nothing" do
      other = create(:memory, title: "De outra pessoa")

      patch memory_path(other), params: { memory: { title: "Invadido" } }

      expect(response).to have_http_status(:not_found)
      expect(other.reload.title).to eq("De outra pessoa")
    end
  end

  describe "POST /memories/:memory_id/media/:media_id/cover" do
    it "redirects to the login screen when signed out" do
      memory = create(:memory)
      first, second = create(:media, album: memory.album), create(:media, album: memory.album)

      post memory_media_cover_path(memory, second)

      expect(response).to redirect_to(login_path)
      expect(first.reload).to be_cover
    end

    context "when signed in" do
      let(:memory) { create(:memory, user:) }
      let(:first) { create(:media, album: memory.album) }
      let(:second) { create(:media, album: memory.album) }

      before do
        sign_in_via_google
        first
        second
      end

      it "makes the photo the cover, redrawing the picker in place" do
        post memory_media_cover_path(memory, second), as: :turbo_stream

        expect(response.media_type).to eq(Mime[:turbo_stream])
        expect(response.body).to include(%(target="cover-picker"))
        expect(memory.album.reload.cover).to eq(second)
        expect(first.reload).not_to be_cover
      end

      it "goes back to the edit screen without Turbo" do
        post memory_media_cover_path(memory, second)

        expect(response).to redirect_to(edit_memory_path(memory))
        expect(memory.album.reload.cover).to eq(second)
      end

      it "shows the new cover on the timeline" do
        second.file.variant(:grid).processed

        post memory_media_cover_path(memory, second)
        get root_path

        expect(response.body).to include(url_for(second.thumbnail).sub("http://www.example.com", ""))
      end

      it "responds 404 for another user's memory, changing nothing" do
        other_memory = create(:memory)
        other_first = create(:media, album: other_memory.album)
        other_second = create(:media, album: other_memory.album)

        post memory_media_cover_path(other_memory, other_second)

        expect(response).to have_http_status(:not_found)
        expect(other_first.reload).to be_cover
      end

      it "responds 404 for a photo of another album, even through the person's own memory" do
        stranger = create(:media)

        post memory_media_cover_path(memory, stranger)

        expect(response).to have_http_status(:not_found)
        expect(first.reload).to be_cover
      end
    end
  end

  describe "favorites" do
    let(:memory) { create(:memory, user:, title: "Show no parque") }

    it "redirects to the login screen when signed out" do
      other = create(:memory)

      post memory_favorite_path(other)

      expect(response).to redirect_to(login_path)
      expect(other.reload).not_to be_favorite
    end

    context "when signed in" do
      before do
        sign_in_via_google
        allow(Analytics).to receive(:capture)
      end

      it "marks the memory as a favorite, swapping only its star" do
        post memory_favorite_path(memory), as: :turbo_stream

        expect(memory.reload).to be_favorite
        expect(response.media_type).to eq(Mime[:turbo_stream])
        expect(response.body).to include(%(target="favorite_memory_#{memory.id}"))
        expect(response.body).to include(%(aria-pressed="true"))
        expect(response.body).to include(%(name="_method" value="delete"))
      end

      it "takes the memory out of the favorites" do
        memory.update!(favorite: true)

        delete memory_favorite_path(memory), as: :turbo_stream

        expect(memory.reload).not_to be_favorite
        expect(response.body).to include(%(aria-pressed="false"))
      end

      it "keeps the mark when it's sent twice, rather than flipping it back" do
        2.times { post memory_favorite_path(memory), as: :turbo_stream }

        expect(memory.reload).to be_favorite
      end

      it "goes back to the page the person was on without Turbo" do
        post memory_favorite_path(memory), headers: { "HTTP_REFERER" => root_url(q: "show") }

        expect(response).to redirect_to(root_url(q: "show"))
        expect(memory.reload).to be_favorite
      end

      it "offers the star on the timeline card and on the detail, outside the edit form" do
        memory

        get root_path
        expect(response.body).to include(%(action="#{memory_favorite_path(memory)}"))

        get memory_path(memory)
        expect(response.body).to include(%(action="#{memory_favorite_path(memory)}"))

        get edit_memory_path(memory)
        expect(response.body).not_to include(memory_favorite_path(memory))
      end

      it "responds 404 for another user's memory, changing nothing" do
        other = create(:memory)

        post memory_favorite_path(other)
        expect(response).to have_http_status(:not_found)

        other.update!(favorite: true)
        delete memory_favorite_path(other)
        expect(response).to have_http_status(:not_found)
        expect(other.reload).to be_favorite
      end

      describe "the favorites filter on the timeline" do
        let(:viagens) { create(:category, user:, name: "Viagens") }

        before do
          create(:memory, user:, title: "Praia em julho", category: viagens, favorite: true, happened_on: Date.new(2026, 7, 12))
          create(:memory, user:, title: "Praia antiga", category: viagens, happened_on: Date.new(2025, 1, 20))
          create(:memory, user:, title: "Aniversário da vó", favorite: true, happened_on: Date.new(2026, 9, 3))
        end

        it "shows only the favorites, marking the chip" do
          get root_path(favorites: 1)

          doc = Nokogiri::HTML(response.body)
          expect(doc.at_css('a[aria-current="true"]').text.squish).to eq("Favoritas")
          expect(response.body).to include("Praia em julho", "Aniversário da vó")
          expect(response.body).not_to include("Praia antiga")
          expect(response.body).to include("2 memórias")
        end

        it "combines with a category and the search" do
          get root_path(favorites: 1, category: viagens.id, q: "praia")

          expect(response.body).to include("Praia em julho")
          expect(response.body).not_to include("Praia antiga")
          expect(response.body).not_to include("Aniversário da vó")
          expect(response.body).to include("1 resultado para “praia”")
        end

        it "keeps the favorites in the category chips' links, and the category in the favorites chip's" do
          get root_path(favorites: 1)
          expect(response.body).to include(%(href="/?category=#{viagens.id}&amp;favorites=1"))

          get root_path(category: viagens.id)
          expect(response.body).to include(%(href="/?category=#{viagens.id}&amp;favorites=1"))
        end

        it "turns off from its own chip, keeping the other filters" do
          get root_path(favorites: 1, category: viagens.id)

          expect(Nokogiri::HTML(response.body).css("nav a").map { _1["href"] }).to include("/?category=#{viagens.id}")
        end

        it "keeps the favorites through a search or a period, in a hidden field" do
          get root_path(favorites: 1)

          expect(response.body).to include(%(<input type="hidden" name="favorites" value="1"))
        end

        it "shows the filter's empty state, clearing the favorites too" do
          get root_path(favorites: 1, from: "2020-01", to: "2020-12", q: "praia")

          expect(response.body).to include("Nenhuma memória com esses filtros")
          expect(response.body).to include(%(href="/?q=praia"))
        end

        it "pages through the favorites, not the whole timeline" do
          stub_const("TimelinePage::PER_PAGE", 1)

          get root_path(favorites: 1, page: 2), as: :turbo_stream

          expect(response.body).to include("Praia em julho")
          expect(response.body).not_to include("Praia antiga")
        end

        it "reports filter_applied naming the favorites" do
          get root_path(favorites: 1, category: viagens.id)

          expect(Analytics).to have_received(:capture).with(user, "filter_applied", filters: %w[category favorites])
        end
      end
    end
  end

  describe "DELETE /memories/:id" do
    it "redirects to the login screen when signed out" do
      memory = create(:memory)

      delete memory_path(memory)

      expect(response).to redirect_to(login_path)
      expect(Memory.exists?(memory.id)).to be(true)
    end

    context "when signed in" do
      before { sign_in_via_google }

      it "deletes the memory with its album, photos and every file, leaving no blob behind" do
        memory = create(:memory, user:)
        2.times { create(:media, album: memory.album).file.variant(:grid).processed }
        keys = ActiveStorage::Blob.pluck(:key)
        expect(keys.size).to eq(4)

        perform_enqueued_jobs { delete memory_path(memory) }

        expect(Memory.exists?(memory.id)).to be(false)
        expect(Album.count).to eq(0)
        expect(Media.count).to eq(0)
        expect(ActiveStorage::Attachment.count).to eq(0)
        expect(ActiveStorage::VariantRecord.count).to eq(0)
        expect(ActiveStorage::Blob.count).to eq(0)
        keys.each { |key| expect(ActiveStorage::Blob.service.exist?(key)).to be(false) }
      end

      it "lands on the timeline, saying the memory was deleted" do
        memory = create(:memory, user:)

        delete memory_path(memory)

        expect(response).to redirect_to(root_path)
        expect(response).to have_http_status(:see_other)
        follow_redirect!
        expect(response.body).to include("Memória apagada.")
      end

      it "keeps the memory's category" do
        category = create(:category, user:)
        memory = create(:memory, user:, category:)

        delete memory_path(memory)

        expect(Category.exists?(category.id)).to be(true)
      end

      it "asks before deleting, naming the memory and how many photos go with it" do
        memory = create(:memory, user:, title: "Show no parque")
        3.times { create(:media, album: memory.album) }
        empty = create(:memory, user:, title: "Sem fotos")

        get memory_path(memory)
        expect(response.body).to include("Apagar “Show no parque” e 3 fotos? Não será possível recuperar depois.")

        get memory_path(empty)
        expect(response.body).to include("Apagar “Sem fotos”? Não será possível recuperar depois.")
      end

      it "responds 404 for another user's memory, deleting nothing" do
        other = create(:memory)

        delete memory_path(other)

        expect(response).to have_http_status(:not_found)
        expect(Memory.exists?(other.id)).to be(true)
      end
    end
  end
end
