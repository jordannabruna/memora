# The five slots of one photo, or of the album itself, as touch targets in the album editor's
# sticker mode (StickerMode). An empty slot is a "+" that opens the catalog for it; a sticker
# already there opens the way to swap or remove it; the slot chosen is marked, and tapping it again
# lets it go. Plain links to the editor with the slot in the URL, so it works without JavaScript.
#
# Each target is a circle at the slot StickerLayerComponent draws the sticker in, at least 44px
# wide and a quarter larger than the drawing: a target the size of a small sticker is impossible to
# hit with a finger, and the symptom is believing removal is broken. Circles, because a corner and
# the center of a small tile only fit side by side when the parts of the square outside the circle
# don't take taps.
class StickerSlotsComponent < ViewComponent::Base
  # The slots in reading order, for screen readers and keyboards: the center between the top and
  # the bottom corners.
  ORDER = %w[top_left top_right center bottom_left bottom_right].freeze

  # photo is the photo whose slots these are, or nil for the album's own.
  def initialize(memory:, mode:, photo: nil)
    @memory = memory
    @mode = mode
    @photo = photo
    @stickers = mode.stickers_on(photo).index_by(&:position)
  end

  # The layer holding the targets, measured like the stickers' own (StickerLayerComponent). Taps
  # between the targets fall through it.
  def layer_classes
    "#{StickerLayerComponent::LAYER} #{StickerLayerComponent::SCALES.fetch(scale)}"
  end

  # Each slot, in order, with the sticker at it, if any.
  def slots
    ORDER.map { |position| [ position, @stickers[position] ] }
  end

  # Whether the slot is the one chosen, its catalog open.
  def chosen?(position)
    @mode.chosen?(@photo, position)
  end

  # Where a tap on the slot goes: the editor with the slot chosen, or with no slot chosen when it
  # already was.
  def path(position)
    edit_memory_album_path(@memory, chosen?(position) ? @mode.to_params : @mode.params_for(@photo, position))
  end

  # The classes of the slot's target: a circle at the slot, ringed when chosen.
  def target_classes(position)
    [
      StickerLayerComponent.slot_classes(scale, position),
      "pointer-events-auto rounded-full outline-none focus-visible:ring-[3px] focus-visible:ring-white",
      ("bg-primary/35 ring-[3px] ring-inset ring-primary" if chosen?(position))
    ].compact.join(" ")
  end

  # Whether these are a photo's slots or the album's own, which sit and measure differently.
  def scale
    @photo ? :photo : :album
  end

  # What a screen reader hears on the slot's target.
  def label(position, sticker)
    place = helpers.sticker_slot_name(@photo, position)
    return "#{sticker.catalog_entry.label} no #{place}. Trocar ou remover" if sticker

    "Colar adesivo no #{place}"
  end
end
