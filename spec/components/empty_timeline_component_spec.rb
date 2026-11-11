require "rails_helper"

RSpec.describe EmptyTimelineComponent, type: :component do
  it "welcomes the person and points to creating the first memory" do
    render_inline(described_class.new)

    expect(page).to have_text("Sua primeira memória começa aqui.")
    expect(page).to have_link("Criar primeira memória", href: "/memories/new")
  end
end
