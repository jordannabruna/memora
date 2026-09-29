import { Controller } from "@hotwired/stimulus"

// Drives the onboarding hero's slide carousel: swaps headline/subtitle/background and updates
// the dot indicators. Purely client-side — signing in (below the carousel) is a separate action.
export default class extends Controller {
  static targets = ["dot", "title", "subtitle", "nextButton", "signInCaption", "signInButton"]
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

    // Only ever invisible, never hidden: the CTA grid keeps every row's space reserved, so no
    // button jumps position between slides. The last slide has no "Próximo", so the Google
    // button takes its row instead of sitting below an empty gap.
    const last = this.indexValue === this.slidesValue.length - 1
    this.nextButtonTarget.classList.toggle("invisible", last)
    this.signInCaptionTarget.classList.toggle("invisible", !slide.cta)
    this.signInButtonTarget.classList.toggle("invisible", !slide.show_sign_in)
    this.signInButtonTarget.style.gridArea = last ? "1 / 1" : "3 / 1"
  }
}
