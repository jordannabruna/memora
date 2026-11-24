# The catalog offered for the slot chosen in the album editor's sticker mode (StickerMode). A tap
# on a sticker sticks it there at once; on a slot that already has one, it swaps it, and the
# sticker there can also be removed. Nothing asks for confirmation — nothing about the photo
# changes, and every step is undone with another tap.
#
# Each sticker is a button well larger than its drawing, five to a row on a phone.
class StickerPickerComponent < ViewComponent::Base
  def initialize(memory:, mode:)
    @memory = memory
    @mode = mode
    @current = mode.chosen_sticker
  end

  # The catalog, in its order.
  def entries
    StickerCatalog.entries
  end

  # The sticker already at the slot, if any.
  attr_reader :current

  # Whether the entry is the sticker already at the slot.
  def current?(entry)
    current&.catalog_key == entry.key
  end

  # What the panel says it is choosing for.
  def heading
    current ? "Trocar ou remover" : "Escolha um adesivo"
  end

  # Which slot, and what is at it.
  def subheading
    place = helpers.sticker_slot_name(@mode.photo, @mode.position)
    current ? "#{current.catalog_entry.label} no #{place}" : "Para o #{place}"
  end

  # Where a tap on the entry is sent: sticking it at the slot, or swapping the sticker there.
  def form_for(entry)
    if current
      { url: memory_album_sticker_path(@memory, current), method: :patch, params: { sticker: { catalog_key: entry.key } } }
    else
      sticker = { catalog_key: entry.key, position: @mode.position, media_id: @mode.photo&.id }.compact
      { url: memory_album_stickers_path(@memory), method: :post, params: { sticker: } }
    end
  end

  # Where the sticker at the slot is removed.
  def remove_path
    memory_album_sticker_path(@memory, current)
  end

  # Closing the catalog: sticker mode with no slot chosen.
  def back_path
    edit_memory_album_path(@memory, @mode.to_params)
  end
end
