require "rails_helper"

RSpec.describe "Home", type: :system do
  it "renders the landing page" do
    visit root_path

    expect(page).to have_content("Memora")
  end
end
