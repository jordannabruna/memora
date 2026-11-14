# View helpers for the memory screens.
module MemoriesHelper
  # The prototype's placeholder gradients, in its own order.
  HERO_GRADIENTS = [
    "linear-gradient(135deg,#E8A83C 0%,#C97B2E 100%)",
    "linear-gradient(135deg,#FAE8E4 0%,#E0897A 100%)",
    "linear-gradient(135deg,#DCE9DE 0%,#6E957A 100%)",
    "linear-gradient(135deg,#F3ECD9 0%,#D9C9A8 100%)",
    "linear-gradient(135deg,#F0C4BB 0%,#C96050 100%)",
    "linear-gradient(135deg,#E8DCC4 0%,#A85E18 100%)"
  ].freeze

  # The background of the detail screen's hero while the memory has no cover photo. Picked by
  # id so the same memory always gets the same gradient.
  def memory_hero_gradient(memory)
    HERO_GRADIENTS[memory.id % HERO_GRADIENTS.size]
  end

  # The timeline's periods: memories grouped by the month they happened in, keyed by the first
  # day of that month. Keeps the order the memories came in, so a chronological list gives
  # chronological groups.
  def memories_by_month(memories)
    memories.group_by { |memory| memory.happened_on.beginning_of_month }
  end

  # The DOM id of a month's section in the timeline. A later page that continues the same month
  # appends its cards to "<id>-memories", the section's list.
  def timeline_month_id(month)
    "month-#{month.strftime("%Y-%m")}"
  end

  # The URL of the timeline's next page, keeping every other parameter of the current one — so
  # during a search (and, later, a filter) the next page is the next page of the narrowed result.
  def timeline_next_page_url(page)
    "#{request.path}?#{request.query_parameters.merge("page" => page.next_page).to_query}"
  end

  # The period filter's summary: "jul 2026 – set 2026", "desde jul 2026" or "até set 2026", or nil
  # when no period is applied.
  def timeline_period_label(filter)
    from = l(filter.from, format: :month_short) if filter.from
    to = l(filter.to, format: :month_short) if filter.to

    if from && to
      from == to ? from : "#{from} – #{to}"
    elsif from
      "desde #{from}"
    elsif to
      "até #{to}"
    end
  end

  # How the timeline greets the person: by first name when Google gave one, plainly otherwise.
  def timeline_greeting(user)
    first_name = user.name.to_s.split.first
    first_name ? "Olá, #{first_name}." : "Olá."
  end
end
