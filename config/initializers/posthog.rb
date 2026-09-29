# Server-side PostHog client, used by Analytics for events that must not depend on the browser
# (an ad blocker can drop the JS snippet's calls). Production only, like the snippet in
# layouts/_head: anywhere else the client is created without a key, which PostHog treats as
# disabled, so capture calls are silent no-ops.
Rails.application.config.x.posthog = PostHog::Client.new(
  api_key: (ENV["POSTHOG_API_KEY"] if Rails.env.production?),
  host: ENV.fetch("POSTHOG_API_HOST", "https://us.i.posthog.com"),
  silence_disabled_client_error: true,
  on_error: ->(status, error) { Rails.logger.warn({ event: "posthog_error", status:, error: error.to_s }.to_json) }
)
