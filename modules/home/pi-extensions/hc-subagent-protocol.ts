export function formatUserInputEscalation(kind: string, title?: string) {
  const question = title?.trim().replace(/\s+/g, " ").slice(0, 1000)
    || "The child is waiting on a user-facing prompt; inspect its terminal for details.";
  return `Child needs user input (${kind}): ${question}`;
}
