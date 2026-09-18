require "rails_helper"

RSpec.describe CardComponent, type: :component do
  it "renders the title and yielded content" do
    render_inline(described_class.new(title: "Nova memória")) { "Corpo do card" }

    expect(page).to have_css("h1", text: "Nova memória")
    expect(page).to have_text("Corpo do card")
  end
end
