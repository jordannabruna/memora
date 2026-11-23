# == Schema Information
#
# Table name: stickers
#
#  id          :bigint           not null, primary key
#  catalog_key :string           not null
#  position    :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  album_id    :bigint
#  media_id    :bigint
#
# Indexes
#
#  index_stickers_on_album_id                           (album_id)
#  index_stickers_on_album_id_and_position_album_level  (album_id,position) UNIQUE WHERE (media_id IS NULL)
#  index_stickers_on_media_id_and_position              (media_id,position) UNIQUE WHERE (media_id IS NOT NULL)
#
# Foreign Keys
#
#  fk_rails_...  (album_id => albums.id)
#  fk_rails_...  (media_id => media.id)
#

# A sticker of the app's catalog (StickerCatalog) stuck at one of five fixed slots, either on the
# album itself or on one of its photos. It is a layer: a record of its own, composited when the
# photo is rendered and never painted into the file, so removing it gives the photo back exactly as
# it was.
#
# Not polymorphic (docs/kickoff.md §6 and §13): a polymorphic owner admits a single owner, and a
# sticker on a photo belongs to the photo and to its album at the same time. So there are two
# optional references, and at least one must be present:
# - album alone: a sticker on the album itself, at the album's own corners or center;
# - media (and its album, which is taken from the photo when not given): a sticker on that photo.
# album.stickers is therefore everything stuck anywhere on the album, in a single query.
#
# The slot is relative to what holds the sticker, never a coordinate on the screen: changing the
# album's grid layout moves the photo, and its stickers go along with it.
class Sticker < ApplicationRecord
  belongs_to :album, optional: true
  belongs_to :media, optional: true

  # Where the sticker sits on its photo or album (StickerSlot in the class diagram): a closed set,
  # never a coordinate, which is what keeps dragging, scaling, rotating and stacking out of the
  # product. center stays alongside the four corners, confirmed in sc-249.
  enum :position, {
    top_left: "top_left", top_right: "top_right", bottom_left: "bottom_left", bottom_right: "bottom_right", center: "center"
  }, prefix: true, validate: true

  # The album's own stickers, stuck on the album itself rather than on any of its photos.
  scope :album_level, -> { where(media_id: nil) }

  before_validation :take_the_album_of_the_photo

  validates :catalog_key, inclusion: { in: StickerCatalog.keys }
  validate :stuck_on_something
  validate :photo_belongs_to_the_album

  # One sticker per slot, since stacking is out of the product: per photo, and per album among the
  # album's own stickers. The unique indexes guarantee it when two requests race; these validations
  # are what turn the common case into an error message instead of an exception.
  validates :position, uniqueness: { scope: :media_id }, if: :on_photo?
  validates :position, uniqueness: { scope: :album_id, conditions: -> { album_level } }, unless: :on_photo?

  # Whether the sticker sits on a photo, rather than on the album itself.
  def on_photo?
    media_id.present?
  end

  # The catalog's entry for this sticker: the image to show and its label.
  def catalog_entry
    StickerCatalog.fetch(catalog_key)
  end

  private

  # A sticker on a photo is on the photo's album too.
  def take_the_album_of_the_photo
    self.album ||= media&.album
  end

  # Both references are optional, but a sticker stuck on nothing has nowhere to show. The database
  # refuses it as well (the stickers_have_an_owner check).
  def stuck_on_something
    errors.add(:album, :blank) if album.nil? && media.nil?
  end

  # A sticker can't be on one album's photo and on another album at once. Asking for it is a forged
  # or confused request, refused here rather than saved half-right.
  def photo_belongs_to_the_album
    errors.add(:media, :invalid) if media && album && media.album_id != album.id
  end
end
