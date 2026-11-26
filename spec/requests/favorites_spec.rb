require "rails_helper"

RSpec.describe "Favorites", type: :request do
  before { sign_in_via_google }

  let(:user) { User.find_by!(google_uid: "108234567890123456789") }
  let(:memory) { create(:memory, user:, favorite: false) }

  it "marks a memory as a favorite, swapping the star and floating a toast" do
    post memory_favorite_path(memory), as: :turbo_stream

    expect(memory.reload).to be_favorite
    expect(response.body).to include(%(target="#{ActionView::RecordIdentifier.dom_id(memory, :favorite)}"))
    expect(response.body).to include(%(action="append" target="toasts"), "Adicionada às favoritas.")
  end

  it "takes a memory out of the favorites, saying so in a toast" do
    memory.update!(favorite: true)

    delete memory_favorite_path(memory), as: :turbo_stream

    expect(memory.reload).not_to be_favorite
    expect(response.body).to include("Removida das favoritas.")
  end

  it "goes back with the same message as a notice without Turbo" do
    post memory_favorite_path(memory)

    expect(response).to redirect_to(memory_path(memory))
    expect(flash[:notice]).to eq("Adicionada às favoritas.")
  end

  it "answers 404 for another person's memory" do
    post memory_favorite_path(create(:memory, favorite: false)), as: :turbo_stream

    expect(response).to have_http_status(:not_found)
  end
end
