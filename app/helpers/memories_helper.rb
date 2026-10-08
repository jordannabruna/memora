# View helpers for the memory screens.
module MemoriesHelper
  # The prototype's placeholder gradients, in its own order.
  HERO_GRADIENTS = [
    "linear-gradient(135deg,#E8A83C 0%,#C97B2E 100%)",
    "linear-gradient(135deg,#FAE8E4 0%,#E0897A 100%)",
    "linear-gradient(135deg,#DCE9DE 0%,#6E957A 100%)",
    "linear-gradient(135deg,#F3ECD9 0%,#D9C9A8 100%)",
    "linear-gradient(135deg,#F0C4BB 0%,#C96050 100%)",
    "linear-gradient(135deg,#E8DCC4 0%,#A85E18 100%)"
  ].freeze

  # The background of the detail screen's hero while the memory has no cover photo. Picked by
  # id so the same memory always gets the same gradient.
  def memory_hero_gradient(memory)
    HERO_GRADIENTS[memory.id % HERO_GRADIENTS.size]
  end
end
