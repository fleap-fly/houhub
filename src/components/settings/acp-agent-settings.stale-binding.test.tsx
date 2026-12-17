/**
 * An agent that keeps its own providers must never send a provider binding.
 *
 * `acceptsProvider` mirrors the backend's `provider_binding::accepts_provider`:
 * Claude Code, Codex, Gemini, Antigravity and DeepSeek take a provider; Grok
 * and the rest do not. A row can still carry a `model_provider_id` — an older
 * build wrote one, or the database was edited — and the settings panel used to
 * forward it on every save. The backend then refused the whole request
 * ("Grok uses its own provider configuration; model provider 1 cannot be bound
 * to it"), which also covered flipping the agent OFF: the switch could not be
 * saved, so the agent could not be disabled at all.
 *
 * `providerBindingOf` now drops the binding for such an agent, so the save goes
 * through and the stale row is cleared.
 */
import { describe, expect, it } from "vitest"

import { acceptsProvider } from "@/lib/provider-binding"

import { providerBindingOf } from "./acp-agent-settings"

/** A draft carrying a provider, the way a stale row would build one. */
function draftWithProvider(agentType: Parameters<typeof acceptsProvider>[0]) {
  return {
    model: "grok-4",
    modelProviderId: 1,
    modelProviderProtocol: null,
    claudeMainModel: "",
    claudeReasoningModel: "",
    claudeHaikuModel: "",
    claudeSonnetModel: "",
    claudeOpusModel: "",
    claudeFableModel: "",
    claudeDefaultHaikuModel: "",
    claudeDefaultSonnetModel: "",
    claudeDefaultOpusModel: "",
    claudeDefaultFableModel: "",
    claudeCustomModelOption: "",
    claudeCustomModelOptionName: "",
    claudeCustomModelOptionDescription: "",
    codexModel: "",
    codexReasoningEffort: "",
    codexModelList: { customs: [] },
    envText: "",
    geminiModel: "",
    antigravityModel: "",
    deepseekModel: "",
    agentType,
  } as unknown as Parameters<typeof providerBindingOf>[1]
}

describe("providerBindingOf drops a binding the agent cannot take", () => {
  it("returns null for an agent that keeps its own providers", () => {
    expect(acceptsProvider("grok")).toBe(false)
    expect(providerBindingOf("grok", draftWithProvider("grok"))).toBeNull()
  })

  it("keeps the binding for an agent that takes one", () => {
    // Codex is exercised through the settings panel in its own suites;
    // these two keep this guard focused on the binding decision.
    for (const agent of ["claude_code", "deepseek"] as const) {
      expect(acceptsProvider(agent)).toBe(true)
      expect(providerBindingOf(agent, draftWithProvider(agent))).toMatchObject({
        modelProviderId: 1,
      })
    }
  })

  it("still returns null when the draft holds no provider at all", () => {
    const draft = { ...draftWithProvider("grok"), modelProviderId: null }
    expect(providerBindingOf("claude_code", draft)).toBeNull()
  })
})
