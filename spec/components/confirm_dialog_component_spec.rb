require "rails_helper"

RSpec.describe ConfirmDialogComponent, type: :component do
  it "renders a closed native dialog wired to the confirm controller" do
    render_inline(described_class.new)

    expect(page).to have_css("dialog#confirm-dialog[data-controller='confirm']:not([open])", visible: :all)
    expect(page).to have_css("dialog [data-confirm-target='message']", visible: :all)
  end

  it "has the destructive answer plain and red, and the safe one highlighted" do
    render_inline(described_class.new)

    expect(page).to have_css("button.text-error[data-confirm-target='accept']", text: "Confirmar", visible: :all)
    expect(page).to have_css("button.bg-primary[data-confirm-target='cancel']", text: "Cancelar", visible: :all)
  end
end
