# == Schema Information
#
# Table name: albums
#
#  id         :bigint           not null, primary key
#  brightness :integer          default(0), not null
#  contrast   :integer          default(0), not null
#  curated_at :datetime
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
  # How far brightness, contrast and saturation go either way from 0, their neutral value — a
  # decision of sc-232 (docs/kickoff.md §16): -100 to 100 reads as a slider anyone knows, and 0 is
  # the photo as it was uploaded.
  ADJUSTMENT_RANGE = -100..100

  # How much one step of each adjustment changes its factor in the vips pipeline (AdjustableVips),
  # where a factor of 1 leaves the photo as it is. At the ends of the range, brightness and contrast
  # go from half to one and a half times, and saturation from black and white to twice as vivid.
  # Strong enough to rescue a dull album without turning it into a different photo. The album
  # editor's preview reads these same numbers, so it moves as far as the derivative will.
  ADJUSTMENT_STEPS = { brightness: 0.005, contrast: 0.005, saturation: 0.01 }.freeze

  # Everything drawing the album's grid touches (AlbumGridComponent): each photo's derivative and
  # stickers, and the album's own stickers. Screens showing the grid eager-load this so it costs no
  # query per photo.
  GRID_PRELOAD = [ :own_stickers, { media: [ :stickers, Media::FILE_PRELOAD ] } ].freeze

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

  # Only the album's own stickers, at its corners or center: an association rather than the
  # album_level scope, so the screens drawing the grid preload them with the album. Destroyed
  # through stickers above.
  has_many :own_stickers, -> { album_level }, class_name: "Sticker", inverse_of: :album

  # How the photos are arranged in the album's grid (GridArrangement). Chosen on the album editor;
  # changing it is immediate and reversible, since nothing about the photos changes with it.
  enum :layout, { two_columns: "two_columns", highlight_mosaic: "highlight_mosaic", single_strip: "single_strip" },
    prefix: true, validate: true

  # Colour treatment applied in the vips pipeline when generating derivatives, never in CSS.
  # "original" rather than "none": an enum value named none would generate Album.none, which
  # collides with Active Record's own method (docs/kickoff.md, known gotchas).
  enum :filter, { original: "original", black_and_white: "black_and_white", sepia: "sepia" },
    prefix: true, validate: true

  validates(*ADJUSTMENT_STEPS.keys, numericality: {
    only_integer: true, greater_than_or_equal_to: ADJUSTMENT_RANGE.min, less_than_or_equal_to: ADJUSTMENT_RANGE.max
  })

  # A new adjustment means new derivatives for every photo, generated in the background. Purging
  # the ones of earlier values, and showing them while the new ones are generated, is sc-243.
  after_update_commit :reprocess_variants_later, if: :adjustment_previously_changed?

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
    end.tap do |result|
      # Active Storage prepares each new photo's plain derivative by itself; an adjusted album
      # shows another one, which nothing else would generate.
      reprocess_variants_later if adjusted? && result.added.any?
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

  # Whether any of brightness, contrast and saturation is away from neutral, so the photos show
  # differently from how they were uploaded.
  def adjusted?
    ADJUSTMENT_STEPS.keys.any? { |name| self[name] != 0 }
  end

  # The adjustment the vips pipeline applies when generating the photos' derivatives
  # (Media#derivative): the factor of each operation, as AdjustableVips takes them. nil at neutral,
  # where there is nothing to apply and the photos show the derivative they already have.
  def adjustment
    ADJUSTMENT_STEPS.to_h { |name, step| [ name, (1 + self[name] * step).round(3) ] } if adjusted?
  end

  # Generates every photo's derivative under the album's current adjustment, in order, skipping
  # the ones already there. Heavy work, so it runs in a job (ReprocessAlbumVariantsJob), never in
  # a request. A photo that can't be processed — a broken file, or one deleted meanwhile — is
  # reported and doesn't hold back the rest of the album.
  def reprocess_variants
    media.includes(file_attachment: { blob: :variant_records }).each do |photo|
      Rails.error.handle(Vips::Error, ActiveStorage::FileNotFoundError, context: { media_id: photo.id }) do
        photo.derivative.processed
      end
    end
  end

  # Marks the album as curated — the person changed how it presents its photos for the first time,
  # with any of the editor's tools: layout, order, adjustment or sticker — and says whether this
  # call is the one that did it, for the first curation to be reported once (album_curated). It
  # stays marked even if every change is undone later: what it records is that the album stopped
  # being a pile of uploads, not how it looks now. A single UPDATE conditioned on the mark being
  # empty, so two requests at once can't both be the first.
  def curated!
    return false if curated_at?

    now = Time.current
    first = Album.where(id:, curated_at: nil).update_all(curated_at: now) == 1
    self[:curated_at] = now
    clear_attribute_changes(%i[curated_at])
    first
  end

  private

  # Whether the last save changed brightness, contrast or saturation.
  def adjustment_previously_changed?
    ADJUSTMENT_STEPS.keys.any? { |name| saved_change_to_attribute?(name) }
  end

  # Hands the derivatives of the album's current adjustment to the background. Each job generates
  # what the album asks for when it runs, so a job enqueued for values changed again since then
  # simply finds its work done.
  def reprocess_variants_later
    ReprocessAlbumVariantsJob.perform_later(self)
  end

  # Refuses every file of an upload for the same reason, purging them all.
  def reject_all(blobs, error)
    reason = Media.new.errors.generate_message(:file, error, count: Media::MAX_FILES_PER_UPLOAD)
    rejected = blobs.map { |blob| Rejection.new(filename: blob.filename.to_s, reason:) }
    blobs.each(&:purge_later)

    UploadResult.new(added: [], rejected:, first_photo: false)
  end
end
