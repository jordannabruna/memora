import { Controller } from "@hotwired/stimulus"

// Makes a toast (ToastComponent) go away on its own after a few seconds, or sooner through its
// close button. The countdown pauses while the pointer or the keyboard focus is on the toast, so
// it never vanishes while being read or closed. It also leaves before Turbo caches the page, so
// going back never brings an old notice back.
export default class extends Controller {
  static values = { duration: { type: Number, default: 5000 } }

  // Starts the countdown as soon as the toast shows up.
  connect() {
    this.resume()
  }

  // Stops the countdown of a toast taken off the page some other way.
  disconnect() {
    clearTimeout(this.timer)
  }

  // Fades the toast out (straight away for whoever prefers reduced motion) and takes it off the page.
  dismiss() {
    clearTimeout(this.timer)
    if (this.leaving) return
    this.leaving = true

    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      this.remove()
    } else {
      this.element.classList.add("toast-item--leaving")
      this.element.addEventListener("animationend", () => this.remove(), { once: true })
      setTimeout(() => this.remove(), 400)
    }
  }

  // Takes the toast off the page at once.
  remove() {
    this.element.remove()
  }

  // Holds the countdown while the toast is being looked at.
  pause() {
    clearTimeout(this.timer)
  }

  // Restarts the countdown from the full duration.
  resume() {
    if (this.leaving) return
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.dismiss(), this.durationValue)
  }
}
