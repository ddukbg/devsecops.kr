# n8n security update, 23 December 2026 — host code execution through three nodes (Code, Onfleet, Edit Image) (as of 2026-12-24)

[한국어](README.md) | [English](README_en.md)

**n8n** is an open-source workflow automation tool you can self-host or run in the cloud. n8n's **bi-weekly security update on 2026-12-23** published **seven advisories (High 5, Moderate 2)**. **Three of them let a member who can create workflows run code on the n8n host with the privileges of the n8n process** through a single node.

> In one line: **even with the `Execute Command` node disabled, the `Code`, `Onfleet` and `Edit Image` nodes reach the same host privilege.** All three are CVSS 4.0 **8.7 High**, and they are **not unauthenticated**: the attacker needs a member who can create and run workflows (`PR:L`). Fixed in **v1 1.123.112 · v2 2.50.19 · v3 stable 3.7.5 · v3 beta 3.8.1**; n8n Cloud is patched automatically.

## At a glance

| Item | Detail |
| --- | --- |
| **Source** | n8n GitHub Security Advisories, **7 advisories** (published 2026-12-23 by `CharlieKolb`) · n8n Community **“Security update — 23 December 2026”** (n8n Team, Matthew_von_Zweigber) |
| **Packages** | `n8n` (npm, 1.x and 2.x only) · `n8nio/n8n` (Docker, 1.x / 2.x / 3.x) |
| **Fixed versions** | **v1 `1.123.112`** · **v2 `2.50.19`** · **v3 stable `3.7.5`** · **v3 beta `3.8.1`** (released 2026-12-23) |
| **Core three (High · 8.7)** | `GHSA-2mww-g3mx-q2gq` Code node · `GHSA-74cg-w924-5fhq` Onfleet node · `GHSA-grmv-q83v-hvpr` Edit Image node |
| **Other four** | High: `GHSA-35pc-7m6h-6c56` (7.1, Binary Data in Expressions) · `GHSA-p92p-r46p-g8gw` (7.5, community packages) / Moderate: `GHSA-w8hp-vwfm-fppx` (5.8, MySQL node) · `GHSA-73vr-6rfj-jg48` (6.0, External Secrets) |
| **CVE** | None of the seven has a CVE ID (“No known CVE”, No CWEs) |
| **Trigger conditions** | A **member who can create and run workflows** (`PR:L`) · `AV:N/AC:L/AT:N/UI:N` · **not unauthenticated** |
| **Deployment** | **n8n Cloud is patched automatically (no action)** · self-hosted Docker/npm below the fixed versions must upgrade |
| **Temporary mitigations** | Add `n8n-nodes-base.code`, `n8n-nodes-base.onfleet`, `n8n-nodes-base.notion`, `n8n-nodes-base.editImage` to `NODES_EXCLUDE` + revoke workflow create/edit rights from untrusted users until patched |
| **Caveat** | `NODES_EXCLUDE` **replaces** the default block list (`executeCommand`, `localFileTrigger`) · a workaround, not a full fix |
| **Exploitation · PoC · KEV** | No in-the-wild exploitation or public PoC found as of 2026-12-24 (GitHub repo search: 0) · not in CISA KEV (2026.12.23, 1,867 entries) |
| **Check script** | Read-only `check_n8n_exposure.sh` (`--self-test` **57/57**, `--json`, `--dir`, exit codes 0/1/2) |
| **Primary sources** | `https://github.com/n8n-io/n8n/security/advisories` · `https://community.n8n.io/t/security-update-23-december-2026/339735` · `https://docs.n8n.io/hosting/securing/blocking-nodes/` |

## 1. What happened — all seven advisories

n8n publishes a security update every two weeks. The 2026-12-23 post lists seven advisories published since the previous update, and seven GitHub advisories were published on the same day.

| # | GHSA | Severity | CVSS 4.0 | Summary | Affected (Docker / npm) |
| --- | --- | --- | --- | --- | --- |
| 1 | `GHSA-2mww-g3mx-q2gq` | High | **8.7** | **Code node** HTTP request helpers passed `agent` options to the HTTP/TLS agents without restriction → native library load from a caller-chosen path → **host code execution with n8n process privileges** | Docker `< 1.123.112 · < 2.50.19 · < 3.7.5 · < 3.8.1` / npm `< 1.123.112 · < 2.50.19` |
| 2 | `GHSA-74cg-w924-5fhq` | High | **8.7** | **Onfleet node** did not check that its `Resource` parameter was one of the listed options → returns internal objects of the running workflow as item data → **read the instance encryption key + host code execution** (also where the `Execute Command` node is disabled) | Docker all four branches / npm `< 1.123.112 · < 2.50.19` |
| 3 | `GHSA-grmv-q83v-hvpr` | High | **8.7** | **Edit Image node (node v1 and v1.1)** passed color and composite operator parameters to GraphicsMagick without validation → a value starting with `@` is read as an options file → **file read/write + host code execution** | Docker and npm `< 1.123.112 · < 2.50.19` (**no 3.x**) |
| 4 | `GHSA-35pc-7m6h-6c56` | High | **7.1** | **Binary Data in Expressions** — an expression or Merge (Combine by SQL Query) reading a small binary value copied the whole shared memory buffer into the sandbox → instance encryption key, decrypted credentials and other users' session data; the key allows **signing in as the instance owner** | Docker all four branches / npm `< 1.123.112 · < 2.50.19` |
| 5 | `GHSA-p92p-r46p-g8gw` | High | **7.5** | **Disabling community packages does not stop installation or loading** — `N8N_COMMUNITY_PACKAGES_ENABLED=false` was not applied to install, update or startup loading. An owner/admin session could install a package and run its code (unverified package install must be allowed, the default in 1.x and 2.x) | Docker all four branches / npm `< 1.123.112 · < 2.50.19` |
| 6 | `GHSA-w8hp-vwfm-fppx` | Moderate | **5.8** | **MySQL node SQL injection** — values were escaped with backslashes; when MySQL/MariaDB runs with `NO_BACKSLASH_ESCAPES`, Query Parameters (Execute Query) can inject SQL | Docker all four branches / npm `< 1.123.112 · < 2.50.19` |
| 7 | `GHSA-73vr-6rfj-jg48` | Moderate | **6.0** | **External Secrets project restrictions not enforced** on credential test / OAuth connect paths → can read secrets from a provider not shared with the project (requires at least one provider limited to specific projects) | Docker `< 2.50.19 · < 3.7.5 · < 3.8.1` / npm `< 2.50.19` (**not v1**) |

### Quotes from the core three (GHSA, 2026-12-23)

- **GHSA-2mww-g3mx-q2gq (Code node)**: “The HTTP request helpers available to the Code node passed the agent options of a request to the underlying HTTP and TLS agents without restriction. Some of these options made the n8n process load a native library from a file path chosen by the caller. A member who could create and run workflows could use this to execute code on the n8n host with the privileges of the n8n process.”
  - CVSS 4.0 **8.7 High** `CVSS:4.0/AV:N/AC:L/AT:N/PR:L/UI:N/VC:H/VI:H/VA:H/SC:N/SI:N/SA:N`
  - Workarounds: add **`n8n-nodes-base.code`** to `NODES_EXCLUDE` · restrict access to fully trusted users · remove workflow creation/editing rights
- **GHSA-74cg-w924-5fhq (Onfleet node)**: “The Onfleet node did not check that the value of its Resource parameter was one of the listed options. A member who could create and run workflows could set a value that made the node return internal objects of the running workflow as item data. Through these objects, the member could read the instance encryption key and execute code on the n8n host with the privileges of the n8n process, **including on instances where the Execute Command node was disabled**.”
  - CVSS 4.0 **8.7 High** (same vector) · reported by Haruna38
  - Workarounds: add **`n8n-nodes-base.onfleet` and `n8n-nodes-base.notion`** to `NODES_EXCLUDE` (the official advisory includes Notion) · revoke rights
- **GHSA-grmv-q83v-hvpr (Edit Image node)**: “In node versions 1 and 1.1, the Edit Image node passed its color and composite operator parameters to GraphicsMagick without validating them. GraphicsMagick read a value that starts with `@` as a file of additional command-line options. A member who could create and run workflows could point such a parameter at a file they had stored through n8n, and use it to read and write files on the n8n host and execute code with the privileges of the n8n process.”
  - CVSS 4.0 **8.7 High** (same vector) · reported by NumberOreo1, 0xNasu
  - Workaround: add **`n8n-nodes-base.editImage`** to `NODES_EXCLUDE` · revoke rights
  - The Patches text says “fixed in n8n versions **1.123.112 and 2.50.19**”, and the affected version table lists no 3.x (node v1 and v1.1 only).

### The other four (summary)

- **GHSA-35pc-7m6h-6c56** (High 7.1): “When an expression, or a Merge node query in Combine by SQL Query mode, read a small binary value, n8n copied the whole shared memory buffer behind that value into the sandbox … could hold data from other work of the n8n process, including the instance encryption key, decrypted credentials and session data of other users … use the encryption key to sign in as the instance owner.” · reported by Masofgon · mitigation is restricting to trusted users and removing rights (no `NODES_EXCLUDE` workaround)
- **GHSA-p92p-r46p-g8gw** (High 7.5): “n8n did not apply the `N8N_COMMUNITY_PACKAGES_ENABLED=false` setting to package installation, package updates or the loading of installed packages at startup … An attacker with an owner or admin session could install an npm package of their choice and run its code … Exploitation required the installation of unverified packages to be allowed (the default in n8n 1.x and 2.x).” · reported by Agus Ramufhit · workarounds: `N8N_UNVERIFIED_PACKAGES_ENABLED=false`, `N8N_COMMUNITY_PACKAGES_PREVENT_LOADING=true`, remove unneeded packages
- **GHSA-w8hp-vwfm-fppx** (Moderate 5.8): “The MySQL node wrote query values, including the Query Parameters of the Execute Query operation, into the SQL text with backslash escaping. When the MySQL server ran with `NO_BACKSLASH_ESCAPES` in its `sql_mode`, a quote in a value ended the string … Exploitation required the MySQL or MariaDB server to have `NO_BACKSLASH_ESCAPES` enabled.” · workarounds: remove `NO_BACKSLASH_ESCAPES` from `sql_mode`, audit MySQL-node workflows for untrusted input, restrict webhook endpoints
- **GHSA-73vr-6rfj-jg48** (Moderate 6.0): “n8n did not apply the project restrictions of external secrets providers on every path that resolves credential expressions … Exploitation required at least one external secrets provider to be limited to specific projects.” · reported by nlgbao1340 · workarounds: remove credential creation/editing rights, connect only providers every project member may read

## 2. Root cause — values passed through without validation

All three nodes share the same shape: **a parameter value the node receives is not checked against an allowlist or format, and is passed straight into internal options or an external tool's arguments.**

| Node | Value passed unchecked | Where it went | Result |
| --- | --- | --- | --- |
| **Code** | HTTP request `agent` options | underlying HTTP/TLS agent options | native library load from a caller-chosen path → code execution |
| **Onfleet** | `Resource` parameter value | node logic (no allowlist check) | internal workflow objects returned → encryption key read, code execution |
| **Edit Image** (v1, v1.1) | color and composite operator parameters | GraphicsMagick command-line arguments | a value starting with `@` is read as an options file → file read/write, code execution |

Every path starts from a member who can **create and run workflows** (`PR:L`), with `UI:N` and `AV:N`. **These are not unauthenticated vulnerabilities.** But on team instances ordinary members can create workflows, so until you upgrade that permission is effectively host code execution.

## 3. Who is exposed — conditions and exceptions

| Item | Affected | Not affected · patched |
| --- | --- | --- |
| **Deployment** | Self-hosted Docker or npm | **n8n Cloud is patched automatically** — “your instance is patched automatically, and no action is required” |
| **Version** | v1 `< 1.123.112` · v2 `< 2.50.19` · v3 `< 3.7.5` (3.8.x beta `< 3.8.1`) | `1.123.112` · `2.50.19` · `3.7.5` · `3.8.1` or later |
| **Privileges** | Member who can create/edit/run workflows (`PR:L`) | not unauthenticated · `UI:N` |
| **Execute Command** | Disabling it does not stop Onfleet, Code or Edit Image | blocking the three nodes via `NODES_EXCLUDE` |
| **Edit Image node** | Node v1 and v1.1 only; no 3.x in the affected versions | v1 `< 1.123.112` · v2 `< 2.50.19` (npm and Docker) |
| **Community packages (#5)** | owner/admin session + unverified package installation allowed (default in 1.x and 2.x) | `N8N_COMMUNITY_PACKAGES_ENABLED=false` alone is not enough → patch or `N8N_UNVERIFIED_PACKAGES_ENABLED=false` |
| **MySQL (#6)** | MySQL/MariaDB with `NO_BACKSLASH_ESCAPES` enabled | usually absent from the default `sql_mode` |
| **External Secrets (#7)** | At least one external secrets provider limited to specific projects | v1 (npm) is not an affected version |

- For the three RCE advisories, all four Docker branches are affected (`<1.123.112 · <2.50.19 · <3.7.5 · <3.8.1`); the npm `n8n` package ships 1.x and 2.x only (3.x is Docker and GitHub releases).
- n8n Cloud users need no action for this update.

## 4. Fixed versions and upgrade

| Branch | Fixed version | Distribution | Release 2026-12-23 (UTC) |
| --- | --- | --- | --- |
| v1 | **`1.123.112`** | npm · Docker | `n8n@1.123.112` 09:57Z · npm `rc` tag |
| v2 | **`2.50.19`** | npm · Docker | `n8n@2.50.19` 09:27Z · npm `latest` tag |
| v3 stable | **`3.7.5`** | Docker · GitHub | `n8n@3.7.5` 09:36Z (GitHub `stable` release points at `release/3.7.5`) |
| v3 beta | **`3.8.1`** | Docker · GitHub | `n8n@3.8.1` 09:24Z (prerelease) |

```bash
# Docker (e.g. v3 stable line)
docker pull n8nio/n8n:3.7.5
# If you pinned an image tag in compose or a Dockerfile, change the tag and restart
docker compose up -d

# npm (1.x and 2.x are published to npm)
npm install -g n8n@2.50.19     # v2 line
npm install -g n8n@1.123.112   # v1 line
```

- n8n Cloud is patched automatically. If you self-host below the fixed versions, upgrade now.
- If you cannot upgrade right away, apply the `NODES_EXCLUDE` workaround and revoke rights first. The advisories note: “These workarounds do not fully remediate the risk and should only be used as short-term mitigation measures.”
- Separately from this update, the Git node is soft-disabled by default from 3.8.0 (workflows using it keep running). Re-enable with `N8N_OVERRIDE_SOFT_EXCLUDE` if needed (n8n Docs).

## 5. Temporary mitigation — `NODES_EXCLUDE`

```bash
# Example: block the four nodes tied to the three RCE advisories (keeping the default block list)
NODES_EXCLUDE='["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]'
```

- Per advisory: Code → `n8n-nodes-base.code` · Onfleet → `n8n-nodes-base.onfleet` **and** `n8n-nodes-base.notion` · Edit Image → `n8n-nodes-base.editImage`.
- **Caveat**: per the n8n Docs, the **default `NODES_EXCLUDE` blocks `executeCommand` and `localFileTrigger`**, and setting the variable **replaces that default list**. Include them so you do not unblock the defaults.
- `NODES_EXCLUDE` stops n8n from loading the node at all. It is a temporary workaround; review removing it after upgrading.
- Common precursor for all: ① restrict instance access to fully trusted users ② **remove workflow creation and editing rights from untrusted users until patched** ③ block nodes you do not need.
- #4 (Binary Data) and #5 (community packages) have no `NODES_EXCLUDE`-style mitigation: #4 → trusted users and revoking rights; #5 → `N8N_UNVERIFIED_PACKAGES_ENABLED=false` and `N8N_COMMUNITY_PACKAGES_PREVENT_LOADING=true`.

## 6. 3-minute check

| Step | What to do | How |
| --- | --- | --- |
| ① Check version | Is your self-hosted instance below the fixed version? | `n8n --version` · `docker exec <n8n-container> n8n --version` · `docker compose exec n8n n8n --version` |
| ② Upgrade | Change the Docker tag or npm version, then restart | commands in section 4 |
| ③ Check blocked nodes | `NODES_EXCLUDE` includes code, onfleet, notion, editImage and keeps the defaults | `docker compose exec n8n printenv NODES_EXCLUDE` |
| ④ Clean up rights | Untrusted users cannot create/edit workflows until patched | n8n member and project permission screens |
| ⑤ Limit exposure | Review how the n8n editor/admin console is reachable from outside and who is a member | n8n editor, members, project permissions |

```bash
# Find n8n image tags and NODES_EXCLUDE in compose files
grep -rnE 'n8nio/n8n' docker-compose*.yml compose*.yml 2>/dev/null
grep -rn 'NODES_EXCLUDE' docker-compose*.yml .env* 2>/dev/null
```

## 7. Check script — `check_n8n_exposure.sh`

Reads (never runs or changes) local **docker-compose, Dockerfile, package.json, .env and YAML (k8s, etc.)** files and the process environment variable `NODES_EXCLUDE` to check the n8n version and the node block list. It makes no Docker daemon or network calls.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/100_n8n_node_rce_dec2026/check_n8n_exposure.sh
bash check_n8n_exposure.sh --self-test        # 57 checks
bash check_n8n_exposure.sh --dir . --json     # recursive scan of the current directory
```

| Item | Detail |
| --- | --- |
| Files scanned | `docker-compose*.yml/yaml`, `compose*.yml/yaml`, `Dockerfile*`, `package.json`, `.env*`, `*.yml/*.yaml` (skips `.git`, `node_modules`, …; max depth 6) + process env `NODES_EXCLUDE` |
| Version verdict | image tags `n8nio/n8n:<x>` / `docker.n8n.io/n8nio/n8n:<x>` · `package.json` `"n8n": "…"` · `n8n@<x>` (npm install lines) · `N8N_VERSION` → v1 `< 1.123.112` · v2 `< 2.50.19` · v3 `< 3.7.5` (3.8.x `< 3.8.1`) |
| Block verdict | no `NODES_EXCLUDE` → WARN · missing code/onfleet/notion/editImage → WARN · defaults (`executeCommand`, `localFileTrigger`) not kept → WARN |
| Output | text `[WARN]`/`[INFO]` or `--json` · `--quiet` hides INFO · exit 0 (no WARN) / 1 (WARN) / 2 (usage error) |
| Limits | Only reads settings written in files. Check the running container and the cloud console with `n8n --version` and `printenv`. Rolling tags such as `latest` are reported as INFO only. |

## 8. Verified / not verified

- **Verified (queried directly on 2026-12-24 KST)**: the seven GHSAs (title, affected versions, Patches, Workarounds, CVSS 4.0, no CVE, reporters) · GitHub advisories list (seven published on 12-23) · n8n Community “Security update — 23 December 2026” (v1 1.123.112 · v2 2.50.19 · beta 3.8.1 · stable 3.7.5 · Cloud auto-patch) · GitHub release tags for all four (12-23 09:24–09:57Z) · npm dist-tags (`latest` 2.50.19, `rc` 1.123.112; npm n8n ships 1.x/2.x only) · Docker Hub tags for all four (HTTP 200) · n8n Docs `NODES_EXCLUDE` default/replace behaviour · not in CISA KEV 2026.12.23 (1,867 entries; only the old n8n `CVE-2025-68613` added 2026-03-11).
- **Not verified**: in-the-wild exploitation · public PoC (GitHub repo search for the three GHSA IDs: 0) · actual exploit payloads/values (not public) · CVE IDs (all seven “No known CVE”; no CISA SSVC record) · number of exposed instances in Korea.
- This document is based on public advisories. Follow your organization's security policy for patching and operations.

## 9. Sources

- GitHub Advisories (n8n-io/n8n, 2026-12-23)
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-2mww-g3mx-q2gq
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-74cg-w924-5fhq
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-grmv-q83v-hvpr
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-35pc-7m6h-6c56
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-p92p-r46p-g8gw
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-w8hp-vwfm-fppx
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-73vr-6rfj-jg48
- n8n Community — “Security update — 23 December 2026”: https://community.n8n.io/t/security-update-23-december-2026/339735
- n8n Docs — Block specific nodes (`NODES_EXCLUDE`): https://docs.n8n.io/hosting/securing/blocking-nodes/
- n8n Releases: https://github.com/n8n-io/n8n/releases (n8n@1.123.112 · n8n@2.50.19 · n8n@3.7.5 · n8n@3.8.1)
- CISA KEV catalog 2026.12.23: https://www.cisa.gov/known-exploited-vulnerabilities-catalog
