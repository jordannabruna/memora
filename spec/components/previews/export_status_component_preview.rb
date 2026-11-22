class ExportStatusComponentPreview < ViewComponent::Preview
  # Never asked for a package.
  def idle
    render(ExportStatusComponent.new(export: nil))
  end

  # The background job halfway through.
  def in_progress
    render(ExportStatusComponent.new(export: Export.new(id: 1, status: :processing, memories_total: 40, memories_done: 12, updated_at: Time.current)))
  end

  # The package was ready, but its window to download closed.
  def expired
    render(ExportStatusComponent.new(export: Export.new(id: 1, status: :completed, expires_at: 1.day.ago, updated_at: 8.days.ago)))
  end

  # The job failed, or died with the instance.
  def failed
    render(ExportStatusComponent.new(export: Export.new(id: 1, status: :failed, updated_at: Time.current)))
  end
end
