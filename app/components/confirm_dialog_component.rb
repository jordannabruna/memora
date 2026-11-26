# The app's own confirmation dialog, asked before anything that can't be undone (deleting a memory,
# a photo, a category, the account) in place of the browser's confirm(), which looks foreign, can't
# say which button is the safe one and puts "OK" on a deletion. One per page, in the layout: the
# confirm Stimulus controller hands it to Turbo as the way to answer every data-turbo-confirm.
#
# The safe answer is the highlighted button and takes the focus, so a hurried tap or Enter keeps
# things as they are; the destructive one is red and plain. Each form can name both buttons with
# data-confirm-accept and data-confirm-cancel ("Apagar" / "Manter memória"); without them, the
# defaults below.
class ConfirmDialogComponent < ViewComponent::Base
  # The destructive button's label when the form doesn't name it.
  DEFAULT_ACCEPT = "Confirmar".freeze

  # The safe button's label when the form doesn't name it.
  DEFAULT_CANCEL = "Cancelar".freeze
end
