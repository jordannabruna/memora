class PhotoTileComponentPreview < ViewComponent::Preview
  # A photo whose derivative hasn't been generated yet.
  def preparing
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    render(PhotoTileComponent.new(media: Media.new(id: 1, position: 1), memory:))
  end
end
