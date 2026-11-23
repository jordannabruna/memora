require "rails_helper"

RSpec.describe "Account deletions", type: :request do
  include ActiveJob::TestHelper

  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  it "redirects to the login screen when signed out" do
    get new_account_deletion_path
    expect(response).to redirect_to(login_path)

    post account_deletion_path, params: { confirmation: "APAGAR" }
    expect(response).to redirect_to(login_path)
  end

  describe "GET /account_deletion/new" do
    before { sign_in_via_google }

    it "names how many memories and photos go away" do
      memory = create(:memory, user:)
      2.times { create(:media, album: memory.album) }
      create(:memory, user:)

      get new_account_deletion_path

      expect(response.body).to include("Isto apaga sua conta para sempre.", "2 memórias", "2 fotos", "Não dá para desfazer.")
    end

    it "offers the export first, with its progress, before anything is erased" do
      get new_account_deletion_path

      expect(response.body).to include("Antes, guarde uma cópia", "Gerar pacote", "turbo-cable-stream-source")
    end

    it "asks for the word to be typed" do
      get new_account_deletion_path

      expect(response.body).to include("Para confirmar, digite", "APAGAR", %(name="confirmation"))
    end
  end

  describe "POST /account_deletion" do
    before { sign_in_via_google }

    it "erases nothing without the typed word, and asks again" do
      expect {
        post account_deletion_path, params: { confirmation: "apaga" }
      }.not_to have_enqueued_job(EraseAccountJob)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Digite APAGAR para apagar a conta.")
    end

    it "erases the account in the background once the word is typed, ignoring case and spaces" do
      expect {
        post account_deletion_path, params: { confirmation: " apagar " }
      }.to have_enqueued_job(EraseAccountJob).with(user)
    end

    it "ends the session right away and says the account is being erased" do
      post account_deletion_path, params: { confirmation: "APAGAR" }

      expect(response).to redirect_to(login_path)
      expect(flash[:analytics_reset]).to be(true)
      follow_redirect!
      expect(response.body).to include("Sua conta e todas as suas memórias estão sendo apagadas.")

      get profile_path
      expect(response).to redirect_to(login_path)
    end
  end

  describe "the way in, from the profile" do
    before { sign_in_via_google }

    it "is a link to the confirmation, never a button that deletes" do
      get profile_path

      expect(response.body).to include(%(href="#{new_account_deletion_path}"))
    end
  end

  describe "asking for the export from the confirmation" do
    before { sign_in_via_google }

    it "goes back to the confirmation, not the profile" do
      post exports_path, headers: { "Referer" => new_account_deletion_url }

      expect(response).to redirect_to(new_account_deletion_url)
    end
  end
end
