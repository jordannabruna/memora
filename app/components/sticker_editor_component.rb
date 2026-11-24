# The album editor's photos in sticker mode (StickerMode): the grid with the five slots of each
# photo — or of the album itself — as touch targets, everything else dimmed under a scrim, and a
# panel at the bottom. With no slot chosen, the panel says what a tap does and switches between
# decorating the photos and the album; with a slot chosen, it offers the catalog for it
# (StickerPickerComponent). Concluir leaves the mode: everything was saved as it was tapped.
#
# A mode of its own, like the selection that moves photos (PhotoReorderComponent), so the slots'
# targets never compete with tapping a photo to move it. The scrim keeps the rest of the editor out
# of reach while the mode lasts; it closes the catalog when tapped, but doesn't leave the mode,
# which lasts for as many stickers as the person wants to stick.
class StickerEditorComponent < ViewComponent::Base
  # The panel's two ways of decorating, as the switch offers them.
  TARGETS = { "photos" => "Nas fotos", "album" => "No álbum" }.freeze

  # error is why the last sticker sent was refused, if it was (StickersController).
  def initialize(memory:, mode:, error: nil)
    @memory = memory
    @mode = mode
    @error = error
  end

  attr_reader :mode, :error

  # The switch between decorating the photos and the album, each with its label and path.
  def targets
    TARGETS.map { |target, label| [ target, label, edit_memory_album_path(@memory, stickers: target) ] }
  end

  # Whether the target is the one being decorated.
  def current?(target)
    mode.target == target
  end

  # What a tap does now, under the panel's heading.
  def hint
    if mode.photos?
      "Toque em um + para colar um adesivo na foto, ou em um adesivo para trocar ou remover. A foto não muda."
    else
      "Os adesivos do álbum ficam nos cantos e no centro dele, mesmo quando as fotos mudam de lugar."
    end
  end

  # Closing the catalog, back to the mode with no slot chosen.
  def mode_path
    edit_memory_album_path(@memory, mode.to_params)
  end

  # Leaving sticker mode: the editor as it was.
  def done_path
    edit_memory_album_path(@memory)
  end
end
