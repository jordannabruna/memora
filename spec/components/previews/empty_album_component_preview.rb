class EmptyAlbumComponentPreview < ViewComponent::Preview
  def default
    render(EmptyAlbumComponent.new)
  end

  def with_action
    render(EmptyAlbumComponent.new) do |component|
      component.with_action do
        tag.button("Adicionar fotos", type: "button", class: "btn btn-primary w-full")
      end
    end
  end
end
