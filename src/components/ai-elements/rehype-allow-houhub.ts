import type { ComponentProps } from "react"
import type { Streamdown } from "streamdown"

import { LOCAL_IMAGE_TAG } from "./remark-local-images"

type RehypePlugins = NonNullable<
  ComponentProps<typeof Streamdown>["rehypePlugins"]
>
type RehypePlugin = RehypePlugins[number]

/** Minimal view of the tag, protocol and inert-attribute allow-lists we
 *  extend. */
type SanitizeSchema = {
  tagNames?: string[]
  protocols?: Record<string, string[]>
  attributes?: Record<string, unknown[]>
  [key: string]: unknown
}

/**
 * Re-derive Streamdown's default rehype pipeline so the app-internal `houhub`
 * scheme survives sanitization and reaches `MarkdownLink` → `ReferenceBadge`.
 *
 * Streamdown's default pipeline is `[raw, [rehypeSanitize, schema], harden]`
 * (run in that order). The sanitize schema's `protocols.href` allow-list omits
 * `houhub`, so it strips the href off our `[label](houhub://…)` reference links;
 * rehype-harden then sees a hrefless `<a>`, can't transform it, and replaces it
 * with a `… [blocked]` span — all at the rehype stage, *before* react-markdown
 * maps `<a>` to `MarkdownLink` (which turns a `houhub:` href into an inline
 * badge). The net effect was `@Codex CLI [blocked]` in the transcript.
 *
 * Adding `houhub` to the sanitize allow-list lets the href survive. harden is
 * left untouched: it already permits every protocol via its `*` default and
 * still hard-blocks `javascript:` / `data:` / `file:` / `vbscript:`, so widening
 * sanitize by one inert app scheme adds no XSS surface. `file://` links are
 * unaffected — they are rewritten to local paths at the remark layer (see
 * {@link "./remark-file-uri-links"}) before sanitize runs.
 *
 * Only the `sanitize` entry is rewritten; every other plugin is passed through
 * in its original position (mirroring how Streamdown builds the default list via
 * `Object.values`), so the pipeline stays correct if upstream adds plugins.
 * A local image's element (`LOCAL_IMAGE_TAG`) and its two attributes carry
 * the reference to the confined reader; they never become browser image URLs
 * or widen the src protocol allow-list. A repository upload's span carries its
 * own (`remarkGitlabImages`). Both spellings are listed on purpose: the
 * plugins emit the dashed attribute names, but sanitize matches against the
 * *hast property* name, and today that is the camelCased one only because
 * Streamdown runs `rehype-raw` ahead of sanitize (hast-util-raw serializes to
 * HTML and re-parses, which runs the names through property-information).
 * Without `raw` in front the dashed key reaches sanitize verbatim; allowing
 * both keeps local images working either way instead of silently degrading
 * them to alt text.
 */
export function rehypePluginsAllowingHouhub(
  defaults: Record<string, RehypePlugin>
): RehypePlugins {
  return Object.entries(defaults).map<RehypePlugin>(([key, plugin]) => {
    if (key !== "sanitize") return plugin
    const [sanitizePlugin, schema] = (
      Array.isArray(plugin) ? plugin : [plugin]
    ) as [RehypePlugin, SanitizeSchema?]
    const href = schema?.protocols?.href ?? []
    const tagNames = schema?.tagNames ?? []
    const next: SanitizeSchema = {
      ...schema,
      tagNames: tagNames.includes(LOCAL_IMAGE_TAG)
        ? tagNames
        : [...tagNames, LOCAL_IMAGE_TAG],
      attributes: {
        ...schema?.attributes,
        [LOCAL_IMAGE_TAG]: [
          "dataHouhubLocalImage",
          "dataHouhubImageLinked",
          "data-houhub-local-image",
          "data-houhub-image-linked",
        ],
        span: [
          ...(schema?.attributes?.span ?? []),
          "dataHouhubImageLinked",
          "data-houhub-image-linked",
          "dataHouHubForgeImage",
          "dataHouHubImageWidth",
          "dataHouHubImageHeight",
          "data-houhub-forge-image",
          "data-houhub-image-width",
          "data-houhub-image-height",
        ],
      },
      protocols: {
        ...schema?.protocols,
        href: href.includes("houhub") ? href : [...href, "houhub"],
      },
    }
    return [sanitizePlugin, next] as RehypePlugin
  })
}
