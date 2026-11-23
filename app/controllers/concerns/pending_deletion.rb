# Keeps an account waiting out its regret window on a single screen, the pending one
# (AccountDeletionsController#show). Every action sends such an account there unless its controller
# opts in by name with allow_pending_deletion_access — the same closed-by-default shape as
# Authentication, so no screen carries its own check for a pending account and a new screen can't
# ship forgetting it.
module PendingDeletion
  extend ActiveSupport::Concern

  included do
    before_action :require_active_account
  end

  class_methods do
    # Lets an account waiting out its window reach the given actions: the pending screen and its
    # ways out (taking the request back, the export, deleting right away, signing out).
    def allow_pending_deletion_access(**options)
      skip_before_action :require_active_account, **options
    end
  end

  private

  # Sends an account whose deletion is pending to the pending screen. 303, so a form submitted from
  # an old tab is followed with a GET.
  def require_active_account
    redirect_to account_deletion_path, status: :see_other if Current.user&.pending_deletion?
  end
end
