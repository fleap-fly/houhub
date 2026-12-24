#!/usr/bin/env node
import { execFileSync } from "node:child_process"
import fs from "node:fs"
import os from "node:os"
import path from "node:path"

const root = path.resolve(new URL("..", import.meta.url).pathname)
const args = new Set(process.argv.slice(2))
const expectedVersion =
  valueArg("--version") || readJson("package.json").version
const remoteChecks = args.has("--remote")
const docsRoot = valueArg("--docs-root") || "/home/dev/next-ai-saas"
const productionManifestUrl =
  "https://agent.houflow.com/downloads/houhub/latest.json"
const githubReleaseBase = `https://github.com/fleap-fly/houhub/releases/download/v${expectedVersion}/`
const requiredGitHubSecrets = [
  "TAURI_SIGNING_PRIVATE_KEY",
  "TAURI_SIGNING_PRIVATE_KEY_PASSWORD",
  "HOUHUB_PRODUCTION_DEPLOY_HOST",
  "HOUHUB_PRODUCTION_DEPLOY_USER",
  "HOUHUB_PRODUCTION_DEPLOY_KEY",
  "HOUHUB_PRODUCTION_KNOWN_HOSTS",
]

const failures = []
const warnings = []

function valueArg(name) {
  const prefix = `${name}=`
  const match = process.argv.slice(2).find((arg) => arg.startsWith(prefix))
  return match ? match.slice(prefix.length) : null
}

function run(command, commandArgs, options = {}) {
  return execFileSync(command, commandArgs, {
    cwd: options.cwd || root,
    encoding: "utf8",
    stdio: ["ignore", "pipe", options.quiet ? "ignore" : "pipe"],
  }).trim()
}

function tryRun(command, commandArgs, options = {}) {
  try {
    return run(command, commandArgs, { ...options, quiet: true })
  } catch {
    return null
  }
}

function read(file) {
  return fs.readFileSync(path.join(root, file), "utf8")
}

function readJson(file) {
  return JSON.parse(read(file))
}

function fail(message) {
  failures.push(message)
}

function warn(message) {
  warnings.push(message)
}

function assertEqual(actual, expected, label) {
  if (actual !== expected) fail(`${label}: expected ${expected}, got ${actual}`)
}

async function fetchText(url, options = {}) {
  const timeoutMs = options.timeoutMs || 30000
  const controller = new AbortController()
  const timeout = setTimeout(() => controller.abort(), timeoutMs)
  try {
    const response = await fetch(url, {
      cache: "no-store",
      redirect: options.redirect || "follow",
      signal: controller.signal,
    })
    const text = await response.text()
    return { response, text, error: null }
  } catch (error) {
    return { response: null, text: "", error }
  } finally {
    clearTimeout(timeout)
  }
}

function normalizeJsonText(text) {
  return `${JSON.stringify(JSON.parse(text), null, 2)}\n`
}

async function fetchGitHubReleaseText(url) {
  const releaseDir = fs.mkdtempSync(path.join(os.tmpdir(), "houhub-release-"))
  try {
    tryRun("gh", [
      "release",
      "download",
      `v${expectedVersion}`,
      "--repo",
      "fleap-fly/houhub",
      "-p",
      "latest.json",
      "-D",
      releaseDir,
    ])
    const assetPath = path.join(releaseDir, "latest.json")
    if (fs.existsSync(assetPath)) {
      return {
        response: { ok: true, status: 200 },
        text: fs.readFileSync(assetPath, "utf8"),
        error: null,
      }
    }
  } finally {
    fs.rmSync(releaseDir, { force: true, recursive: true })
  }

  const fetched = await fetchText(url)
  if (!fetched.error) return fetched

  const fallback = tryRun("curl", [
    "-fsSL",
    "--retry",
    "3",
    "--connect-timeout",
    "20",
    "--max-time",
    "60",
    url,
  ])
  if (fallback !== null) {
    return {
      response: { ok: true, status: 200 },
      text: fallback,
      error: null,
    }
  }
  return fetched
}

function forbiddenNeedles() {
  const join = (...parts) => parts.join("")
  return [
    // Match the standalone upstream product name without flagging legitimate
    // identifiers such as `OpenCodeGlobal`.
    /(^|[^a-z0-9])codeg(?=$|[^a-z0-9])/i,
    join("xin", "taofei"),
    join("fei", "tao"),
    join("cursor", "agent"),
    join("release", "-bot"),
    join("github.com/", "xin", "taofei"),
    join("weixin", "-group"),
    join("wechat", "-group"),
    join("qq", "-course", "-group"),
  ]
}

function listTrackedFiles() {
  return run("git", ["ls-files", "--cached", "--others", "--exclude-standard"])
    .split("\n")
    .filter(Boolean)
}

function isBinary(buffer) {
  return buffer.includes(0)
}

function shouldScan(file) {
  if (file === "scripts/check-release-readiness.mjs") return false
  if (file === "src-tauri/Cargo.lock") return false
  if (file.endsWith(".png") || file.endsWith(".ico") || file.endsWith(".icns"))
    return false
  if (
    file.endsWith(".dmg") ||
    file.endsWith(".exe") ||
    file.endsWith(".tar.gz")
  )
    return false
  return true
}

/**
 * Places the upstream product name is *load-bearing*: the fork has to read data
 * written before the rename, so the old string is data, not branding.
 *
 * - the Antigravity parser maps a recorded MCP server name (`codeg-mcp`) to the
 *   current one, because sessions on disk keep whatever they were written with;
 * - the mobile legacy reader pins a protobuf fixture whose bytes cannot be
 *   rewritten without re-encoding its varint lengths.
 *
 * Keyed by file and the exact line, so an unrelated new hit still fails.
 */
const ALLOWED_UPSTREAM_REFERENCES = [
  {
    file: "src-tauri/crates/houhub-history/src/parsers/antigravity.rs",
    line: /server == "codeg-mcp"/,
    why: "maps a pre-rename MCP server name recorded in old sessions",
  },
  {
    file: "src-tauri/crates/houhub-mobile-core/src/legacy.rs",
    line: /codeg\.example\.org/,
    why: "the value inside a legacy datastore fixture (bytes, not text)",
  },
]

function checkBrandHygiene() {
  const hits = []
  const needles = forbiddenNeedles()

  for (const file of listTrackedFiles()) {
    if (!shouldScan(file)) continue
    // A file *named* after upstream leaks just as much as one that says it: the
    // 0.38 sync dropped `codeg_cli.rs` and `codeg-mcp-tool.test.ts` into the tree
    // because the merge copies upstream paths verbatim.
    for (const needle of needles) {
      const named =
        needle instanceof RegExp
          ? needle.test(file)
          : file.toLowerCase().includes(needle.toLowerCase())
      if (named) hits.push(`${file} is named after an upstream/contact marker`)
    }
    const absolute = path.join(root, file)
    if (!fs.existsSync(absolute)) continue
    const buffer = fs.readFileSync(absolute)
    if (isBinary(buffer)) continue
    const text = buffer.toString("utf8")
    const lower = text.toLowerCase()
    for (const needle of needles) {
      const match =
        needle instanceof RegExp
          ? needle.exec(text)
          : (() => {
              const found = lower.indexOf(needle.toLowerCase())
              return found === -1 ? null : { index: found }
            })()
      if (match) {
        const line = text.slice(0, match.index).split(/\r?\n/).length
        // The whole line, not the slice up to `match.index`: the needle's
        // regex starts one character before the word it matches (the
        // `(^|[^a-z0-9])` guard), so slicing at the index truncates the line
        // before the very text an allow-list entry names.
        const wholeLine = text.split(/\r?\n/)[line - 1] ?? ""
        const allowed = ALLOWED_UPSTREAM_REFERENCES.some(
          (entry) => entry.file === file && entry.line.test(wholeLine)
        )
        if (!allowed) {
          hits.push(
            `${file}:${line} contains forbidden upstream/contact marker`
          )
        }
      }
    }
  }

  if (hits.length) {
    fail(
      `brand hygiene failed:\n${hits
        .slice(0, 40)
        .map((hit) => `  - ${hit}`)
        .join("\n")}`
    )
  }
}

function checkVersions() {
  const pkg = readJson("package.json")
  const tauri = readJson("src-tauri/tauri.conf.json")
  const cargo = read("src-tauri/Cargo.toml")
  const cargoVersion = cargo.match(/^version\s*=\s*"([^"]+)"/m)?.[1]

  assertEqual(pkg.name, "houhub", "package name")
  assertEqual(pkg.version, expectedVersion, "package version")
  assertEqual(tauri.productName, "houhub", "Tauri productName")
  assertEqual(tauri.version, expectedVersion, "Tauri version")
  assertEqual(tauri.identifier, "com.houflow.houhub", "Tauri identifier")
  assertEqual(cargoVersion, expectedVersion, "Cargo version")
}

function checkUpdater() {
  const tauri = readJson("src-tauri/tauri.conf.json")
  const endpoints = tauri.plugins?.updater?.endpoints || []
  if (
    !endpoints.includes(
      "https://agent.houflow.com/downloads/houhub/latest.json"
    )
  ) {
    fail(
      "updater endpoint must include https://agent.houflow.com/downloads/houhub/latest.json"
    )
  }
  const pubkey = String(tauri.plugins?.updater?.pubkey || "").trim()
  if (!pubkey) fail("Tauri updater pubkey is empty")
}

function checkWorkflow() {
  const workflow = read(".github/workflows/release.yml")
  const required = [
    "TAURI_SIGNING_PRIVATE_KEY",
    "TAURI_SIGNING_PRIVATE_KEY_PASSWORD",
    "https://github.com/${process.env.GITHUB_REPOSITORY}/releases/download/${tag}/",
    "latest.json",
    "houhub_${version}_aarch64.app.tar.gz",
    "houhub_${version}_x64.app.tar.gz",
    "houhub_${version}_x64-setup.exe",
    "houhub_macos-arm64.dmg",
    "houhub_macos-x64.dmg",
    "houhub_windows-x64-setup.exe",
    "sync-production-manifest",
    "HOUHUB_PRODUCTION_DEPLOY_HOST",
    "HOUHUB_PRODUCTION_DEPLOY_USER",
    "HOUHUB_PRODUCTION_DEPLOY_KEY",
    "HOUHUB_PRODUCTION_KNOWN_HOSTS",
  ]
  for (const token of required) {
    if (!workflow.includes(token)) fail(`release workflow missing ${token}`)
  }
}

function checkGitHubReleaseSecrets() {
  const secretList = tryRun("gh", [
    "secret",
    "list",
    "--repo",
    "fleap-fly/houhub",
  ])
  if (!secretList) {
    warn("could not read GitHub release secrets with gh")
    return
  }
  for (const secret of requiredGitHubSecrets) {
    if (!secretList.includes(secret)) fail(`GitHub secret missing: ${secret}`)
  }
}

function checkWechatCapability() {
  const requiredFiles = [
    "src-tauri/src/chat_channel/backends/weixin.rs",
    "src-tauri/src/chat_channel/backends/mod.rs",
    "src/i18n/messages/zh-CN.json",
  ]
  for (const file of requiredFiles) {
    if (!fs.existsSync(path.join(root, file)))
      fail(`WeChat capability file missing: ${file}`)
  }

  const weixinBackend = read("src-tauri/src/chat_channel/backends/weixin.rs")
  if (!weixinBackend.includes("weixin_get_qrcode")) {
    fail("WeChat backend missing QR login command marker")
  }
}

function checkGitIdentity() {
  const latest = run("git", ["log", "-1", "--format=%an <%ae>|%cn <%ce>"])
  const expected = "fleap.fly <199331649+fleap-fly@users.noreply.github.com>"
  if (!latest.split("|").every((identity) => identity === expected)) {
    fail(`latest commit identity must be ${expected}; got ${latest}`)
  }

  const tag = tryRun("git", [
    "for-each-ref",
    `refs/tags/v${expectedVersion}`,
    "--format=%(taggername) %(taggeremail)",
  ])
  if (tag && tag !== "<>") {
    if (tag !== expected)
      warn(`tagger identity is ${tag}; expected ${expected}`)
  }
}

function checkHistoryProvenance() {
  try {
    run(process.execPath, ["scripts/check-history-provenance.mjs"])
  } catch (error) {
    const detail = String(
      error.stderr || error.message || "unknown error"
    ).trim()
    fail(`history provenance check failed: ${detail}`)
  }
}

function checkDocsLinks() {
  if (!fs.existsSync(docsRoot)) {
    warn(`docs root not found: ${docsRoot}`)
    return
  }
  const docsFiles = [
    "apps/headquarters/content/docs/agent-platform/desktop.mdx",
    "apps/headquarters/content/docs/agent-platform/desktop.zh.mdx",
    "apps/headquarters/content/docs/ai-assistant/modes.mdx",
    "apps/headquarters/content/docs/ai-assistant/modes.zh.mdx",
  ]
  const stableLinks = [
    "/downloads/houhub/macos-arm64",
    "/downloads/houhub/macos-x64",
    "/downloads/houhub/windows-x64",
  ]
  for (const file of docsFiles) {
    const absolute = path.join(docsRoot, file)
    if (!fs.existsSync(absolute)) {
      warn(`docs file not found: ${absolute}`)
      continue
    }
    const text = fs.readFileSync(absolute, "utf8")
    if (/houhub_0\.\d+\.\d+_/.test(text))
      fail(`${file} still has versioned HouHub download links`)
    for (const link of stableLinks) {
      if (!text.includes(link))
        fail(`${file} missing stable download link ${link}`)
    }
  }
}

async function checkRemoteState() {
  const releaseJson = tryRun("gh", [
    "release",
    "view",
    `v${expectedVersion}`,
    "--repo",
    "fleap-fly/houhub",
    "--json",
    "tagName,assets",
  ])
  if (!releaseJson) {
    fail(`release v${expectedVersion} is not readable yet`)
  } else {
    const release = JSON.parse(releaseJson)
    const assetNames = new Set(
      (release.assets || []).map((asset) => asset.name)
    )
    for (const asset of [
      `houhub_${expectedVersion}_aarch64.dmg`,
      `houhub_${expectedVersion}_aarch64.app.tar.gz`,
      `houhub_${expectedVersion}_aarch64.app.tar.gz.sig`,
      `houhub_${expectedVersion}_x64.dmg`,
      `houhub_${expectedVersion}_x64.app.tar.gz`,
      `houhub_${expectedVersion}_x64.app.tar.gz.sig`,
      `houhub_${expectedVersion}_x64-setup.exe`,
      `houhub_${expectedVersion}_x64-setup.exe.sig`,
      "houhub_macos-arm64.dmg",
      "houhub_macos-x64.dmg",
      "houhub_windows-x64-setup.exe",
      "latest.json",
    ]) {
      if (!assetNames.has(asset)) fail(`release asset missing: ${asset}`)
    }
  }

  const githubLatestUrl = `${githubReleaseBase}latest.json`
  const githubLatest = await fetchGitHubReleaseText(githubLatestUrl)
  if (githubLatest.error) {
    fail(`could not fetch GitHub latest.json: ${githubLatest.error.message}`)
    return
  }
  if (!githubLatest.response?.ok) {
    fail(`GitHub latest.json returned HTTP ${githubLatest.response.status}`)
    return
  }

  const productionLatest = await fetchText(productionManifestUrl)
  if (productionLatest.error) {
    fail(
      `could not fetch production latest.json: ${productionLatest.error.message}`
    )
    return
  }
  if (!productionLatest.response?.ok) {
    fail(
      `production latest.json returned HTTP ${productionLatest.response.status}`
    )
    return
  }

  const cacheControl =
    productionLatest.response.headers.get("cache-control") || ""
  if (!/no-store/i.test(cacheControl) || !/no-cache/i.test(cacheControl)) {
    fail(
      `production latest.json must be no-cache/no-store; got Cache-Control: ${cacheControl || "(missing)"}`
    )
  }

  let releaseManifest
  let manifest
  try {
    releaseManifest = JSON.parse(githubLatest.text)
    manifest = JSON.parse(productionLatest.text)
  } catch (error) {
    fail(`latest.json is invalid JSON: ${error.message}`)
    return
  }

  if (
    normalizeJsonText(githubLatest.text) !==
    normalizeJsonText(productionLatest.text)
  ) {
    fail("production latest.json does not match GitHub release latest.json")
  }

  if (releaseManifest.version !== expectedVersion) {
    fail(
      `GitHub latest.json version expected ${expectedVersion}, got ${releaseManifest.version}`
    )
  }
  if (manifest.version !== expectedVersion) {
    fail(
      `production latest.json version expected ${expectedVersion}, got ${manifest.version}`
    )
  }
  for (const entry of Object.values(manifest.platforms || {})) {
    const url = String(entry?.url || "")
    const signature = String(entry?.signature || "")
    if (
      !url.startsWith(githubReleaseBase) ||
      !url.includes(`houhub_${expectedVersion}_`)
    ) {
      fail(
        `production manifest has non-GitHub, non-versioned, or stale URL: ${url}`
      )
    }
    if (!signature) fail(`production manifest has empty signature for ${url}`)
  }

  const installerRouteSpecs = [
    {
      path: "/downloads/houhub/macos-arm64",
      stableAsset: "houhub_macos-arm64.dmg",
      versionedAsset: `houhub_${expectedVersion}_aarch64.dmg`,
    },
    {
      path: "/downloads/houhub/macos-x64",
      stableAsset: "houhub_macos-x64.dmg",
      versionedAsset: `houhub_${expectedVersion}_x64.dmg`,
    },
    {
      path: "/downloads/houhub/windows-x64",
      stableAsset: "houhub_windows-x64-setup.exe",
      versionedAsset: `houhub_${expectedVersion}_x64-setup.exe`,
    },
  ]
  const installerRoutes = installerRouteSpecs.flatMap(
    ({ path, stableAsset, versionedAsset }) => [
      {
        route: `https://agent.houflow.com${path}`,
        target: `https://github.com/fleap-fly/houhub/releases/latest/download/${stableAsset}`,
      },
      {
        route: `https://houflow.com${path}`,
        target: `${githubReleaseBase}${versionedAsset}?v=${encodeURIComponent(expectedVersion)}`,
      },
    ]
  )
  for (const item of installerRoutes) {
    const routeCheck = await fetchText(item.route, { redirect: "manual" })
    if (routeCheck.error) {
      fail(`could not fetch ${item.route}: ${routeCheck.error.message}`)
      continue
    }
    const route = routeCheck.response
    const location = route.headers.get("location") || ""
    if (route.status !== 302) {
      fail(`${item.route} expected HTTP 302, got ${route.status}`)
    }
    if (location !== item.target) {
      fail(
        `${item.route} redirects to unexpected location: ${location || "(missing)"}`
      )
    }
  }
}

checkBrandHygiene()
checkVersions()
checkUpdater()
checkWorkflow()
checkGitHubReleaseSecrets()
checkWechatCapability()
checkGitIdentity()
checkHistoryProvenance()
checkDocsLinks()

if (remoteChecks) {
  await checkRemoteState()
}

for (const warning of warnings) {
  console.warn(`WARN ${warning}`)
}

if (failures.length) {
  console.error(failures.map((failure) => `FAIL ${failure}`).join("\n"))
  process.exit(1)
}

console.log(
  `HouHub release readiness checks passed for ${expectedVersion}${remoteChecks ? " with remote checks" : ""}.`
)
