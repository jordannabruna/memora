class ConfirmDialogComponentPreview < ViewComponent::Preview
  # The dialog lives in the application layout, which previews render inside, so these previews
  # are the buttons that open it. Tap one to see the question with the form's own labels; the
  # dialog answers without sending anything, since the forms point nowhere.
  def deleting_a_memory
    render_with_template(locals: {
      label: "Apagar memória",
      question: "Apagar “Show no parque” e 3 fotos? Não será possível recuperar depois.",
      accept: "Apagar", cancel: "Manter memória"
    })
  end

  # With no labels named on the form, the dialog's defaults: Confirmar and Cancelar.
  def default_labels
    render_with_template(template: "confirm_dialog_component_preview/deleting_a_memory", locals: {
      label: "Excluir", question: "Excluir este item? Não será possível recuperar depois.",
      accept: nil, cancel: nil
    })
  end
end
