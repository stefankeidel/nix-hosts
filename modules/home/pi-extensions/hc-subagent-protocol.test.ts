import assert from "node:assert/strict";
import test from "node:test";
import { formatUserInputEscalation } from "./hc-subagent-protocol.ts";

test("formats a user-facing prompt for the parent", () => {
  assert.equal(
    formatUserInputEscalation("input", "  Which environment?  "),
    "Child needs user input (input): Which environment?",
  );
});

test("provides a fallback when a prompt has no title", () => {
  assert.equal(
    formatUserInputEscalation("custom"),
    "Child needs user input (custom): The child is waiting on a user-facing prompt; inspect its terminal for details.",
  );
});

test("bounds prompt titles before forwarding them", () => {
  const message = formatUserInputEscalation("input", "x".repeat(2000));
  assert.equal(message.length, "Child needs user input (input): ".length + 1000);
});
