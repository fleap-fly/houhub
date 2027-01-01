import { describe, expect, it } from "vitest"

import {
  buildEmbeddedReferenceUri,
  embeddedReferenceUriFor,
  isEmbeddedReferenceUri,
  parseHouHubReferenceUri,
  refOfEmbeddedReferenceUri,
} from "./reference-uri"

describe("parseHouHubReferenceUri", () => {
  it("returns null for non-reference schemes", () => {
    expect(parseHouHubReferenceUri("https://example.com", "x")).toBeNull()
    expect(parseHouHubReferenceUri("data:text/plain,abc", "x")).toBeNull()
    expect(parseHouHubReferenceUri("houhub://unknown/1", "x")).toBeNull()
  })

  it("parses a file uri, falling back to the basename when label is empty", () => {
    expect(
      parseHouHubReferenceUri("file:///repo/deep/name.ts", "")
    ).toMatchObject({
      refType: "file",
      id: "name.ts",
      label: "name.ts",
      uri: "file:///repo/deep/name.ts",
      meta: { fileKind: "file" },
    })
  })

  it("parses an agent uri, stripping a leading @ from the label", () => {
    expect(
      parseHouHubReferenceUri("houhub://agent/codex", "@Codex")
    ).toMatchObject({
      refType: "agent",
      id: "codex",
      label: "Codex",
      uri: "houhub://agent/codex",
      meta: { agentType: "codex" },
    })
  })

  it("falls back to the agent type when the agent label is empty", () => {
    expect(
      parseHouHubReferenceUri("houhub://agent/claude_code", "")
    ).toMatchObject({
      refType: "agent",
      id: "claude_code",
      label: "claude_code",
      meta: { agentType: "claude_code" },
    })
  })

  it("parses an assistant uri, stripping a leading @ from the label", () => {
    expect(
      parseHouHubReferenceUri("houhub://assistant/3", "@Code Reviewer")
    ).toEqual({
      refType: "assistant",
      id: "3",
      label: "Code Reviewer",
      uri: "houhub://assistant/3",
      meta: { assistantId: 3 },
    })
    expect(parseHouHubReferenceUri("houhub://assistant/12", "")?.label).toBe(
      "#12"
    )
  })

  it("takes only the assistant ids the backend routes", () => {
    for (const uri of [
      "houhub://assistant/0",
      "houhub://assistant/03",
      "houhub://assistant/abc",
      "houhub://assistant/12345678901",
      "houhub://assistant/3/extra",
    ]) {
      expect(parseHouHubReferenceUri(uri, "@x")).toBeNull()
    }
  })

  it("parses a new-format session uri, recovering the agent type", () => {
    expect(
      parseHouHubReferenceUri("houhub://session/codex_abc123", "My chat")
    ).toMatchObject({
      refType: "session",
      id: "codex_abc123",
      label: "My chat",
      uri: "houhub://session/codex_abc123",
      meta: { agentType: "codex" },
    })
  })

  it("never splits an agent type on its first underscore", () => {
    // claude_code / open_code / open_claw contain underscores; a naive first-`_`
    // split would yield "claude" / "open". The whole `<type>_<external_id>` is
    // the id and the full type is recovered by prefix match.
    expect(
      parseHouHubReferenceUri("houhub://session/claude_code_sess-9", "")
    ).toMatchObject({
      id: "claude_code_sess-9",
      meta: { agentType: "claude_code" },
    })
    expect(
      parseHouHubReferenceUri("houhub://session/open_code_x", "")?.meta
    ).toEqual({ agentType: "open_code" })
    expect(
      parseHouHubReferenceUri("houhub://session/open_claw_y", "")?.meta
    ).toEqual({ agentType: "open_claw" })
  })

  it("treats a legacy numeric session id as opaque (no agent icon)", () => {
    expect(
      parseHouHubReferenceUri("houhub://session/123", "Login")
    ).toMatchObject({
      refType: "session",
      id: "123",
      label: "Login",
      uri: "houhub://session/123",
      meta: null,
    })
  })

  it("treats a non-agent-prefixed token as a plain session id", () => {
    expect(
      parseHouHubReferenceUri("houhub://session/randomtoken", "")
    ).toMatchObject({ refType: "session", id: "randomtoken", meta: null })
  })

  it("falls back to #id for an empty session label", () => {
    expect(parseHouHubReferenceUri("houhub://session/123", "")?.label).toBe(
      "#123"
    )
  })

  it("parses a commit uri, deriving the short hash", () => {
    expect(
      parseHouHubReferenceUri(
        "houhub://commit/%2Frepo@abc1234def5678",
        "abc1234"
      )
    ).toMatchObject({
      refType: "commit",
      id: "abc1234def5678",
      label: "abc1234",
      uri: "houhub://commit/%2Frepo@abc1234def5678",
      meta: { shortHash: "abc1234" },
    })
  })

  it("parses a skill uri, moving the label's leading `/`·`$` into the prefix", () => {
    expect(
      parseHouHubReferenceUri("houhub://skill/review", "/review")
    ).toMatchObject({
      refType: "skill",
      id: "review",
      label: "review",
      uri: "houhub://skill/review",
      // The stripped trigger is kept so re-serializing the badge emits the
      // same `/review` token it was parsed from.
      meta: { invocationPrefix: "/" },
    })
    // The `$` prefix ($skill / Codex expert) is stripped — and kept — the same
    // way, so a `$deploy` token never re-serializes to `/deploy`.
    expect(
      parseHouHubReferenceUri("houhub://skill/deploy", "$deploy")
    ).toMatchObject({
      label: "deploy",
      meta: { invocationPrefix: "$" },
    })
  })

  it("falls back to the bare id for an empty skill label", () => {
    expect(parseHouHubReferenceUri("houhub://skill/deploy", "")).toMatchObject({
      label: "deploy",
      // No literal token to read a trigger from → serializer's `/` default.
      meta: null,
    })
  })

  it("parses an embedded-attachment uri as an inert file badge", () => {
    expect(
      parseHouHubReferenceUri("houhub://embedded/9f3c-uuid", "report.pdf")
    ).toMatchObject({
      refType: "file",
      label: "report.pdf",
      uri: "houhub://embedded/9f3c-uuid",
      meta: { fileKind: "file" },
    })
  })

  it("falls back to a generic label for an empty embedded-attachment label", () => {
    expect(
      parseHouHubReferenceUri("houhub://embedded/9f3c-uuid", "")?.label
    ).toBe("resource")
  })

  it("recognizes a freshly minted embedded reference uri", () => {
    const uri = buildEmbeddedReferenceUri()
    expect(isEmbeddedReferenceUri(uri)).toBe(true)
    expect(isEmbeddedReferenceUri("file:///houhub-embedded/real.ts")).toBe(
      false
    )
    expect(isEmbeddedReferenceUri("houhub://session/abc")).toBe(false)
  })
})

describe("an embedded reference uri that carries its ref", () => {
  const page = "https://shop.test/a b/(1)?q=x&y=%20#top"

  it("gives back the ref it was minted with, whatever is in it", () => {
    const uri = buildEmbeddedReferenceUri(page)
    expect(isEmbeddedReferenceUri(uri)).toBe(true)
    expect(refOfEmbeddedReferenceUri(uri)).toBe(page)
  })

  // Two badges for one page each hold their own block until send, keyed by
  // their display uri — the same uri twice would hand both the second block.
  it("still mints a uri of its own for every badge", () => {
    const first = buildEmbeddedReferenceUri(page)
    const second = buildEmbeddedReferenceUri(page)
    expect(first).not.toBe(second)
    expect(first.startsWith(`${embeddedReferenceUriFor(page)}#`)).toBe(true)
    expect(second.startsWith(`${embeddedReferenceUriFor(page)}#`)).toBe(true)
  })

  // What the transcript rebuilds from an agent's record names it the same way.
  it("reads the ref out of the form a transcript rebuilds", () => {
    expect(refOfEmbeddedReferenceUri(embeddedReferenceUriFor(page))).toBe(page)
  })

  it("carries no ref for a badge minted without one", () => {
    expect(refOfEmbeddedReferenceUri(buildEmbeddedReferenceUri())).toBeNull()
    expect(refOfEmbeddedReferenceUri(buildEmbeddedReferenceUri(""))).toBeNull()
    expect(refOfEmbeddedReferenceUri("houhub://embedded/9f3c-uuid")).toBeNull()
    expect(refOfEmbeddedReferenceUri("houhub://embedded/%E0%A4%A")).toBeNull()
    expect(refOfEmbeddedReferenceUri("houhub://session/abc")).toBeNull()
  })

  it("is still an inert file badge with the label it was given", () => {
    const uri = buildEmbeddedReferenceUri(page)
    expect(parseHouHubReferenceUri(uri, "Page screenshot")).toMatchObject({
      refType: "file",
      label: "Page screenshot",
      uri,
    })
  })
})

it("preserves GitHub Copilot agent and session references", () => {
  expect(
    parseHouHubReferenceUri("houhub://agent/copilot", "@GitHub Copilot")
  ).toMatchObject({
    refType: "agent",
    label: "GitHub Copilot",
    meta: { agentType: "copilot" },
  })
  expect(
    parseHouHubReferenceUri("houhub://session/copilot_session-123", "")
  ).toMatchObject({
    refType: "session",
    id: "copilot_session-123",
    meta: { agentType: "copilot" },
  })
})

it("preserves MiniMax Code agent and session references", () => {
  expect(
    parseHouHubReferenceUri("houhub://agent/minimax_code", "@MiniMax Code")
  ).toMatchObject({
    refType: "agent",
    label: "MiniMax Code",
    meta: { agentType: "minimax_code" },
  })
  expect(
    parseHouHubReferenceUri("houhub://session/minimax_code_session-123", "")
  ).toMatchObject({
    refType: "session",
    id: "minimax_code_session-123",
    meta: { agentType: "minimax_code" },
  })
})
