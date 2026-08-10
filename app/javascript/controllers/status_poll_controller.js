import { Controller } from "@hotwired/stimulus"
import * as Turbo from "@hotwired/turbo"

export default class extends Controller {
  static values = { url: String, interval: { type: Number, default: 2500 } }

  connect() {
    this.timer = window.setTimeout(() => Turbo.visit(this.urlValue, { action: "replace" }), this.intervalValue)
  }

  disconnect() {
    window.clearTimeout(this.timer)
  }
}
