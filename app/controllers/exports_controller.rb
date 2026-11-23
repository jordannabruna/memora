# Asking for the export package, from the profile screen or from the account deletion's
# confirmation, which offers it before anything is erased. The request only records the wish; the
# package is built in the background (Export), and the screen shows its progress over Turbo.
class ExportsController < ApplicationController
  # Requests a new package, unless one is already on its way, and goes back to the screen it was
  # asked from (the profile when that isn't known).
  def create
    Export.request_for(Current.user)
    redirect_back_or_to profile_path, status: :see_other
  end
end
