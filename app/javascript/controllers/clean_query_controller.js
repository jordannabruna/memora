import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Submits a GET form as a Turbo visit to a URL carrying only the fields that were filled in. The
// timeline's filters live in the URL, and a plain submission would fill it with empty parameters
// ("?q=parque&from=&to=") for every filter left alone. Without JavaScript the form still submits
// normally — the empty parameters are harmless, just untidy.
export default class extends Controller {
  submit(event) {
    event.preventDefault()

    const params = new URLSearchParams()
    for (const [name, value] of new FormData(this.element)) {
      if (value.toString().trim() !== "") params.append(name, value)
    }

    const url = new URL(this.element.action)
    url.search = params.toString()
    Turbo.visit(url.toString())
  }
}
