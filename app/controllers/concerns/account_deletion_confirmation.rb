# The typed word that confirms deleting the account, shared by the two ways the confirmation screen
# offers: asking for the deletion at the end of the regret window (AccountDeletionsController) and
# erasing right away (AccountDeletions::ErasuresController). One word and one check for both, so the
# quicker way can't be the one with the weaker confirmation.
module AccountDeletionConfirmation
  extend ActiveSupport::Concern

  CONFIRMATION_WORD = "APAGAR"

  private

  # Whether the person typed the word, ignoring case and surrounding spaces.
  def deletion_confirmed?
    params[:confirmation].to_s.strip.casecmp?(CONFIRMATION_WORD)
  end

  # The confirmation screen again, saying the word didn't match.
  def render_unconfirmed_deletion
    @user = Current.user
    @confirmation_failed = true
    render "account_deletions/new", status: :unprocessable_content
  end
end
