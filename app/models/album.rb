# == Schema Information
#
# Table name: albums
#
#  id         :bigint           not null, primary key
#  brightness :integer          default(0), not null
#  contrast   :integer          default(0), not null
#  filter     :string           default("original"), not null
#  layout     :string           default("two_columns"), not null
#  saturation :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  memory_id  :bigint           not null
#
# Indexes
#
#  index_albums_on_memory_id  (memory_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (memory_id => memories.id)
#

# The photo container of a Memory. It has no title of its own (per the TCC's class diagram): every
# attribute is presentation — grid layout, filter, brightness/contrast/saturation — and starts at
# its neutral database default. Editing them is epic 219's job.
class Album < ApplicationRecord
  # What came of one upload: the photos that got in, the files that were refused (each with the
  # reason, for the person to read) and whether this upload put the album's first photo in.
  UploadResult = Data.define(:added, :rejected, :first_photo)

  # A file of an upload that didn't become a photo, and why.
  Rejection = Data.define(:filename, :reason)

  belongs_to :memory

  # destroy, not delete_all: each photo has a file in the bucket, and skipping callbacks would
  # leave it there, billed.
  has_many :media, -> { order(:position) }, dependent: :destroy

  # The photo that represents the album (the first one uploaded, by default). nil while empty.
  # An association rather than a lookup in media, so a list of memories can eager-load just the
  # covers — the timeline needs one photo per memory, not the whole album. No dependent option:
  # the cover is one of the media above, which already destroy their files.
  has_one :cover, -> { where(cover: true) }, class_name: "Media", inverse_of: :album

  # Everything stuck on the album: its own stickers (Sticker.album_level) and those on its photos,
  # which carry the album too. destroy for the same reason as a photo's stickers (Media#stickers).
  has_many :stickers, dependent: :destroy

  # How the photos are arranged in the album's grid (GridArrangement). Chosen on the album editor;
  # changing it is immediate and reversible, since nothing about the photos changes with it.
  enum :layout, { two_columns: "two_columns", highlight_mosaic: "highlight_mosaic", single_strip: "single_strip" },
    prefix: true, validate: true

  # Colour treatment applied in the vips pipeline when generating derivatives, never in CSS.
  # "original" rather than "none": an enum value named none would generate Album.none, which
  # collides with Active Record's own method (docs/kickoff.md, known gotchas).
  enum :filter, { original: "original", black_and_white: "black_and_white", sepia: "sepia" },
    prefix: true, validate: true

  # Turns one upload — blobs already sitting in the storage service — into photos, in the order
  # received. A refused file doesn't take the others down with it: the valid ones get in and the
  # refused blob is purged, so nothing is left orphaned and billed in the bucket. More files than
  # one upload allows refuses the whole batch. Locked, so two uploads at once can't hand out the
  # same position or two covers.
  def add_media(blobs)
    return reject_all(blobs, :too_many) if blobs.size > Media::MAX_FILES_PER_UPLOAD

    with_lock do
      was_empty = media.none?
      added, rejected = [], []

      blobs.each do |blob|
        photo = Media.new(album: self, file: blob)

        if photo.save
          added << photo
        else
          rejected << Rejection.new(filename: blob.filename.to_s, reason: photo.errors[:file].first)
          blob.purge_later
        end
      end

      media.reset
      reset_cover
      UploadResult.new(added:, rejected:, first_photo: was_empty && added.any?)
    end
  end

  # Makes the photo the album's cover, the one the timeline shows for the memory. Only a photo of
  # this album can be its cover. Locked, and the old cover is cleared before the new one is set,
  # so the album never has two — the unique index on covers wouldn't allow it anyway.
  def choose_cover(photo)
    raise ArgumentError, "photo #{photo.id} isn't in album #{id}" unless photo.album_id == id

    with_lock do
      media.where(cover: true).where.not(id: photo.id).update_all(cover: false, updated_at: Time.current)
      photo.update!(cover: true)
    end

    media.reset
    reset_cover
  end

  # Where each photo sits under the album's layout, in the photos' order.
  def arrangement
    GridArrangement.new(layout, media)
  end

  private

  # Refuses every file of an upload for the same reason, purging them all.
  def reject_all(blobs, error)
    reason = Media.new.errors.generate_message(:file, error, count: Media::MAX_FILES_PER_UPLOAD)
    rejected = blobs.map { |blob| Rejection.new(filename: blob.filename.to_s, reason:) }
    blobs.each(&:purge_later)

    UploadResult.new(added: [], rejected:, first_photo: false)
  end
end
