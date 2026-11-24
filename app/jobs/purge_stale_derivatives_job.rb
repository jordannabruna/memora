# Removes from the bucket the derivatives no screen reaches any more: those of looks an album had
# before. Reprocessing already purges them as the new ones arrive; this sweep catches what it
# couldn't — the derivatives left from before reprocessing purged at all, and a run that died
# between generating a derivative and purging the old one. Without it they would stay billed for
# good: the sweep of unattached blobs never sees them, since they are attached.
#
# It decides nothing on its own: each photo goes through Media#purge_stale_derivatives, which keeps
# :grid and the current derivative and waits until the current one exists, so a photo still being
# reprocessed keeps showing its earlier look. Only photos holding more derivatives than their
# album's look needs are visited, and each removal is enqueued, never done here.
class PurgeStaleDerivativesJob < ApplicationJob
  def perform
    Media.where(id: Media.with_extra_derivatives.select(:id)).includes(:album).find_each(&:purge_stale_derivatives)
  end
end
