# The stickers stuck on one photo, or on the album itself, drawn over it at their slots. This is
# where a sticker is composited: at render time, over the derivative, never in the file — so the
# photo under it is always the one uploaded, and removing the sticker gives it back untouched
# (docs/kickoff.md §7).
#
# A slot is a place relative to what holds the sticker — a corner or the center of the photo's tile,
# or of the album's grid — never a point on the screen, so changing the layout or the order moves
# the photo and its stickers go along, always inside it. Sizes follow the holder too: the layer is
# a size container and a sticker is a share of its shorter side, within a floor and a ceiling, so it
# reads on the mosaic's small tiles without swallowing the strip's wide ones.
class StickerLayerComponent < ViewComponent::Base
  # The layer: a size container over the whole of what holds the stickers, for the sizes below to
  # measure. It never takes a tap — whatever is under it (the photo's controls) still works.
  LAYER = "absolute inset-0 pointer-events-none [container-type:size]".freeze

  # How big a sticker is drawn (--sticker) and the slot around it (--slot), which is also the touch
  # target in the editor's sticker mode (StickerSlotsComponent): a quarter larger than the drawing,
  # and never under 44px. A photo's sticker is 28% of the tile's shorter side, between 28px (the
  # mosaic's small tiles) and 72px (the strip). The album's own are a share of the grid's width,
  # 44px to 64px, large enough to read as the album's rather than one more on a photo.
  SCALES = {
    photo: "[--sticker:clamp(28px,28cqmin,72px)] [--slot:max(44px,calc(var(--sticker)*1.25))]",
    album: "[--sticker:clamp(44px,16cqw,64px)] [--slot:max(44px,calc(var(--sticker)*1.25))]"
  }.freeze

  # Where each slot sits in its holder. On a photo, flush with the tile's corners, the sticker
  # centered in it, all inside the tile. The album's corner slots stand out past the grid's edge,
  # their sticker at the outer corner, so it breaks the frame — on the album, not on the corner
  # photo, which clips its own stickers to its tile. 12px, within the screens' 16px gutter.
  SLOT = "absolute w-(--slot) h-(--slot) flex".freeze
  CENTER = "top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 items-center justify-center".freeze
  POSITIONS = {
    photo: {
      "top_left" => "top-0 left-0 items-center justify-center",
      "top_right" => "top-0 right-0 items-center justify-center",
      "bottom_left" => "bottom-0 left-0 items-center justify-center",
      "bottom_right" => "bottom-0 right-0 items-center justify-center",
      "center" => CENTER
    },
    album: {
      "top_left" => "-top-3 -left-3 items-start justify-start",
      "top_right" => "-top-3 -right-3 items-start justify-end",
      "bottom_left" => "-bottom-3 -left-3 items-end justify-start",
      "bottom_right" => "-bottom-3 -right-3 items-end justify-end",
      "center" => CENTER
    }
  }.freeze

  # The sticker's drawing, at its size.
  IMAGE = "w-(--sticker) h-(--sticker) max-w-none select-none".freeze

  # stickers are a photo's (scale :photo) or the album's own (scale :album). faded dims them, for
  # the editor's sticker mode, where what isn't being decorated — the album's own stickers while
  # the photos are, and the other way round — is shown but not edited.
  def initialize(stickers:, scale: :photo, faded: false)
    @stickers = stickers
    @scale = scale
    @faded = faded
  end

  # Nothing to draw over a holder without stickers, not even the layer.
  def render?
    @stickers.any?
  end

  # The layer's classes, at the holder's scale.
  def layer_classes
    [ LAYER, SCALES.fetch(@scale), ("opacity-40" if @faded) ].compact.join(" ")
  end

  # The classes placing a slot at position, on a photo or on the album (scale).
  def self.slot_classes(scale, position)
    "#{SLOT} #{POSITIONS.fetch(scale).fetch(position)}"
  end

  # The classes placing one sticker at its slot.
  def slot_classes(sticker)
    self.class.slot_classes(@scale, sticker.position)
  end

  # The stickers, each with its image and label from the catalog.
  def stickers
    @stickers.map { |sticker| [ sticker, sticker.catalog_entry ] }
  end
end
