# One photo in an album's grid. It shows the photo's derivative once the background job has
# generated it; until then, a "being prepared" placeholder that asks the server for this same
# tile again every few seconds and swaps itself for the photo when it is ready. The tile never
# links to a derivative that doesn't exist yet — that would make the web process generate it.
#
# When the album's adjustment has just changed, the photo already has a derivative of an earlier
# look (Media#thumbnail): the tile goes on showing it, with a discreet mark that the new look is
# on its way, and keeps asking for itself the same way until the new one is there.
#
# Whatever it shows, an image that fails to load doesn't leave the tile broken: it asks for itself
# again a few times, waiting longer each time (RETRY).
#
# A photo whose file libvips couldn't open (Media#unprocessable?) will never have a derivative: the
# tile says so, and stops asking, rather than showing "Preparando foto…" forever.
class PhotoTileComponent < ViewComponent::Base
  # How often a tile that is still waiting asks for itself again, in milliseconds. A tile showing
  # the earlier look asks less often than the placeholder: it already has a photo on screen, and
  # every request competes for the server's little CPU with the job generating the new look.
  REFRESH_DELAYS = { placeholder: 3000, earlier_look: 5000 }.freeze

  # How many times a waiting tile asks for itself before it gives up: about five minutes of the
  # placeholder's delay. Past that, something other than a slow queue is wrong, and a tile that
  # kept asking would only spend the server's CPU; reloading the page starts it over.
  MAX_REFRESHES = 100

  # How a tile whose image fails to load recovers on its own, instead of staying broken until the
  # page is reloaded: it asks for itself again after the first delay, in milliseconds, doubling it
  # on each attempt, up to the maximum — about 15 seconds in all, enough for a file still on its
  # way to storage. A tile done asking keeps only this.
  RETRY = { delay: 1000, max: 4 }.freeze

  # The image's events the frame-refresh controller follows to retry a failed one.
  RETRY_ACTIONS = "error->frame-refresh#retry load->frame-refresh#loaded".freeze

  # aspect_ratio, when given, is the proportion the tile keeps (a photo in the album's strip);
  # without it the tile fills the grid cell it is in.
  def initialize(media:, memory:, aspect_ratio: nil)
    @media = media
    @memory = memory
    @aspect_ratio = aspect_ratio
  end

  # What the tile shows, decided once per render: the image, if the photo has any derivative yet,
  # and whether it is the one of the album's current adjustment.
  def before_render
    @thumbnail = @media.thumbnail
    @current = @thumbnail.present? && @media.derivative_ready?
    @failed = @thumbnail.nil? && @media.unprocessable?
  end

  # The tile's own proportion, as CSS, when it keeps one. Redrawn with the tile, so it becomes the
  # photo's real proportion once its file has been analyzed.
  def style
    "aspect-ratio: #{@aspect_ratio.numerator} / #{@aspect_ratio.denominator}" if @aspect_ratio
  end

  # Where a tile still waiting asks for itself again.
  def refresh_path
    memory_media_path(@memory, @media)
  end

  # The frame-refresh controller's values, as data attributes: where the tile asks for itself and
  # how it retries a failed image, plus how often it asks on its own when given a delay — a tile
  # that is only a stand-in. Without one it never asks unless its image fails.
  def refresh_values(delay: nil)
    {
      frame_refresh_src_value: refresh_path, frame_refresh_delay_value: delay,
      frame_refresh_max_refreshes_value: (MAX_REFRESHES if delay),
      frame_refresh_retry_delay_value: RETRY[:delay], frame_refresh_max_retries_value: RETRY[:max]
    }.compact
  end

  # What a screen reader announces in place of the photo.
  def alt
    "Foto #{@media.position} de #{@memory.title}"
  end
end
