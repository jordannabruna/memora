module AccountDeletions
  # Deleting right away, without waiting out the regret window. Reached two ways: from the
  # confirmation screen, as the alternative to the window, behind the same typed word; and from the
  # pending screen, for an account whose deletion is already requested, which needs no word again.
  # Either way the account is erased in the background (User#erase!), by the same job the end of the
  # window uses — one way to erase an account, whichever button led to it.
  class ErasuresController < ApplicationController
    include AccountDeletionConfirmation

    allow_pending_deletion_access only: :create

    # Erases the account now and signs the person out. From the confirmation screen, the account is
    # first marked as pending, like a request with a window: should the job be slow to run, the
    # account still reaches nothing but the pending screen, and the recurring job erases it anyway.
    def create
      unless Current.user.pending_deletion?
        return render_unconfirmed_deletion unless deletion_confirmed?

        Current.user.request_deletion!
      end

      EraseAccountJob.perform_later(Current.user)
      terminate_session
      flash[:analytics_reset] = true
      redirect_to login_path, notice: "Sua conta e todas as suas memórias estão sendo apagadas.", status: :see_other
    end
  end
end
