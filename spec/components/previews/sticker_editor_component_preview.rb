class StickerEditorComponentPreview < ViewComponent::Preview
  # Sticker mode on the photos: every photo's five slots as targets, the album's own stickers faded,
  # the rest of the screen dimmed and the panel at the bottom.
  # @param layout select { choices: [two_columns, highlight_mosaic, single_strip] }
  def on_the_photos(layout: "two_columns")
    album = album(layout)
    render(StickerEditorComponent.new(memory: album.memory, mode: StickerMode.new(album:, target: "photos")))
  end

  # Sticker mode on the album: its corners and center as targets, the photos' stickers faded.
  # @param layout select { choices: [two_columns, highlight_mosaic, single_strip] }
  def on_the_album(layout: "two_columns")
    album = album(layout)
    render(StickerEditorComponent.new(memory: album.memory, mode: StickerMode.new(album:, target: "album")))
  end

  # A slot chosen: its catalog in the panel, the scrim closing it.
  def slot_chosen
    album = album("two_columns")
    mode = StickerMode.new(album:, target: "photos", photo: album.media.second, position: "center")
    render(StickerEditorComponent.new(memory: album.memory, mode:))
  end

  # A sticker refused — the slot taken from another tab — with the reason over the panel.
  def refused
    album = album("two_columns")
    mode = StickerMode.new(album:, target: "photos", photo: album.media.first, position: "top_right")
    render(StickerEditorComponent.new(memory: album.memory, mode:, error: "Esse lugar já tem um adesivo"))
  end

  private

  # An album of four photos still being prepared, some of them with stickers, and one sticker of
  # its own.
  def album(layout)
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    memory.build_album(layout:).tap do |album|
      photos = Array.new(4) { |index| album.media.build(id: index + 1, position: index + 1) }
      photos[0].stickers.build(id: 1, catalog_key: "heart", position: "top_right")
      photos[2].stickers.build(id: 2, catalog_key: "sun", position: "center")
      album.own_stickers.build(id: 3, catalog_key: "sparkles", position: "bottom_left")
    end
  end
end
