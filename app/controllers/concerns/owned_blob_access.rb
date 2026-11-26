# Puts Active Storage's file-serving controllers (blobs and representations, redirect and proxy)
# behind the app's session, and hands each file only to the person it belongs to (BlobOwnership).
# Those controllers don't inherit from ApplicationController, so without this the app's
# authentication never runs for them, and a blob's signed id — which never expires — would serve
# the photo to anyone holding the link. Included by config/initializers/active_storage.rb.
module OwnedBlobAccess
  extend ActiveSupport::Concern

  include Authentication

  included do
    before_action :require_blob_owner
  end

  private

  # The caller is an <img>, not a person navigating, so a signed-out request gets a plain 401
  # instead of a redirect to the login screen.
  def require_authentication
    head :unauthorized unless Current.user
  end

  # Someone else's file, or one that belongs to no one (an export package, say), answers 404 — as
  # if it didn't exist, never 403, which would confirm that it does.
  def require_blob_owner
    head :not_found unless BlobOwnership.new(@blob).owned_by?(Current.user)
  end
end
