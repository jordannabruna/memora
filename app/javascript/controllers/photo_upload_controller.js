import { Controller } from "@hotwired/stimulus"

// Checks the chosen photos against the upload limits before anything leaves the phone. With
// direct upload the file goes straight to the bucket, so the server only gets to refuse it after
// it has been sent — this is what stops a 40MB file from being uploaded just to be rejected.
// When everything passes it submits the form, and Active Storage takes the upload from there.
export default class extends Controller {
  static targets = ["input", "buttons", "status", "error"]
  static values = { maxFiles: Number, maxFileSize: Number, contentTypes: Array }

  selected(event) {
    const files = Array.from(event.target.files)
    if (files.length === 0) return

    const problem = this.problemWith(files)
    if (problem) {
      event.target.value = ""
      this.show(problem)
      return
    }

    this.errorTarget.hidden = true
    this.element.requestSubmit()
  }

  // Uploads have started: no second batch until this one is through.
  busy() {
    this.buttonsTarget.classList.add("opacity-60", "pointer-events-none")
    this.statusTarget.hidden = false
  }

  // A file didn't reach the storage service. Active Storage would report it with an alert();
  // this takes over and lets the person try again.
  uploadFailed(event) {
    event.preventDefault()
    this.inputTargets.forEach((input) => {
      input.disabled = false
      input.value = ""
    })
    this.buttonsTarget.classList.remove("opacity-60", "pointer-events-none")
    this.statusTarget.hidden = true
    this.show("Não foi possível enviar. Confira a conexão e tente de novo.")
  }

  // The first reason this selection can't be sent, or null when it can.
  problemWith(files) {
    if (files.length > this.maxFilesValue) {
      return `Envie até ${this.maxFilesValue} fotos por vez. Você escolheu ${files.length}.`
    }

    const notAnImage = files.find((file) => !this.contentTypesValue.includes(file.type))
    if (notAnImage) return `“${notAnImage.name}” não é uma imagem JPEG, PNG ou WebP.`

    const megabytes = Math.round(this.maxFileSizeValue / (1024 * 1024))
    const tooLarge = files.find((file) => file.size > this.maxFileSizeValue)
    if (tooLarge) return `“${tooLarge.name}” tem mais de ${megabytes} MB.`

    return null
  }

  show(message) {
    this.errorTarget.textContent = message
    this.errorTarget.hidden = false
  }
}
