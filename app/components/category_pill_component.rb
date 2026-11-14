# A memory's category as the prototype's pill: the name on the category's pale tone, in its darker
# text tone. Used where there is room for the name (the detail screen); the timeline's cards show
# only the color, as a dot, so the category doesn't take space with text there.
class CategoryPillComponent < ViewComponent::Base
  def initialize(category:)
    @category = category
  end

  # The pill's colors, inline: they come from the category's palette entry, which Tailwind can't
  # know at build time.
  def style
    "background: #{@category.palette[:pill]}; color: #{@category.palette[:text]}"
  end
end
