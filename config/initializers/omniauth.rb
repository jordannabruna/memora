# Registers Google as the only OmniAuth provider. Client id/secret come from the OAuth client
# created in Google Cloud Console (Auth Platform > Clients).
Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, ENV["GOOGLE_CLIENT_ID"], ENV["GOOGLE_CLIENT_SECRET"],
    scope: "email,profile", image_aspect_ratio: "square"
end

# Every OAuth failure — the person cancelling consent (access_denied), Google returning an error,
# a callback without a valid state (csrf_detected) — lands here instead of OmniAuth's default
# endpoint, which raises in development. Logs one structured line from OmniAuth's own error data
# (not the forgeable query string), with no personal data, then redirects to /auth/failure,
# where Sessions::FailuresController turns it into a message on the login screen.
OmniAuth.config.on_failure = ->(env) do
  Rails.logger.warn({
    event: "oauth_failure",
    strategy: env["omniauth.error.strategy"]&.name,
    error_type: env["omniauth.error.type"],
    error_class: env["omniauth.error"]&.class&.name,
    request_id: env["action_dispatch.request_id"]
  }.to_json)

  OmniAuth::FailureEndpoint.new(env).redirect_to_failure
end
