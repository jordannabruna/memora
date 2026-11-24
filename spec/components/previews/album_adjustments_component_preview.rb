class AlbumAdjustmentsComponentPreview < ViewComponent::Preview
  # The album editor's sliders, at the album's saved values. At neutral there is nothing to restore.
  # @param brightness number
  # @param contrast number
  # @param saturation number
  def default(brightness: 0, contrast: 0, saturation: 0)
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    album = memory.build_album(brightness: brightness.to_i, contrast: contrast.to_i, saturation: saturation.to_i)
    render(AlbumAdjustmentsComponent.new(album:, memory:))
  end

  # An album already adjusted: the values signed, and the way back to the photos as uploaded.
  def adjusted
    default(brightness: 25, contrast: -10, saturation: 40)
  end

  # An album with a preset applied: its chip marked, the sliders at its values.
  # @param preset select { choices: [black_and_white, sepia, vivid, soft] }
  def with_preset(preset: "sepia")
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    album = memory.build_album.tap { |built| built.apply_preset(preset) }
    render(AlbumAdjustmentsComponent.new(album:, memory:))
  end
end
