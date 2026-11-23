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

  private

  # An album of photos still being prepared, which is enough to show where each one sits.
  def memory(layout, count)
    Memory.new(id: 1, title: "Viagem a Pirenópolis").tap do |memory|
      album = memory.build_album(layout:)
      count.to_i.times { |index| album.media.build(id: index + 1, position: index + 1) }
    end
  end
end
