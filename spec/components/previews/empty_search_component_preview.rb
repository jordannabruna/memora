class EmptySearchComponentPreview < ViewComponent::Preview
  def default
    render(EmptySearchComponent.new(query: "ferias"))
  end

  # A long term must wrap inside the 375px column instead of pushing it sideways.
  def long_term
    render(EmptySearchComponent.new(query: "aquela viagem de carro pela serra com a família inteira"))
  end
end
