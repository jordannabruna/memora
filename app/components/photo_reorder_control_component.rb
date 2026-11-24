# What tapping a photo does in the album editor's grid, where the order is changed by selecting and
# swapping. With no photo selected, a tap selects this one; on the selected photo, a tap lets it go;
# on any other photo, a tap swaps the two. A plain link or form covering the whole photo — the
# largest touch target the tile has, and it works without JavaScript. No drag and no pointer events.
class PhotoReorderControlComponent < ViewComponent::Base
  # selected is the photo picked to be moved, or nil while none is.
  def initialize(memory:, photo:, selected: nil)
    @memory = memory
    @photo = photo
    @selected = selected
  end

  # What a tap does here: :select (no photo selected yet), :release (this is the selected photo)
  # or :swap (another photo is selected).
  def action
    if @selected.nil? then :select
    elsif @selected == @photo then :release
    else :swap
    end
  end

  # The editor with this photo selected.
  def select_path
    edit_memory_album_path(@memory, selected: @photo.id)
  end

  # The editor with nothing selected.
  def release_path
    edit_memory_album_path(@memory)
  end

  # Where the swap is sent: the selected photo's position.
  def swap_path
    memory_media_position_path(@memory, @selected)
  end
end
