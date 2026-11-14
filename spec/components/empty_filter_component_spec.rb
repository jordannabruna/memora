require "rails_helper"

RSpec.describe EmptyFilterComponent, type: :component do
  it "offers to clear the filters, not to create a first memory" do
    render_inline(described_class.new(clear_url: "/?q=praia"))

    expect(page).to have_text("Nenhuma memória com esses filtros")
    expect(page).to have_link("Limpar filtros", href: "/?q=praia")
    expect(page).not_to have_link(href: "/memories/new")
  end
end
