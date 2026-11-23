# Adding photos to a memory's album, showing each one in its grid and removing one. Reached through Current.user.memories, so another user's
# memory answers 404 and nobody can put photos in an album that isn't theirs.
class MediaController < ApplicationController
  # Receives the signed ids the browser got after uploading each file straight to the storage
  # service and hands them to the album, which decides what gets in. Reports first_photo_added
  # on its own event: the gap since memory_created is a product metric.
  def create
    memory = Current.user.memories.find(params[:memory_id])
    result = memory.album.add_media(uploaded_blobs)

    Analytics.capture(Current.user, "first_photo_added") if result.first_photo

    redirect_to memory, flash: {
      notice: (t(".added", count: result.added.size) if result.added.any?),
      rejected_files: result.rejected.map { |rejection| "#{rejection.filename}: #{rejection.reason}" }.presence
    }.compact
  end

  # One photo's tile in the album grid. The grid asks for it again, every few seconds, while the
  # photo's derivative is still being generated in the background. In the strip layout the tile
  # keeps the photo's own proportion, known by then.
  def show
    memory = Current.user.memories.find(params[:memory_id])
    photo = memory.album.media.find(params[:id])

    render PhotoTileComponent.new(media: photo, memory:, aspect_ratio: memory.album.arrangement.aspect_ratio_for(photo)), layout: false
  end

  # Removes one photo from the album and purges its file from the bucket (in the background). When
  # it was the cover, the album hands the cover to the next photo (Media), so the memory doesn't
  # silently lose its face on the timeline.
  def destroy
    memory = Current.user.memories.find(params[:memory_id])
    memory.album.media.find(params[:id]).destroy!

    redirect_to memory, notice: "Foto excluída.", status: :see_other
  end

  private

  # The uploaded files, in the order sent. Each file field left empty arrives as a blank string,
  # and an id that doesn't verify is simply not a file of this app.
  def uploaded_blobs
    params.expect(media: { files: [] })[:files].compact_blank.filter_map do |signed_id|
      ActiveStorage::Blob.find_signed(signed_id)
    end
  end
end
