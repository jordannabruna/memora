import { Controller } from "@hotwired/stimulus"

// Prevents a double tap from firing the same request twice: disables the submit button (and
// swaps in a loading label) the instant its form is submitted.
export default class extends Controller {
  static targets = ["button", "label"]
  static values = { loadingLabel: String }

  connect() {
    this.restore = this.restore.bind(this)
    window.addEventListener("pageshow", this.restore)
  }

  disconnect() {
    window.removeEventListener("pageshow", this.restore)
  }

  disable() {
    this.originalLabel ??= this.labelElement.textContent
    this.buttonTarget.disabled = true

    if (this.hasLoadingLabelValue) {
      this.labelElement.textContent = this.loadingLabelValue
    }
  }

  // Re-enables the button when the browser restores this page from its back-forward cache
  // (e.g. backing out of Google's consent screen), which would otherwise show it still loading.
  restore(event) {
    if (!event.persisted || this.originalLabel === undefined) return

    this.buttonTarget.disabled = false
    this.labelElement.textContent = this.originalLabel
  }

  // Only the label changes, so any icon inside the button (e.g. Google's logo) stays put.
  get labelElement() {
    return this.hasLabelTarget ? this.labelTarget : this.buttonTarget
  }
}
