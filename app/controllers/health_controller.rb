# Not a subclass of ApplicationController: Render's health check isn't a browser, and
# ApplicationController#allow_browser would reject it based on user agent.
class HealthController < ActionController::Base
  def show
    ActiveRecord::Base.connection.execute("SELECT 1")
    head :ok
  rescue ActiveRecord::ActiveRecordError
    head :service_unavailable
  end
end
