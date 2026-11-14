class EmptyFilterComponentPreview < ViewComponent::Preview
  def default
    render(EmptyFilterComponent.new(clear_url: "/"))
  end
end
