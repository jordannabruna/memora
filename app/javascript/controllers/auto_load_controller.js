import { Controller } from "@hotwired/stimulus"

// Follows a "load more" link by itself once it scrolls near the screen, so the timeline keeps
// going without a tap. Fires once: the response replaces the link (with the next one, or with the
// end-of-list marker), and that new element connects its own controller.
//
// Whichever way the link is followed, the address bar takes its URL, so the page loaded so far is
// in the URL: reloading, or coming back, shows everything up to it.
export default class extends Controller {
  connect() {
    this.element.addEventListener("click", this.remember)
    this.observer = new IntersectionObserver(this.load, { rootMargin: "600px 0px" })
    this.observer.observe(this.element)
  }

  disconnect() {
    this.element.removeEventListener("click", this.remember)
    this.observer.disconnect()
  }

  // Clicks the link the first time it comes into range, and stops watching.
  load = ([entry]) => {
    if (!entry.isIntersecting) return

    this.observer.disconnect()
    this.element.click()
  }

  // Puts the link's page in the address bar without a new history entry, keeping Turbo's own
  // history state so back and forward keep working.
  remember = () => {
    history.replaceState(history.state, "", this.element.href)
  }
}
