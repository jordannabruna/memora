# Deleting the account, in two steps with a regret window between them (User::DELETION_WINDOW).
#
# The confirmation (new) names what goes away — how many memories and photos, since "are you sure?"
# doesn't give the person what they need to decide — offers the export first, and asks for a typed
# word, so no careless tap starts the deletion. Confirming (create) only marks the account and ends
# the session; nothing is erased then. Signing in again during the window leads to the pending
# screen (show), the only one the account reaches (PendingDeletion), with three ways out: taking
# the request back (destroy), downloading the export, or deleting right away
# (AccountDeletions::ErasuresController).
#
# Always Current.user's own account: there is no id to point at anyone else's.
class AccountDeletionsController < ApplicationController
  allow_pending_deletion_access only: %i[show destroy]

  # What the person types to confirm. Checked here too, not only by the form's pattern.
  CONFIRMATION_WORD = "APAGAR"

  # The confirmation screen.
  def new
    @user = Current.user
  end

  # Requests the deletion once the word is typed, and signs the person out. A wrong or missing word
  # shows the confirmation again, with nothing requested.
  def create
    @user = Current.user

    unless confirmed?
      @confirmation_failed = true
      return render :new, status: :unprocessable_content
    end

    @user.request_deletion!
    terminate_session
    flash[:analytics_reset] = true
    redirect_to login_path, status: :see_other,
      notice: "Sua conta será apagada em #{helpers.deletion_window}. Mudou de ideia? É só entrar de novo até lá."
  end

  # The pending screen: how long until the account is erased, and the ways out. An account with no
  # deletion requested has nothing to see here and goes to its profile.
  def show
    @user = Current.user
    redirect_to profile_path unless @user.pending_deletion?
  end

  # Takes the request back. The account is exactly as before, and the person lands home.
  def destroy
    Current.user.cancel_deletion!
    redirect_to root_path, notice: "Pronto, sua conta continua aqui.", status: :see_other
  end

  private

  # Whether the person typed the word, ignoring case and surrounding spaces.
  def confirmed?
    params[:confirmation].to_s.strip.casecmp?(CONFIRMATION_WORD)
  end
end
