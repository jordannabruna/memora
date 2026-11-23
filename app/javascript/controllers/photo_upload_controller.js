import { Controller } from "@hotwired/stimulus"
import { DirectUpload } from "@rails/activestorage"

// How many files travel at once. A phone on mobile data gains little from more, and each one
// in flight gets its own visible progress.
const CONCURRENT_UPLOADS = 3

// Sends the chosen photos straight to the storage service, one upload per file, each with its
// own progress bar. A file that fails doesn't stop the others: it stays in the list with a way
// to try again, and the ones that made it can still be added to the album.
//
// It drives Active Storage's DirectUpload itself instead of letting the form do it: the form's
// built-in flow sends the files in a single queue and gives up on the whole batch at the first
// error, which is exactly what a large batch on a bad connection can't afford.
export default class extends Controller {
  static targets = ["input", "buttons", "list", "row", "submit", "error"]
  static values = { maxFiles: Number, maxFileSize: Number, maxPngPixels: Number, contentTypes: Array }

  connect() {
    this.uploads = []
    this.submitted = false
    this.attachFailed = false
  }

  // Checks the selection against the upload limits before anything leaves the phone — with
  // direct upload the server only gets to refuse a file after it has been sent — and then
  // starts uploading. The field is emptied either way: the files are held here from now on.
  async selected(event) {
    const input = event.target
    const files = Array.from(input.files)
    if (files.length === 0) return

    const problem = await this.problemWith(files)
    input.value = ""
    if (problem) {
      this.show(problem)
      return
    }

    this.errorTarget.hidden = true
    this.listTarget.replaceChildren()
    this.uploads = files.map((file) => this.addRow(file, input.dataset.directUploadUrl))
    this.pump()
  }

  // Sends again the one file whose "try again" was tapped.
  retry(event) {
    const row = event.target.closest("li")
    const upload = this.uploads.find((candidate) => candidate.row === row)
    if (!upload || upload.state !== "failed") return

    upload.state = "waiting"
    this.render(upload)
    this.pump()
  }

  // Adds the photos that did upload, leaving the failed ones behind.
  submitUploaded() {
    this.submit()
  }

  // The request that adds the uploaded photos to the album came back. When it didn't work — the
  // connection dropped, or the server was out — the files are already in the storage service, so
  // nothing is sent again: the person just gets the button to ask once more.
  submitEnded(event) {
    if (event.detail.success) return

    this.submitted = false
    this.attachFailed = true
    this.show("As fotos foram enviadas, mas não foi possível adicioná-las ao álbum. Tente de novo.")
    this.refresh()
  }

  // Starts as many waiting uploads as there is room for, then brings the form up to date.
  pump() {
    const inFlight = this.uploads.filter((upload) => upload.state === "uploading").length

    this.uploads
      .filter((upload) => upload.state === "waiting")
      .slice(0, Math.max(CONCURRENT_UPLOADS - inFlight, 0))
      .forEach((upload) => this.start(upload))

    this.refresh()
  }

  start(upload) {
    upload.state = "uploading"
    this.render(upload)

    const delegate = {
      directUploadWillStoreFileWithXHR: (request) => {
        request.upload.addEventListener("progress", (event) => this.progressed(upload, event))
      }
    }

    new DirectUpload(upload.file, upload.url, delegate).create((error, blob) => {
      if (error) {
        upload.state = "failed"
      } else {
        upload.state = "done"
        upload.signedId = blob.signed_id
      }

      this.render(upload)
      this.pump()
    })
  }

  progressed(upload, event) {
    if (!event.lengthComputable) return

    const percent = Math.round((event.loaded / event.total) * 100)
    this.part(upload, "bar").value = percent
    this.part(upload, "state").textContent = `${percent}%`
  }

  // Decides what the person can do now. While anything is still travelling, nothing: a second
  // tap would send the same photos twice. Once it all arrived, the photos are added without
  // asking. If some failed, it waits for the person to try again or go on without them.
  refresh() {
    if (this.submitted) return

    const busy = this.uploads.some((upload) => ["waiting", "uploading"].includes(upload.state))
    const done = this.uploads.filter((upload) => upload.state === "done").length
    const failed = this.uploads.some((upload) => upload.state === "failed")

    if (!busy && !failed && !this.attachFailed && done > 0) {
      this.submit()
      return
    }

    // Choosing again is only open when no uploaded photo is waiting to be added, so one batch
    // never grows past the limit the server accepts.
    this.lock(busy || done > 0)
    this.submitTarget.hidden = !((failed || this.attachFailed) && done > 0)
    this.submitTarget.disabled = busy
    this.submitTarget.textContent = done === 1 ? "Adicionar 1 foto" : `Adicionar ${done} fotos`
  }

  // Hands the server the signed id of every file that reached the storage service.
  submit() {
    if (this.submitted) return
    this.submitted = true
    this.errorTarget.hidden = true

    this.element.querySelectorAll("input[type=hidden][name='media[files][]']").forEach((field) => field.remove())
    this.uploads.filter((upload) => upload.state === "done").forEach((upload) => {
      const field = document.createElement("input")
      field.type = "hidden"
      field.name = "media[files][]"
      field.value = upload.signedId
      this.element.appendChild(field)
    })

    this.lock(true)
    this.submitTarget.disabled = true
    this.element.requestSubmit()
  }

  // Puts a file in the list, waiting for its turn.
  addRow(file, url) {
    const row = this.rowTarget.content.firstElementChild.cloneNode(true)
    const upload = { file, url, row, state: "waiting", signedId: null }

    this.part(upload, "name").textContent = file.name
    this.part(upload, "bar").setAttribute("aria-label", `Envio de ${file.name}`)
    this.listTarget.appendChild(row)
    this.render(upload)

    return upload
  }

  // Shows a file's row in its current state.
  render(upload) {
    const labels = { waiting: "Na fila", uploading: "Enviando…", done: "Enviada", failed: "" }
    const bar = this.part(upload, "bar")

    upload.row.dataset.state = upload.state
    this.part(upload, "state").textContent = labels[upload.state]
    this.part(upload, "failure").hidden = upload.state !== "failed"
    bar.hidden = upload.state === "failed"
    if (upload.state === "waiting") bar.value = 0
    if (upload.state === "done") bar.value = 100
  }

  part(upload, name) {
    return upload.row.querySelector(`[data-part="${name}"]`)
  }

  // Turns the gallery and camera buttons off or back on.
  lock(locked) {
    this.inputTargets.forEach((input) => { input.disabled = locked })
    this.buttonsTarget.classList.toggle("opacity-60", locked)
    this.buttonsTarget.classList.toggle("pointer-events-none", locked)
  }

  // The first reason this selection can't be sent, or null when it can.
  async problemWith(files) {
    if (files.length > this.maxFilesValue) {
      return `Envie até ${this.maxFilesValue} fotos por vez. Você escolheu ${files.length}.`
    }

    const notAnImage = files.find((file) => !this.contentTypesValue.includes(file.type))
    if (notAnImage) return `“${notAnImage.name}” não é uma imagem JPEG, PNG ou WebP.`

    const megabytes = Math.round(this.maxFileSizeValue / (1024 * 1024))
    const tooLarge = files.find((file) => file.size > this.maxFileSizeValue)
    if (tooLarge) return `“${tooLarge.name}” tem mais de ${megabytes} MB.`

    const megapixels = Math.round(this.maxPngPixelsValue / 1000000)
    const tooManyPixels = await this.pngOverPixelLimit(files)
    if (tooManyPixels) return `“${tooManyPixels.name}” tem mais de ${megapixels} megapixels, o máximo para PNG. Salve em JPEG para enviar.`

    return null
  }

  // The first file that is a PNG with more pixels than the server accepts, or undefined. Goes by
  // the file's own first bytes, whatever its name says, and reads only those 24: decoding a huge
  // image just to measure it could take the phone's browser down, the very thing the limit spares
  // the server.
  async pngOverPixelLimit(files) {
    for (const file of files) {
      const header = new DataView(await file.slice(0, 24).arrayBuffer())
      const png = header.byteLength === 24 &&
        header.getUint32(0) === 0x89504e47 && header.getUint32(4) === 0x0d0a1a0a && // the signature
        header.getUint32(12) === 0x49484452 // "IHDR", holding width and height
      if (png && header.getUint32(16) * header.getUint32(20) > this.maxPngPixelsValue) return file
    }
  }

  show(message) {
    this.errorTarget.textContent = message
    this.errorTarget.hidden = false
  }
}
