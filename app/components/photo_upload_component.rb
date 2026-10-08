# The two ways of adding photos to a memory's album — picking from the gallery or taking one
# now — as one form that uploads straight from the browser to the storage service. Two buttons
# rather than one because that is what behaves the same on Android and iPhone: a single file
# field leaves it to each system whether the camera is offered at all.
class PhotoUploadComponent < ViewComponent::Base
  def initialize(memory:)
    @memory = memory
  end

  # The file types the pickers offer. Listing them, instead of image/*, is also what makes an
  # iPhone hand over a JPEG in place of its own HEIC.
  def accept
    Media::CONTENT_TYPES.join(",")
  end

  # The limits the browser checks before any upload starts — the same ones the server enforces.
  def limits
    {
      photo_upload_max_files_value: Media::MAX_FILES_PER_UPLOAD,
      photo_upload_max_file_size_value: Media::MAX_FILE_SIZE,
      photo_upload_content_types_value: Media::CONTENT_TYPES.to_json
    }
  end
end
