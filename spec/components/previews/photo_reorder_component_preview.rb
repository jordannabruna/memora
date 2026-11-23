class PhotoReorderComponentPreview < ViewComponent::Preview
  # The album editor's photos with nothing selected: each photo is tapped to be selected.
  # @param layout select { choices: [two_columns, highlight_mosaic, single_strip] }
  # @param count number
  def default(layout: "two_columns", count: 5)
    render(PhotoReorderComponent.new(memory: memory(layout, count)))
  end

  # Selection mode: the selected photo marked, the others swap with it, the rest of the screen
  # dimmed and the panel at the bottom with the moves to either end and the way out.
  # @param layout select { choices: [two_columns, highlight_mosaic, single_strip] }
  # @param count number
  # @param selected number
  def selecting(layout: "highlight_mosaic", count: 8, selected: 3)
    memory = memory(layout, count)
    render(PhotoReorderComponent.new(memory:, selected: memory.album.media[selected.to_i - 1]))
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
