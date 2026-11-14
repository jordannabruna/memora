require "rails_helper"

RSpec.describe "Categories", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }

  describe "DELETE /categories/:id" do
    it "redirects to the login screen when signed out" do
      category = create(:category)

      delete category_path(category)

      expect(response).to redirect_to(login_path)
      expect(Category.exists?(category.id)).to be(true)
    end

    it "deletes the category and keeps its memories, without a category" do
      sign_in_via_google
      category = create(:category, user:)
      memory = create(:memory, user:, category:)

      delete category_path(category), as: :turbo_stream

      expect(Category.exists?(category.id)).to be(false)
      expect(memory.reload.category).to be_nil
      expect(response.body).to include(%(action="remove" target="chip_category_#{category.id}"))
      expect(response.body).to include(%(action="remove" target="category-manage"))
    end

    it "keeps the edit section while other categories remain" do
      sign_in_via_google
      category = create(:category, user:)
      create(:category, user:)

      delete category_path(category), as: :turbo_stream

      expect(response.body).not_to include(%(target="category-manage"))
    end

    it "answers 404 for another person's category, which stays" do
      sign_in_via_google
      other = create(:category)

      delete category_path(other), as: :turbo_stream

      expect(response).to have_http_status(:not_found)
      expect(Category.exists?(other.id)).to be(true)
    end
  end
end
