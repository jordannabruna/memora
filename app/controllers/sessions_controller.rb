# The login screen, the OAuth callback that signs the person in, and signing out.
class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  # Signing in and out always works, even for an account waiting out its regret window.
  allow_pending_deletion_access

  # The login screen. Someone who's already signed in has no use for it, so they're sent home.
  def new
    redirect_to root_path if Current.user
  end

  # Google has redirected back with the authenticated profile in request.env["omniauth.auth"].
  # Signs the person in and sends them where they were headed before the login screen — or, for
  # someone who hasn't been through the first-use tutorial yet (User#tutorial_due?), to the tutorial
  # first. Nothing is lost by that detour: an account that new has no memory a shared link could
  # point to.
  def create
    user = User.from_omniauth(request.env["omniauth.auth"])
    Analytics.capture(user, "account_created") if user.previously_new_record?
    Analytics.capture(user, "signed_in")
    destination = start_new_session_for(user)
    redirect_to user.tutorial_due? ? tutorial_path : destination
  end

  # Signs out. 303 so Turbo follows the redirect with a GET instead of repeating the DELETE.
  # analytics_reset tells the next page to call posthog.reset(), so whoever signs in next on
  # this device isn't merged into the previous person.
  def destroy
    terminate_session
    flash[:analytics_reset] = true
    redirect_to login_path, status: :see_other
  end
end
