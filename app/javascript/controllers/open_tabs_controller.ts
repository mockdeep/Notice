import { Controller } from "@hotwired/stimulus";

/*
 * Opens each URL in its own tab. Browsers block all but the first tab until
 * popups are allowed for the site.
 */
export default class extends Controller {
  static override values = { urls: Array };

  declare urlsValue: string[];

  open(): void {
    this.urlsValue.forEach((url) => {
      window.open(url, "_blank", "noreferrer");
    });
  }
}
