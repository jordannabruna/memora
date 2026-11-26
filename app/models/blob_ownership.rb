# Answers whose a stored file is, so the routes that serve files can hand each one only to the
# person it belongs to. Active Storage's own controllers serve any blob whose signed id they are
# given, and that id never expires: a link copied from the page would show the photo to anyone,
# signed in or not, months later.
#
# A blob belongs to a person when it is:
# - the file of a photo (Media) in one of their albums;
# - their avatar (User#avatar);
# - the file of a derivative (an ActiveStorage::VariantRecord's image) of either of those — what
#   the screens actually show (Media#thumbnail, User#avatar_thumbnail).
#
# Anything else belongs to no one here, and is never served through these routes. That includes
# the export package on purpose: it is downloaded only through Exports::DownloadsController, which
# refuses it once expired, and serving it here as well would let an old link outlive that window.
class BlobOwnership
  # The attachments that give a blob an owner, as SQL over active_storage_attachments joined to the
  # photo's album and memory (PHOTO_OWNER_JOINS). :user_id is the person asking.
  OWNED_ATTACHMENT_SQL = <<~SQL.squish.freeze
    (active_storage_attachments.record_type = 'Media' AND active_storage_attachments.name = 'file'
      AND memories.user_id = :user_id)
    OR (active_storage_attachments.record_type = 'User' AND active_storage_attachments.name = 'avatar'
      AND active_storage_attachments.record_id = :user_id)
  SQL

  # The joins from an attachment to the person who owns its photo. LEFT, so an avatar's attachment,
  # which has no photo, still reaches the condition above.
  PHOTO_OWNER_JOINS = <<~SQL.squish.freeze
    LEFT JOIN media ON active_storage_attachments.record_type = 'Media'
      AND media.id = active_storage_attachments.record_id
    LEFT JOIN albums ON albums.id = media.album_id
    LEFT JOIN memories ON memories.id = albums.memory_id
  SQL

  # The blob whose owner is in question.
  def initialize(blob)
    @blob = blob
  end

  # Whether the blob belongs to the user, nil meaning no one signed in. A single query whatever the
  # case — every <img> on a screen asks this once, so it has to stay cheap: the blob itself, or the
  # original it is a derivative of, must be attached as a photo or the avatar of that person.
  def owned_by?(user)
    return false unless user

    ActiveStorage::Attachment
      .where(blob_id: @blob.id).or(ActiveStorage::Attachment.where(blob_id: originals))
      .joins(PHOTO_OWNER_JOINS)
      .where(OWNED_ATTACHMENT_SQL, user_id: user.id)
      .exists?
  end

  private

  # The original blobs this one is a derivative of, as a subquery: the variant records whose image
  # is this blob. Empty for a blob that isn't a derivative.
  def originals
    ActiveStorage::VariantRecord.joins(:image_attachment)
      .where(active_storage_attachments: { blob_id: @blob.id })
      .select(:blob_id)
  end
end
