import { defineExtension } from "@fleap-fly/houhub-extension"

export default defineExtension({
  activate(houhub) {
    // The panel's page asks with houhub.request("greet", { name })
    // (src/ui/main.tsx); what this returns is its answer.
    houhub.panels.handle("main", "greet", (input) => {
      const { name } = (input ?? {}) as { name?: string }
      return `Hello, ${name?.trim() || "there"}, from {{title}}`
    })
  },
})
