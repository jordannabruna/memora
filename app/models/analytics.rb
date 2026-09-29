# The single point where the server reports product events to PostHog. Takes a User, not an id
# or email, and sends only the internal id as distinct_id — third parties never see email or
# name (CLAUDE.md, docs/kickoff.md §7).
class Analytics
  # Records that the user did something worth measuring (e.g. "signed_in").
  def self.capture(user, event)
    client.capture(distinct_id: user.id.to_s, event:)
  end

  # The PostHog client built in config/initializers/posthog.rb (disabled outside production).
  def self.client
    Rails.configuration.x.posthog
  end
end
