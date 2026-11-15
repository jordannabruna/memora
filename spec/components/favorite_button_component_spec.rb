require "rails_helper"

RSpec.describe FavoriteButtonComponent, type: :component do
  let(:memory) { create(:memory, title: "Show no parque") }

  it "offers to mark a memory that isn't a favorite, as a toggle not pressed" do
    render_inline(described_class.new(memory:))

    expect(page).to have_css("div#favorite_memory_#{memory.id}")
    expect(page).to have_css("form[action='/memories/#{memory.id}/favorite']")
    expect(page).to have_no_css("input[name='_method']", visible: :all)
    expect(page).to have_button("Favoritar Show no parque")
    expect(page).to have_css("button[aria-pressed='false']")
  end

  it "offers to unmark a favorite, as a pressed toggle with a filled star" do
    memory.update!(favorite: true)

    render_inline(described_class.new(memory:))

    expect(page).to have_css("input[name='_method'][value='delete']", visible: :all)
    expect(page).to have_css("button[aria-pressed='true']")
    expect(page).to have_css("svg[fill='#fff']")
  end
end
