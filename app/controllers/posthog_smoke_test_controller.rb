# TEMPORARY — sc-31: one-off manual verification that Turbo navigation triggers a PostHog
# pageview and that a custom event reaches PostHog. Removed in a follow-up commit right after
# confirming both in the dashboard.
class PosthogSmokeTestController < ApplicationController
  def show
  end
end
