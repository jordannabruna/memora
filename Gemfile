source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4", ">= 8.1.4.1"
# json 3.x changed JSON.parse's signature and breaks ActiveSupport::JSON.decode on Rails 8.1
gem "json", "~> 2.9"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem "tailwindcss-rails"
# Encapsulate repeated UI as components [https://viewcomponent.org/]
gem "view_component"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Google OAuth 2.0 strategy for OmniAuth [https://github.com/zquestz/omniauth-google-oauth2]
gem "omniauth-google-oauth2"
# CSRF protection for OmniAuth's request phase — requires the login button to POST
# [https://github.com/cookpad/omniauth-rails_csrf_protection]
gem "omniauth-rails_csrf_protection"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 1.2"

# Amazon S3 as the Active Storage service in production [https://guides.rubyonrails.org/active_storage_overview.html#s3-service-amazon-s3-and-s3-compatible-apis]
gem "aws-sdk-s3", require: false

# Builds the export package's .zip — Rails has no zip writer of its own [https://github.com/rubyzip/rubyzip]
gem "rubyzip", "~> 3.0", require: "zip"

# Builds the export package's index.pdf — Rails has no PDF writer of its own, and Prawn is pure
# Ruby, with no system dependency for the image [https://github.com/prawnpdf/prawn]
gem "prawn", "~> 2.5"

# One JSON line per request in production, instead of Rails' multi-line default [https://github.com/roidrage/lograge]
gem "lograge"
# Error tracking with stacktrace and context; a no-op without SENTRY_DSN [https://docs.sentry.io/platforms/ruby/guides/rails/]
gem "sentry-ruby"
gem "sentry-rails"
# Product analytics events sent from the server, so an ad blocker can't drop them [https://posthog.com/docs/libraries/ruby]
gem "posthog-ruby", "~> 3.26", require: "posthog"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Loads environment variables from .env in development and test
  gem "dotenv-rails"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  # Lints ERB templates, including RuboCop on the Ruby inside ERB tags [https://github.com/Shopify/erb-lint]
  gem "erb_lint", require: false

  # RSpec test framework [https://github.com/rspec/rspec-rails]
  gem "rspec-rails"

  # Factories to replace fixtures in tests [https://github.com/thoughtbot/factory_bot_rails]
  gem "factory_bot_rails"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Component catalog / preview UI for ViewComponent [https://lookbook.build/]
  gem "lookbook"

  # Annotates models, specs and factories with their schema as a comment. annotaterb, not the
  # original annotate gem, which references Fixnum and breaks on Ruby 3.4 [https://github.com/drwl/annotaterb]
  gem "annotaterb"
end

group :test do
  # Simulates how users interact with the app, for system specs [https://github.com/teamcapybara/capybara]
  gem "capybara"

  # Drives headless Chrome for Capybara system specs [https://github.com/SeleniumHQ/selenium/tree/trunk/rb]
  gem "selenium-webdriver"

  # Reads the text back out of the export's index.pdf, so its specs check what the person reads.
  # Pure Ruby, unlike poppler's pdftotext, so CI needs nothing more installed [https://github.com/yob/pdf-reader]
  gem "pdf-reader", require: false
end
