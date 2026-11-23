class LayoutPickerComponentPreview < ViewComponent::Preview
  # The album editor's choice of layout, with the album's current one marked.
  # @param layout select { choices: [two_columns, highlight_mosaic, single_strip] }
  def default(layout: "two_columns")
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    render(LayoutPickerComponent.new(album: memory.build_album(layout:), memory:))
  end
end
