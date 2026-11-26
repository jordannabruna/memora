require "rails_helper"
require "pdf/reader"

RSpec.describe ExportPdf do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, name: "Jordanna Ribeiro") }

  # The index's entry for a memory, with each photo where ExportPackage would have put it.
  def entry(memory, *photos)
    ExportIndex::Entry.new(memory:, photos:)
  end

  def photo(path, fixture = "photo.jpg", content_type: "image/jpeg")
    blob = ActiveStorage::Blob.create_and_upload!(io: file_fixture(fixture).open, filename: fixture, content_type:)
    ExportIndex::Photo.new(path:, blob:)
  end

  def reader(*entries)
    PDF::Reader.new(StringIO.new(described_class.new(user, ExportIndex.new(entries)).render))
  end

  # The text of every page, with the line breaks Prawn wrapped it in turned back into spaces.
  def text(*entries)
    reader(*entries).pages.map(&:text).join("\n").squish
  end

  it "opens with a cover: the product, whose collection, when it was exported (the person's day) and how much it holds" do
    memory = create(:memory, user:, title: "Viagem a Pirenópolis")

    # 22h in Brasília on the 25th, already the 26th in UTC.
    travel_to Time.utc(2026, 11, 26, 1, 0) do
      cover = reader(entry(memory, photo("a/1 photo.jpg"), photo("a/2 photo.png", "photo.png", content_type: "image/png")))
        .pages.first.text.squish

      expect(cover).to include("Memora", "Jordanna Ribeiro", "Exportado em 25 de novembro de 2026", "1 memória · 2 fotos")
      expect(cover).not_to include("Viagem a Pirenópolis")
    end
  end

  it "has a section per memory, in the index's order, with its texts, accents and all" do
    category = create(:category, user:, name: "Viagens")
    first = create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12),
      location: "Pirenópolis, GO", description: "Cachoeiras e pão de queijo.", category:, favorite: true)
    second = create(:memory, user:, title: "Aniversário da vó", happened_on: Date.new(2026, 9, 3))

    content = text(entry(first), entry(second))

    expect(content).to include("Viagem a Pirenópolis", "12 de julho de 2026", "Pirenópolis, GO", "Favorita",
      "Viagens", "Cachoeiras e pão de queijo.", "Aniversário da vó", "3 de setembro de 2026")
    expect(content.index("Viagem a Pirenópolis")).to be < content.index("Aniversário da vó")
  end

  it "doesn't fail on characters the embedded font doesn't draw, like an emoji" do
    memory = create(:memory, user:, title: "Praia 🏖️ com a turma")

    expect(text(entry(memory))).to include("Praia")
  end

  it "leaves out what the memory doesn't have" do
    memory = create(:memory, user:, title: "Só um texto", happened_on: Date.new(2026, 8, 1), location: nil,
      description: nil, category: nil)

    content = text(entry(memory))

    expect(content).to include("Só um texto", "1 de agosto de 2026", "Memória sem fotos.")
    expect(content).not_to include("Favorita", "Pirenópolis")
  end

  it "carries a long description whole, across pages" do
    paragraph = "Um dia inteiro de cachoeira, conversa e comida boa, que ninguém quer esquecer. " * 12
    description = Array.new(12) { |number| "Parágrafo #{number + 1}. #{paragraph}" }.join("\n\n")
    memory = create(:memory, user:, title: "Férias", description:)

    pdf = reader(entry(memory))

    expect(pdf.page_count).to be > 2
    expect(pdf.pages.map(&:text).join(" ").squish).to include("Parágrafo 1.", "Parágrafo 12.", "ninguém quer esquecer.")
  end

  it "shows each photo in small, with the path of its original inside the package" do
    memory = create(:memory, user:, title: "Show")
    paths = [ "2026-07-12 Show/1 photo.jpg", "2026-07-12 Show/2 photo.png" ]

    pdf = reader(entry(memory, photo(paths[0]), photo(paths[1], "photo.png", content_type: "image/png")))

    expect(pdf.pages.map(&:text).join(" ").squish).to include(*paths)
    expect(images(pdf).map { |image| Array(image.hash[:Filter]) }).to eq([ [ :DCTDecode ] ] * 2)
  end

  # Every image the PDF embeds, across its pages.
  def images(pdf)
    pdf.pages.flat_map { |page| page.xobjects.values }.select { |object| object.hash[:Subtype] == :Image }
  end

  it "stands the thumbnail upright, as the camera recorded it" do
    rotated = Rails.root.join("tmp", "rotated_#{SecureRandom.hex(4)}.jpg").to_s
    Vips::Image.new_from_file(file_fixture("photo.jpg").to_s).mutate { |image| image.set!("orientation", 6) }
      .jpegsave(rotated)
    memory = create(:memory, user:)
    blob = ActiveStorage::Blob.create_and_upload!(io: File.open(rotated), filename: "rotated.jpg", content_type: "image/jpeg")

    image = images(reader(entry(memory, ExportIndex::Photo.new(path: "a/1 rotated.jpg", blob:)))).sole

    expect(image.hash.values_at(:Width, :Height)).to eq([ 48, 64 ])
  ensure
    FileUtils.rm_f(rotated)
  end

  it "shrinks a PNG as large as the upload accepts" do
    memory = create(:memory, user:)

    image = images(reader(entry(memory, photo("a/1 big.png", "over_25_megapixels.png", content_type: "image/png")))).sole

    expect(image.hash.values_at(:Width, :Height).max).to eq(ExportPdf::THUMBNAIL_SIZE)
  end

  it "makes the thumbnail without the original's metadata" do
    memory = create(:memory, user:)

    pdf = reader(entry(memory, photo("a/1 photo.jpg")))

    image = images(pdf).sole
    expect(Vips::Image.new_from_buffer(image.data, "").get_fields).not_to include("exif-data")
  end

  it "puts a placeholder where a photo can't be shrunk, logs it and goes on" do
    memory = create(:memory, user:, title: "Show")
    # A JPEG's first bytes and then nothing a decoder can read: a file damaged in the bucket.
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("\xFF\xD8\xFF\xE0 damaged".b),
      filename: "broken.jpg", content_type: "image/jpeg", identify: false)
    broken = ExportIndex::Photo.new(path: "2026-07-12 Show/1 broken.jpg", blob:)
    allow(Rails.logger).to receive(:warn)

    pdf = reader(entry(memory, broken, photo("2026-07-12 Show/2 photo.jpg")))
    content = pdf.pages.map(&:text).join(" ").squish

    expect(images(pdf).size).to eq(1)
    expect(content).to include("Miniatura indisponível", "2026-07-12 Show/1 broken.jpg", "2026-07-12 Show/2 photo.jpg")
    expect(Rails.logger).to have_received(:warn).with(/thumbnail for blob #{broken.blob.id} failed/)
  end

  it "numbers the pages after the cover" do
    memory = create(:memory, user:)

    pages = reader(entry(memory)).pages

    expect(pages.first.text).not_to include("página")
    expect(pages.last.text).to include("página 2 de 2")
  end

  it "still opens, with its cover, for someone with no memories" do
    pdf = reader

    expect(pdf.page_count).to eq(1)
    expect(pdf.pages.first.text.squish).to include("0 memórias · 0 fotos", "Nenhuma memória guardada ainda.")
  end
end
