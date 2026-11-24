import { Controller } from "@hotwired/stimulus"

// Makes the turbo-frame around this element load itself again after a few seconds. It sits on
// content that is only a stand-in — a photo still being prepared, or the earlier look of a photo
// whose new one is — so the frame keeps asking until the server answers with the real thing, which
// no longer carries this controller.
//
// When the stand-in is a photo already on screen, the answer waits to be drawn until the image
// replacing it has loaded, so the tile goes straight from one look to the other instead of
// blanking while the new file downloads.
export default class extends Controller {
  static values = { src: String, delay: { type: Number, default: 3000 } }

  // The longest the answer waits for its image: past it, the tile is drawn anyway.
  static imageWait = 10000

  connect() {
    this.frame = this.element.closest("turbo-frame")
    this.frame?.addEventListener("turbo:before-frame-render", this.waitForImage)
    this.timer = setTimeout(() => this.refresh(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timer)
    this.frame?.removeEventListener("turbo:before-frame-render", this.waitForImage)
  }

  refresh() {
    if (!this.frame) return

    if (this.frame.getAttribute("src") === this.srcValue) {
      this.frame.reload()
    } else {
      this.frame.src = this.srcValue
    }
  }

  // Holds the frame's new content back until its image is loaded and decoded, when this element
  // shows one that has loaded — one never loaded (lazy, out of sight) has nothing to keep on screen.
  waitForImage = (event) => {
    const shown = this.element.querySelector("img")
    const incoming = event.detail.newFrame.querySelector("img")
    if (event.target !== this.frame || !incoming || !shown?.complete || !shown.naturalWidth) return

    event.preventDefault()
    const resume = () => event.detail.resume()
    const probe = new Image()
    probe.src = incoming.src
    Promise.race([ probe.decode(), new Promise((done) => setTimeout(done, this.constructor.imageWait)) ])
      .then(resume, resume)
  }
}
