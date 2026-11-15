# Choosing which of a memory's photos is its cover — how the memory presents itself on the
# timeline. A resource of its own under the photo, rather than a custom action on media. Reached
# through Current.user.memories, so another person's memory or photo answers 404.
class CoversController < ApplicationController
  # Makes the photo the cover. On the edit screen the cover picker is swapped in place, so
  # whatever is being typed in the memory's form stays put; without Turbo, back to that screen.
  def create
    @memory = Current.user.memories.find(params[:memory_id])
    @memory.album.choose_cover(@memory.album.media.find(params[:media_id]))

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to edit_memory_path(@memory) }
    end
  end
end
