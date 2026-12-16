import { Controller } from "@hotwired/stimulus"

// Shows only the date fields that apply to the chosen period.
export default class extends Controller {
  static targets = ["period", "field"]

  connect() { this.toggle() }

  toggle() {
    this.fieldTargets.forEach((field) => {
      const visible = field.dataset.periods.split(" ").includes(this.periodTarget.value)
      field.classList.toggle("hidden", !visible)
      field.querySelectorAll("input, select").forEach((input) => { input.disabled = !visible })
    })
  }
}
