# Sticking a sticker of the catalog at one of the fixed slots of a photo or of the album itself,
# swapping it for another one, and removing it — from the album editor's sticker mode. Each is
# saved as it is tapped, with nothing to confirm: nothing about the photo changes (the sticker is a
# record of its own, composited when the photo is shown), so every step is undone with another tap.
#
# Reached through Current.user.memories, so another person's album or sticker answers 404 — and so
# does a photo of another album, even through the person's own memory.
class StickersController < ApplicationController
  include AlbumCuration

  before_action :set_album

  # Sticks the sticker and goes back to sticker mode, ready for the next one. The first sticker an
  # album gets can be its first curation (album_curated). A slot already taken — from another tab,
  # say — is refused with the editor showing the sticker that is there now.
  def create
    sticker = @album.stickers.new(catalog_key: sticker_params[:catalog_key], position: sticker_params[:position],
      media: (@album.media.find(sticker_params[:media_id]) if sticker_params[:media_id].present?))

    if sticker.save
      report_curation(@album, "sticker")
      redirect_back_to_sticker_mode(sticker)
    else
      refuse(sticker)
    end
  rescue ActiveRecord::RecordNotUnique
    # Two requests for the same slot at once: the unique index stops the second.
    sticker.errors.add(:position, :taken)
    refuse(sticker)
  end

  # Swaps the sticker for another one of the catalog, at the same slot.
  def update
    sticker = @album.stickers.find(params[:id])

    if sticker.update(catalog_key: sticker_params[:catalog_key])
      redirect_back_to_sticker_mode(sticker)
    else
      refuse(sticker)
    end
  end

  # Removes the sticker. The photo is exactly as it was, since its file was never touched.
  def destroy
    sticker = @album.stickers.find(params[:id])
    sticker.destroy!

    redirect_back_to_sticker_mode(sticker)
  end

  private

  def set_album
    @memory = Current.user.memories.find(params[:memory_id])
    @album = @memory.album
  end

  def sticker_params
    params.expect(sticker: %i[catalog_key position media_id])
  end

  # The editor in sticker mode for what the sticker is on, with no slot chosen. The forms ask Turbo
  # for a replace visit, which morphs the editor in place and keeps the scroll (albums/edit).
  def redirect_back_to_sticker_mode(sticker)
    redirect_to edit_memory_album_path(@memory, stickers: sticker.on_photo? ? "photos" : "album"), status: :see_other
  end

  # The editor again, as it is now, at the slot the sticker was meant for, saying why it was
  # refused. A refusal only arrives from a stale tab or by hand: the editor offers no other.
  def refuse(sticker)
    @memory = Current.user.memories.includes(album: Album::GRID_PRELOAD).find(@memory.id)
    @album = @memory.album
    @sticker_mode = StickerMode.from_params(@album,
      stickers: sticker.on_photo? ? "photos" : "album", photo: sticker.media_id, slot: sticker.position)
    @sticker_error = sticker.errors.full_messages.to_sentence

    render "albums/edit", status: :unprocessable_content
  end
end
