# One memory in the timeline: the prototype's vertical card, with the cover photo on top as what
# the person recognizes first, then the category's color, date, place, title and the start of the
# description. The
# whole card is the link to the memory's detail screen, except the favorite star over the cover.
class MemoryCardComponent < ViewComponent::Base
  def initialize(memory:)
    @memory = memory
  end

  # The cover's derivative, or nil while the album is empty or the background job hasn't
  # generated it yet. Always the derivative, never the original — the original carries the EXIF
  # geolocation. Reads the cover the timeline already eager-loaded, so it costs no query.
  def cover
    @memory.album&.cover&.thumbnail
  end

  # The placeholder shown in the cover's place: the same gradient as the memory's detail screen,
  # so the card and the screen it opens read as the same memory.
  def placeholder_style
    "background: #{helpers.memory_hero_gradient(@memory)}"
  end

  # The line above the title: when it happened and, if given, where.
  def meta
    [ l(@memory.happened_on, format: :short_with_year), @memory.location.presence ].compact.join(" · ")
  end
end
