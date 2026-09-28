import { Controller } from "@hotwired/stimulus"

// Prevents a double tap from firing the same request twice: disables the submit button (and
// swaps in a loading label) the instant its form is submitted.
export default class extends Controller {
  static targets = ["button"]
  static values = { loadingLabel: String }

  disable() {
    this.buttonTarget.disabled = true

    if (this.hasLoadingLabelValue) {
      this.buttonTarget.textContent = this.loadingLabelValue
    }
  }
}
