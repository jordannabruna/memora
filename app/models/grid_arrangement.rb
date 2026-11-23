# How an album's photos fill its grid under one of the album's layouts: how many columns the grid
# has, and how many columns and rows each photo takes, in the order the photos already are.
#
# A layout is an arrangement, never coordinates: nothing about where a photo sits is stored beyond
# the layout's name (Album#layout), which is what keeps dragging, scaling and stacking out of the
# product. So every layout has to behave with any number of photos — one, two, thirty — and each
# says here what it does when the photos don't fill its pattern exactly. The grids always close as
# a rectangle: no hole is ever left beside a photo or at the end of the last row.
class GridArrangement
  # One photo's place: how many columns and rows it spans in a grid whose rows are as tall as a
  # column is wide. A strip has no rows to span — its photos keep their own proportion
  # (aspect_ratio, width over height) instead.
  Tile = Data.define(:photo, :columns, :rows, :aspect_ratio) do
    def initialize(photo:, columns: 1, rows: 1, aspect_ratio: nil) = super
  end

  # How far a strip lets a photo's proportion go: a tall phone photo shows whole down to 3:4 and is
  # cropped past that, so it doesn't run several screens long; a panorama shows whole up to 3:1.
  STRIP_ASPECT_RATIOS = (3/4r)..3r
  # A strip photo whose proportion isn't known yet (its file still being analyzed).
  STRIP_DEFAULT_ASPECT_RATIO = 4/3r

  attr_reader :layout

  # layout is one of Album's layouts; photos are the album's, in their order (loaded only when the
  # tiles are asked for).
  def initialize(layout, photos)
    @layout = layout.to_s
    @photos = photos
  end

  # How many columns the grid has.
  def columns
    case layout
    when "two_columns" then 2
    when "highlight_mosaic" then 3
    when "single_strip" then 1
    else raise ArgumentError, "unknown layout #{layout.inspect}"
    end
  end

  # The proportion a photo keeps under this layout: its own in the strip (within
  # STRIP_ASPECT_RATIOS), nil in the grids, where its cell decides. Also what redraws one photo's
  # tile on its own, once its derivative is ready (MediaController#show).
  def aspect_ratio_for(photo)
    (photo.aspect_ratio || STRIP_DEFAULT_ASPECT_RATIO).clamp(STRIP_ASPECT_RATIOS) if layout == "single_strip"
  end

  # Each photo's place, in order.
  def tiles
    case layout
    when "two_columns" then two_columns
    when "highlight_mosaic" then highlight_mosaic
    when "single_strip" then single_strip
    else raise ArgumentError, "unknown layout #{layout.inspect}"
    end
  end

  private

  def photos
    @photos.to_a
  end

  # Square photos side by side, two per row. An odd one left at the end takes the whole last row,
  # wide, instead of leaving a hole beside it — and so does a single photo.
  def two_columns
    tiles = photos.map { |photo| Tile.new(photo:) }
    tiles[-1] = tiles[-1].with(columns: 2) if tiles.size.odd?
    tiles
  end

  # The first photo large, two columns by two rows, with two small ones stacked beside it, then
  # rows of three small squares. What doesn't fill the last row stretches across it: one photo
  # takes the whole row, two share it as a wide one and a square. Below three photos there is
  # nothing to stack beside the large one: with two, the second stands beside it, tall; alone, the
  # first takes the whole width.
  def highlight_mosaic
    first, *rest = photos.map { |photo| Tile.new(photo:) }
    return [] unless first
    return [ first.with(columns: 3, rows: 2) ] if rest.empty?
    return [ first.with(columns: 2, rows: 2), rest.first.with(rows: 2) ] if rest.size == 1

    beside, rows = rest.first(2), rest.drop(2)
    [ first.with(columns: 2, rows: 2), *beside, *close_last_row(rows, columns: 3) ]
  end

  # One photo per row, each across the whole width in its own proportion (within
  # STRIP_ASPECT_RATIOS), so nothing is cropped into a square.
  def single_strip
    photos.map { |photo| Tile.new(photo:, aspect_ratio: aspect_ratio_for(photo)) }
  end

  # Stretches what is left over in the last row of single squares so it fills the row: the first
  # leftover takes the columns the missing photos would have taken.
  def close_last_row(tiles, columns:)
    leftover = tiles.size % columns
    return tiles if leftover.zero?

    first_leftover = tiles.size - leftover
    tiles.each_with_index.map do |tile, index|
      index == first_leftover ? tile.with(columns: columns - leftover + 1) : tile
    end
  end
end
