require "rails_helper"

RSpec.describe MemoryCardComponent, type: :component do
  let(:memory) { create(:memory, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12), location: "Pirenópolis, GO") }

  it "links to the memory and shows its date, place, title and description" do
    render_inline(described_class.new(memory:))

    link = page.find("a[href='/memories/#{memory.id}']")
    expect(link).to have_text("12 jul 2026 · Pirenópolis, GO")
    expect(link).to have_css("h3", text: "Viagem a Pirenópolis")
    expect(link).to have_text("Fim de semana com as amigas.")
  end

  it "leaves the place out of the date line when there is none" do
    memory.update!(location: nil)

    render_inline(described_class.new(memory:))

    expect(page).to have_text("12 jul 2026")
    expect(page).to have_no_text("·")
  end

  it "shows a placeholder in place of the cover while the album is empty" do
    render_inline(described_class.new(memory:))

    expect(page).to have_no_css("img")
    expect(page).to have_css("div[style*='linear-gradient']")
  end

  it "keeps the placeholder while the cover's derivative is being generated" do
    create(:media, album: memory.album)

    render_inline(described_class.new(memory: Memory.with_cover.find(memory.id)))

    expect(page).to have_no_css("img")
  end

  it "shows the cover's derivative, never the original, once it exists" do
    create(:media, album: memory.album).file.variant(:grid).processed

    render_inline(described_class.new(memory: Memory.with_cover.find(memory.id)))

    expect(page.find("img")[:src]).to include("/rails/active_storage/representations/")
    expect(page).to have_no_css("div[style*='linear-gradient']")
  end
end
