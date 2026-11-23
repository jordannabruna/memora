require "rails_helper"

RSpec.describe GridArrangement do
  # Stands in for a Media: the arrangement only reads a photo's proportion.
  def photo(aspect_ratio = nil)
    Struct.new(:aspect_ratio).new(aspect_ratio)
  end

  def photos(count)
    Array.new(count) { photo }
  end

  # Each tile as [columns, rows], to read the shape of the grid at a glance.
  def shape(layout, count)
    described_class.new(layout, photos(count)).tiles.map { |tile| [ tile.columns, tile.rows ] }
  end

  # How many cells the tiles take, which a grid that closes as a rectangle fills exactly.
  def cells(layout, count)
    shape(layout, count).sum { |columns, rows| columns * rows }
  end

  it "keeps the photos in the order they already are" do
    album = photos(5)

    %w[two_columns highlight_mosaic single_strip].each do |layout|
      expect(described_class.new(layout, album).tiles.map(&:photo)).to eq(album)
    end
  end

  it "places nothing in an empty album" do
    %w[two_columns highlight_mosaic single_strip].each do |layout|
      expect(described_class.new(layout, []).tiles).to be_empty
    end
  end

  describe "two columns" do
    it "puts square photos side by side, two per row" do
      expect(described_class.new(:two_columns, []).columns).to eq(2)
      expect(shape(:two_columns, 4)).to eq([ [ 1, 1 ] ] * 4)
    end

    it "lets an odd photo at the end take the whole last row, and a single photo too" do
      expect(shape(:two_columns, 3)).to eq([ [ 1, 1 ], [ 1, 1 ], [ 2, 1 ] ])
      expect(shape(:two_columns, 1)).to eq([ [ 2, 1 ] ])
    end
  end

  describe "the mosaic with a highlight" do
    it "makes the first photo large, two small ones beside it, then rows of three" do
      expect(described_class.new(:highlight_mosaic, []).columns).to eq(3)
      expect(shape(:highlight_mosaic, 6)).to eq([ [ 2, 2 ], [ 1, 1 ], [ 1, 1 ], [ 1, 1 ], [ 1, 1 ], [ 1, 1 ] ])
    end

    it "stretches what doesn't fill the last row across it" do
      expect(shape(:highlight_mosaic, 4).last).to eq([ 3, 1 ])
      expect(shape(:highlight_mosaic, 5).last(2)).to eq([ [ 2, 1 ], [ 1, 1 ] ])
    end

    it "puts the second photo beside the large one, tall, when there are only two" do
      expect(shape(:highlight_mosaic, 2)).to eq([ [ 2, 2 ], [ 1, 2 ] ])
    end

    it "lets a single photo take the whole width" do
      expect(shape(:highlight_mosaic, 1)).to eq([ [ 3, 2 ] ])
    end
  end

  it "never leaves a hole, with any number of photos, in either grid" do
    (1..30).each do |count|
      expect(cells(:two_columns, count) % 2).to eq(0), "two columns with #{count} photos"
      expect(cells(:highlight_mosaic, count) % 3).to eq(0), "mosaic with #{count} photos"
    end
  end

  describe "the strip" do
    it "puts one photo per row, across the width, in its own proportion" do
      expect(described_class.new(:single_strip, []).columns).to eq(1)
      tiles = described_class.new(:single_strip, [ photo(3/2r), photo(1r) ]).tiles

      expect(tiles.map(&:aspect_ratio)).to eq([ 3/2r, 1r ])
    end

    it "crops a photo taller than 3:4 or wider than 3:1, so none runs screens long" do
      tiles = described_class.new(:single_strip, [ photo(9/16r), photo(5r) ]).tiles

      expect(tiles.map(&:aspect_ratio)).to eq([ 3/4r, 3r ])
    end

    it "gives a photo still being analyzed a landscape proportion" do
      expect(described_class.new(:single_strip, photos(1)).tiles.first.aspect_ratio).to eq(4/3r)
    end

    it "is the only layout where a photo keeps its own proportion" do
      landscape = photo(3/2r)

      expect(described_class.new(:single_strip, []).aspect_ratio_for(landscape)).to eq(3/2r)
      expect(described_class.new(:two_columns, []).aspect_ratio_for(landscape)).to be_nil
      expect(described_class.new(:highlight_mosaic, []).aspect_ratio_for(landscape)).to be_nil
    end
  end
end
