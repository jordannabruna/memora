class PhotoUploadComponentPreview < ViewComponent::Preview
  def default
    render(PhotoUploadComponent.new(memory: Memory.new(id: 1)))
  end
end
