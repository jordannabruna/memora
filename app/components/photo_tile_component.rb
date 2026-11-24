# One photo in an album's grid. It shows the photo's derivative once the background job has
# generated it; until then, a "being prepared" placeholder that asks the server for this same
# tile again every few seconds and swaps itself for the photo when it is ready. The tile never
# links to a derivative that doesn't exist yet — that would make the web process generate it.
#
# When the album's adjustment has just changed, the photo already has a derivative of an earlier
# look (Media#thumbnail): the tile goes on showing it, with a discreet mark that the new look is
# on its way, and keeps asking for itself the same way until the new one is there.
class PhotoTileComponent < ViewComponent::Base
  # How often a tile that is still waiting asks for itself again, in milliseconds. A tile showing
  # the earlier look asks less often than the placeholder: it already has a photo on screen, and
  # every request competes for the server's little CPU with the job generating the new look.
  REFRESH_DELAYS = { placeholder: 3000, earlier_look: 5000 }.freeze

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

  # What a screen reader announces in place of the photo.
  def alt
    "Foto #{@media.position} de #{@memory.title}"
  end
end
