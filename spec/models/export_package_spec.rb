require "rails_helper"

RSpec.describe ExportPackage do
  let(:user) { create(:user) }
  let(:path) { Rails.root.join("tmp", "export_package_spec_#{SecureRandom.hex(4)}.zip").to_s }

  after { FileUtils.rm_f(path) }

  # The package's entries, name => content (nil for a folder).
  def entries
    Zip::File.open(path) do |zip|
      zip.entries.to_h { |entry| [ entry.name.dup.force_encoding("UTF-8"), (entry.get_input_stream.read unless entry.directory?) ] }
    end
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
end
