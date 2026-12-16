import { Controller } from "@hotwired/stimulus";

/*
 * Shows the new group name field when "New group…" is picked in the group
 * dropdown. The field is disabled while hidden so its value isn't sent.
 */
export default class extends Controller {
  static override targets = ["select", "field", "input"];

  declare selectTarget: HTMLSelectElement;

  declare fieldTarget: HTMLElement;

  declare inputTarget: HTMLInputElement;

  toggle(): void {
    const newGroup = this.selectTarget.value === "";

    this.fieldTarget.hidden = !newGroup;
    this.inputTarget.disabled = !newGroup;
    if (newGroup) {
      this.inputTarget.focus();
    }
  }
}
