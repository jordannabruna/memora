module AccountDeletions
  # Deleting right away, without waiting for the regret window to end: one of the pending screen's
  # ways out. Only for an account whose deletion is already requested — anyone else goes through the
  # typed confirmation first. The account is erased in the background (User#erase!), by the same job
  # the end of the window uses.
  class ErasuresController < ApplicationController
    allow_pending_deletion_access only: :create

    # Erases the account now and signs the person out.
    def create
      return redirect_to new_account_deletion_path, status: :see_other unless Current.user.pending_deletion?

      EraseAccountJob.perform_later(Current.user)
      terminate_session
      flash[:analytics_reset] = true
      redirect_to login_path, notice: "Sua conta e todas as suas memórias estão sendo apagadas.", status: :see_other
    end
  end
end
