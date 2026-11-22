require "rails_helper"

RSpec.describe ExportStatusComponent, type: :component do
  include ActiveSupport::Testing::TimeHelpers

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

  it "counts the days left to download in whole days, never below one" do
    freeze_time do
      render_inline(described_class.new(export: build_stubbed(:export, status: :completed, expires_at: 6.days.from_now + 1.hour)))
      expect(page).to have_text("Disponível por mais 7 dias.")

      render_inline(described_class.new(export: build_stubbed(:export, status: :completed, expires_at: 2.hours.from_now)))
      expect(page).to have_text("Disponível por mais 1 dia.")
    end
  end

  it "shows an expired package as such, with a way to ask for a new one and no download" do
    render_inline(described_class.new(export: build_stubbed(:export, status: :completed, expires_at: 1.day.ago)))

    expect(page).to have_text("Seu último pacote expirou. Por segurança, cada pacote fica disponível por 7 dias depois de pronto.")
    expect(page).to have_button("Gerar um novo pacote")
    expect(page).to have_no_link("Baixar pacote")
  end

  it "shows a stalled export as a failure, with a way to try again" do
    render_inline(described_class.new(export: build_stubbed(:export, status: :processing, updated_at: 1.hour.ago)))

    expect(page).to have_css("[role='alert']", text: "Não foi possível gerar o pacote.")
    expect(page).to have_button("Tentar de novo")
  end
end
