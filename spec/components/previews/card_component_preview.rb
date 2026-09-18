class CardComponentPreview < ViewComponent::Preview
  def default
    render(CardComponent.new(title: "Nova memória")) do
      "Conteúdo de exemplo para o catálogo do Lookbook."
    end
  end
end
