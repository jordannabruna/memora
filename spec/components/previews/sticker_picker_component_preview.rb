class StickerPickerComponentPreview < ViewComponent::Preview
  # The catalog for an empty slot: a tap sticks that sticker there.
  def empty_slot
    render_with_template(template: "sticker_picker_component_preview/panel", locals: picker(occupied: false))
  end

  # The catalog for a slot that already has a sticker: a tap swaps it, and it can be removed.
  def occupied_slot
    render_with_template(template: "sticker_picker_component_preview/panel", locals: picker(occupied: true))
  end

  private

  # A photo's bottom-left slot chosen, with a sticker at it or not.
  def picker(occupied:)
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    album = memory.build_album
    photo = album.media.build(id: 3, position: 3)
    photo.stickers.build(id: 1, catalog_key: "flower", position: "bottom_left") if occupied

    { memory:, mode: StickerMode.new(album:, target: "photos", photo:, position: "bottom_left") }
  end
end
