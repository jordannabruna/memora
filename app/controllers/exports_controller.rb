# Asking for the export package, from the profile screen. The request only records the wish; the
# package is built in the background (Export), and the profile shows its progress over Turbo.
class ExportsController < ApplicationController
  # Requests a new package, unless one is already on its way, and goes back to the profile.
  def create
    Export.request_for(Current.user)
    redirect_to profile_path, status: :see_other
  end
end
