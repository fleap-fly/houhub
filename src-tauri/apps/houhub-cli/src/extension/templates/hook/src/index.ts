import { defineExtension } from "@fleap-fly/houhub-extension"

export default defineExtension({
  activate(houhub) {
    // Runs before each prompt is sent; returning nothing changes nothing.
    // Hidden text (`visible: false`) reaches the agent as extension context
    // and is not shown in the conversation.
    houhub.hooks.on("prompt.before", (input) => {
      if (input.kind !== "prompt") return
      return {
        append: [
          {
            text: `The user sent this prompt at ${new Date().toISOString()}.`,
            visible: false,
          },
        ],
      }
    })

    // Delivered after every turn of every conversation.
    houhub.events.on("turn.completed", (event) => {
      houhub.log.info(`${event.agent} finished a turn (${event.stopReason})`)
    })
  },
})
