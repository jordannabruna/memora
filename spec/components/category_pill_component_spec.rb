require "rails_helper"

RSpec.describe CategoryPillComponent, type: :component do
  it "shows the name in the category's tones" do
    render_inline(described_class.new(category: build(:category, name: "Viagens", color: "sage")))

    pill = page.find("span", text: "Viagens")
    expect(pill[:style]).to include(Category::COLORS["sage"][:pill])
    expect(pill[:style]).to include(Category::COLORS["sage"][:text])
  end
end
