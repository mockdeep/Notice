import { describe, expect, it } from "vitest";
import { bootStimulus } from "support/stimulus";
import GroupSelectController from "controllers/group_select_controller";
import { ensure } from "helpers/ensure";

async function setup(): Promise<{
  select: HTMLSelectElement;
  field: HTMLElement;
  input: HTMLInputElement;
}> {
  document.body.innerHTML = `
    <div data-controller="group-select">
      <select data-group-select-target="select"
              data-action="group-select#toggle">
        <option value="1" selected>General</option>
        <option value="">New group…</option>
      </select>
      <div data-group-select-target="field" hidden>
        <input data-group-select-target="input" disabled>
      </div>
    </div>
  `;
  await bootStimulus("group-select", GroupSelectController);

  return {
    field: ensure(document.querySelector<HTMLElement>("div[hidden]")),
    input: ensure(document.querySelector<HTMLInputElement>("input")),
    select: ensure(document.querySelector<HTMLSelectElement>("select")),
  };
}

function pick(select: HTMLSelectElement, value: string): void {
  select.value = value;
  select.dispatchEvent(new Event("change"));
}

describe("#toggle", () => {
  it("shows and enables the field when New group is picked", async () => {
    const { field, input, select } = await setup();

    pick(select, "");

    expect(field.hidden).toBe(false);
    expect(input.disabled).toBe(false);
    expect(document.activeElement).toBe(input);
  });

  it("hides and disables the field when a group is picked", async () => {
    const { field, input, select } = await setup();

    pick(select, "");
    pick(select, "1");

    expect(field.hidden).toBe(true);
    expect(input.disabled).toBe(true);
  });
});
