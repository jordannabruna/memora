# Generates an album's derivatives under its current adjustment in the background, never in the
# request: each photo is a resize plus the adjustment in libvips. Purges those of earlier values
# along the way. Enqueued when brightness, contrast, saturation or the filter change, and when
# photos join an adjusted album, a few seconds later (Album::REPROCESSING_DELAY). The domain
# decides what to generate and what to purge (Album#reprocess_variants); the job only runs it.
class ReprocessAlbumVariantsJob < ApplicationJob
  # One run per album at a time (sc-243). The single worker thread of today can't overlap two runs
  # anyway; this keeps it so with more (JOB_CONCURRENCY): a change saved while a run is going waits
  # for it, then finds done whatever that run already generated under the new values, instead of a
  # second run generating the same photos beside it — two vips pipelines at once, in the memory the
  # web process shares. Other albums aren't held back. The duration only matters if a run dies
  # without letting go; it covers a large album on the server's slow CPU.
  limits_concurrency key: ->(album) { album }, duration: 15.minutes

  # The album may be gone by the time the job runs (its memory was deleted), or go while it runs (the
  # purge's lock finds the row gone); nothing to generate either way.
  discard_on ActiveJob::DeserializationError, ActiveRecord::RecordNotFound

  def perform(album)
    album.reprocess_variants
  end
end
