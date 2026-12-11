import { defineExtension } from "@fleap-fly/houhub-extension"

export default defineExtension({
  activate(houhub) {
    // The panel's Refresh button sends the `refresh` request
    // (panels/main.json); what this returns is written to the panel's state
    // at `/message`.
    houhub.panels.handle("main", "refresh", () => {
      return `Hello from {{title}} at ${new Date().toLocaleTimeString()}`
    })
  },
})
