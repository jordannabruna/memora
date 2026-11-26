require "rails_helper"

RSpec.describe ToastComponent, type: :component do
  it "announces a notice politely, with a way to close it" do
    render_inline(described_class.new(message: "Memória atualizada."))

    expect(page).to have_css("[role='status'][aria-live='polite'][data-controller='toast']", text: "Memória atualizada.")
    expect(page).to have_button("Fechar aviso")
  end

  it "announces an alert right away" do
    render_inline(described_class.new(message: "Não deu certo.", tone: :alert))

    expect(page).to have_css("[role='alert'][aria-live='assertive']", text: "Não deu certo.")
  end

  it "renders nothing for a blank message" do
    render_inline(described_class.new(message: nil))

    expect(page).to have_no_css("[data-controller='toast']")
  end
end
