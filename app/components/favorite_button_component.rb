# The star that marks a memory as a favorite, over its cover on the timeline card and on the detail
# screen. A toggle button (aria-pressed) that posts to create the favorite or deletes it; the
# answer swaps just this button (favorites/toggle), so nothing else on the page moves. A 36px glass
# square, like the detail screen's other buttons over the photo, inside a 44px touch target.
class FavoriteButtonComponent < ViewComponent::Base
  def initialize(memory:)
    @memory = memory
  end

  # The element the Turbo Stream replaces.
  def id
    dom_id(@memory, :favorite)
  end

  # Whether the memory is a favorite now.
  def favorite?
    @memory.favorite?
  end

  # Unmarking deletes the favorite; marking creates it.
  def http_method
    favorite? ? :delete : :post
  end

  # What a screen reader announces, together with the pressed state.
  def label
    "Favoritar #{@memory.title}"
  end
end
