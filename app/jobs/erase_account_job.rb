# Erases an account in the background, never in the request: the cascade reaches every photo and
# enqueues a purge for each file. Enqueued by "delete now" on the pending screen and, once the
# regret window is over, by EraseDueAccountsJob. The domain does the work and decides whether the
# account is still to be erased (User#erase!); the job only runs it.
class EraseAccountJob < ApplicationJob
  # Already gone — erased by an earlier job, whether before this one started (the argument no
  # longer loads) or while it waited for the account's lock (the row vanished under it).
  discard_on ActiveJob::DeserializationError, ActiveRecord::RecordNotFound

  def perform(user)
    user.erase!
  end
end
