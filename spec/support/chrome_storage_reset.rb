require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

# Capybara 3.40 resets Chrome between system specs by clearing cookies through the DevTools
# command Storage.clearDataForOrigin with origin "*". Chrome 158 rejects "*" as an invalid URL,
# which fails every system spec in its teardown. This sends the app server's own origin instead,
# the only one the specs ever visit, so the browser still starts each spec signed out. It can go
# once a Capybara release stops sending "*".
module ChromeStorageReset
  # Rewrites the wildcard origin of Capybara's reset into the app server's origin; every other
  # DevTools command passes through untouched.
  def execute_cdp(cmd, **params)
    if cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"
      server = Capybara.current_session.server
      return unless server

      params = params.merge(origin: server.base_url)
    end

    super
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageReset)
