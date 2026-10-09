# Removes the files direct upload leaves behind. The browser puts a file in the bucket before the
# form that would attach it is ever sent, so whoever picks ten photos and closes the tab leaves
# ten files no record points to — invisible in the product, and billed all the same.
#
# The sweep only enqueues each removal: the calls to the storage service happen in Active
# Storage's own purge jobs, so a large batch never holds the worker here.
class PurgeUnattachedBlobsJob < ApplicationJob
  # How long a blob may stay unattached before it counts as abandoned. A large batch on a bad
  # connection can take a long while between the file existing and the attach; a day leaves no
  # room for purging an upload that is still on its way.
  GRACE_PERIOD = 24.hours

  def perform
    ActiveStorage::Blob.unattached.where(created_at: ..GRACE_PERIOD.ago).find_each(&:purge_later)
  end
end
