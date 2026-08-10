import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["paper", "popover", "term", "result"]
  static values = { explanationUrl: String, vocabularyUrl: String }

  connect() {
    this.textScale = Number(localStorage.getItem("lumaTextScale") || "1")
    this.applyTextScale()
    this.closeOnEscape = (event) => event.key === "Escape" && this.closePopover()
    this.voicesChanged = () => this.refreshEnglishVoices()
    this.refreshEnglishVoices()
    document.addEventListener("keydown", this.closeOnEscape)
    window.speechSynthesis?.addEventListener?.("voiceschanged", this.voicesChanged)
  }

  disconnect() {
    this.explanationRequest?.abort()
    this.stopSpeech()
    document.removeEventListener("keydown", this.closeOnEscape)
    window.speechSynthesis?.removeEventListener?.("voiceschanged", this.voicesChanged)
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
    this.stopSpeech()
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
        <button
          type="button"
          class="speak-button"
          data-action="immersive-reader#speak"
          aria-label="Hear natural English pronunciation"
          aria-pressed="false"
          title="Play with the best available English voice"
        >▶</button>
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

  speak(event) {
    const synthesis = window.speechSynthesis
    const Utterance = window.SpeechSynthesisUtterance
    const button = event?.currentTarget
    const text = this.termTarget.textContent.trim()
    if (!synthesis || !Utterance || !text) return

    if (this.currentUtterance && this.currentSpeechButton === button) {
      this.stopSpeech()
      return
    }

    this.stopSpeech()
    this.refreshEnglishVoices()

    const utterance = new Utterance(text)
    const voice = this.preferredEnglishVoice()
    if (voice) {
      utterance.voice = voice
      utterance.lang = voice.lang || "en-US"
    } else {
      utterance.lang = "en-US"
    }
    utterance.rate = text.split(/\s+/).length > 1 ? 0.9 : 0.94
    utterance.pitch = 1
    utterance.volume = 1

    const finish = () => {
      if (this.currentUtterance !== utterance) return

      this.currentUtterance = null
      this.currentSpeechButton = null
      this.setSpeakingState(button, false)
    }
    utterance.onend = finish
    utterance.onerror = finish
    this.currentUtterance = utterance
    this.currentSpeechButton = button
    this.setSpeakingState(button, true)

    try {
      synthesis.speak(utterance)
    } catch (_error) {
      finish()
    }
  }

  refreshEnglishVoices() {
    const voices = window.speechSynthesis?.getVoices?.() || []
    this.englishVoices = voices.filter((voice) =>
      /^en(?:[-_]|$)/i.test(voice.lang || "") || /english/i.test(voice.name || "")
    )
  }

  preferredEnglishVoice() {
    return [...(this.englishVoices || [])].sort((left, right) =>
      this.voiceScore(right) - this.voiceScore(left)
    )[0]
  }

  voiceScore(voice) {
    const name = voice.name || ""
    const language = (voice.lang || "").toLowerCase().replace("_", "-")
    let score = language === "en-us" ? 60 : language.startsWith("en-") ? 30 : 10

    if (/natural|neural|premium|enhanced|online/i.test(name)) score += 120
    if (/google.*english/i.test(name)) score += 90
    if (/microsoft/i.test(name)) score += 35
    if (/samantha|ava|allison|susan|serena|daniel|karen|moira|tessa|fiona|alex|tom|zoe|nathan|noelle/i.test(name)) score += 80
    if (voice.default) score += 5
    if (/compact|espeak|festival|flite|novelty|zarvox|whisper|bells|boing|bubbles|cellos/i.test(name)) score -= 200

    return score
  }

  stopSpeech() {
    if (!this.currentUtterance) return

    const button = this.currentSpeechButton
    this.currentUtterance = null
    this.currentSpeechButton = null
    window.speechSynthesis?.cancel()
    this.setSpeakingState(button, false)
  }

  setSpeakingState(button, speaking) {
    if (!button) return

    button.classList.toggle("speaking", speaking)
    button.textContent = speaking ? "■" : "▶"
    button.setAttribute("aria-pressed", speaking)
    button.setAttribute("aria-label", speaking ? "Stop pronunciation" : "Hear natural English pronunciation")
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
    this.stopSpeech()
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
