# The album editor's photos, laid out as the album's layout places them, and the way to change
# their order: tap the photo to move, then tap where it should go, and the two swap places
# (Media#swap_with). Selecting and swapping rather than dragging was decided in sc-226 — the same
# problem solved with a click and no pointer events.
#
# With a photo selected the whole screen changes mode: everything but the photos dims under a
# scrim, and a panel at the bottom says what a tap does now and offers to take the photo to the
# start or the end of the album instead — swapping fits adjusting one or two photos, an end fits
# promoting the best of thirty. Cancelar, the scrim and the selected photo itself all leave the
# mode, for whoever tapped by mistake.
#
# The selection lives in the URL (?selected=, AlbumsController#edit), so it survives a reload and
# everything works as plain links and forms, without JavaScript.
class PhotoReorderComponent < ViewComponent::Base
  # selected is the photo picked to be moved, or nil while none is.
  def initialize(memory:, selected: nil)
    @memory = memory
    @photos = memory.album.media
    @selected = selected
  end

  # Whether there is an order to change at all: a lone photo has nowhere to go.
  def reorderable?
    @photos.size > 1
  end

  # Whether a photo is selected — the editor's selection mode.
  def selecting?
    reorderable? && !@selected.nil?
  end

  # The selected photo's number, as the panel announces it.
  def selected_number
    @selected.position
  end

  # Whether the selected photo already is the first, with no start to move to.
  def at_start?
    @photos.first == @selected
  end

  # Whether the selected photo already is the last, with no end to move to.
  def at_end?
    @photos.last == @selected
  end

  # Leaving selection mode: the editor with nothing selected.
  def cancel_path
    edit_memory_album_path(@memory)
  end

  # Where the selected photo's moves are sent.
  def position_path
    memory_media_position_path(@memory, @selected)
  end
end
