import { describe, expect, it } from "vitest";
import { bootStimulus, getController } from "support/stimulus";
import OpenTabsController from "controllers/open_tabs_controller";
import { ensure } from "helpers/ensure";

async function setupController(urls: string[]): Promise<OpenTabsController> {
  const element = document.createElement("button");
  element.dataset.controller = "open-tabs";
  element.dataset.openTabsUrlsValue = JSON.stringify(urls);
  document.body.replaceChildren(element);
  await bootStimulus("open-tabs", OpenTabsController);

  const button = ensure(document.querySelector<HTMLElement>("button"));
  return getController(button, "open-tabs", OpenTabsController);
}

describe("#open", () => {
  it("opens each URL in a new tab", async () => {
    const controller = await setupController(["https://a.com", "https://b.com"]);
    const open = vi.spyOn(window, "open").mockReturnValue(null);

    controller.open();

    expect(open).toHaveBeenCalledTimes(2);
    expect(open).toHaveBeenCalledWith("https://a.com", "_blank", "noreferrer");
    expect(open).toHaveBeenCalledWith("https://b.com", "_blank", "noreferrer");
  });
});
