Sentry.init do |config|
  config.dsn = ENV["SENTRY_DSN"]
  config.environment = Rails.env
  config.release = ENV["RENDER_GIT_COMMIT"]

  # CLAUDE.md / docs/kickoff.md §7: third parties identify users only by internal id, never
  # email or name. false is already the SDK default — explicit here because it's a privacy
  # decision, not something that should depend on a gem default staying unchanged.
  config.send_default_pii = false
end
