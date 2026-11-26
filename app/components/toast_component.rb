# A short-lived notice floating at the top of the phone column ("Memória atualizada.",
# "Adicionada às favoritas.") instead of a banner pushed into the page's body, so it never shifts
# what the person is looking at. It goes away on its own after a few seconds (the toast Stimulus
# controller) and can be closed sooner. Rendered into the layout's #toasts container, from the
# flash on a full page load (ApplicationHelper#flash_toasts) or appended to it by a Turbo Stream
# (ApplicationHelper#turbo_stream_toast).
class ToastComponent < ViewComponent::Base
  # The colors of each tone: a notice confirms something that worked, an alert says something didn't.
  TONES = {
    notice: "bg-[#1C1410] text-[#FAF6EE]",
    alert: "bg-[#FAE8E4] text-[#A83D30] border border-[#F0C4BB]"
  }.freeze

  # message is the text to show; tone is :notice or :alert.
  def initialize(message:, tone: :notice)
    @message = message
    @tone = TONES.key?(tone.to_sym) ? tone.to_sym : :notice
  end

  attr_reader :message

  # The tone's colors.
  def tone_classes
    TONES.fetch(@tone)
  end

  # The ARIA role: an alert asks for attention right away, a notice waits for the screen reader
  # to finish what it's saying.
  def role
    @tone == :alert ? "alert" : "status"
  end

  # The live-region politeness matching the role.
  def live
    @tone == :alert ? "assertive" : "polite"
  end

  # Nothing to show for a blank message, so an empty flash never leaves an empty pill behind.
  def render?
    message.present?
  end
end
