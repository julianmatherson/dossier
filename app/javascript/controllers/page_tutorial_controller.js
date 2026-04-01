import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { key: String, storageId: String }
  static targets = ["modal", "primaryButton", "slide", "dot", "nextButton", "prevButton"]

  connect() {
    if (!this.hasModalTarget || !this.keyValue) return

    this.syncVisibility()
    this.storageEnabled = this.storageAvailable()
    this.storageKey = this.storageEnabled && this.hasStorageIdValue ? `page-tutorial:v1:${this.storageIdValue}:${this.keyValue}` : null

    if (this.storageKey && window.localStorage.getItem(this.storageKey)) return

    this.show()
  }

  disconnect() {
    this.unbindKeyboard()
    document.body.classList.remove("has-page-tutorial")
  }

  show(event) {
    event?.preventDefault()
    if (!this.hasModalTarget) return

    this.markSeen()
    this.modalTarget.hidden = false
    this.syncVisibility()
    this.modalTarget.classList.add("is-visible")
    document.body.classList.add("has-page-tutorial")
    this.setupCarousel()
    this.bindKeyboard()

    requestAnimationFrame(() => {
      if (this.hasPrimaryButtonTarget) {
        this.primaryButtonTarget.focus()
      }
    })
  }

  dismiss(event) {
    event?.preventDefault()
    if (!this.hasModalTarget) return

    this.modalTarget.hidden = true
    this.syncVisibility()
    this.modalTarget.classList.remove("is-visible")
    document.body.classList.remove("has-page-tutorial")
    this.unbindKeyboard()
  }

  next(event) {
    event?.preventDefault()
    if (!this.hasSlideTarget) {
      this.dismiss()
      return
    }

    if (this.currentSlideIndex >= this.totalSlides - 1) {
      this.dismiss()
      return
    }

    this.currentSlideIndex += 1
    this.updateCarousel()
  }

  previous(event) {
    event?.preventDefault()
    if (!this.hasSlideTarget || this.currentSlideIndex <= 0) return

    this.currentSlideIndex -= 1
    this.updateCarousel()
  }

  goTo(event) {
    event.preventDefault()
    if (!this.hasSlideTarget) return

    const index = Number.parseInt(event.currentTarget.dataset.index, 10)
    if (Number.isNaN(index)) return

    this.currentSlideIndex = Math.min(Math.max(index, 0), this.totalSlides - 1)
    this.updateCarousel()
  }

  bindKeyboard() {
    if (this.keydownHandler) return

    this.keydownHandler = (event) => {
      if (this.modalTarget.hidden) return

      if (event.key === "Escape") {
        this.dismiss()
      } else if (event.key === "ArrowRight") {
        this.next()
      } else if (event.key === "ArrowLeft") {
        this.previous()
      }
    }

    document.addEventListener("keydown", this.keydownHandler)
  }

  unbindKeyboard() {
    if (!this.keydownHandler) return

    document.removeEventListener("keydown", this.keydownHandler)
    this.keydownHandler = null
  }

  markSeen() {
    if (!this.storageKey) return

    try {
      window.localStorage.setItem(this.storageKey, "seen")
    } catch (error) {
      // Ignore localStorage failures and fall back to showing the guide again.
    }
  }

  setupCarousel() {
    if (!this.hasSlideTarget) return

    this.totalSlides = this.slideTargets.length
    this.currentSlideIndex = 0
    this.updateCarousel()
  }

  updateCarousel() {
    if (!this.hasSlideTarget) return

    const lastIndex = this.totalSlides - 1

    this.slideTargets.forEach((slide, index) => {
      const active = index === this.currentSlideIndex
      slide.classList.toggle("is-active", active)
      slide.setAttribute("aria-hidden", active ? "false" : "true")
    })

    if (this.hasDotTarget) {
      this.dotTargets.forEach((dot, index) => {
        dot.classList.toggle("is-active", index === this.currentSlideIndex)
      })
    }

    if (this.hasPrevButtonTarget) {
      this.prevButtonTarget.disabled = this.currentSlideIndex === 0
    }

    if (this.hasNextButtonTarget) {
      this.nextButtonTarget.textContent = this.currentSlideIndex === lastIndex ? "Got it" : "Next"
    }
  }

  storageAvailable() {
    try {
      const testKey = "__page_tutorial__"
      window.localStorage.setItem(testKey, testKey)
      window.localStorage.removeItem(testKey)
      return true
    } catch (error) {
      return false
    }
  }

  syncVisibility() {
    this.modalTarget.style.display = this.modalTarget.hidden ? "none" : "grid"
  }
}
