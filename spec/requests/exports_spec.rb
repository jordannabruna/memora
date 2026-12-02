require "rails_helper"

RSpec.describe "Exports", type: :request do
  include ActiveJob::TestHelper

  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  describe "POST /exports" do
    it "redirects to the login screen when signed out" do
      post exports_path

      expect(response).to redirect_to(login_path)
      expect(Export.count).to eq(0)
    end

    context "when signed in" do
      before { sign_in_via_google }

      it "records the request, builds nothing in the request and goes back to the profile" do
        expect_any_instance_of(ExportPackage).not_to receive(:write)

        expect { post exports_path }.to have_enqueued_job(GenerateExportJob)

        expect(response).to redirect_to(profile_path)
        expect(response).to have_http_status(:see_other)
        expect(user.exports.sole).to be_requested
      end

      it "doesn't start a second package while one is on its way" do
        2.times { post exports_path }

        expect(user.exports.count).to eq(1)
      end

      it "counts a new request once, saying whether the account waits to be erased" do
        allow(Analytics).to receive(:capture)

        2.times { post exports_path }

        expect(Analytics).to have_received(:capture).with(user, "export_requested", pending_deletion: false).once
      end
    end
  end

  describe "the export block on the profile" do
    before { sign_in_via_google }

    it "offers to generate the package and subscribes to its progress" do
      get profile_path

      expect(response.body).to include("Exportar meus dados", "Gerar pacote")
      expect(response.body).to include("<turbo-cable-stream-source")
    end

    it "shows the progress while the package is being built" do
      create(:export, user:, status: :processing, memories_total: 40, memories_done: 12)

      get profile_path

      expect(response.body).to include("Preparando seu pacote…", "12 de 40 memórias")
      expect(response.body).not_to include("Gerar pacote")
    end

    it "shows a failure, and a way to try again, for a failed or stalled export" do
      export = create(:export, user:, status: :processing)
      export.update_columns(updated_at: 1.hour.ago)

      get profile_path

      expect(response.body).to include("Não foi possível gerar o pacote.", "Tentar de novo")
    end

    it "offers the download once the package is ready" do
      export = create(:export, user:, status: :completed)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get profile_path

      expect(response.body).to include("Seu pacote está pronto.", %(href="#{export_download_path(export)}"))
    end

    it "says for how long the package can be downloaded" do
      export = create(:export, user:, status: :completed, expires_at: 7.days.from_now)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get profile_path

      expect(response.body).to include("Disponível por mais 7 dias.")
    end

    it "explains that the package expired, with a way to ask for a new one" do
      create(:export, user:, status: :completed, expires_at: 1.day.ago)

      get profile_path

      expect(response.body).to include("Seu último pacote expirou.", "Gerar um novo pacote")
      expect(response.body).not_to include("Baixar pacote")
    end
  end

  describe "GET /exports/:id" do
    it "redirects to the login screen when signed out" do
      get export_path(create(:export))

      expect(response).to redirect_to(login_path)
    end

    context "when signed in" do
      before { sign_in_via_google }

      it "answers the export block in the export's current state, for the block to swap itself" do
        export = create(:export, user:, status: :processing)
        export.update!(status: :completed, expires_at: 7.days.from_now)

        get export_path(export)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('<turbo-frame id="export_status"', "Seu pacote está pronto.")
        expect(response.body).not_to include("<html")
      end

      it "responds 404 for another person's export" do
        get export_path(create(:export))

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "GET /exports/:export_id/download" do
    before { sign_in_via_google }

    it "sends the person to a short-lived URL of their package" do
      export = create(:export, user:, status: :completed)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get export_download_path(export)

      expect(response).to have_http_status(:found)
      expect(response.location).to include("memora.zip")
    end

    it "counts the download" do
      allow(Analytics).to receive(:capture)
      export = create(:export, user:, status: :completed)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get export_download_path(export)

      expect(Analytics).to have_received(:capture).with(user, "export_downloaded")
    end

    it "responds 404 for another person's export" do
      export = create(:export, status: :completed)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get export_download_path(export)

      expect(response).to have_http_status(:not_found)
    end

    it "sends an expired package's owner back to the profile, which explains it, instead of the file" do
      export = create(:export, user:, status: :completed, expires_at: 1.minute.ago)
      export.package.attach(io: StringIO.new("zip"), filename: "memora.zip", content_type: "application/zip")

      get export_download_path(export)

      expect(response).to redirect_to(profile_path)
    end

    it "responds 404 for another person's expired export too" do
      export = create(:export, status: :completed, expires_at: 1.minute.ago)

      get export_download_path(export)

      expect(response).to have_http_status(:not_found)
    end

    it "responds 404 while the package isn't ready" do
      export = create(:export, user:, status: :processing)

      get export_download_path(export)

      expect(response).to have_http_status(:not_found)
    end
  end
end
