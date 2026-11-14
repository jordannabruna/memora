# What the timeline shows when a search finds nothing. Kept apart from EmptyTimelineComponent on
# purpose: someone with a hundred memories who mistyped a word must not be invited to create their
# first one. It repeats the term that found nothing, hints at accents (the search requires them),
# and offers the way back to the full timeline.
class EmptySearchComponent < ViewComponent::Base
  # query is the term exactly as searched, shown back to the person.
  def initialize(query:)
    @query = query
  end
end
