# Deletes an erased account's person and events at PostHog (Analytics.forget). Takes the id, not
# the User, because the account is already gone when this runs. PostHog being down or refusing
# doesn't undo the erasure, so the call is retried here, with growing waits, until it goes through;
# if it never does, the last failure reaches Sentry.
class ForgetAnalyticsPersonJob < ApplicationJob
  retry_on Analytics::ForgetFailed, wait: :polynomially_longer, attempts: 10

  def perform(distinct_id)
    Analytics.forget(distinct_id)
  end
end
