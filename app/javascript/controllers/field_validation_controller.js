import { Controller } from "@hotwired/stimulus"
import { showFieldError, clearFieldError } from "lib/field_error"

// Replaces the browser's validation bubble ("Preencha este campo.") with Memora's own message
// under the field, for every form on the page. Set on <body> by the layouts, so any field with a
// native constraint (required, pattern…) gets it without wiring of its own.
//
// The message is the field's data-validation-message when it has one; otherwise "<label> não
// pode ficar em branco" for an empty required field — the server's own wording — and the
// field's title for a pattern it doesn't match.
export default class extends Controller {
  connect() {
    this.invalid = this.invalid.bind(this)
    this.changed = this.changed.bind(this)
    // invalid doesn't bubble, so it's caught on its way down.
    this.element.addEventListener("invalid", this.invalid, true)
    this.element.addEventListener("input", this.changed)
  }

  disconnect() {
    this.element.removeEventListener("invalid", this.invalid, true)
    this.element.removeEventListener("input", this.changed)
  }

  // Shows the message instead of the bubble, and focuses the form's first invalid field — the
  // bubble's job, which preventing it also prevents.
  invalid(event) {
    const field = event.target
    event.preventDefault()
    showFieldError(field, this.messageFor(field))

    const first = field.form?.querySelector(":invalid")
    if (first === field) field.focus()
  }

  // Clears the message as soon as the field is valid again.
  changed(event) {
    const field = event.target
    if (field.getAttribute?.("aria-invalid") === "true" && field.checkValidity()) clearFieldError(field)
  }

  messageFor(field) {
    if (field.dataset.validationMessage) return field.dataset.validationMessage
    if (field.validity.valueMissing) return `${this.labelOf(field)} não pode ficar em branco`
    if (field.validity.patternMismatch && field.title) return field.title
    return field.validationMessage
  }

  // The field's label, as the person reads it, with only its first letter capitalized.
  labelOf(field) {
    const text = (field.labels?.[0]?.textContent || "Este campo").trim().replace(/\s+/g, " ")
    return text.charAt(0).toUpperCase() + text.slice(1).toLowerCase()
  }
}
