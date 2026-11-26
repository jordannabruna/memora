module ApplicationHelper
  # The flash keys a toast shows. Only these two: the flash also carries signals that aren't for
  # the person to read (analytics_reset) or that need a list of their own (rejected_files).
  TOAST_FLASH_KEYS = %w[notice alert].freeze

  # The flash's notice and alert as toasts, for the layout's #toasts container.
  def flash_toasts
    safe_join(TOAST_FLASH_KEYS.filter_map do |key|
      render(ToastComponent.new(message: flash[key], tone: key)) if flash[key].present?
    end)
  end

  # A Turbo Stream that floats a toast over the page, for responses that change the page in place
  # instead of redirecting, e.g. <%= turbo_stream_toast "Adicionada às favoritas." %>.
  def turbo_stream_toast(message, tone: :notice)
    turbo_stream.append "toasts", ToastComponent.new(message:, tone:)
  end
end
