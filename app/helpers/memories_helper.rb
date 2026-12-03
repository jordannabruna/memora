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

  # The question asked before deleting a memory, naming what will be lost — the memory and how many
  # photos — because a generic "are you sure?" doesn't give the person what they need to decide.
  def memory_deletion_confirmation(memory)
    photos = memory.album.media.size
    what = photos.zero? ? "“#{memory.title}”" : "“#{memory.title}” e #{pluralize(photos, "foto")}"

    "Apagar #{what}? Não será possível recuperar depois."
  end

  # The question asked before deleting one photo, saying when it's the cover and what takes its
  # place.
  def photo_deletion_confirmation(photo)
    question = "Excluir a foto #{photo.position}? Não será possível recuperar depois."
    photo.cover? ? "#{question} Ela é a capa: a próxima foto do álbum passa a ser a capa." : question
  end

  # The picture shown in the confirmation before deleting a photo: its variant, never the original
  # (which carries the EXIF geolocation). Nothing while the variant is still being prepared — the
  # question then goes without a picture rather than waiting for one.
  def photo_deletion_image(photo)
    thumbnail = photo.thumbnail
    url_for(thumbnail) if thumbnail
  end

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
