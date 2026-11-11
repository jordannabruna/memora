# The timeline, creating a memory and the detail screen the person comes back to. Every query
# starts from Current.user.memories, so another user's memory raises RecordNotFound and answers
# 404 — never 403, which would confirm that the id exists.
class MemoriesController < ApplicationController
  # The timeline, the signed-in home: every memory of the person, most recent happening first,
  # each with its cover already loaded so the grid costs no query per card.
  def index
    @memories = Current.user.memories.chronologically.with_cover.load
  end

  # The creation form. The date starts as today so saving takes nothing but a title.
  def new
    @memory = Current.user.memories.new(happened_on: Date.current)
  end

  # Saves the memory and lands on its detail screen, where photos are added later. Reports
  # memory_created on its own event: the gap until the first photo is a product metric.
  def create
    @memory = Current.user.memories.new(memory_params)

    if @memory.save
      Analytics.capture(Current.user, "memory_created")
      redirect_to @memory, notice: "Memória guardada com carinho."
    else
      render :new, status: :unprocessable_content
    end
  end

  # The detail screen: the memory's data and its album, empty or not. Photos come with their
  # files and already-generated variants in the same load, so the grid costs no query per photo.
  #
  # Reports memory_revisited, the signal that the product keeps its promise: coming back, not
  # creating. Landing here from the app's own redirects — right after saving the memory or adding
  # photos, which always carry a flash message — is the same visit continuing, not a return.
  def show
    @memory = Current.user.memories.includes(album: [ { media: Media::FILE_PRELOAD }, { cover: Media::FILE_PRELOAD } ])
      .find(params[:id])

    Analytics.capture(Current.user, "memory_revisited") if flash.empty?
  end

  private

  # The attributes the creation form is allowed to set.
  def memory_params
    params.expect(memory: %i[title description happened_on location])
  end
end
