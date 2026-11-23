require "rails_helper"

RSpec.describe StickerCatalog do
  let(:images_dir) { Rails.root.join("app/assets/images/stickers") }

  it "has an image in the asset pipeline for every sticker" do
    described_class.entries.each do |entry|
      expect(Rails.application.assets.load_path.find(entry.asset_path)).to be_present, "no image for #{entry.key}"
    end
  end

  it "has every image as a well-formed SVG, which the server can composite as well as the browser show" do
    described_class.entries.each do |entry|
      svg = Nokogiri::XML(images_dir.join("#{entry.key}.svg").read, &:strict)

      expect(svg.root.name).to eq("svg")
      expect(svg.root["viewBox"]).to eq("0 0 128 128")
    end
  end

  it "has no image left outside the catalog" do
    expect(images_dir.glob("*.svg").map { |path| path.basename(".svg").to_s }).to match_array(described_class.keys)
  end

  it "has a label in Portuguese for every sticker" do
    described_class.entries.each do |entry|
      expect(I18n.exists?("sticker_catalog.#{entry.key}", :"pt-BR")).to be(true), "no label for #{entry.key}"
    end
    expect(described_class.fetch("paper_plane").label).to eq("Avião de papel")
  end

  it "doesn't know a key it doesn't have" do
    expect { described_class.fetch("unicorn") }.to raise_error(KeyError)
  end
end
