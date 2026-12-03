import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Answers every data-turbo-confirm with the app's own dialog (ConfirmDialogComponent) instead of
// the browser's confirm(). Turbo calls ask() with the question, the form and the button that
// submitted it, and waits for the promise: true submits, false leaves the page as it was.
//
// The safe button gets the focus, so Enter or a hurried tap keeps things. Esc and a tap on the
// backdrop also cancel. The form, or the button itself, can name the two buttons with
// data-confirm-accept and data-confirm-cancel; otherwise they keep the labels they were rendered with.
// data-confirm-image puts a picture of what is about to go above the question.
export default class extends Controller {
  static targets = ["message", "accept", "cancel", "image"]

  // Becomes Turbo's way of confirming, remembering the buttons' default labels.
  connect() {
    this.defaults = { accept: this.acceptTarget.textContent.trim(), cancel: this.cancelTarget.textContent.trim() }
    this.ask = this.ask.bind(this)
    Turbo.config.forms.confirm = this.ask
  }

  // Leaves Turbo's own confirm() in place again and turns down any question still open.
  disconnect() {
    if (Turbo.config.forms.confirm === this.ask) Turbo.config.forms.confirm = undefined
    this.finish(false)
  }

  // Opens the dialog with the question and the labels for this form, resolving with the answer.
  ask(message, form, submitter) {
    this.finish(false)

    this.messageTarget.textContent = message
    this.acceptTarget.textContent = this.label("confirmAccept", form, submitter) || this.defaults.accept
    this.cancelTarget.textContent = this.label("confirmCancel", form, submitter) || this.defaults.cancel
    this.showImage(this.label("confirmImage", form, submitter))

    this.element.showModal()
    this.cancelTarget.focus()

    return new Promise((resolve) => { this.resolve = resolve })
  }

  // The destructive button: go ahead.
  accept() {
    this.finish(true)
  }

  // The safe button, and Esc (the dialog's cancel event): keep things as they are.
  cancel(event) {
    event?.preventDefault()
    this.finish(false)
  }

  // A click on the backdrop. The dialog's content fills it, so only the backdrop is the dialog itself.
  backdrop(event) {
    if (event.target === this.element) this.finish(false)
  }

  // The dialog closed some other way (a form method="dialog", the browser): count it as a no.
  closed() {
    this.finish(false)
  }

  // Closes the dialog and gives Turbo the answer, once.
  finish(answer) {
    const resolve = this.resolve
    this.resolve = null
    if (this.element.open) this.element.close()
    resolve?.(answer)
  }

  // Shows the picture of what is about to go, or hides the image when the question brings none, so
  // one question's photo never shows up in the next.
  showImage(url) {
    if (!this.hasImageTarget) return

    if (url) {
      this.imageTarget.src = url
      this.imageTarget.hidden = false
    } else {
      this.imageTarget.removeAttribute("src")
      this.imageTarget.hidden = true
    }
  }

  // A label named on the button that submitted, or else on its form.
  label(name, form, submitter) {
    return submitter?.dataset?.[name] || form?.dataset?.[name]
  }
}
