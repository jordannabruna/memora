import { Controller } from "@hotwired/stimulus"

// Scrolls a sideways-scrolling row so this element is visible: the applied category chip may sit
// past the screen's edge, and the person should see which one is on without hunting for it. Only
// the row scrolls — "nearest" keeps the page itself where it is.
//
// The same goes for the album editor's sticker mode, whose panel covers the bottom of the screen:
// the photos as the mode starts, and the slot whose catalog the panel opens. Their
// scroll-margin-bottom is the panel's height, so the page scrolls just enough to keep them in sight
// above it, and not at all when they already are.
export default class extends Controller {
  connect() {
    this.element.scrollIntoView({ block: "nearest", inline: "center" })
  }
}
