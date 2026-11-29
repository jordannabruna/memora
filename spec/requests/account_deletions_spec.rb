require "rails_helper"

RSpec.describe "Account deletions", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  it "redirects to the login screen when signed out" do
    get new_account_deletion_path
    expect(response).to redirect_to(login_path)

    post account_deletion_path, params: { confirmation: "APAGAR" }
    expect(response).to redirect_to(login_path)

    get account_deletion_path
    expect(response).to redirect_to(login_path)

    post account_deletion_erasure_path
    expect(response).to redirect_to(login_path)
  end

  describe "GET /account_deletion/new" do
    before { sign_in_via_google }

    it "names how many memories and photos go away, and when" do
      memory = create(:memory, user:)
      2.times { create(:media, album: memory.album) }
      create(:memory, user:)

      get new_account_deletion_path

      expect(response.body).to include("Isto apaga sua conta para sempre.", "2 memórias", "2 fotos")
      expect(response.body).to include("daqui a <strong class=\"text-base-content\">30 dias</strong>", "entrar de novo para", "não dá para desfazer")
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

    it "requests nothing without the typed word, and asks again" do
      post account_deletion_path, params: { confirmation: "apaga" }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Digite APAGAR para apagar a conta.")
      expect(user.reload).not_to be_pending_deletion
    end

    it "requests the deletion once the word is typed, ignoring case and spaces, erasing nothing yet" do
      create(:memory, user:)

      expect {
        post account_deletion_path, params: { confirmation: " apagar " }
      }.not_to have_enqueued_job(EraseAccountJob)

      expect(user.reload).to be_pending_deletion
      expect(user.memories.count).to eq(1)
    end

    it "ends the session right away and says when the account goes, and how to take it back" do
      post account_deletion_path, params: { confirmation: "APAGAR" }

      expect(response).to redirect_to(login_path)
      expect(flash[:analytics_reset]).to be(true)
      follow_redirect!
      expect(response.body).to include("Sua conta será apagada em 30 dias. Mudou de ideia? É só entrar de novo até lá.")

      get profile_path
      expect(response).to redirect_to(login_path)
    end
  end

  describe "signing in again during the regret window" do
    before do
      sign_in_via_google
      post account_deletion_path, params: { confirmation: "APAGAR" }
      sign_in_via_google
    end

    it "lands on the pending screen, and no other screen of the product opens" do
      memory = create(:memory, user:)

      expect(response).to redirect_to(root_url)
      [ root_path, profile_path, memory_path(memory), new_memory_path, edit_memory_path(memory), new_account_deletion_path ].each do |path|
        get path
        expect(response).to redirect_to(account_deletion_path), "#{path} should lead to the pending screen"
      end
    end

    it "changes nothing through a form left open in another tab" do
      expect {
        post memories_path, params: { memory: { title: "Praia", happened_on: "2026-01-10" } }
      }.not_to change(Memory, :count)

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(account_deletion_path)
    end

    it "says how long is left and what stays until then, with the three ways out" do
      memory = create(:memory, user:)
      2.times { create(:media, album: memory.album) }

      get account_deletion_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Sua conta será apagada em 30 dias.", "1 memória", "2 fotos", "continuam guardadas")
      expect(response.body).to include("Cancelar e manter minha conta", "Gerar pacote", "turbo-cable-stream-source", "Apagar agora")
    end

    it "counts the days down, never below one while the erasure is on its way" do
      travel 10.days + 1.minute
      get account_deletion_path
      expect(response.body).to include("Sua conta será apagada em 20 dias.")

      travel 21.days
      get account_deletion_path
      expect(response.body).to include("Sua conta será apagada em 1 dia.")
    end

    it "takes the request back, leaving the account as if it had never been marked" do
      delete account_deletion_path

      expect(response).to redirect_to(root_path)
      expect(user.reload.deletion_requested_at).to be_nil
      expect(User.due_for_erasure).to be_empty
      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Pronto, sua conta continua aqui.")
    end

    it "lets the export be asked for, returning to the pending screen" do
      expect {
        post exports_path, headers: { "Referer" => account_deletion_url }
      }.to change(Export, :count).by(1)

      expect(response).to redirect_to(account_deletion_url)
    end

    it "lets a finished package be downloaded" do
      export = create(:export, user:, status: :completed, expires_at: 1.day.from_now)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get export_download_path(export)

      expect(response).to have_http_status(:found)
      expect(response.location).not_to include(account_deletion_path)
    end

    it "lets the person sign out" do
      delete session_path

      expect(response).to redirect_to(login_path)
    end

    it "erases the account right away in the background, through the same job as the window's end" do
      expect {
        post account_deletion_erasure_path
      }.to have_enqueued_job(EraseAccountJob).with(user)

      expect(response).to redirect_to(login_path)
      expect(flash[:analytics_reset]).to be(true)
      follow_redirect!
      expect(response.body).to include("Sua conta e todas as suas memórias estão sendo apagadas.")
    end

    it "asks before erasing right away" do
      get account_deletion_path

      expect(response.body).to include("data-turbo-confirm=\"Apagar sua conta agora?")
    end
  end

  describe "without a deletion requested" do
    before { sign_in_via_google }

    it "has no pending screen, sending the person to their profile" do
      get account_deletion_path

      expect(response).to redirect_to(profile_path)
    end

    it "never erases right away without the typed confirmation first" do
      expect {
        post account_deletion_erasure_path
      }.not_to have_enqueued_job(EraseAccountJob)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Digite APAGAR para apagar a conta.")
      expect(user.reload).not_to be_pending_deletion
    end

    it "erases right away from the confirmation, with the word, through the same job as the window's end" do
      expect {
        post account_deletion_erasure_path, params: { confirmation: " apagar " }
      }.to have_enqueued_job(EraseAccountJob).with(user)

      expect(user.reload).to be_pending_deletion
      expect(response).to redirect_to(login_path)
      follow_redirect!
      expect(response.body).to include("Sua conta e todas as suas memórias estão sendo apagadas.")
    end

    it "offers both ways on the confirmation: waiting out the window, first, or erasing right away" do
      get new_account_deletion_path

      expect(response.body).to include("Apagar daqui a 30 dias", "Apagar agora")
      expect(response.body).to include(%(formaction="#{account_deletion_erasure_path}"))
      expect(response.body.index("Apagar daqui a 30 dias")).to be < response.body.index("Apagar agora")
    end
  end

  describe "the way in, from the profile" do
    before { sign_in_via_google }

    it "is a link to the confirmation, never a button that deletes" do
      get profile_path

      expect(response.body).to include(%(href="#{new_account_deletion_path}"), "30 dias depois do pedido")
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
