# The timeline, creating, editing and deleting a memory, and the detail screen the person comes back to. Every query
# starts from Current.user.memories, so another user's memory raises RecordNotFound and answers
# 404 — never 403, which would confirm that the id exists.
class MemoriesController < ApplicationController
  before_action :set_categories, only: %i[new create edit update]
  before_action :set_memory, only: %i[edit update destroy]

  # The timeline, the signed-in home: the person's memories, most recent happening first, a page at
  # a time, each with its cover already loaded so the grid costs no query per card. The full screen
  # shows every page up to the one in the URL; the next ones arrive as Turbo Streams appended to
  # it, so the screen never reloads and the scroll position stays where it was.
  #
  # A search term, a category and a period in the URL narrow the timeline (TimelineFilter), and
  # the pages follow the narrowed list. Living in the URL, the result survives a reload and back
  # returns to it.
  def index
    @filter = TimelineFilter.new(Current.user, params)
    memories = @filter.memories

    respond_to do |format|
      format.html do
        @page = TimelinePage.new(memories, page: params[:page], from_start: true)
        @memories_count = Current.user.memories.count
        @results_count = memories.count if @filter.applied?
        @categories = Current.user.categories.alphabetically if @memories_count.positive?
        report_search
        report_filter
      end
      # Only for "load more", which always asks for a page. Turbo follows the redirect of a form
      # (deleting a memory lands here) still accepting Turbo Streams, and that landing must be the
      # full timeline, not a page appended to a screen that isn't there.
      if params[:page].present?
        format.turbo_stream do
          @page = TimelinePage.new(memories, page: params[:page])
        end
      end
    end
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
  # files, already-generated variants and stickers in the same load, so the grid costs no query
  # per photo.
  #
  # Reports memory_revisited, the signal that the product keeps its promise: coming back, not
  # creating. Landing here from the app's own redirects — right after saving the memory or adding
  # photos, which always carry a flash message — is the same visit continuing, not a return. So is
  # the page asking for itself to bring in the cover still being prepared (a Turbo Frame request).
  def show
    @memory = Current.user.memories.includes(album: [ *Album::GRID_PRELOAD, { cover: Media::FILE_PRELOAD } ])
      .find(params[:id])

    Analytics.capture(Current.user, "memory_revisited") if flash.empty? && !turbo_frame_request?
  end

  # The same form as creation, filled with the memory: a wrong date, a title typed in a hurry, a
  # location left blank. Below it, the choice of cover among the photos already in the album.
  def edit
  end

  # Saves the corrections and goes back to the detail screen. The notice also keeps this landing
  # from counting as a revisit.
  def update
    if @memory.update(memory_params)
      redirect_to @memory, notice: "Memória atualizada."
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Deletes the memory for real, not an archive: its album, photos and their files go with it
  # (each file purged from the bucket in the background), so nothing is left billed that no screen
  # can reach. Confirmed on the detail screen first, naming what will be lost.
  def destroy
    @memory.destroy!
    redirect_to root_path, notice: "Memória apagada.", status: :see_other
  end

  private

  # Reports search_performed when a search lands on its first page: what is measured is how often
  # people search, never what they typed, so the term doesn't go to PostHog. Loading more of the
  # same result (a later page, or a reload that brings them all back) is the same search, not a
  # new one.
  def report_search
    Analytics.capture(Current.user, "search_performed") if @filter.searching? && params[:page].blank?
  end

  # Reports filter_applied the same way, on a filtered result's first page, with which kinds of
  # filter were combined — never which category or months.
  def report_filter
    return unless @filter.filtering? && params[:page].blank?

    Analytics.capture(Current.user, "filter_applied", filters: @filter.applied_filters)
  end

  # The memory being edited or deleted, from the person's own: another person's memory answers 404.
  def set_memory
    @memory = Current.user.memories.find(params[:id])
  end

  # The attributes the memory form is allowed to set, creating or editing. category_id is checked against the
  # person's own categories by the model; new_category_* creates one on the spot.
  def memory_params
    params.expect(memory: %i[title description happened_on location category_id new_category_name new_category_color])
  end

  # The person's categories, for the form's category picker.
  def set_categories
    @categories = Current.user.categories.alphabetically
  end
end
