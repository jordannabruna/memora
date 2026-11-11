class MemoryCardComponentPreview < ViewComponent::Preview
  # A memory whose album has no cover yet: the placeholder gradient takes its place.
  def without_cover
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis", happened_on: Date.new(2026, 7, 12),
      location: "Pirenópolis, GO", description: "Fim de semana com as amigas, cachoeira e doce de leite.")

    render(MemoryCardComponent.new(memory:))
  end

  # A long title and no place or description, to check wrapping in a 2-column grid.
  def long_title
    memory = Memory.new(id: 2, title: "Um título bem comprido para caber em duas linhas no celular",
      happened_on: Date.new(2026, 9, 3))

    render(MemoryCardComponent.new(memory:))
  end
end
