# OpenCLI — a CLI for AI agents that drives your already-logged-in Chrome (2026-12-12)

[한국어](README.md)

`jackwener/OpenCLI` turns websites into CLI commands **through the Chrome session you are already logged into**. It does not export cookie files; a local daemon (`127.0.0.1:19825`) and the `Browser Bridge` extension read and click pages for you. GitHub **33.2k★**, Apache-2.0, v2.1.0 (published 2026-12-10 KST). Verified **2026-12-12 06:05–06:20 KST** against the repository, docs, `package.json`, `manifest.json` and `src/daemon.ts`.

> **Short version: instead of exporting cookies, the extension gets `debugger`, `cookies` and `<all_urls>` and drives the browser you are logged into. It is a CLI plus agent skills, not an MCP server, and it ships no LLM.**

## At a glance

| Item | Value |
| --- | --- |
| Repository | [`jackwener/OpenCLI`](https://github.com/jackwener/OpenCLI) |
| Version | `v2.1.0` (npm published 2026-12-09 17:47 UTC) |
| License | Apache-2.0 |
| Scale | 33,159★ · 3,330 forks · 295 contributors · 118 releases |
| Distribution | npm `@jackwener/opencli` 29,852 downloads/week, 177,911/month · Chrome Web Store 1.0.28 (100k users, 5.0/16) |
| Runtime | Node.js `>= 20.18.1` |
| Pieces | `opencli` CLI (Node) + micro-daemon (`127.0.0.1:19825`) + `Browser Bridge` extension (MV3, 1.0.28) |
| Site adapters | 170+ built in (`clis/` holds 174 directories) |

## Architecture

```
Agent (Claude Code · Cursor · shell)
   │  opencli <site> <command>  /  opencli browser <verb> --session <name>
   ▼
opencli CLI (Node.js)
   │  HTTP 127.0.0.1:19825  ──  GET /ping, GET /status, POST /command
   ▼
micro-daemon (auto-start, persistent)
   │  WebSocket  ws://127.0.0.1:19825/ext
   ▼
Browser Bridge extension (MV3 1.0.28)
   │  Chrome debugger / tabs / cookies APIs
   ▼
Your Chrome (same login state, isolated tab group "OpenCLI Browser")
```

- Every command answers with a JSON envelope: `{ "ok": true, "data": ... }` or `{ "ok": false, "error": { code, message, hint } }`.
- Browser commands lease a tab per `--session <name>`; idle leases are released after 10 minutes. To finish explicitly: `opencli browser close --session <name>`.
- The daemon binds loopback only (`127.0.0.1`, plus `[::1]` for legacy clients). Remote use is documented as an SSH reverse tunnel (`docs/guide/remote-orchestration.md`).

## Three ways to use it

| Mode | Command | Use |
| --- | --- | --- |
| Built-in adapter | `opencli twitter search "ai" -f json` | Prebuilt per-site command, deterministic JSON |
| Generic browser | `opencli browser open <url> --session work`<br>`opencli browser state / click / type / extract / eval` | Drive any page without an adapter |
| Author an adapter | `opencli adapter init <site>/<command>`<br>`opencli adapter check/test` | Turn a new site into a command; the `opencli-adapter-author` skill guides it |

Install the skills: `npx skills add jackwener/opencli` (or `--skill opencli-browser`, `opencli-adapter-author`, `opencli-autofix`, `opencli-usage`).

## Not an MCP server

The tagline and topics mention `mcp`, but the implementation is a CLI plus agent skills. There is no MCP endpoint in `src/` or `cli-manifest.json`, and the official FAQ says so:

> “Run `npx skills add jackwener/opencli` to install the opencli-browser, opencli-adapter-author, opencli-autofix, and opencli-usage skills. Claude Code, Cursor, and other coding agents invoke `opencli` directly through their bash/shell tool and receive compact `{ "ok": true, "data": ... }` JSON envelopes **without MCP server setup overhead**.”

The same FAQ states `zero built-in LLM inference`: running a command costs no model tokens. The web services you drive (Claude, Midjourney, …) still consume your own plan and quotas.

## Permissions the extension takes

`extension/manifest.json` (MV3, version 1.0.28, shipped 2026-12-10):

```json
"permissions": ["debugger", "tabs", "cookies", "activeTab",
                "alarms", "storage", "tabGroups", "downloads"],
"host_permissions": ["<all_urls>"]
```

| Permission | What it means |
| --- | --- |
| `debugger` | Chrome DevTools Protocol: run page JS, read the DOM, take screenshots, inspect network |
| `cookies` | Read cookies for the target domain to reuse the login (per `PRIVACY.md`, never modified or sent externally) |
| `tabs` · `tabGroups` · `activeTab` | Create and manage the isolated automation tab group |
| `downloads` | Save files from a page |
| `<all_urls>` | **Every site** is in scope |

`PRIVACY.md` states that all traffic is a localhost WebSocket, that there is no analytics or telemetry, and that cookies are read per requested domain and never sent out. The data path really is local. What remains is the **breadth of the permission**: this combination can read, click and post on any site you are logged into.

## Why this design appeared

1. **No usable API.** X, LinkedIn, Notion, Midjourney and friends either block automation or price it high.
2. **Cookie export breaks.** Session files expire, get bound to a device, and differ per site.
3. **Per-action LLM calls are expensive.** browser-use and Playwright-style MCP setups pay inference on every click. OpenCLI runs deterministic per-site commands instead, which is the project's own comparison argument.

## Operational risks

| # | Risk | Evidence |
| --- | --- | --- |
| 1 | **Runs with your account's full rights** — posting, DMs, follows. One bad prompt is one bad send | Per-site command list in the README (`follow/like/comment` for Instagram, posting for X and LinkedIn), `opencli-browser` skill |
| 2 | **Platform terms conflict** — X, Instagram and LinkedIn forbid automation. Sanctions land on your account, not the tool | Same command list; the project ships no terms-of-service guidance |
| 3 | **No secret on the local daemon** — the WebSocket `/ext` accepts a missing `Origin` or any `chrome-extension://` origin (`verifyClient` in `src/daemon.ts`). The HTTP API requires an `X-OpenCLI` header, but that header is not a secret | `src/daemon.ts` (lines ~300–340, ~620–660) |
| 4 | **Adapters rot** — the v2.1.0 changelog is mostly site fixes: Twitter pagination, Instagram search, Reddit blocked-JSON fallback, Xiaohongshu parsing | `CHANGELOG.md` 2.1.0 (2026-12-10) |
| 5 | **Exposure by profile** — the extension uses the Chrome profile it is installed in, so every account logged in there is in scope | `PRIVACY.md`, `docs/guide/browser-bridge.md` (“reuse your Chrome login session”) |

Read the product page carefully: it advertises “Account Safe — Your credentials never leave the browser — zero security risk”. Credentials indeed never leave the browser; the point is that **the authority stays in the browser too**.

## Three rules for using it safely

1. **Log in only in a dedicated Chrome profile.** Installing the extension in a profile that holds work and personal accounts puts all of them in scope. Split profiles and pick one with `--profile` / `opencli profile use <name>`.
2. **Close sessions when done.** `opencli browser --session <name> open ...` → work → `opencli browser close --session <name>`. Do not rely on the 10-minute idle expiry.
3. **Start read-only.** Use `state`, `extract` and `get` first; add write actions (post, DM, delete) only after you have watched the output a few times. Pinning `-f json` makes misbehaviour obvious quickly.

Also: never expose port 19825 beyond the host. For remote runs use the documented SSH tunnel, and if you change `OPENCLI_DAEMON_PORT`, keep the firewall loopback-only.

## Checker script

`check_opencli_safety.sh` is read-only. It installs and changes nothing.

```bash
bash check_opencli_safety.sh            # human-readable
bash check_opencli_safety.sh --json     # machine-readable
bash check_opencli_safety.sh --self-test
```

What it checks:

- `opencli` binary and global npm package, Node version (`>= 20.18.1`)
- Whether the daemon is listening, **which address it binds** (`127.0.0.1` vs `0.0.0.0`), and whether `/ping` answers
- Chrome-family profiles and whether the OpenCLI extension is installed (`Extensions/*/*/manifest.json`)
- Whether only one profile exists (a signal that the dedicated profile was not separated), and how many user adapters live in `~/.opencli/clis`
- `OPENCLI_*` environment variables left in the shell

Exit codes: `0` no findings, `1` items to review, `2` cannot check (no Chrome or no CLI).

`--self-test` builds fake profiles and an extension manifest in a temporary directory and exercises only the detection logic (9 cases).

## Not verified

- **In-the-wild incidents**: no public breach or account-sanction case tied to this tool was found. The risks above come from the code, the manifest and platform terms.
- **Actual enforcement boundary**: a same-user local process was not tested end to end against the daemon (the code holds no secret).
- **Store review policy**: Chrome Web Store review criteria for `debugger` extensions and future policy changes were not examined.
- **Per-adapter compliance**: the project does not document how each site adapter interprets that service's automation policy.

## Sources

- `jackwener/OpenCLI` — README, `CHANGELOG.md` (2.1.0), `package.json`, `extension/manifest.json`, `PRIVACY.md`, `src/constants.ts`, `src/daemon.ts`, `docs/guide/browser-bridge.md`, `docs/comparison.md` (read 2026-12-12)
- <https://opencli.info/> — product page and FAQ (read 2026-12-12)
- Chrome Web Store listing for OpenCLI (1.0.28, 100k users, read 2026-12-12)
- npm registry `@jackwener/opencli` 2.1.0 and downloads API
- GitHub REST API `repos/jackwener/OpenCLI` (33,159 stars / 3,330 forks / Apache-2.0 / pushed 2026-12-09)
