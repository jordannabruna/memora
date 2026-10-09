# == Schema Information
#
# Table name: media
#
#  id         :bigint           not null, primary key
#  cover      :boolean          default(FALSE), not null
#  position   :integer          not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  album_id   :bigint           not null
#
# Indexes
#
#  index_media_on_album_id_cover  (album_id) UNIQUE WHERE cover
#
# Foreign Keys
#
#  fk_rails_...  (album_id => albums.id)
#

# A photo in an album: the attached file, its position and whether it is the album's cover.
# Images only — the TCC's class diagram has a media type enum, but video is out of the product.
class Media < ApplicationRecord
  # The single source of the upload limits: the server validates against them and the upload
  # form hands the same values to the browser, which checks before sending anything.
  CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_FILE_SIZE = 15.megabytes
  MAX_FILES_PER_UPLOAD = 10

  belongs_to :album

  # The original is kept untouched and never served: it carries the EXIF geolocation. What the
  # product shows is this derivative, saved without metadata (orientation is applied to the
  # pixels first, so the photo still stands the right way up).
  has_one_attached :file do |attachable|
    attachable.variant :grid, resize_to_limit: [ 1200, 1200 ], saver: { strip: true }
  end

  before_validation :take_next_position, :become_cover_of_an_empty_album, on: :create

  validate :file_is_an_acceptable_image

  private

  # Photos line up in the order they were uploaded.
  def take_next_position
    self.position ||= album.media.maximum(:position).to_i + 1 if album
  end

  # The first photo of an album is its cover until the person picks another one.
  def become_cover_of_an_empty_album
    self.cover = true if album && !album.media.exists?
  end

  # Runs at attach time, on what Active Storage identified from the file's first bytes rather
  # than on what the browser declared. With direct upload the file is already in the bucket by
  # now, so whoever gets a refusal here has to purge the blob (see Album#add_media).
  def file_is_an_acceptable_image
    if !file.attached?
      errors.add(:file, :blank)
    elsif CONTENT_TYPES.exclude?(file.blob.content_type)
      errors.add(:file, :content_type)
    elsif file.blob.byte_size > MAX_FILE_SIZE
      errors.add(:file, :too_large)
    end
  end
end
