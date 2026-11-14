# One page of the timeline: a slice of the person's memories in chronological order, plus what
# the screen needs to keep going — whether there is a next page and which month the previous page
# stopped in. Takes the scope it pages through, so a search (and the filters still to come in the
# epic) narrows the scope and the paging follows the narrowed result, not the whole list.
class TimelinePage
  # Even, so the two-column grid never ends a full page with a hole.
  PER_PAGE = 24

  attr_reader :number

  # page is the raw parameter: anything missing or below 1 means the first page. from_start
  # includes every page up to this one — what a full load of "?page=3" shows, so reloading or
  # coming back to the timeline brings back everything that had been loaded, not just the last
  # slice.
  def initialize(scope, page:, from_start: false)
    @scope = scope.chronologically
    @number = [ page.to_i, 1 ].max
    @from_start = from_start
  end

  # This page's memories (or, from_start, every page's up to this one), each with its cover and
  # category already loaded.
  def memories
    fetched.first(limit)
  end

  # The number of the page after this one, or nil when this is the end of the list. Known from
  # fetching one memory more than the page shows, so the end never costs a request that comes back
  # empty.
  def next_page
    number + 1 if fetched.size > limit
  end

  # Whether this page comes after another one.
  def continuation?
    number > 1
  end

  # The month of the last memory on the previous page (first day of the month), or nil on the first
  # page. When this page starts in that same month, its memories join the section already on screen
  # instead of opening a second heading for the same month.
  def continued_month
    return unless continuation?

    @continued_month ||= @scope.offset(previous_pages_size - 1).pick(:happened_on)&.beginning_of_month
  end

  private

  def previous_pages_size
    (number - 1) * PER_PAGE
  end

  def offset
    @from_start ? 0 : previous_pages_size
  end

  def limit
    @from_start ? number * PER_PAGE : PER_PAGE
  end

  def fetched
    @fetched ||= @scope.with_cover.includes(:category).offset(offset).limit(limit + 1).to_a
  end
end
