# The album editor's sticker mode, as the URL describes it: ?stickers= says what is being
# decorated — the photos, each at its own five slots, or the album itself, at its corners and
# center — and ?slot= names the slot tapped (with ?photo=, its photo), whose catalog the editor
# then offers. Living in the URL, like the photo selected to be moved (sc-226), the mode survives a
# reload and every step is a plain link or form, working without JavaScript.
#
# The photos and the album are decorated in turns rather than at once, decided in sc-256: the
# album's corners are where its corner photos' corners are, and both sets of touch targets in the
# same place would make every tap there a guess.
#
# Anything it can't use is ignored rather than refused, like the timeline's filters: a photo that
# isn't the album's (deleted meanwhile, or someone else's) or a slot that doesn't exist just leaves
# no slot chosen.
class StickerMode
  # What the mode decorates: each photo, or the album itself.
  TARGETS = %w[photos album].freeze

  attr_reader :album, :target, :photo, :position

  # The mode params ask for (the editor's, or a refused sticker's), or nil when they ask for none —
  # or the album has no photos to show it on.
  def self.from_params(album, params)
    target = params[:stickers].to_s
    return unless TARGETS.include?(target) && album.media.any?

    photo = album.media.detect { |media| media.id.to_s == params[:photo].to_s } if target == "photos"
    position = params[:slot].to_s if Sticker.positions.key?(params[:slot].to_s)
    new(album:, target:, photo:, position:)
  end

  # photo and position are the slot chosen, if any; a photo's slot needs its photo.
  def initialize(album:, target:, photo: nil, position: nil)
    @album = album
    @target = target
    @photo = photo if target == "photos"
    @position = position if target == "album" || @photo
  end

  # Whether the stickers go on the photos.
  def photos?
    target == "photos"
  end

  # Whether the stickers go on the album itself.
  def album?
    target == "album"
  end

  # Whether a slot has been tapped, so the editor offers the catalog for it.
  def slot_chosen?
    !position.nil?
  end

  # Whether the slot at position of the photo (nil: of the album itself) is the one chosen.
  def chosen?(photo, position)
    slot_chosen? && self.photo == photo && self.position == position
  end

  # The sticker already at the chosen slot, if any: the catalog then replaces it, and it can be
  # removed.
  def chosen_sticker
    stickers_on(photo).detect { |sticker| sticker.position == position } if slot_chosen?
  end

  # The stickers of the photo, or the album's own when photo is nil, as the editor loaded them.
  def stickers_on(photo)
    photo ? photo.stickers : album.own_stickers
  end

  # The editor's params for this mode with no slot chosen: where it goes back to once a sticker is
  # stuck, replaced or removed, ready for the next one.
  def to_params
    { stickers: target }
  end

  # The editor's params choosing the slot at position of the photo (nil: of the album itself).
  def params_for(photo, position)
    { stickers: target, photo: photo&.id, slot: position }.compact
  end
end
