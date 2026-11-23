# One photo in an album's grid. It shows the photo's derivative once the background job has
# generated it; until then, a "being prepared" placeholder that asks the server for this same
# tile again every few seconds and swaps itself for the photo when it is ready. The tile never
# links to a derivative that doesn't exist yet — that would make the web process generate it.
class PhotoTileComponent < ViewComponent::Base
  # aspect_ratio, when given, is the proportion the tile keeps (a photo in the album's strip);
  # without it the tile fills the grid cell it is in.
  def initialize(media:, memory:, aspect_ratio: nil)
    @media = media
    @memory = memory
    @aspect_ratio = aspect_ratio
  end

  # The tile's own proportion, as CSS, when it keeps one. Redrawn with the tile, so it becomes the
  # photo's real proportion once its file has been analyzed.
  def style
    "aspect-ratio: #{@aspect_ratio.numerator} / #{@aspect_ratio.denominator}" if @aspect_ratio
  end

  # Where the placeholder asks for this tile again.
  def refresh_path
    memory_media_path(@memory, @media)
  end

  # What a screen reader announces in place of the photo.
  def alt
    "Foto #{@media.position} de #{@memory.title}"
  end
end
