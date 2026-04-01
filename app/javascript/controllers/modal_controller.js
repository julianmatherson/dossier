import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    document.documentElement.classList.add("has-modal")
    document.body.classList.add("has-modal")
  }

  disconnect() {
    document.documentElement.classList.remove("has-modal")
    document.body.classList.remove("has-modal")
  }

  close(event) {
    event?.preventDefault()
    document.documentElement.classList.remove("has-modal")
    document.body.classList.remove("has-modal")

    if (!this.frame) return

    this.frame.removeAttribute("src")
    this.frame.replaceChildren()
  }

  stop(event) {
    event.stopPropagation()
  }

  get frame() {
    return this.element.closest("turbo-frame")
  }
}
