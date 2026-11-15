# What the timeline shows when the applied filters leave nothing — the product's third empty state.
# Unlike the welcome (no memories yet) and the search's (a term that matched nothing), here there
# are memories and there is a choice of filters; what's missing is a result for that combination.
# So the way out is clearing the filters, never an invitation to create a memory.
class EmptyFilterComponent < ViewComponent::Base
  # clear_url is the timeline with the category and period removed (the search, if any, stays).
  def initialize(clear_url:)
    @clear_url = clear_url
  end
end
