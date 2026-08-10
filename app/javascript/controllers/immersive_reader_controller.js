import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["paper", "popover", "term", "result"]
  static values = { explanationUrl: String, vocabularyUrl: String }

  connect() {
    this.textScale = Number(localStorage.getItem("lumaTextScale") || "1")
    this.applyTextScale()
    this.closeOnEscape = (event) => event.key === "Escape" && this.closePopover()
    document.addEventListener("keydown", this.closeOnEscape)
  }

  disconnect() {
    this.explanationRequest?.abort()
    document.removeEventListener("keydown", this.closeOnEscape)
  }

  explainSelection(event) {
    window.setTimeout(() => {
      const selection = window.getSelection()
      const term = selection?.toString().trim().replace(/\s+/g, " ")
      if (!term || term.length > 60 || term.split(" ").length > 7) return

      const range = selection.getRangeAt(0)
      const line = this.lineFor(range.commonAncestorContainer)
      if (!line || !this.paperTarget.contains(line)) return

      const rect = range.getBoundingClientRect()
      this.openPopover(term, line.textContent.trim(), rect, event)
      selection.removeAllRanges()
    }, 20)
  }

  async openPopover(term, sentence, rect) {
    this.explanationRequest?.abort()
    const request = new AbortController()
    this.explanationRequest = request
    this.currentLookupId = null
    this.currentVocabularyEntryId = null
    this.currentSaved = false
    this.termTarget.textContent = term
    this.resultTarget.innerHTML = `<div class="explanation-loading"><span></span> Finding the meaning in context…</div>`
    this.popoverTarget.hidden = false
    this.positionPopover(rect)

    try {
      const response = await fetch(this.explanationUrlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content
        },
        body: JSON.stringify({ term, sentence }),
        signal: request.signal
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error || "Explanation unavailable")
      if (this.explanationRequest !== request) return

      this.renderExplanation(data)
    } catch (error) {
      if (error.name === "AbortError" || this.explanationRequest !== request) return
      this.resultTarget.innerHTML = `<p class="explanation-error">${this.escape(error.message)}</p>`
    }
  }

  renderExplanation(data) {
    this.currentLookupId = Number(data.lookup_id)
    this.currentVocabularyEntryId = data.vocabulary_entry_id ? Number(data.vocabulary_entry_id) : null
    this.currentSaved = Boolean(data.saved)
    const saveLabel = this.currentSaved ? "✓ Saved to My Words" : "Save to My Words"

    this.resultTarget.innerHTML = `
      <div class="meaning-row">
        <strong>${this.escape(data.meaning || "")}</strong>
        <button type="button" class="speak-button" data-action="immersive-reader#speak" aria-label="Hear pronunciation">↗</button>
      </div>
      <div class="word-meta">
        <span>${this.escape(data.pronunciation || "")}</span>
        <span>${this.escape(data.part_of_speech || "")}</span>
      </div>
      <div class="simple-definition">
        <small>SIMPLE ENGLISH</small>
        <p>${this.escape(data.simple_english || "")}</p>
      </div>
      <p class="usage-note"><span>✦</span>${this.escape(data.note || "")}</p>
      <button
        type="button"
        class="save-word-button"
        data-action="immersive-reader#toggleVocabulary"
        data-saved="${this.currentSaved}"
        aria-pressed="${this.currentSaved}"
      >${saveLabel}</button>
      <p class="save-word-feedback" role="status" aria-live="polite"></p>`
  }

  async toggleVocabulary(event) {
    const button = event.currentTarget
    const lookupId = this.currentLookupId
    const wasSaved = this.currentSaved
    const entryId = this.currentVocabularyEntryId
    if (!lookupId || (wasSaved && !entryId)) return

    button.disabled = true
    button.setAttribute("aria-busy", "true")
    button.textContent = wasSaved ? "Removing…" : "Saving…"
    this.setSaveFeedback("")

    try {
      const url = wasSaved ? `${this.vocabularyUrlValue.replace(/\/$/, "")}/${entryId}` : this.vocabularyUrlValue
      const response = await fetch(url, {
        method: wasSaved ? "DELETE" : "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content
        },
        body: wasSaved ? undefined : JSON.stringify({ word_lookup_id: lookupId })
      })
      const data = await response.json().catch(() => ({}))
      if (!response.ok) throw new Error(data.error || "Could not update My Words. Please try again.")
      if (this.currentLookupId !== lookupId) return

      this.currentSaved = Boolean(data.saved)
      this.currentVocabularyEntryId = data.vocabulary_entry_id ? Number(data.vocabulary_entry_id) : null
      this.updateSaveButton(button)
      this.setSaveFeedback(this.currentSaved ? "Saved. You can find it in My Words." : "Removed from My Words.")
    } catch (error) {
      if (this.currentLookupId !== lookupId) return

      this.currentSaved = wasSaved
      this.currentVocabularyEntryId = entryId
      this.updateSaveButton(button)
      this.setSaveFeedback(error.message, true)
    } finally {
      if (this.currentLookupId === lookupId) {
        button.disabled = false
        button.removeAttribute("aria-busy")
      }
    }
  }

  updateSaveButton(button) {
    button.dataset.saved = this.currentSaved
    button.setAttribute("aria-pressed", this.currentSaved)
    button.textContent = this.currentSaved ? "✓ Saved to My Words" : "Save to My Words"
  }

  setSaveFeedback(message, error = false) {
    const feedback = this.resultTarget.querySelector(".save-word-feedback")
    if (!feedback) return

    feedback.textContent = message
    feedback.classList.toggle("error", error)
  }

  speak() {
    if (!window.speechSynthesis) return
    window.speechSynthesis.cancel()
    const utterance = new SpeechSynthesisUtterance(this.termTarget.textContent)
    utterance.lang = "en-US"
    utterance.rate = 0.82
    window.speechSynthesis.speak(utterance)
  }

  increaseText() {
    this.textScale = Math.min(this.textScale + 0.08, 1.28)
    this.persistTextScale()
  }

  decreaseText() {
    this.textScale = Math.max(this.textScale - 0.08, 0.84)
    this.persistTextScale()
  }

  persistTextScale() {
    localStorage.setItem("lumaTextScale", this.textScale.toString())
    this.applyTextScale()
  }

  applyTextScale() {
    this.element.style.setProperty("--reader-text-scale", this.textScale)
  }

  closePopover() {
    this.popoverTarget.hidden = true
  }

  lineFor(node) {
    const element = node.nodeType === Node.ELEMENT_NODE ? node : node.parentElement
    return element?.closest(".reading-line")
  }

  positionPopover(rect) {
    const width = 360
    const left = Math.min(Math.max(rect.left + rect.width / 2 - width / 2, 16), window.innerWidth - width - 16)
    const top = rect.bottom + 14
    this.popoverTarget.style.left = `${left}px`
    this.popoverTarget.style.top = `${top}px`
  }

  escape(value) {
    const div = document.createElement("div")
    div.textContent = value || ""
    return div.innerHTML
  }
}
