# TEMPORARY — sc-30: one-off manual verification that Sentry actually receives events in
# production. To be removed in a follow-up commit right after confirming the event arrives.
class SentrySmokeTestController < ActionController::Base
  def show
    raise "Sentry smoke test [sc-30] — safe to ignore, this route is being removed"
  end
end
