import { Controller } from "@hotwired/stimulus"

// The album editor's brightness, contrast and saturation sliders (AlbumAdjustmentsComponent).
//
// While a slider moves, the photos on the editor preview the result with a CSS filter and nothing
// is sent: the server only hears "Aplicar". The filter is brightness(), contrast() and saturate(),
// the same three operations libvips applies to the derivative (AdjustableVips), in the same order
// and with the same factor for each value: 1 + value × step, the steps coming from the server
// (Album::ADJUSTMENT_STEPS). So the preview goes the same way and about as far as the derivative
// will; it can still differ slightly where the photo clips to black or white, since each browser
// rounds in its own way. What the album keeps is what libvips generates once applied.
//
// A tile already showing an adjusted derivative switches to the photo as uploaded while the
// preview lasts, so the new values aren't stacked on top of the old ones.
export default class extends Controller {
  static targets = ["input", "output", "apply", "restore"]
  static values = { steps: Object, photos: Array, adjusted: Boolean }

  connect() {
    this.preview()
  }

  // Follows the sliders: their values on screen, the photos' filter and which buttons make sense —
  // "Aplicar" once something changed, "Restaurar original" once there is something to go back from.
  preview() {
    const changed = this.changed

    this.inputTargets.forEach((input, index) => {
      this.outputTargets[index].textContent = signed(Number(input.value))
    })
    this.applyTarget.disabled = !changed
    this.restoreTarget.disabled = !(changed || this.adjustedValue)
    this.photosValue.forEach((photo) => this.previewPhoto(photo, changed))
  }

  // Keeps a second tap from sending the same values again while the first is on its way. The
  // editor is redrawn when the answer arrives.
  submit() {
    this.applyTarget.disabled = true
    this.restoreTarget.disabled = true
  }

  // Filters one tile's image with the sliders' values, from the photo as uploaded, or takes the
  // filter off when the sliders are back where they were saved.
  previewPhoto({ frame, src }, changed) {
    const image = document.getElementById(frame)?.querySelector("img")
    if (!image) return

    if (changed) {
      if (src && !image.dataset.adjustedSrc) {
        image.dataset.adjustedSrc = image.getAttribute("src")
        image.src = src
      }
      image.style.filter = this.filter
    } else {
      if (image.dataset.adjustedSrc) {
        image.src = image.dataset.adjustedSrc
        delete image.dataset.adjustedSrc
      }
      image.style.filter = ""
    }
  }

  // Whether any slider is away from the value saved (the one it was rendered with).
  get changed() {
    return this.inputTargets.some((input) => input.value !== input.defaultValue)
  }

  // The CSS that approximates what libvips will make of the sliders' values.
  get filter() {
    const factor = (name) => {
      const input = this.inputTargets.find((target) => target.dataset.adjustment === name)
      return 1 + Number(input.value) * this.stepsValue[name]
    }

    return `brightness(${factor("brightness")}) contrast(${factor("contrast")}) saturate(${factor("saturation")})`
  }
}

// A value the way the slider shows it, as AlbumAdjustmentsComponent#signed writes it.
function signed(value) {
  if (value > 0) return `+${value}`
  if (value < 0) return `−${Math.abs(value)}`
  return "0"
}
