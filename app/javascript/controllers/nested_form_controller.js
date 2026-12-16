import { Controller } from "@hotwired/stimulus"

// Adds and removes nested records (e.g. guardians) in a form.
export default class extends Controller {
  static targets = ["list", "template", "item"]

  add() {
    const html = this.templateTarget.innerHTML.replaceAll("NEW_RECORD", Date.now().toString())
    this.listTarget.insertAdjacentHTML("beforeend", html)
    this.listTarget.lastElementChild.querySelector("input[type=text]")?.focus()
  }

  // Saved records are only marked for removal; the change happens on save.
  remove(event) {
    const item = event.target.closest("[data-nested-form-target=item]")
    item.querySelector("[data-nested-form-destroy]").value = "1"
    item.hidden = true
  }
}
