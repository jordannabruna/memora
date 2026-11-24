# Generates an album's derivatives under its current adjustment in the background, never in the
# request: each photo is a resize plus the adjustment in libvips. Enqueued when brightness,
# contrast, saturation or the filter change, and when photos join an adjusted album. The domain
# decides what to generate (Album#reprocess_variants); the job only runs it.
class ReprocessAlbumVariantsJob < ApplicationJob
  # The album may be gone by the time the job runs (its memory was deleted); nothing to generate.
  discard_on ActiveJob::DeserializationError

  def perform(album)
    album.reprocess_variants
  end
end
