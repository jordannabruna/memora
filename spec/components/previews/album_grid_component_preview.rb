class AlbumGridComponentPreview < ViewComponent::Preview
  # Two square photos per row; an odd one at the end takes the whole row.
  # @param count number
  def two_columns(count: 5)
    render(AlbumGridComponent.new(memory: memory(:two_columns, count)))
  end

  # The first photo large with two beside it, then rows of three; leftovers stretch across the
  # last row.
  # @param count number
  def highlight_mosaic(count: 8)
    render(AlbumGridComponent.new(memory: memory(:highlight_mosaic, count)))
  end

  # One photo per row, each in its own proportion.
  # @param count number
  def single_strip(count: 3)
    render(AlbumGridComponent.new(memory: memory(:single_strip, count)))
  end

  # The detail screen's grid, with a delete button on each photo.
  def deletable
    render(AlbumGridComponent.new(memory: memory(:two_columns, 4), deletable: true))
  end

  # Stickers on the photos, at their tiles' slots, and on the album itself, at the grid's corners
  # and center. Switch the layout: each photo's stickers go along with it.
  # @param layout select { choices: [two_columns, highlight_mosaic, single_strip] }
  def with_stickers(layout: "highlight_mosaic")
    memory = memory(layout, 5)
    photos = memory.album.media
    photos[0].stickers.build(id: 1, catalog_key: "heart", position: "top_left")
    photos[0].stickers.build(id: 2, catalog_key: "star", position: "bottom_right")
    photos[1].stickers.build(id: 3, catalog_key: "sun", position: "center")
    photos[3].stickers.build(id: 4, catalog_key: "leaf", position: "top_right")
    memory.album.own_stickers.build(id: 5, catalog_key: "sparkles", position: "top_right")
    memory.album.own_stickers.build(id: 6, catalog_key: "camera", position: "bottom_left")

    render(AlbumGridComponent.new(memory:, deletable: true))
  end

  private

  # An album of photos still being prepared, which is enough to show where each one sits.
  def memory(layout, count)
    Memory.new(id: 1, title: "Viagem a Pirenópolis").tap do |memory|
      album = memory.build_album(layout:)
      count.to_i.times { |index| album.media.build(id: index + 1, position: index + 1) }
    end
  end
end
