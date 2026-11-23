# The choice of an album's layout on the album editor: one button per layout, each with a small
# drawing of its arrangement, the current one marked. A tap saves the choice right away — there is
# nothing to confirm, since changing the layout moves no photo and is undone with another tap.
class LayoutPickerComponent < ViewComponent::Base
  # What each layout is called on screen, in the order offered.
  LABELS = {
    "two_columns" => "Duas colunas",
    "highlight_mosaic" => "Mosaico",
    "single_strip" => "Faixa"
  }.freeze

  def initialize(album:, memory:)
    @album = album
    @memory = memory
  end

  # The layouts to offer, with their labels.
  def layouts
    LABELS
  end

  # Whether the layout is the album's current one.
  def current?(layout)
    @album.layout == layout
  end

  # Where a tap sends the choice.
  def update_path
    memory_album_path(@memory)
  end
end
