import { Controller } from "@hotwired/stimulus"

// Scrolls a sideways-scrolling row so this element is visible: the applied category chip may sit
// past the screen's edge, and the person should see which one is on without hunting for it. Only
// the row scrolls — "nearest" keeps the page itself where it is.
export default class extends Controller {
  connect() {
    this.element.scrollIntoView({ block: "nearest", inline: "center" })
  }
}
