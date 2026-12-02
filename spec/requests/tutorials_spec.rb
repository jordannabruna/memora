require "rails_helper"

RSpec.describe "Tutorials", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  describe "signing in" do
    it "takes a new account to the tutorial" do
      sign_in_via_google

      expect(response).to redirect_to(tutorial_path)
    end

    it "takes an account that has seen it where it was going, as before" do
      create(:user, google_uid: "108234567890123456789")

      sign_in_via_google

      expect(response).to redirect_to(root_url)
    end
  end

  describe "GET /tutorial" do
    it "redirects to the login screen when signed out" do
      get tutorial_path

      expect(response).to redirect_to(login_path)
    end

    it "has the four steps in the page, the first one visible, and a way to skip" do
      sign_in_via_google

      get tutorial_path

      doc = Nokogiri::HTML(response.body)
      steps = doc.css("[data-tutorial-target=slide]")
      expect(steps.map { _1.at_css("h2").text.squish }).to eq(
        [ "Cada memória é um momento", "Guarde as fotos dela", "Monte o álbum do seu jeito", "Reviva quando quiser" ]
      )
      expect(steps.map { _1["hidden"].nil? }).to eq([ true, false, false, false ])
      expect(doc.at_css("form[action='#{tutorial_completion_path}'] button").text).to eq("Pular")
    end

    it "ends by creating the first memory for someone who has none" do
      sign_in_via_google

      get tutorial_path

      finish = Nokogiri::HTML(response.body).at_css("[data-tutorial-target=finish]")
      expect(finish.at_css("button").text).to eq("Criar minha primeira memória")
      expect(finish.at_css("input[name=next]")["value"]).to eq("new_memory")
    end

    it "ends back on the timeline for someone seeing it again" do
      sign_in_via_google
      create(:memory, user:)

      get tutorial_path

      finish = Nokogiri::HTML(response.body).at_css("[data-tutorial-target=finish]")
      expect(finish.at_css("button").text).to eq("Ir para minhas memórias")
      expect(finish.at_css("input[name=next]")).to be_nil
    end

    it "sends an account waiting out its deletion window to the pending screen" do
      sign_in_via_google
      user.request_deletion!

      get tutorial_path

      expect(response).to redirect_to(account_deletion_path)
    end
  end

  describe "POST /tutorial/completion" do
    before { allow(Analytics).to receive(:capture) }

    it "records the tutorial as seen and takes the person to create their first memory" do
      sign_in_via_google

      post tutorial_completion_path, params: { next: "new_memory" }

      expect(response).to have_http_status(:see_other)
      expect(response).to redirect_to(new_memory_path)
      expect(user.reload).to be_tutorial_seen
      expect(Analytics).to have_received(:capture).with(user, "tutorial_finished", skipped: false)
    end

    it "records a skip the same way, and goes to the timeline" do
      sign_in_via_google

      post tutorial_completion_path, params: { skipped: 1 }

      expect(response).to redirect_to(root_path)
      expect(user.reload).to be_tutorial_seen
      expect(Analytics).to have_received(:capture).with(user, "tutorial_finished", skipped: true)
    end

    it "says on which step the tutorial was skipped" do
      sign_in_via_google

      post tutorial_completion_path, params: { skipped: 1, step: 3 }

      expect(Analytics).to have_received(:capture).with(user, "tutorial_finished", skipped: true, step: 3)
    end

    it "leaves out a step the tutorial doesn't have" do
      sign_in_via_google

      post tutorial_completion_path, params: { skipped: 1, step: 9 }

      expect(Analytics).to have_received(:capture).with(user, "tutorial_finished", skipped: true)
    end

    it "goes to the timeline for anything else asked as the next page" do
      sign_in_via_google

      post tutorial_completion_path, params: { next: "https://example.com" }

      expect(response).to redirect_to(root_path)
    end

    it "doesn't send to the tutorial again on the next sign-in" do
      sign_in_via_google
      post tutorial_completion_path, params: { skipped: 1 }
      delete session_path

      sign_in_via_google

      expect(response).to redirect_to(root_url)
    end

    it "redirects to the login screen when signed out" do
      post tutorial_completion_path

      expect(response).to redirect_to(login_path)
    end
  end
end
