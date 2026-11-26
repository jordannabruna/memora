require "rails_helper"
require "pdf/reader"

RSpec.describe ExportPackage do
  let(:user) { create(:user) }
  let(:path) { Rails.root.join("tmp", "export_package_spec_#{SecureRandom.hex(4)}.zip").to_s }

  after { FileUtils.rm_f(path) }

  # Every entry in the package, name => content (nil for a folder).
  def all_entries
    Zip::File.open(path) do |zip|
      zip.entries.to_h { |entry| [ entry.name.dup.force_encoding("UTF-8"), (entry.get_input_stream.read unless entry.directory?) ] }
    end
  end

  # The memories' folders and photos, without the two indexes at the root.
  def entries
    all_entries.except("index.json", "index.pdf")
  end

  def index_json
    JSON.parse(all_entries.fetch("index.json"))
  end

  def index_pdf_text
    PDF::Reader.new(StringIO.new(all_entries.fetch("index.pdf"))).pages.map(&:text).join(" ").squish
  end

  def photo(memory, fixture = "photo.jpg", content_type: "image/jpeg")
    create(:media, album: memory.album, file: Rack::Test::UploadedFile.new(file_fixture(fixture), content_type))
  end

  it "puts each memory in its own folder, named by date and title, in the order they happened" do
    create(:memory, user:, title: "Aniversário da vó", happened_on: Date.new(2026, 9, 3))
    create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12))

    described_class.new(user).write(path)

    expect(entries.keys).to eq([ "2026-07-12 Viagem a Pirenópolis/", "2026-09-03 Aniversário da vó/" ])
  end

  it "flags the names as UTF-8, so unzipping tools read the accents right" do
    create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12))

    described_class.new(user).write(path)

    Zip::File.open(path) { |zip| expect(zip.entries.first.gp_flags & 0x800).not_to be_zero }
  end

  it "carries the original files, byte for byte, numbered in album order — no derivatives" do
    memory = create(:memory, user:, title: "Show", happened_on: Date.new(2026, 7, 12))
    jpg = photo(memory)
    png = photo(memory, "photo.png", content_type: "image/png")
    jpg.file.variant(:grid).processed

    described_class.new(user).write(path)

    expect(entries).to eq(
      "2026-07-12 Show/1 photo.jpg" => jpg.file.download,
      "2026-07-12 Show/2 photo.png" => png.file.download
    )
  end

  it "pads the numbers so the photos sort right past nine" do
    memory = create(:memory, user:, title: "Show", happened_on: Date.new(2026, 7, 12))
    10.times { photo(memory) }

    described_class.new(user).write(path)

    expect(entries.keys.first(2)).to eq([ "2026-07-12 Show/01 photo.jpg", "2026-07-12 Show/02 photo.jpg" ])
    expect(entries.keys.last).to eq("2026-07-12 Show/10 photo.jpg")
  end

  it "tells apart two memories with the same date and title" do
    2.times { create(:memory, user:, title: "Praia", happened_on: Date.new(2026, 1, 5)) }
    create(:memory, user:, title: "Praia", happened_on: Date.new(2026, 1, 5))

    described_class.new(user).write(path)

    expect(entries.keys).to eq([ "2026-01-05 Praia/", "2026-01-05 Praia (2)/", "2026-01-05 Praia (3)/" ])
  end

  it "takes out characters file systems refuse" do
    create(:memory, user:, title: 'Show: "AC/DC" <ao vivo>?', happened_on: Date.new(2026, 1, 5))

    described_class.new(user).write(path)

    expect(entries.keys).to eq([ "2026-01-05 Show AC DC ao vivo/" ])
  end

  it "has only the person's own memories" do
    create(:memory, user:, title: "Minha", happened_on: Date.new(2026, 1, 5))
    create(:memory, title: "De outra pessoa")

    described_class.new(user).write(path)

    expect(entries.keys).to eq([ "2026-01-05 Minha/" ])
  end

  it "reports how many memories are in the package after each one" do
    2.times { create(:memory, user:) }
    progress = []

    described_class.new(user).write(path) { |done| progress << done }

    expect(progress).to eq([ 1, 2 ])
  end

  describe "index.json" do
    it "describes each memory, its category and where its photos are in the package" do
      category = create(:category, user:, name: "Viagens", color: "blush")
      memory = create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12),
        description: "Cachoeiras.", location: "Pirenópolis, GO", category:, favorite: true)
      photo(memory)

      described_class.new(user).write(path)

      expect(index_json).to include("format" => "memora-export", "version" => 1, "note" => ExportIndex::NOTE)
      expect(index_json["memories"]).to eq([ {
        "title" => "Viagem a Pirenópolis",
        "description" => "Cachoeiras.",
        "happened_on" => "2026-07-12",
        "location" => "Pirenópolis, GO",
        "category" => { "name" => "Viagens", "color" => "blush" },
        "favorite" => true,
        "photos" => [ {
          "path" => "2026-07-12 Viagem a Pirenópolis/1 photo.jpg",
          "original_filename" => "photo.jpg",
          "content_type" => "image/jpeg",
          "byte_size" => file_fixture("photo.jpg").size
        } ]
      } ])
      expect(entries).to have_key(index_json.dig("memories", 0, "photos", 0, "path"))
    end

    it "keeps a memory without photos or category" do
      create(:memory, user:, title: "Só um texto", happened_on: Date.new(2026, 7, 12))

      described_class.new(user).write(path)

      expect(index_json["memories"]).to contain_exactly(include("title" => "Só um texto", "category" => nil, "photos" => []))
    end
  end

  describe "index.pdf" do
    it "sits at the root beside index.json, in place of the old index.html" do
      create(:memory, user:)

      described_class.new(user).write(path)

      expect(all_entries.keys).to include("index.json", "index.pdf")
      expect(all_entries.keys).not_to include("index.html")
      expect(all_entries.fetch("index.pdf")).to start_with("%PDF-")
    end

    it "names each photo by the same path index.json gives it, which is where the original is" do
      memory = create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12))
      photo(memory)
      create(:memory, user:, title: "Só um texto", happened_on: Date.new(2026, 8, 1))

      described_class.new(user).write(path)

      photo_path = index_json.dig("memories", 0, "photos", 0, "path")
      expect(entries).to have_key(photo_path)
      expect(index_pdf_text).to include("Viagem a Pirenópolis", photo_path, "Só um texto", "2 memórias · 1 foto")
    end
  end
end
