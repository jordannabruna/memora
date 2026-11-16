# The profile's "Exportar meus dados" block, in whatever state the person's latest export is: a
# button to ask for the package, its progress while the background job builds it, the download once
# it's ready, or a visible failure with a way to try again. The same component is pushed over Turbo
# each time the export changes (Export#broadcast_status), replacing itself by its id.
class ExportStatusComponent < ViewComponent::Base
  # export is the person's latest, or nil when they never asked for one.
  def initialize(export:)
    @export = export
  end

  # Which of the four faces to show.
  def state
    if @export.nil? then :idle
    elsif @export.failed_or_stalled? then :failed
    elsif @export.completed? then :completed
    else :in_progress
    end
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

  # Where the download link leads.
  def download_path
    export_download_path(@export)
  end
end
