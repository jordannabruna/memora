# Moving a photo in its album's order, from the album editor: swapping it with another photo
# (swap_with, that photo's id) or taking it to the start or the end of the album (to=start|end).
# The photo's position is a resource of its own, rather than a custom action on media. Reached
# through Current.user.memories, so another person's memory or photo answers 404 — and so does a
# photo of another album, even through the person's own memory.
class PositionsController < ApplicationController
  include AlbumCuration

  # Moves the photo and goes back to the editor, out of selection mode. The forms ask Turbo for a
  # replace visit, which on the same page morphs it in place and keeps the scroll where the person
  # was (albums/edit); without Turbo, an ordinary redirect. A move can be the album's first curation.
  def update
    memory = Current.user.memories.find(params[:memory_id])
    photo = memory.album.media.find(params[:media_id])

    case params[:to]
    when "start" then photo.move_to_start
    when "end" then photo.move_to_end
    else photo.swap_with(memory.album.media.find(params.expect(:swap_with)))
    end
    report_curation(memory.album, "order")

    redirect_to edit_memory_album_path(memory), status: :see_other
  end
end
