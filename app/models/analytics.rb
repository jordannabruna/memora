# The single point where the server reports product events to PostHog. Takes a User, not an id
# or email, so the identification is always the internal id (CLAUDE.md: third parties never see
# email or name). Also where an erased account's trail at PostHog is deleted (forget).
class Analytics
  # PostHog refused or failed to delete a person; ForgetAnalyticsPersonJob retries on it.
  class ForgetFailed < StandardError; end

  # Records that the user did something worth measuring (e.g. "signed_in"). properties describe
  # the event (which filters were combined, say), never anything the person wrote.
  def self.capture(user, event, properties = {})
    payload = { distinct_id: user.id.to_s, event: }
    payload[:properties] = properties if properties.any?
    client.capture(**payload)
  end

  # Deletes at PostHog the person identified by distinct_id (an erased account's id), with their
  # events and recordings — leaving a trail at a third party after someone asked to disappear is
  # exactly what account deletion must not do (kickoff §7). Uses PostHog's private API, which
  # needs a personal API key (POSTHOG_PERSONAL_API_KEY) and the project's id (POSTHOG_PROJECT_ID).
  #
  # Production only, like every PostHog call here: outside it, ids belong to local accounts that
  # could match a real person's id in the production project. Without the configuration it logs
  # and returns, so a missing key never blocks an erasure. PostHog accepts the request and deletes
  # in the background, reporting failures in deletion_errors rather than in the status; either
  # kind of failure raises ForgetFailed.
  def self.forget(distinct_id)
    return unless Rails.env.production?

    key, project = ENV["POSTHOG_PERSONAL_API_KEY"], ENV["POSTHOG_PROJECT_ID"]
    if key.blank? || project.blank?
      Rails.logger.warn({ event: "posthog_forget_skipped", reason: "missing POSTHOG_PERSONAL_API_KEY or POSTHOG_PROJECT_ID" }.to_json)
      return
    end

    response = Net::HTTP.post(
      URI.join(private_api_host, "/api/projects/#{project}/persons/bulk_delete/"),
      { distinct_ids: [ distinct_id ], delete_events: true, delete_recordings: true }.to_json,
      "Authorization" => "Bearer #{key}", "Content-Type" => "application/json"
    )

    raise ForgetFailed, "PostHog answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    errors = JSON.parse(response.body)["deletion_errors"]
    raise ForgetFailed, "PostHog couldn't delete the person: #{errors}" if errors.present?
  end

  # The PostHog client built in config/initializers/posthog.rb (disabled outside production).
  def self.client
    Rails.configuration.x.posthog
  end

  # PostHog's private API lives on the app's host (us.posthog.com), not the ingestion one the
  # events go to (us.i.posthog.com, POSTHOG_API_HOST); the region is the same.
  def self.private_api_host
    ENV.fetch("POSTHOG_API_HOST", "https://us.i.posthog.com").sub(".i.posthog.com", ".posthog.com")
  end
end
