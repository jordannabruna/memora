# Asking for the export package, from the profile screen, from the account deletion's confirmation,
# which offers it before anything is erased, or from the pending screen during the regret window.
# The request only records the wish; the package is built in the background (Export), and the
# screen shows its progress over Turbo, and the block in progress asks for its state again (show).
class ExportsController < ApplicationController
  # Downloading what was kept is one of the ways out of the pending screen.
  allow_pending_deletion_access only: %i[create show]

  # Requests a new package, unless one is already on its way, and goes back to the screen it was
  # asked from (the profile when that isn't known). A new request is counted, saying whether it came
  # while the account waits to be erased: that is what tells whether the way out gets used.
  def create
    export = Export.request_for(Current.user)
    Analytics.capture(Current.user, "export_requested", pending_deletion: Current.user.pending_deletion?) if export.previously_new_record?
    redirect_back_or_to profile_path, status: :see_other
  end

  # The export block in the export's current state, for the block itself to load while the package
  # is being prepared, in case the broadcast that it's ready arrived before the page was listening.
  def show
    render ExportStatusComponent.new(export: Current.user.exports.find(params[:id])), layout: false
  end
end
