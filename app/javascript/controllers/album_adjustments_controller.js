import { Controller } from "@hotwired/stimulus"

// The album editor's presets and its brightness, contrast and saturation sliders
// (AlbumAdjustmentsComponent).
//
// While a slider moves, the photos on the editor preview the result with a CSS filter and nothing
// is sent: the server only hears "Aplicar". The filter is sepia(), when the album's filter has that
// tone, then brightness(), contrast() and saturate(): the same operations libvips applies to the
// derivative (AdjustableVips), in the same order and with the same numbers — the factor of each
// value is 1 + value × step and the tone's amount is the filter's, both from the server
// (Album::ADJUSTMENT_STEPS, Album::FILTER_TONES). So the preview goes the same way and about as far
// as the derivative will; it can still differ slightly where the photo clips to black or white,
// since each browser rounds in its own way. What the album keeps is what libvips generates once
// applied.
//
// A preset is only a shortcut to those values (Album::PRESETS): choosing one puts its values on the
// sliders and its tone in the form, and previews them like any others. It isn't saved on the tap:
// trying one preset after another then costs nothing, where saving each would have every photo's
// derivative generated again, and a preset can still be adjusted by hand before "Aplicar". Which
// preset is marked follows the values, never the last tap, so moving a slider afterwards unmarks it.
//
// A tile already showing an adjusted derivative switches to the photo as uploaded while the
// preview lasts, so the new values aren't stacked on top of the old ones.
export default class extends Controller {
  static targets = ["input", "output", "filter", "preset", "look", "apply", "restore"]
  static values = {
    steps: Object,
    tones: Object,
    presets: Object,
    savedFilter: String,
    photos: Array,
    adjusted: Boolean
  }

  connect() {
    this.preview()
  }

  // Puts the chosen preset's values on the sliders and its tone in the form, and previews them.
  choose({ target }) {
    const values = this.presetsValue[target.value]
    if (!values) return

    this.inputTargets.forEach((input) => { input.value = values[input.dataset.adjustment] })
    this.filterTarget.value = values.filter
    this.preview()
  }

  // Follows the sliders: their values on screen, the preset they make, the photos' filter and which
  // buttons make sense — "Aplicar" once something changed, "Restaurar original" once there is
  // something to go back from.
  preview() {
    const changed = this.changed

    this.inputTargets.forEach((input, index) => {
      this.outputTargets[index].textContent = signed(Number(input.value))
    })
    this.markPreset()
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

  // Checks the preset the values are exactly, and only that one — none when they are the person's
  // own — and names the look as AlbumAdjustmentsComponent#look_label does.
  markPreset() {
    const look = this.look
    const preset = Object.keys(this.presetsValue).find((name) => {
      const values = this.presetsValue[name]
      return Object.keys(values).every((key) => values[key] === look[key])
    })

    let label
    this.presetTargets.forEach((radio) => {
      radio.checked = radio.value === preset
      if (radio.checked) label = radio.labels[0].textContent.trim()
    })
    label ||= this.neutral ? this.lookTarget.dataset.originalLabel : this.lookTarget.dataset.customLabel
    // Only when it changes, so a screen reader hears it once, not at every step of the slider.
    if (this.lookTarget.textContent !== label) this.lookTarget.textContent = label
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

  // The values on screen, named as the album names them: the filter and each slider's number.
  get look() {
    const look = { filter: this.filterTarget.value }
    this.inputTargets.forEach((input) => { look[input.dataset.adjustment] = Number(input.value) })
    return look
  }

  // Whether the values are the photos as uploaded: no tone and every slider at 0.
  get neutral() {
    return !this.tonesValue[this.filterTarget.value] && this.inputTargets.every((input) => Number(input.value) === 0)
  }

  // Whether the filter or any slider is away from the value saved (the one it was rendered with).
  get changed() {
    return this.filterTarget.value !== this.savedFilterValue ||
      this.inputTargets.some((input) => input.value !== input.defaultValue)
  }

  // The CSS that approximates what libvips will make of the values: the tone first, as there.
  get filter() {
    const look = this.look
    const amount = this.tonesValue[look.filter]
    const tone = amount ? `${look.filter}(${amount}) ` : ""
    const factor = (name) => 1 + look[name] * this.stepsValue[name]

    return `${tone}brightness(${factor("brightness")}) contrast(${factor("contrast")}) saturate(${factor("saturation")})`
  }
}

// A value the way the slider shows it, as AlbumAdjustmentsComponent#signed writes it.
function signed(value) {
  if (value > 0) return `+${value}`
  if (value < 0) return `−${Math.abs(value)}`
  return "0"
}
