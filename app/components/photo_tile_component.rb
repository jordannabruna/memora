# One photo in an album's grid. It shows the photo's derivative once the background job has
# generated it; until then, a "being prepared" placeholder that asks the server for this same
# tile again every few seconds and swaps itself for the photo when it is ready. The tile never
# links to a derivative that doesn't exist yet — that would make the web process generate it.
class PhotoTileComponent < ViewComponent::Base
  def initialize(media:, memory:)
    @media = media
    @memory = memory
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
