# Node.js 26.15.1 — `JSON.parse()` memory corruption leads to remote code execution (CVE-2026-143945)

[한국어](README.md) | [English](README_en.md)

On 2026-12-17 the Node.js project published a **CRITICAL** security advisory: `JSON.parse()` in V8 14.6, the engine bundled with Node.js 26, leaves process memory corrupted when it rejects certain malformed JSON, and that corruption reaches **remote code execution**. The fix is in **Node.js 26.15.1**.

From the advisory:

> A remote, unauthenticated attacker who can send JSON to a Node.js 26 application can crash the process and, as demonstrated to the project, run arbitrary code on the server.

## At a glance

| Item | Detail |
| --- | --- |
| Vulnerability | **CVE-2026-143945** — use-after-free in the V8 JSON parser (**CWE-416**) |
| Severity | **CVSS v3.0 9.8 CRITICAL** · `AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` |
| Affected | **Node.js 26.0.0 – 26.15.0**, **27.0.0-alpha.0.3.0 and earlier** |
| Fixed in | **26.15.1+**, **27.0.0-alpha.0.4.0+** |
| Not affected | **24.x · 22.x** (older V8, affected code absent — no action needed) |
| Impact | DoS (process crash) · unauthenticated remote code execution |
| Fix | Backport of V8 `c00d450dc609` → nodejs/node **#68338** |
| Announced | 2026-12-17 (26.15.1 itself shipped as a regular release on 2026-12-12) |
| Previous release | 2026-12-09, 26.15.0 — a security release (17 CVEs) that did **not** include this one |
| Reported by | Tyler Nighswander, in collaboration with Claude and Anthropic Research |
| Exploited in the wild | Not confirmed in public sources as of 2026-12-18 |
| CISA KEV | Not listed as of 2026-12-18 |
| Exposure in Korea | Not published |

## Why `try`/`catch` does not help

When the V8 14.6 JSON parser (`JsonParser::ParseJsonValue()`) rejects certain deeply nested, malformed documents, several syntax-error paths **return early without unwinding the continuation stack**. The per-level `HandleScope`s then close out of order, a handle block that is still in use is released, and later reused (use-after-free).

The `SyntaxError` itself is thrown as expected:

> The call throws a `SyntaxError` as expected, but the process continues to run with corrupted memory.
>
> Catching the error does not help. An application that wraps `JSON.parse()` in `try`/`catch`, or that relies on a framework's JSON body parser, is still affected.

So `try { JSON.parse(body) } catch (e) { return 400 }`, and Express- or Fastify-style JSON body parsers, all pass through the same path. Any server that parses a JSON request body is in scope.

## What actually happens

**1) DoS — the process crashes**

One malformed JSON document kills the worker. Being behind nginx does not prevent the crash.

**2) RCE — unauthenticated code execution**

Per the advisory, a working exploit against an **official Node.js 26.15.0 binary** running a **minimal HTTP application** was reported to the project and **reproduced by the Node.js security team**.

The reported exploit required all of:

1. An endpoint that sends the parsed JSON back in its response (as is or wrapped), so the attacker controls response size
2. The exact Node.js binary the exploit was written for; other builds need adapting
3. A connection that reaches Node.js without an HTTP reverse proxy — **with nginx in front, the exploit did not work**

The advisory states these conditions describe the one exploit received and are **not a guarantee**: applications behind nginx can still be crashed, and other ways to exploit the same corruption may exist. **Upgrading is the only fix.**

## Why it was announced after the release

26.15.1 shipped as a **regular release on December 12** and was not marked as a security release. The full impact (RCE) was confirmed only after the project reproduced the reported proof of concept. The notice exists so that users treat 26.15.1 as a security update and do not postpone it.

The project normally avoids Thursday and Friday security releases and releases near holidays. This one was rated critical, so it broke that schedule.

**26.15.0, released 2026-12-09, was itself a security release** (17 CVEs across http2, tls, crypto and more). Teams that moved to 26.15.0 in that cycle are still exposed to this one: CVE-2026-143945 was not on that list, and the V8 fix landed only in 26.15.1.

## What to do now

1. **Check the version**
   ```bash
   node --version
   ```
   Any `v26.x.x` below `v26.15.1` is vulnerable. Node 27 alpha needs `27.0.0-alpha.0.4.0` or later. 24 and 22 are not affected.

2. **Upgrade** every place a Node runtime lives: the local runtime (nvm, asdf, volta), container base images (`node:26`, `node:26-slim`, `node:26-alpine`), CI images, and managed runtimes. Pin exact versions instead of floating `26` or `latest` tags.

3. **Restart** — an upgraded image with an old process still running is still the vulnerable binary.
   ```bash
   docker compose up -d --force-recreate
   ```
   Restart long-running services, workers, and containers.

4. **Scan** — `check_nodejs_cve_2026_143945.sh` in this folder changes nothing. It reads `node --version`, `node:` image tags in Dockerfiles, compose files and CI, and `engines.node` in `package.json`, then reports a verdict.
   ```bash
   chmod +x check_nodejs_cve_2026_143945.sh
   ./check_nodejs_cve_2026_143945.sh                 # current directory
   ./check_nodejs_cve_2026_143945.sh /srv /opt/app
   ./check_nodejs_cve_2026_143945.sh --self-test     # verdict logic self-check (35/35)
   ```
   Exit codes: `0` clean · `1` vulnerable · `2` undetermined items present.

## Confirmed vs. unconfirmed

**Confirmed** — affected and fixed version ranges, CWE-416 use-after-free, CVSS 9.8, `try`/`catch` ineffective, RCE reproduced on a minimal HTTP app, the three PoC conditions, the V8 backport in 26.15.1 (#68338).

**Unconfirmed** — exploitation in the wild, CISA KEV listing, exposure scale in Korea, and RCE feasibility behind nginx (the crash is confirmed). Absent from public sources as of 2026-12-18.

## References

- Node.js security advisory (2026-12-17): <https://nodejs.org/en/blog/vulnerability/december-2026-json-parse-vulnerability>
- CVE record (CNA: OpenJS Foundation): <https://www.cve.org/CVERecord?id=CVE-2026-143945>
- Release notes v26.15.1: <https://nodejs.org/en/blog/release/v26.15.1>
- Fix PR: <https://github.com/nodejs/node/pull/68338>
- V8 change: <https://chromium.googlesource.com/v8/v8/+/c00d450dc6098c50b94569ec8ae8a5c0ca77cb7f>
