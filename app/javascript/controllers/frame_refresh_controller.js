import { Controller } from "@hotwired/stimulus"

// Makes the turbo-frame around this element load itself again after a few seconds. It sits on
// content that is only a stand-in — a photo still being prepared — so the frame keeps asking
// until the server answers with the real thing, which no longer carries this controller.
export default class extends Controller {
  static values = { src: String, delay: { type: Number, default: 3000 } }

  connect() {
    this.timer = setTimeout(() => this.refresh(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  refresh() {
    const frame = this.element.closest("turbo-frame")
    if (!frame) return

    if (frame.getAttribute("src") === this.srcValue) {
      frame.reload()
    } else {
      frame.src = this.srcValue
    }
  }
}
