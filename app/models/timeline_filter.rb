# What the timeline is narrowed to: a search term, a category and a period, read from the URL's
# parameters and turned into a single relation of the person's memories. The three compose through
# chainable scopes on Memory, so the controller has no conditionals and the paging goes through the
# combined result. Everything lives in the URL (q, category, from, to), which makes a filtered
# timeline reloadable, shareable and kind to the back button.
#
# Anything it can't use is ignored rather than rejected: a category that isn't the person's, or a
# month that isn't one, just doesn't filter.
class TimelineFilter
  MONTH_FORMAT = "%Y-%m"

  attr_reader :query, :category, :from, :to

  # params are the request's parameters. from/to are months ("2026-07"); given backwards, they are
  # swapped, since the person clearly meant the period between them.
  def initialize(user, params)
    @user = user
    @query = params[:q].to_s.strip
    @category = user.categories.find_by(id: params[:category]) if params[:category].present?
    @from = parse_month(params[:from])
    @to = parse_month(params[:to])
    @from, @to = @to, @from if @from && @to && @from > @to
  end

  # The person's memories that pass every applied filter at once — one query, however many are
  # combined.
  def memories
    @user.memories
      .matching(query)
      .in_category(category)
      .happened_between(from&.beginning_of_month, to&.end_of_month)
  end

  # Whether a search term is applied.
  def searching?
    query.present?
  end

  # Whether a category or a period is applied — the filters proper, as opposed to the search.
  def filtering?
    category.present? || period?
  end

  # Whether either end of the period is set.
  def period?
    from.present? || to.present?
  end

  # Whether anything at all narrows the timeline.
  def applied?
    searching? || filtering?
  end

  # The kinds of filter applied ("category", "period"), for analytics: which combinations people
  # use, never what they picked.
  def applied_filters
    { "category" => category.present?, "period" => period? }.select { |_, applied| applied }.keys
  end

  # The URL parameters of this filter, with changes on top — what a chip or a clear link points
  # to. Blank values are dropped, so the URL only carries what is applied; page is never carried,
  # since any change to the filter starts again from the first page.
  def to_params(**changes)
    {
      q: query, category: category&.id,
      from: from&.strftime(MONTH_FORMAT), to: to&.strftime(MONTH_FORMAT)
    }.merge(changes).compact_blank
  end

  private

  # The first day of the month in "YYYY-MM", or nil for anything else.
  def parse_month(value)
    return unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}\z/)

    Date.strptime(value, MONTH_FORMAT)
  rescue Date::Error
    nil
  end
end
