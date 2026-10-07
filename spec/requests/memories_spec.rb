require "rails_helper"

RSpec.describe "Memories", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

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
end
