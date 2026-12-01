Sentry.init do |config|
  config.dsn = ENV["SENTRY_DSN"]
  config.environment = Rails.env
  config.release = ENV["RENDER_GIT_COMMIT"]

  # CLAUDE.md / docs/kickoff.md §7: third parties identify users only by internal id, never
  # email or name. false is already the SDK default — explicit here because it's a privacy
  # decision, not something that should depend on a gem default staying unchanged.
  config.send_default_pii = false

  # Performance: a share of requests and jobs is traced, so slow screens and slow image jobs show up
  # with where their time went. A share, not all of them: Sentry's free plan counts every span, and
  # the share is enough to see a pattern. SENTRY_TRACES_SAMPLE_RATE adjusts it without a deploy.
  # Render's health check (/up, every five seconds) is never traced: it would be most of the
  # traces while saying nothing about the product.
  traces_rate = ENV.fetch("SENTRY_TRACES_SAMPLE_RATE", "0.2").to_f
  config.traces_sampler = lambda do |context|
    context.dig(:env, "PATH_INFO") == "/up" ? 0.0 : traces_rate
  end
end
