require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Memora
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # The product speaks Portuguese: dates and validation messages come from
    # config/locales/pt-BR.yml. That file only translates what the app renders, so everything
    # else falls back to Rails' built-in English instead of raising or showing a missing key.
    config.i18n.default_locale = :"pt-BR"
    config.i18n.fallbacks = [ :en ]

    # How long the storage service's URL an image redirects to stays valid. The browser follows it
    # right away, so a minute is plenty, and a URL copied from the network tab stops working almost
    # at once; the app's own link only redirects for the file's owner (OwnedBlobAccess). The export
    # download sets its own (Exports::DownloadsController::URL_EXPIRES_IN).
    config.active_storage.service_urls_expire_in = 1.minute

    # Don't generate system test files.
    config.generators.system_tests = nil

    # Use RSpec instead of minitest, and FactoryBot instead of fixtures.
    config.generators do |g|
      g.test_framework :rspec,
        fixtures: false,
        view_specs: false,
        helper_specs: false,
        routing_specs: false
      g.factory_bot dir: "spec/factories"
    end

    # Lookbook/ViewComponent previews live alongside specs, not in test/ (this app has no test/ dir).
    # ViewComponent only autoloads preview paths when previews are enabled (dev/test, never
    # production), and spec/ is excluded from the production Docker image (.dockerignore).
    config.view_component.previews.paths << Rails.root.join("spec/components/previews").to_s

    # Variants are generated with shrink-on-load (ShrinkOnLoadTransformer explains why). Active
    # Storage picks its transformer in an after_initialize that its "active_storage.configs"
    # initializer registers, and that runs after config/initializers, so the swap can't live there:
    # this initializer runs after Active Storage's, and its callback after the one that picks.
    initializer "memora.shrink_on_load_variants", after: "active_storage.configs" do
      config.after_initialize do
        ActiveStorage.variant_transformer = ShrinkOnLoadTransformer
      end
    end
  end
end
