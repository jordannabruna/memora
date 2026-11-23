# The album editor: where a memory's album is composed rather than just filled. For now it chooses
# the grid's layout; reordering, adjustments and stickers join it in the stories that follow.
# Reached through Current.user.memories, so another person's album answers 404.
class AlbumsController < ApplicationController
  before_action :set_album

  # The editor, with the album's photos shown in the current layout.
  def edit
  end

  # Saves the chosen layout at once. With Turbo the editor redraws itself in place, picker and grid;
  # without it, back to the editor.
  def update
    if @album.update(album_params)
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to edit_memory_album_path(@memory), status: :see_other }
      end
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_album
    @memory = Current.user.memories.includes(album: { media: Media::FILE_PRELOAD }).find(params[:memory_id])
    @album = @memory.album
  end

  def album_params
    params.expect(album: [ :layout ])
  end
end
