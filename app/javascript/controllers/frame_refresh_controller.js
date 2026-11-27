import { Controller } from "@hotwired/stimulus"

// Makes the turbo-frame around this element load itself again. It sits on content that is only a
// stand-in — a photo still being prepared, or the earlier look of a photo whose new one is — so the
// frame keeps asking, every `delay` milliseconds, until the server answers with the real thing,
// which no longer asks — or until it has asked `maxRefreshes` times, when given, and gives up.
//
// It also recovers a photo whose image fails to load (the `retry` action, on the image's error):
// the frame loads itself again after a short wait that doubles each time, up to a few attempts,
// instead of the tile staying broken until the page is reloaded. The attempts are counted on the
// frame, which outlives the content each reload swaps, and start over once an image loads.
//
// When the stand-in is a photo already on screen, the answer waits to be drawn until the image
// replacing it has loaded, so the tile goes straight from one look to the other instead of
// blanking while the new file downloads.
export default class extends Controller {
  static values = {
    src: String,
    delay: Number,
    maxRefreshes: Number,
    retryDelay: { type: Number, default: 1000 },
    maxRetries: { type: Number, default: 4 }
  }

  // The longest the answer waits for its image: past it, the tile is drawn anyway.
  static imageWait = 10000

  // Starts asking again, when this is a stand-in (it has a delay), and retries at once an image
  // that already failed before this controller was connected.
  connect() {
    this.frame = this.element.closest("turbo-frame")
    this.frame?.addEventListener("turbo:before-frame-render", this.waitForImage)
    if (this.hasDelayValue && !this.refreshedEnough) this.timer = setTimeout(() => this.ask(), this.delayValue)

    const image = this.image
    if (image?.complete && image.getAttribute("src") && !image.naturalWidth) this.retry()
  }

  disconnect() {
    clearTimeout(this.timer)
    this.frame?.removeEventListener("turbo:before-frame-render", this.waitForImage)
  }

  // Asks for the stand-in again, counting the times on the frame, which outlives each answer.
  ask() {
    if (this.frame) this.frame.dataset.frameRefreshCount = this.refreshCount + 1
    this.refresh()
  }

  // How many times the frame has asked for itself on its own so far.
  get refreshCount() {
    return Number(this.frame?.dataset.frameRefreshCount || 0)
  }

  // Whether the frame has asked as many times as it may.
  get refreshedEnough() {
    return this.hasMaxRefreshesValue && this.refreshCount >= this.maxRefreshesValue
  }

  // Loads the frame again from where the tile asks for itself.
  refresh() {
    if (!this.frame) return

    if (this.frame.getAttribute("src") === this.srcValue) {
      this.frame.reload()
    } else {
      this.frame.src = this.srcValue
    }
  }

  // An image of the tile failed to load: loads the frame again after retryDelay, twice as long on
  // each attempt, and gives up after maxRetries, leaving the tile as it is.
  retry() {
    if (!this.frame) return

    const attempts = Number(this.frame.dataset.frameRefreshAttempts || 0)
    if (attempts >= this.maxRetriesValue) return

    this.frame.dataset.frameRefreshAttempts = attempts + 1
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.refresh(), this.retryDelayValue * 2 ** attempts)
  }

  // An image of the tile loaded: a later failure gets the full set of attempts again.
  loaded() {
    if (this.frame) delete this.frame.dataset.frameRefreshAttempts
  }

  // The image this element shows: the element itself, or the one inside it.
  get image() {
    return this.element.tagName === "IMG" ? this.element : this.element.querySelector("img")
  }

  // Holds the frame's new content back until its image is loaded and decoded, when this element
  // shows one that has loaded — one never loaded (lazy, out of sight, or broken) has nothing to
  // keep on screen.
  waitForImage = (event) => {
    const shown = this.image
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
