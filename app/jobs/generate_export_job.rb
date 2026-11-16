# Builds an export's package in the background, never in the request. The domain does the work and
# handles failure (Export#generate!); the job only runs it.
class GenerateExportJob < ApplicationJob
  # The export may be gone by the time the job runs (the account was deleted); nothing to build then.
  discard_on ActiveJob::DeserializationError

  def perform(export)
    export.generate!
  end
end
