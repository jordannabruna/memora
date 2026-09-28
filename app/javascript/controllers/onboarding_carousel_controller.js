import { Controller } from "@hotwired/stimulus"

// Drives the onboarding hero's slide carousel: swaps headline/subtitle/background and updates
// the dot indicators. Purely client-side — signing in (below the carousel) is a separate action.
export default class extends Controller {
  static targets = ["dot", "title", "subtitle", "nextButton", "signInCta", "signInCaption"]
  static values = {
    slides: Array,
    index: { type: Number, default: 0 }
  }

  next() {
    if (this.indexValue < this.slidesValue.length - 1) {
      this.indexValue += 1
    }
  }

  goTo(event) {
    this.indexValue = Number(event.params.index)
  }

  indexValueChanged() {
    const slide = this.slidesValue[this.indexValue]
    if (!slide) return

    this.titleTarget.textContent = slide.title
    this.subtitleTarget.textContent = slide.subtitle
    this.element.style.background = slide.gradient

    this.dotTargets.forEach((dot, i) => {
      const active = i === this.indexValue
      dot.style.flexGrow = active ? 2 : 1
      dot.style.background = active ? "#C97B2E" : "rgba(255,255,255,0.2)"
    })

    // invisible (not hidden): the CTA block keeps a constant height across slides, so neither
    // button ever jumps position when the other one appears or disappears.
    this.nextButtonTarget.classList.toggle("invisible", this.indexValue === this.slidesValue.length - 1)

    this.signInCtaTarget.classList.toggle("invisible", !slide.show_sign_in)

    this.signInCaptionTarget.classList.toggle("hidden", !slide.cta)
    if (slide.cta) this.signInCaptionTarget.textContent = slide.cta
  }
}
