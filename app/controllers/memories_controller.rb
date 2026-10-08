# Creating a memory and the detail screen the person comes back to. Every query starts from
# Current.user.memories, so another user's memory raises RecordNotFound and answers 404 — never
# 403, which would confirm that the id exists.
class MemoriesController < ApplicationController
  # Everything rendering a photo's variant touches: attachment, blob and its variant records.
  PHOTO_FILES = { file_attachment: { blob: { variant_records: { image_attachment: :blob } } } }.freeze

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
  def show
    @memory = Current.user.memories.includes(album: { media: PHOTO_FILES }).find(params[:id])
  end

  private

  # The attributes the creation form is allowed to set.
  def memory_params
    params.expect(memory: %i[title description happened_on location])
  end
end
