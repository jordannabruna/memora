class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  include Authentication
  include PendingDeletion

  private

  # Feeds the request id into Lograge's JSON line (see config/environments/production.rb).
  def append_info_to_payload(payload)
    super
    payload[:request_id] = request.request_id
  end
end
