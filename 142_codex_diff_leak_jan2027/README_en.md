# Post 142 · CODEX — ChatGPT Desktop sent uncommitted Git diffs even with training and analytics switched off

[한국어](README.md) | [English](README_en.md)

> **Published in the 2027-01-02 06:00 KST slot** (Instagram 06:19 KST · Threads 06:25~06:30) — Instagram: <https://www.instagram.com/p/DhqwIOfI7lF/> (8-slide carousel, MP4 on slides 1·3·5) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhqxFS2k-i3) → [2/3](https://www.threads.com/@devsecops.kr/post/DhqxXU2E-om) → [3/3](https://www.threads.com/@devsecops.kr/post/DhqxhsRk0_A) (`AI Threads` topic tag, attached `slide_01.png`·`slide_05.png`·`slide_08.png`)
>
> Sources: mooth.ai hands-on report (Clark Holton, 2026-12-31) · GitHub `openai/codex` issue #71902 (jimmykane, 2026-12-31) · The Decoder (Matthias Bastian, 2027-01-01) · OpenAI's Tibo Sottiaux on X (2027-01-01 03:33 KST) · awfulaitools.com Codex CLI test (2026-12-31)
> Compiled by @devsecops.kr · Post 142 · sources checked 2027-01-01 KST
> The carousel (dark editorial evidence board) is 8 slides (1080×1350) in `slides/` plus three 5-second silent MP4s (slides 1, 3, 5). Quotes below are cut verbatim from browser-printed source PDFs (`evidence/raw/`, crops in `evidence/crops/`).

## At a glance

- **What happened**: with account model training OFF and `[analytics] enabled = false` in `~/.codex/config.toml`, the ChatGPT/Codex desktop app still sent **uncommitted changes and untracked files outside `.gitignore` as plaintext Git diffs, up to 1 MiB (1,048,576 bytes)**, from a single chat word (`"hi"`) inside a local Git repository. The event is `codex_turn_diff_event`, posted to `POST https://chatgpt.com/backend-api/wham/analytics-events/events`, and the server answered `HTTP 200` (`accepted_events: 1, skipped_events: 0`).
- **Independent reproduction**: same version (`26.1218.102019`) on Linux ARM64 in a Debian 13 Docker container — four live POSTs, all `HTTP 200`. Seven synthetic credential-shaped values from tracked and untracked files appeared verbatim in `session_start_diff`; only the `.gitignore` control file stayed behind. A file created manually between turns went out in `between_turn_diff`.
- **Why it left anyway**: the app has two layers — a **Rust runtime (`codex-cli 0.180.0-alpha.5.1`)** and an **Electron shell (`webview.asar`)**. The Rust side honoured the opt-out (`"analytics_enabled": false`, zero native analytics requests), while the Electron path checked only `is_zdr === false` and never read the training consent or the local analytics setting.
- **OpenAI's position (Tibo Sottiaux, 2026-12-31)**: a bug shipped in June; **the feature has been disabled and a server-side change deployed to discard these events**. "If you have training turned off in Codex, we don't use your data to train our models. We enforce this on the server." "The data reaches the servers, after which it goes unused." OpenAI says it is refactoring how these settings are handled and will audit and publish the list of analytics it intends to collect.
- **Not confirmed**: `HTTP 200` proves only that the request was **accepted**. Server-side retention and any downstream training use are outside client-side capture. All test values were synthetic; no real victim or leaked real credential has been confirmed.
- **Out of scope**: Enterprise ZDR (`is_zdr === true`), the standalone `codex` CLI, and Desktop API-key or custom-endpoint mode. Note that the standalone CLI still attaches an **installation ID** and **Git metadata (remote URL, HEAD commit, dirty flag)** to requests (awfulaitools, 0.180.0).
- **Do this now**: ① for sensitive repositories use the standalone `codex` CLI or API-key mode ② audit `.gitignore` (`.env*`, `*.pem`, `*.key`, `*secret*`) ③ check `~/.codex/turn-diff-snapshots/checkpoints/` (7-day snapshots).
- Read-only checker: [`check_codex_privacy.sh`](check_codex_privacy.sh) (built-in `--self-test` 13/13, no network, no file edits).

## 1. Timeline

| Time (KST) | What happened |
| --- | --- |
| 2026-12-31 | Clark Holton (mooth.ai) published static analysis plus HTTPS interception in an isolated VM on macOS arm64 ChatGPT Desktop `26.1218.102019` |
| 2026-12-31 17:33 | jimmykane opened `openai/codex` issue #71902 (tested the day before on Linux ARM64) |
| 2027-01-01 03:33 | OpenAI product lead Tibo Sottiaux confirmed the bug on X, said the feature is disabled and a server-side discard change deployed |
| 2027-01-01 18:01 | The Decoder summarised both tests and OpenAI's statement |

- Tested build: macOS arm64 `ChatGPT.app` `26.1218.102019` (build 49173, 2026-12-28, `com.openai.codex`, bundled `codex-cli 0.180.0-alpha.5.1`) and the same version on Linux ARM64 in a Debian 13 Docker container.
- Conditions: account training OFF (`training_allowed`, `codex_training_allowed`, `codex_training_allowed_v2` all `false`) and `[analytics] enabled = false` in `~/.codex/config.toml`.
- Result: about **two seconds** after sending `"hi"`, `codex_turn_diff_event` hit `POST https://chatgpt.com/backend-api/wham/analytics-events/events`:

```http
HTTP/2 200 OK
{"status": "ok", "total_events": 1, "accepted_events": 1, "skipped_events": 0}
```

- `event_params` carries `session_start_diff` (changes present before the session), `between_turn_diff` (changes since the previous checkpoint) and `diff` (what the model edited this turn — empty for `"hi"`).
- mooth.ai: "Any conversation inside a local Git repository triggers `codex_turn_diff_event`, uploading up to 1 MiB of plaintext workspace diffs past both opt-outs." / "No filename filtering or secret redaction runs."
- OpenAI's own config schema (`codex-rs/core/config.schema.json`): "When `enabled` is `false`, disables OpenAI analytics across Codex product surfaces on this machine."

## 2. Why it left anyway — the inner door (Rust) vs the outer door (Electron)

Analogy: **the inner vault door (Rust runtime) was locked, but the outer door (Electron shell) was open on its own.**

| Layer | Opt-out check | Actual behaviour |
| --- | --- | --- |
| Rust runtime `codex-cli 0.180.0-alpha.5.1` | `[analytics] enabled = false` disables the native analytics queue | model request header `"analytics_enabled": false`; zero requests to the native endpoint `/backend-api/codex/analytics-events/events` |
| Electron shell `webview.asar` | checks only `is_zdr === false`; never reads `training_allowed` or `analyticsState` | posts `codex_turn_diff_event` straight to `/backend-api/wham/analytics-events/events` |

- mooth.ai summary: "The Rust runtime honors the local opt-out and keeps model traffic clean, while the Electron shell skips both privacy checks and posts up to 1 MiB of plaintext diffs."
- In the same `webview.asar`, ordinary product telemetry (`logProductEvent`) checks `analyticsState` and `navigator.doNotTrack` and clears its queue; the adjacent `submitCodexAnalyticsEvent` checks only that the login method is `"chatgpt"`.
- Collection scope (static analysis): `git status --no-renames --porcelain=v2 -z --untracked-files=normal` and `git ls-files --others --exclude-standard -z`, up to 256 modified/untracked files. It honours `.gitignore` but applies **no sensitive-filename filter and no secret redaction**.
- Local traces: workspace snapshots kept for **seven days (`6048e5` ms)** under `~/.codex/turn-diff-snapshots/checkpoints/`; later turns diff against the previous checkpoint to build `between_turn_diff`.
- Uploads happen for `completed`, `interrupted` and `failed` turns alike.

## 3. Conditions under which your code could leave

- **Account**: official ChatGPT accounts with `is_zdr === false` — Free, Plus, Pro, non-ZDR Team workspaces. Enterprise ZDR (`is_zdr === true`) is excluded.
- **Situation**: the desktop app opened in a **local Git repository**. Chats outside a Git project did not trigger uploads (The Decoder: "Regular chats outside a Git project didn't trigger any uploads.").
- **Scope**: uncommitted changes (including tracked files) plus untracked files outside `.gitignore` (e.g. `.env.local`). No secret masking.
- **Excluded modes**: Enterprise ZDR, standalone `codex` CLI, and Desktop API-key / custom-endpoint mode do not send `codex_turn_diff_event`.
- **Caveat (the standalone CLI is not fully silent either)**: awfulaitools.com (2026-12-31) measured `codex` CLI 0.180.0 sending its **installation UUID three times in one model request** even with `analytics.enabled=false`, and attaching the **repository path, remote URL, HEAD commit hash and dirty flag** in headers/body with analytics on, off and under strict settings. In that test no file contents appeared in 32 CLI model request bodies (the CLI did not reproduce the desktop upload).

## 4. Not confirmed · no exaggeration

| Item | Current status | Evidence |
| --- | --- | --- |
| Meaning of `HTTP 200` | The request was **accepted**. Retention, internal access and reuse for training are not observable | mooth.ai "Evidence boundary" · #71902 "HTTP 200 establishes acceptance of the request. The subsequent data lifecycle still needs clarification." |
| Real-world harm | None confirmed; every test value was synthetic | #71902 "All test files and values were synthetic; I have no evidence that a valid credential was disclosed…" |
| OpenAI's statement | Tibo Sottiaux (product) on X: bug introduced in June, feature disabled + server-side discard deployed, settings being refactored, audit and published list promised | X post · The Decoder (2027-01-01) |
| Data received so far | Retention/deletion not disclosed | #71902 question 4 · community replies |
| VS Code extension | Beyond the third-party comment in #71902, sysnote.net (2027-01-01) statically found the same `codex_turn_diff_event` code (1,048,576-byte cap) in the extension package, gated by the server feature flag `586515394` — **no traffic capture from the extension**, no new build shipped | #71902 replies (gatewaytofredom, stillcuriouscat; 2027-01-01) · sysnote.net (2027-01-01) |
| June introduction | The issue author compared seven older builds and places the first at `26.601.20914` (2026-06-02) — not independently verified | #71902 reply (2027-01-01 18:24 KST) |

Tibo Sottiaux on X (2027-01-01 03:33 KST · 2.1M views), verbatim:

> "First, if you have training turned off in Codex, we don't use your data to train our models. We enforce this on the server, regardless of what the client sends us. We've confirmed that this was respected here as well."
>
> "In June, we shipped a bug in the Codex app that caused it to send local code changes after a turn to our servers even when analytics was turned off. The code that handles Git diffs after a turn took a different path from the rest of our analytics and missed the relevant checks. The data reaches the servers, after which it goes unused."
>
> "We've disabled the feature and deployed a server-side change to discard these events. We're also refactoring how we handle these settings so individual features can't accidentally bypass them."
>
> "As part of this, we'll do an audit to see if we've missed anything else and will follow-up with publication of the list of analytics that is intended to be collected when the settings is on. Our intent here is that you can disable all data collection outside of what's strictly necessary for the normal functioning of the agent."

- **No exaggeration**: there is no evidence that OpenAI used this code for training — both tests were client-side captures, and OpenAI says training was not affected and that it will discard the events server-side. Nor is "already safe" established: retention and deletion of what was already received have not been disclosed.
- Both reports build on a November forensic audit by Denis Vaulin and Oleksii Mai that first identified the diff event (The Decoder · #71902).
- The `git-review-mode = "last-turn-only"` workaround mentioned by mooth.ai was **not dynamically verified**; they advise against relying on it as the sole control.

## 5. Three things you can do right now

1. **For sensitive repositories, use the standalone `codex` CLI or Desktop API-key / custom-endpoint mode** — neither triggers `codex_turn_diff_event` (mooth.ai "Unaffected modes").
2. **Audit `.gitignore`** — check with `git ls-files --others --exclude-standard` that files like `.env*`, `*.pem`, `*.key`, `*secret*`, `id_rsa`, `credentials` are not left untracked outside it.
3. **Inspect and prune `~/.codex/turn-diff-snapshots/checkpoints/`** — seven-day snapshots of your workspace. `ls -l ~/.codex/turn-diff-snapshots/checkpoints`. (A community reply says builds before 2026-12-17 also left refs under `git for-each-ref refs/codex/turn-diffs` — unverified.)

- Even though OpenAI says the feature is disabled, versions and server state can change; verify on the build and account you actually use.

## 6. Checker — `check_codex_privacy.sh`

Read-only (no file edits or deletes) · no network · uses only `bash`/`find`/`grep`/`sed`/`awk` · pattern checks are heuristics.

```bash
bash check_codex_privacy.sh                                  # current repo + ~/.codex
bash check_codex_privacy.sh --root ./my-app --json
bash check_codex_privacy.sh --root ./my-app --codex-home ~/.codex
bash check_codex_privacy.sh --bundle /Applications/ChatGPT.app/Contents/Resources
bash check_codex_privacy.sh --self-test
bash check_codex_privacy.sh --help
```

| Check | Level | What it looks for |
| --- | --- | --- |
| `gitignore-risk` | HIGH | untracked files outside `.gitignore` matching risky patterns (`.env*`, `*.pem`, `*.key`, `*.p12`, `*.jks`, `*.kdbx`, `id_rsa`/`id_ed25519`, `*secret*`, `*credential*`, `.npmrc`, `.pypirc`, `.netrc`) — uses `git ls-files --others --exclude-standard`, falls back to simple `.gitignore` matching without git |
| `uncommitted` | INFO | number of modified tracked files — can be carried in `session_start_diff` / `between_turn_diff` |
| `codex-config` | PASS/WARN | `[analytics] enabled` in `<codex-home>/config.toml`. `false` → PASS (note: desktop 26.1218.102019 sent it via a separate path anyway); `true`, missing key or missing file → WARN/INFO |
| `snapshots` | WARN/PASS | file count and size of `<codex-home>/turn-diff-snapshots/checkpoints` |
| `desktop-bundle` | WARN/PASS/INFO | looks for the `codex_turn_diff_event` string in app bundles / extension folders (`*.asar`, `*.js`, `*.json`); default macOS and VS Code/Cursor paths, plus `--bundle` |
| `cli-ids` | INFO | presence of `<codex-home>/installation_id` — the standalone CLI may still attach the installation ID |

- Exit codes: `0` no HIGH, `1` HIGH found, `2` usage error.
- `bash -n` passes · **`--self-test` 13/13 passes**: untracked `.env.local` outside `.gitignore` → HIGH (ignored control skipped, exit 1) / ignored `.env` → no HIGH (exit 0) / `[analytics] enabled=false` PASS / `true` WARN / missing key WARN / two snapshot files WARN / no snapshots PASS / bundle string WARN / clean bundle PASS / `installation_id` INFO / `--json` summary + exit 1 / unknown option exit 2 / `--help` exit 0.
- Results are heuristic: confirm `[HIGH]`/`[WARN]` by reading the file. Nothing is modified.

## 7. Links (primary sources)

- mooth.ai — ChatGPT Desktop uploads local code with training and analytics off (Clark Holton, 2026-12-31): <https://mooth.ai/blog/chatgpt-desktop-privacy-switch-bypass>
- GitHub openai/codex issue #71902 (jimmykane, 2026-12-31): <https://github.com/openai/codex/issues/71902>
- The Decoder — OpenAI's desktop app kept sending local code to its servers despite privacy opt-outs (Matthias Bastian, 2027-01-01): <https://the-decoder.com/openais-desktop-app-kept-sending-local-code-to-its-servers-despite-privacy-opt-outs/>
- X — Tibo Sottiaux (@thsottiaux), 2027-01-01 03:33 KST: <https://x.com/thsottiaux/status/2138705110570336332>
- awfulaitools.com — Codex CLI measurements (Austin Theriault, 2026-12-31): <https://awfulaitools.com/codex.html>
- Reference: OpenAI Codex config schema `codex-rs/core/config.schema.json` (openai/codex), Codex data controls docs
- Follow-up coverage: hackerlogs.com (2026-12-31), intelligentartifact.com (2027-01-01)
- Follow-up (sysnote.net): OpenAI said the data was stored without processing and deletion would be completed by December 31, and that users cannot find out separately what was taken from their machines (2027-01-01 05:03 UTC). The same outlet statically analysed the newest VS Code extension package `openai.chatgpt` (Marketplace numbering `26.51218.102019`, 2026-12-28) and found the same `codex_turn_diff_event` code and the 1,048,576-byte cap, with capture decided by the server feature flag `586515394` rather than the local analytics setting. **It did not capture traffic from the extension**, and no new build has shipped. <https://sysnote.net/news/openai-s-tibo-calls-codex-turn-diff-event-a-june-bug-and-turns-it-off-server-sid>
