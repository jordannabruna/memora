# Handles the OAuth callback — the only way a session gets created.
class SessionsController < ApplicationController
  # Google has redirected back with the authenticated profile in request.env["omniauth.auth"].
  # Signs the person in by storing their id in the session.
  def create
    user = User.from_omniauth(request.env["omniauth.auth"])
    session[:user_id] = user.id
    redirect_to root_path
  end
end
