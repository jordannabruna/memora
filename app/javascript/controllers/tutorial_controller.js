import { Controller } from "@hotwired/stimulus"

// The minimum sideways travel, in pixels, for a swipe to change step — less than that is a tap or
// a wobble while scrolling.
const SWIPE_DISTANCE = 50

// Shows the first-use tutorial one step at a time. Every step is already in the page; this only
// decides which one is visible, fills the progress bars up to it, hides "Voltar" on the first
// step and swaps "Próximo" for the button that ends the tutorial on the last. Steps change by
// button, by the bars, by swiping on a phone and by the arrow keys. It also shrinks each step's
// drawing to the height left by the text and buttons, so nothing has to scroll on a short phone.
export default class extends Controller {
  static targets = ["slide", "stage", "dot", "back", "next", "finish", "skip"]
  static values = { index: { type: Number, default: 0 } }

  // Goes to the following step, if there is one.
  next() {
    this.show(this.indexValue + 1)
  }

  // Goes back one step, if there is one.
  previous() {
    this.show(this.indexValue - 1)
  }

  // Jumps to the step whose bar was pressed.
  goTo(event) {
    this.show(event.params.index)
  }

  // Arrow keys change step, unless a modifier is held (the browser's own shortcuts win).
  key(event) {
    if (event.altKey || event.ctrlKey || event.metaKey) return
    if (event.key === "ArrowRight") this.next()
    if (event.key === "ArrowLeft") this.previous()
  }

  // Where a swipe started.
  pointerDown(event) {
    this.swipeStart = event.clientX
  }

  // A swipe left goes forward and a swipe right goes back, as in any carousel on a phone.
  pointerUp(event) {
    if (this.swipeStart === undefined) return

    const distance = event.clientX - this.swipeStart
    this.swipeStart = undefined
    if (distance <= -SWIPE_DISTANCE) this.next()
    if (distance >= SWIPE_DISTANCE) this.previous()
  }

  // The browser took the gesture over (a vertical scroll): it's no swipe.
  pointerCancel() {
    this.swipeStart = undefined
  }

  // Scales the visible step's drawing down to the height its stage has, never up. zoom rather than
  // a transform, because zoom also shrinks the space the drawing takes, keeping it centered (and
  // leaves transform free for the step's entrance animation). 0.94 keeps a little air around it.
  fit() {
    const stage = this.stageTargets[this.indexValue]
    const drawing = stage?.firstElementChild
    if (!drawing) return

    drawing.style.zoom = 1
    const style = getComputedStyle(stage)
    const room = stage.clientHeight - parseFloat(style.paddingTop) - parseFloat(style.paddingBottom)
    drawing.style.zoom = Math.min(1, (room * 0.94) / drawing.offsetHeight)
  }

  // Moves to the given step, ignoring anything before the first or past the last.
  show(index) {
    if (index < 0 || index >= this.slideTargets.length) return
    this.indexValue = index
  }

  indexValueChanged(index, previousIndex) {
    const last = index === this.slideTargets.length - 1

    this.slideTargets.forEach((slide, i) => { slide.hidden = i !== index })
    this.fit()
    this.dotTargets.forEach((dot, i) => {
      dot.firstElementChild.classList.toggle("bg-primary", i <= index)
      dot.firstElementChild.classList.toggle("bg-white/20", i > index)
      if (i === index) dot.setAttribute("aria-current", "step")
      else dot.removeAttribute("aria-current")
    })

    // "Pular" says which step it was pressed on, so analytics can tell where people give up.
    if (this.hasSkipTarget) this.skipTarget.elements.step.value = index + 1

    // Invisible rather than hidden, so the progress bars beside it never shift.
    this.backTarget.classList.toggle("invisible", index === 0)

    // Whoever pressed "Próximo" to reach the last step keeps the focus where the button was, on
    // the one that replaces it, rather than losing it to the page.
    const hadFocus = this.nextTarget.contains(document.activeElement)
    this.nextTarget.hidden = last
    this.finishTarget.hidden = !last
    if (last && hadFocus) this.finishTarget.querySelector("button").focus()

    // Likewise for "Voltar" disappearing on the first step: the focus moves on to "Próximo".
    if (index === 0 && previousIndex !== undefined && this.backTarget.contains(document.activeElement)) {
      this.nextTarget.focus()
    }
  }
}
