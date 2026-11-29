# The profile's "Exportar meus dados" block, in whatever state the person's latest export is: a
# button to ask for the package, its progress while the background job builds it, the download once
# it's ready (and for how long), a package that expired with a way to ask for a new one, or a
# visible failure with a way to try again. The same component is pushed over Turbo each time the
# export changes (Export#broadcast_status), replacing itself by its id.
#
# The broadcast alone can miss: a small package is ready in under a second, before a phone on a weak
# connection has subscribed to the stream, and the screen would stay on "Preparando seu pacote…"
# until reloaded. So while the export is in progress the block also asks for itself again (REFRESH).
class ExportStatusComponent < ViewComponent::Base
  # How often an export in progress asks for its own state, in milliseconds, and how many times:
  # ten minutes in all, longer than a large package takes. Slower than a photo tile's — the
  # broadcast is still the quick way the news arrives, this only covers the one it missed.
  REFRESH = { delay: 5000, max: 120 }.freeze

  # export is the person's latest, or nil when they never asked for one.
  def initialize(export:)
    @export = export
  end

  # Which of the five faces to show.
  def state
    if @export.nil? then :idle
    elsif @export.failed_or_stalled? then :failed
    elsif @export.expired? then :expired
    elsif @export.completed? then :completed
    else :in_progress
    end
  end

  # "Disponível por mais 6 dias." while the package can be downloaded. Relative on purpose: the app
  # runs in UTC, and a date would show the wrong day to someone in Brazil late in the evening.
  def availability
    return if @export.expires_at.nil?

    days = [ ((@export.expires_at - Time.current) / 1.day).ceil, 1 ].max
    "Disponível por mais #{helpers.pluralize(days, "dia", plural: "dias")}."
  end

  # How long every package stays available, for the expired notice.
  def available_for
    helpers.pluralize(Export::AVAILABLE_FOR.in_days.to_i, "dia", plural: "dias")
  end

  # "12 de 40 memórias" once the job knows the total; before that, nothing.
  def progress
    return if @export.memories_total.zero?

    "#{@export.memories_done} de #{helpers.pluralize(@export.memories_total, "memória", plural: "memórias")}"
  end

  # The package's size, for the download link.
  def package_size
    helpers.number_to_human_size(@export.package.byte_size) if @export.package.attached?
  end

  # Where the block in progress asks for its own state.
  def status_path
    export_path(@export)
  end

  # Where the download link leads.
  def download_path
    export_download_path(@export)
  end
end
