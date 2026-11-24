class StickerSlotsComponentPreview < ViewComponent::Preview
  # One photo's five slots as touch targets in the album editor's sticker mode: a "+" on each empty
  # slot, the sticker already there on the others, and the chosen slot ringed.
  # @param chosen select { choices: [none, top_left, top_right, center, bottom_left, bottom_right] }
  def default(chosen: "none")
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    album = memory.build_album
    photo = album.media.build(id: 1, position: 1)
    photo.stickers.build(id: 1, catalog_key: "heart", position: "top_right")
    photo.stickers.build(id: 2, catalog_key: "sun", position: "bottom_left")
    mode = StickerMode.new(album:, target: "photos", photo:, position: (chosen unless chosen == "none"))

    render_with_template(locals: { memory:, mode:, photo: })
  end
end
