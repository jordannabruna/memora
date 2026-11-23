# Deleting the account for good. The confirmation names what goes away — how many memories and
# photos, since "are you sure?" doesn't give the person what they need to decide — offers the
# export first, and asks for a typed word, so no careless tap reaches the end of a path that can't
# be undone. Always Current.user's own account: there is no id to point at anyone else's.
#
# The session ends in the request; the account itself is erased in the background (User#erase!).
class AccountDeletionsController < ApplicationController
  # What the person types to confirm. Checked here too, not only by the form's pattern.
  CONFIRMATION_WORD = "APAGAR"

  # The confirmation screen.
  def new
    @user = Current.user
  end

  # Erases the account once the word is typed, and signs the person out. A wrong or missing word
  # shows the confirmation again, with nothing erased.
  def create
    @user = Current.user

    unless confirmed?
      @confirmation_failed = true
      return render :new, status: :unprocessable_content
    end

    EraseAccountJob.perform_later(@user)
    terminate_session
    flash[:analytics_reset] = true
    redirect_to login_path, notice: "Sua conta e todas as suas memórias estão sendo apagadas.", status: :see_other
  end

  private

  # Whether the person typed the word, ignoring case and surrounding spaces.
  def confirmed?
    params[:confirmation].to_s.strip.casecmp?(CONFIRMATION_WORD)
  end
end
