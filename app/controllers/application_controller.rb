class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # The single point of access for who's logged in (CLAUDE.md) — every controller and view reads
  # Current.user, never the session directly. nil when signed out; route protection is sc-90.
  before_action :set_current_user

  private

  def set_current_user
    Current.user = User.find_by(id: session[:user_id])
  end

  # Feeds the request id into Lograge's JSON line (see config/environments/production.rb).
  def append_info_to_payload(payload)
    super
    payload[:request_id] = request.request_id
  end
end
