# An album's photos laid out in its grid — two columns, the mosaic with a highlight, or the strip —
# as GridArrangement places them. Shown on the memory's detail screen, where each photo also has a
# way to delete it, and on the album editor, where the grid shows what the chosen layout looks like
# and each photo is tapped to change the order (PhotoReorderControlComponent).
#
# Stickers are composited here, over the photos: each photo's at the slots of its own tile, and the
# album's own at the corners and center of the whole grid (StickerLayerComponent). In the editor's
# sticker mode those slots become touch targets instead (StickerSlotsComponent).
#
# The grid's rows are as tall as a column is wide, measured on the grid's own width (a container
# query), so a photo spanning two columns and two rows is a perfect square and every row closes
# flush, on any screen.
class AlbumGridComponent < ViewComponent::Base
  # The grid's columns and the height of its rows, per number of columns. Written out in full so
  # Tailwind finds them; 6px is the gap between photos (gap-1.5).
  GRIDS = {
    1 => "grid-cols-1",
    2 => "grid-cols-2 auto-rows-[calc((100cqw_-_6px)/2)]",
    3 => "grid-cols-3 auto-rows-[calc((100cqw_-_12px)/3)]"
  }.freeze
  COLUMN_SPANS = { 1 => "col-span-1", 2 => "col-span-2", 3 => "col-span-3" }.freeze
  ROW_SPANS = { 1 => "row-span-1", 2 => "row-span-2" }.freeze

  # deletable puts the delete button on each photo (the detail screen); the editor leaves it out.
  # reorderable puts the editor's reordering control on each photo instead, selected being the photo
  # picked to be moved, if any. sticker_mode (a StickerMode) turns the slots of the photos, or of
  # the album, into touch targets.
  def initialize(memory:, deletable: false, reorderable: false, selected: nil, sticker_mode: nil)
    @memory = memory
    @arrangement = memory.album.arrangement
    @deletable = deletable
    @reorderable = reorderable
    @selected = selected
    @sticker_mode = sticker_mode
  end

  # The classes that make the list a grid of this layout.
  def grid_classes
    GRIDS.fetch(@arrangement.columns)
  end

  # Where one photo sits in a grid: its spans. A strip photo has none; its tile carries its own
  # proportion (PhotoTileComponent), so it can change once the photo is ready.
  def tile_classes(tile)
    return if tile.aspect_ratio

    [ COLUMN_SPANS.fetch(tile.columns), ROW_SPANS.fetch(tile.rows) ].join(" ")
  end

  # What goes over a photo's tile: its stickers, or its slots while sticker mode decorates the photos.
  # Faded while it decorates the album, where they are shown but not edited.
  def photo_stickers(photo)
    if @sticker_mode&.photos?
      StickerSlotsComponent.new(memory: @memory, mode: @sticker_mode, photo:)
    else
      StickerLayerComponent.new(stickers: photo.stickers, faded: @sticker_mode&.album?)
    end
  end

  # What goes over the whole grid: the album's own stickers, or their slots while sticker mode
  # decorates the album. Faded while it decorates the photos, where they are shown but not edited.
  def album_stickers
    if @sticker_mode&.album?
      StickerSlotsComponent.new(memory: @memory, mode: @sticker_mode)
    else
      StickerLayerComponent.new(stickers: @memory.album.own_stickers, scale: :album, faded: @sticker_mode&.photos?)
    end
  end
end
