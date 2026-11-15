class FavoriteButtonComponentPreview < ViewComponent::Preview
  # A memory that isn't a favorite yet: the outlined star, over a dark background like the cover.
  def not_favorite
    render_with_template(locals: { memory: Memory.new(id: 1, title: "Show no parque", favorite: false) })
  end

  # A favorite: the filled star.
  def favorite
    render_with_template(template: "favorite_button_component_preview/not_favorite",
      locals: { memory: Memory.new(id: 1, title: "Show no parque", favorite: true) })
  end
end
