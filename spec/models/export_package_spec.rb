require "rails_helper"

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
    all_entries.except("index.json", "index.html")
  end

  def index_json
    JSON.parse(all_entries.fetch("index.json"))
  end

  def index_html
    Nokogiri::HTML(all_entries.fetch("index.html").force_encoding("UTF-8"))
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

  describe "index.html" do
    it "shows each memory with its texts and its photos, by their path inside the package" do
      memory = create(:memory, user:, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12),
        description: "Cachoeiras.", location: "Pirenópolis, GO")
      photo(memory)
      create(:memory, user:, title: "Só um texto", happened_on: Date.new(2026, 8, 1))

      described_class.new(user).write(path)

      html = index_html
      expect(html.at_css("h1").text).to eq("Minhas memórias")
      expect(html.css("article h2").map(&:text)).to eq([ "Viagem a Pirenópolis", "Só um texto" ])
      expect(html.text).to include("12 jul 2026", "Pirenópolis, GO", "Cachoeiras.", "Memória sem fotos.", ExportIndex::NOTE)
      expect(html.text).to include("Extraia o arquivo .zip inteiro antes de abrir esta página")

      src = html.at_css("article img")["src"]
      expect(src).to eq("2026-07-12%20Viagem%20a%20Piren%C3%B3polis/1%20photo.jpg")
      expect(entries).to have_key(CGI.unescape(src.gsub("+", "%2B")))
    end

    it "stands on its own: nothing loaded from or linking to outside the package" do
      photo(create(:memory, user:))

      described_class.new(user).write(path)

      html = index_html
      urls = html.css("[src], [href]").map { |node| node["src"] || node["href"] }
      expect(urls).to all(satisfy { |url| URI.parse(url).relative? && !url.start_with?("/") })
      expect(html.css("script, link")).to be_empty
    end

    it "escapes what the person wrote" do
      create(:memory, user:, title: "<script>alert(1)</script>")

      described_class.new(user).write(path)

      expect(index_html.css("script")).to be_empty
      expect(index_html.at_css("article h2").text).to eq("<script>alert(1)</script>")
    end
  end
end
