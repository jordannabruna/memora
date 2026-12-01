module Exports
  # Downloading a finished package. Reached through Current.user.exports, so another person's
  # export answers 404. Redirects to a short-lived URL of the storage service rather than streaming
  # the file through the app, whose instance shouldn't spend its little memory and time on it.
  class DownloadsController < ApplicationController
    include ActiveStorage::SetCurrent

    # The package asked for from the pending screen has to be downloadable from it too.
    allow_pending_deletion_access only: :show

    # How long the redirect URL stays valid — enough to start the download, not to share the link.
    URL_EXPIRES_IN = 5.minutes

    # Sends the person to their package. One that expired goes back to the profile instead, which
    # says it expired and offers a new one — an old link from the history shouldn't end in an error
    # with no explanation.
    def show
      export = Current.user.exports.completed.find(params[:export_id])

      if export.expired?
        redirect_to profile_path
      else
        Analytics.capture(Current.user, "export_downloaded")
        redirect_to export.package.url(expires_in: URL_EXPIRES_IN, disposition: :attachment), allow_other_host: true
      end
    end
  end
end
