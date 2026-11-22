# Builds an export's package in the background, never in the request. The domain does the work and
# handles failure (Export#generate!); the job only runs it.
class GenerateExportJob < ApplicationJob
  # A worker of its own (config/queue.yml), so the package never waits behind other jobs.
  queue_as :exports

  # The export may be gone by the time the job runs (the account was deleted); nothing to build then.
  discard_on ActiveJob::DeserializationError

  def perform(export)
    export.generate!
  end
end
