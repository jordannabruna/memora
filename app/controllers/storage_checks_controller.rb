# Temporary. Proves, in production, that a direct upload goes from the browser straight to the
# bucket and that the app can then see and delete the file. Removed once sc-127 is validated —
# the real upload screen belongs to the photos story.
class StorageChecksController < ApplicationController
  # The upload form, plus the outcome of the last check when there is one.
  def show
    @result = flash[:storage_check]
  end

  # Receives the signed id the browser got after uploading straight to the storage service,
  # reports what the app finds there and purges the file, so the check leaves nothing billed.
  # Redirects with the outcome in the flash: Turbo only renders a form response that redirects.
  def create
    blob = ActiveStorage::Blob.find_signed!(params.expect(:file))
    result = {
      "service" => blob.service_name,
      "key" => blob.key,
      "filename" => blob.filename.to_s,
      "byte_size" => blob.byte_size,
      "stored" => blob.service.exist?(blob.key)
    }
    blob.purge
    result["purged"] = !blob.service.exist?(blob.key)

    redirect_to storage_check_path, flash: { storage_check: result }
  end
end
