# View helpers for the album editor's sticker mode.
module StickersHelper
  # A slot named for people, "canto superior esquerdo da foto 3" or "centro do álbum": what a
  # screen reader hears on each touch target and what the catalog says it is choosing for. photo is
  # nil for the album's own slots.
  def sticker_slot_name(photo, position)
    slot = t(position, scope: :sticker_slots)
    photo ? "#{slot} da foto #{photo.position}" : "#{slot} do álbum"
  end
end
