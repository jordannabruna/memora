import { Controller } from "@hotwired/stimulus"
import { showFieldError, clearFieldError } from "lib/field_error"

// The timeline's period: two month fields and "Aplicar período". Applying with neither month
// chosen used to just close the panel with nothing changed; it now says what's missing, in the
// same message style as every other field. Also dims an empty month field to the placeholder
// color, since a month field has no placeholder of its own and its blank state ("--------- de
// ----") otherwise reads as something typed.
export default class extends Controller {
  static targets = [ "from", "to", "fields", "apply" ]

  connect() {
    this.markEmpty()
  }

  // Runs before clean-query turns the form into a visit: stops a period with no month at all.
  // Only for "Aplicar período" itself — Enter in the search field submits the same form, through
  // its own hidden default button, and must search whatever the period says.
  check(event) {
    if (event.submitter !== this.applyTarget || !this.empty) return

    event.preventDefault()
    event.stopImmediatePropagation()
    showFieldError(this.fromTarget, "Escolha pelo menos um mês.", this.fieldsTarget)
    this.fromTarget.focus()
  }

  // Keeps the dimmed look and the message in step with what the fields hold.
  markEmpty() {
    for (const field of [ this.fromTarget, this.toTarget ]) field.toggleAttribute("data-empty", field.value === "")
    if (!this.empty) clearFieldError(this.fromTarget)
  }

  get empty() {
    return this.fromTarget.value === "" && this.toTarget.value === ""
  }
}
