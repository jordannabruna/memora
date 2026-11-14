class CategoryPillComponentPreview < ViewComponent::Preview
  # Every tone of the palette, side by side.
  def palette
    render_with_template(locals: {
      categories: Category::COLORS.keys.map { |color| Category.new(name: color.capitalize, color:) }
    })
  end
end
