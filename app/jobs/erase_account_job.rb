# Erases an account in the background, never in the request: the cascade reaches every photo and
# enqueues a purge for each file. The domain does the work (User#erase!); the job only runs it.
class EraseAccountJob < ApplicationJob
  # Already gone (a second request, or the job ran twice): nothing left to erase.
  discard_on ActiveJob::DeserializationError

  def perform(user)
    user.erase!
  end
end
