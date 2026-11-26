# Marking a memory as a favorite and unmarking it, from the timeline or the detail screen — never
# through the edit form, since it's a decision of the moment. Reached through
# Current.user.memories, so another person's memory answers 404.
class FavoritesController < ApplicationController
  before_action :set_memory

  # Marks the memory as a favorite.
  def create
    @memory.update!(favorite: true)
    respond_with_button
  end

  # Takes the memory out of the favorites.
  def destroy
    @memory.update!(favorite: false)
    respond_with_button
  end

  private

  # The person's memory, or 404.
  def set_memory
    @memory = Current.user.memories.find(params[:memory_id])
  end

  # With Turbo, swaps only the star that was tapped, so the timeline keeps its scroll position,
  # and floats a toast saying what changed; without it, back to the page the person was on, with
  # the same message.
  def respond_with_button
    @message = @memory.favorite? ? "Adicionada às favoritas." : "Removida das favoritas."

    respond_to do |format|
      format.turbo_stream { render :toggle }
      format.html { redirect_back fallback_location: memory_path(@memory), notice: @message }
    end
  end
end
