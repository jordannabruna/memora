# Makes a variant's record show up only once its file is in storage.
#
# Rails records a tracked variant (ActiveStorage::VariantWithRecord#create_or_find_record) by
# creating the variant record with its image attached and committing it, and only then, in the
# record's after_commit, uploading the file. Between the commit and the end of that upload the
# variant looks generated to every other request — Media#derivative_ready? is true — while its
# file doesn't exist yet. With the queue running in the web process (SOLID_QUEUE_IN_PUMA), the
# tile of a photo just uploaded can ask for itself in exactly that window: it gets the image, stops
# asking, and the browser's request for the file finds nothing — a broken tile until the page is
# reloaded.
#
# Here the file goes up first, as a blob not saved yet, and the record is created with that blob
# attached, so the row only commits pointing at a file already stored. When the record isn't
# created with it — another process recorded the same variant meanwhile, or saving failed — the
# file just uploaded belongs to nobody and is deleted, so it isn't left billed in the bucket.
module StoredVariantRecord
  private

  # Uploads the variant's file, then records the variant with it. Overrides Active Storage's own,
  # which records first and uploads after the commit.
  def create_or_find_record(image:)
    stored = ActiveStorage::Blob.build_after_unfurling(**image)
    stored.upload_without_unfurling(image[:io])

    created = super(image: stored)
  ensure
    stored&.service&.delete(stored.key) unless created&.image&.blob&.key == stored&.key
  end
end
