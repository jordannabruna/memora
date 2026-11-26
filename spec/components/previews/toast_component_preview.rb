class ToastComponentPreview < ViewComponent::Preview
  # A notice, the toast confirming something that worked. It goes away by itself after 5 seconds;
  # reload the preview to see it again.
  def notice
    render(ToastComponent.new(message: "Memória atualizada."))
  end

  # An alert, the toast saying something didn't work.
  def alert
    render(ToastComponent.new(message: "Não foi possível salvar agora. Tente de novo.", tone: :alert))
  end

  # A message long enough to wrap, at the column's width.
  def long_message
    render(ToastComponent.new(message: "Sua conta será apagada em 30 dias. Mudou de ideia? É só entrar de novo até lá."))
  end
end
