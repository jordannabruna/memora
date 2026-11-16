require "rails_helper"

RSpec.describe ExportStatusComponent, type: :component do
  it "offers to generate the package when there is no export yet" do
    render_inline(described_class.new(export: nil))

    expect(page).to have_css("#export_status[aria-live='polite']")
    expect(page).to have_button("Gerar pacote")
  end

  it "shows the progress once the job knows the total" do
    render_inline(described_class.new(export: build_stubbed(:export, status: :processing, memories_total: 3, memories_done: 1, updated_at: Time.current)))

    expect(page).to have_css("[role='status']", text: "Preparando seu pacote…")
    expect(page).to have_text("1 de 3 memórias")
    expect(page).to have_no_button
  end

  it "shows a stalled export as a failure, with a way to try again" do
    render_inline(described_class.new(export: build_stubbed(:export, status: :processing, updated_at: 1.hour.ago)))

    expect(page).to have_css("[role='alert']", text: "Não foi possível gerar o pacote.")
    expect(page).to have_button("Tentar de novo")
  end
end
