# The login screen and the OAuth callback that signs the person in.
class SessionsController < ApplicationController
  # The login screen. Someone who's already signed in has no use for it, so they're sent home.
  def new
    redirect_to root_path if Current.user
  end

  # Google has redirected back with the authenticated profile in request.env["omniauth.auth"].
  # Signs the person in by storing their id in the session.
  def create
    user = User.from_omniauth(request.env["omniauth.auth"])
    session[:user_id] = user.id
    redirect_to root_path
  end
end
