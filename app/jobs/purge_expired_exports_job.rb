# Removes from the bucket the packages whose window to download has closed (Export::AVAILABLE_FOR).
# Without it every export would leave a zip in the bucket forever — the person's whole collection,
# larger than any photo, billed and exposed for no reason once nobody can download it.
#
# The export record stays, so the profile can still say the package expired. Like the sweep of
# unattached blobs, this only enqueues each removal: the calls to the storage service happen in
# Active Storage's own purge jobs.
class PurgeExpiredExportsJob < ApplicationJob
  def perform
    Export.expired.joins(:package_attachment).find_each { |export| export.package.purge_later }
  end
end
