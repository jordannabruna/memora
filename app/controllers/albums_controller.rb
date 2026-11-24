# The album editor: where a memory's album is composed rather than just filled. It chooses the
# grid's layout, changes the photos' order, adjusts brightness, contrast and saturation and sticks
# stickers (StickersController).
# Reached through Current.user.memories, so another person's album answers 404.
class AlbumsController < ApplicationController
  include AlbumCuration

  before_action :set_album

  # The editor, with the album's photos shown in the current layout. ?selected= names the photo
  # picked to be moved, which puts the editor in selection mode (PhotoReorderComponent); an id that
  # isn't one of the album's photos — deleted meanwhile, or someone else's — is simply ignored.
  # ?stickers= puts it in sticker mode instead (StickerMode).
  def edit
    @selected = @album.media.detect { |photo| photo.id.to_s == params[:selected] } if params[:selected]
    @sticker_mode = StickerMode.from_params(@album, params)
  end

  # Saves the chosen layout at once, or the adjustment once confirmed (its derivatives are then
  # generated in the background, see Album). With Turbo the editor redraws itself in place, picker
  # and grid; without it, back to the editor. A change can be the album's first curation.
  def update
    if @album.update(album_params)
      report_curation(@album, @album.saved_change_to_layout? ? "layout" : "adjustment") if @album.saved_changes?
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to edit_memory_album_path(@memory), status: :see_other }
      end
    else
      # The editor goes on showing what is saved, next to the errors: a refused value only arrives
      # by hand (the controls can't produce one), and the photos have no derivative for it.
      @album.restore_attributes
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_album
    @memory = Current.user.memories.includes(album: Album::GRID_PRELOAD).find(params[:memory_id])
    @album = @memory.album
  end

  def album_params
    params.expect(album: [ :layout, :filter, :brightness, :contrast, :saturation ])
  end
end
