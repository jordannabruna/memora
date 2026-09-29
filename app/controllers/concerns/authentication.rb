# Session-based sign-in for every controller. Protection is on by default: an action is only
# reachable signed out when its controller opts out by name with allow_unauthenticated_access,
# so a new screen can't ship open just because someone forgot to close it.
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :set_current_user
    before_action :require_authentication
  end

  class_methods do
    # Opts the given actions out of require_authentication (e.g. the login screen itself).
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  # The single point of access for who's logged in (CLAUDE.md) — every controller and view reads
  # Current.user, never the session directly. nil when signed out.
  def set_current_user
    self.current_user = User.find_by(id: session[:user_id])
  end

  # Sets Current.user and tags Sentry errors with the same person — by internal id only, never
  # email or name (config/initializers/sentry.rb keeps send_default_pii off too).
  def current_user=(user)
    Current.user = user
    Sentry.set_user(user ? { id: user.id } : {})
  end

  # Sends a signed-out request to the login screen, remembering where it was headed so the
  # person lands back there after signing in (e.g. a link to a specific memory).
  def require_authentication
    return if Current.user

    session[:return_to_after_authenticating] = request.url if request.get? || request.head?
    redirect_to login_path
  end

  # Signs the user in on a brand-new session (a session-fixation countermeasure) and returns
  # the URL to send them to: the one they were originally headed for, or the home page.
  def start_new_session_for(user)
    return_to = session[:return_to_after_authenticating]
    reset_session
    session[:user_id] = user.id
    self.current_user = user
    return_to || root_url
  end

  # Discards the whole session rather than just the user key, so no state outlives the logout.
  def terminate_session
    reset_session
    self.current_user = nil
  end
end
