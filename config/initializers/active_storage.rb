# Rails' direct-upload endpoint hands out a signed URL to write into the bucket, and it ships
# open: ActiveStorage::DirectUploadsController doesn't inherit from ApplicationController, so the
# app's authentication never runs for it. Left like that, anyone signed out could fill the bucket
# with files that are billed. This puts it behind the same session as every other screen.
Rails.application.config.to_prepare do
  ActiveStorage::DirectUploadsController.class_eval do
    include Authentication

    private

    # The caller here is the upload script, not a person navigating, so a signed-out request
    # gets a plain 401 instead of a redirect to the login screen.
    def require_authentication
      head :unauthorized unless Current.user
    end
  end
end

# A variant's record only commits once its file is stored (StoredVariantRecord explains why).
Rails.application.config.to_prepare do
  ActiveStorage::VariantWithRecord.prepend(StoredVariantRecord)
end
