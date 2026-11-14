require "rails_helper"

RSpec.describe EmptySearchComponent, type: :component do
  it "shows the term that found nothing and offers to clear the search" do
    render_inline(described_class.new(query: "ferias"))

    expect(page).to have_text("Nenhum resultado para “ferias”")
    expect(page).to have_text("Confira os acentos")
    expect(page).to have_link("Limpar busca", href: "/")
  end

  it "doesn't invite the person to create a first memory" do
    render_inline(described_class.new(query: "ferias"))

    expect(page).not_to have_link(href: "/memories/new")
  end
end
