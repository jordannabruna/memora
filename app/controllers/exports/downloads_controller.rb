module Exports
  # Downloading a finished package. Reached through Current.user.exports, so another person's
  # export answers 404. Redirects to a short-lived URL of the storage service rather than streaming
  # the file through the app, whose instance shouldn't spend its little memory and time on it. How
  # long a package stays available is sc-287's.
  class DownloadsController < ApplicationController
    include ActiveStorage::SetCurrent

    # How long the redirect URL stays valid — enough to start the download, not to share the link.
    URL_EXPIRES_IN = 5.minutes

    # Sends the person to their package.
    def show
      export = Current.user.exports.completed.find(params[:export_id])

      redirect_to export.package.url(expires_in: URL_EXPIRES_IN, disposition: :attachment), allow_other_host: true
    end
  end
end
