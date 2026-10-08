# Stands in for the browser's direct upload: registers a blob the way the direct-upload endpoint
# does and puts a fixture file in the storage service under it. That is the state a file is in
# when its signed id reaches the server — stored, but with only the browser's word for its type.
module UploadHelpers
  # Uploads spec/fixtures/files/<fixture> under the given name and declared content type.
  def uploaded_blob(fixture = "photo.jpg", filename: fixture, content_type: "image/jpeg")
    path = Rails.root.join("spec/fixtures/files", fixture)
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename:, content_type:, byte_size: path.size, checksum: Digest::MD5.file(path).base64digest
    )
    path.open { |file| blob.service.upload(blob.key, file, checksum: blob.checksum) }
    blob
  end
end

RSpec.configure do |config|
  config.include UploadHelpers
end
