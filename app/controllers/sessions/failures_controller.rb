# Where OmniAuth sends every failed Google sign-in (see config/initializers/omniauth.rb). Turns
# the failure into a message on the login screen — never a stack trace. The diagnosis goes to
# the log, written by the on_failure handler before redirecting here.
class Sessions::FailuresController < ApplicationController
  allow_unauthenticated_access

  # Sends the person back to the login screen with a message about what happened.
  def show
    redirect_to login_path, alert: failure_message
  end

  private

  # Cancelling consent is the person's choice, not an error, so it gets a neutral message;
  # anything else (provider failure, invalid callback) gets a generic one.
  def failure_message
    if params[:message] == "access_denied"
      "Login cancelado. Quando quiser, é só tentar de novo."
    else
      "Não foi possível entrar com o Google. Tente novamente."
    end
  end
end
