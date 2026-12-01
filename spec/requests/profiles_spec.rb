require "rails_helper"

RSpec.describe "Profiles", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  describe "GET /profile" do
    it "redirects to the login screen when signed out" do
      get profile_path

      expect(response).to redirect_to(login_path)
    end

    it "shows the name, email, avatar and the size of the collection" do
      sign_in_via_google
      memory = create(:memory, user:)
      create(:memory, user:)
      3.times { create(:media, album: memory.album) }
      create(:media)

      get profile_path

      doc = Nokogiri::HTML(response.body)
      expect(response.body).to include("Ana Souza", "ana@example.com")
      expect(response.body).not_to include("googleusercontent")
      expect(doc.css("dl div").map { _1.text.squish }).to eq([ "Memórias 2", "Fotos 3" ])
    end

    it "offers the first-use tutorial again" do
      sign_in_via_google

      get profile_path

      expect(Nokogiri::HTML(response.body).at_css("a[href='#{tutorial_path}']").text).to eq("Ver o tutorial")
    end

    it "offers the name to edit but shows the email as plain text" do
      sign_in_via_google

      get profile_path

      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css("input[name='user[name]']")["value"]).to eq("Ana Souza")
      expect(doc.at_css("input[name='user[email]']")).to be_nil
    end

    it "is where sign-out lives, reached from the timeline's header" do
      sign_in_via_google

      get root_path
      expect(response.body).to include(%(href="#{profile_path}"))
      expect(response.body).not_to include(%(action="#{session_path}"))

      get profile_path
      expect(response.body).to include(%(action="#{session_path}"))
    end
  end

  describe "PATCH /profile" do
    before { sign_in_via_google }

    it "saves the display name, which the next login keeps" do
      patch profile_path, params: { user: { name: "Aninha" } }

      expect(response).to redirect_to(profile_path)
      follow_redirect!
      expect(response.body).to include("Nome atualizado.")
      expect(user.reload.name).to eq("Aninha")

      sign_in_via_google

      expect(user.reload.name).to eq("Aninha")
      get root_path
      expect(response.body).to include("Olá, Aninha.")
    end

    it "ignores an email sent along with the name" do
      patch profile_path, params: { user: { name: "Aninha", email: "outro@example.com" } }

      expect(user.reload.email).to eq("ana@example.com")
    end

    it "refuses a blank name, in Portuguese, keeping the one saved" do
      patch profile_path, params: { user: { name: "   " } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Nome não pode ficar em branco")
      expect(user.reload.name).to eq("Ana Souza")
    end

    it "refuses a name longer than 60 characters" do
      patch profile_path, params: { user: { name: "a" * 61 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.name).to eq("Ana Souza")
    end
  end
end
