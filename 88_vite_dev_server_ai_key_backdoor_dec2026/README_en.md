# Vite dev-server exposure (CVE-2026-140097) turned into a credential-stealing backdoor — Claude Code, OpenAI Codex, cloud credentials (2026-12-20)

[한국어](README.md) | [English](README_en.md)

When a Vite development server is reachable from the internet, one unauthenticated GET request runs code inside its Node process. **CVE-2026-140097** (GHSA-p4f5-76q4-ffq7, CVSS 4.0 **9.1** Critical, CWE-116), fixed in November 2026, is being exploited in the wild. The attack kit Lupovis published on 13 December plants an in-memory implant that listens on a hidden `/_sw_rpc` path inside the dev server and harvests **Claude Code, OpenAI Codex, Google Antigravity / Gemini CLI logins, AWS and GCP credentials, `.env` files and SSH private keys** first. CISA added the CVE to its KEV catalog on 11 December (federal remediation due 14 December).

> In one line: **the targets are not production `vite build` sites but dev servers exposed with `--host` or `server.host` on developer laptops, cloud dev VMs, dev containers and preview environments.** Fixed releases reached npm on 9 November (6.4.6 · 7.3.8 · 8.1.7 · **8.2.6** · 8.3.7); even after upgrading, rotate credentials first if the server was ever reachable from outside.

## At a glance

| Item | Detail |
| --- | --- |
| Vulnerability | **CVE-2026-140097** / GHSA-p4f5-76q4-ffq7 — Vite embeds the request-derived name of the `__vite-browser-external:<suffix>` and `__vite-optional-peer-dep:<suffix>` virtual modules into generated JavaScript without escaping (CWE-116) |
| Score | CVSS 4.0 **9.1 Critical** (GitHub CNA, `CVSS:4.0/AV:N/AC:L/AT:P/PR:N/UI:N/VC:H/VI:H/VA:N/SC:N/SI:N/SA:N`) / CVSS v3.1 **9.8** (NVD) |
| Disclosure | Patches on npm **2026-11-09**, advisory **11-10** (with a file-read PoC), CVE ID **11-30**, CISA KEV **12-11** (due 12-14) |
| Trigger | The dev server is reachable over the network — `vite --host`, `server.host` set to `true` / `0.0.0.0` / `::`. Unit 42 also reports attacks through **reverse proxies and tunnels** |
| Not affected | Default `localhost` binding (not reachable externally) · a production site serving `vite build` output statically (no dev server at all) |
| Affected versions | Vite `4.0.0–6.4.5`, `7.0.0–7.3.7`, `8.0.0–8.1.6`, `8.2.0–8.2.4`, `8.3.0–8.3.6`, vite-plus `≤1.5.0` |
| Fixed versions | **6.4.6 · 7.3.8 · 8.1.7 · 8.2.6 · 8.3.7**, vite-plus 1.5.1 — the advisory's `8.2.5` was **never published to npm**, so use 8.2.6 or later. Vite 4 and 5 receive no fix; upgrade to 6.4.6+ |
| In the wild | Lupovis sensors first saw exploitation **15 Nov 15:17 UTC**, the first backdoor install **18 Nov 04:09 UTC** (before the 30 Nov CVE ID). VulnCheck: exploitation 12-01, full backdoor 12-02. Unit 42 (12-10): `cellbudget.exe` → Havoc Demon in memory over HTTPS disguised as Kubernetes API traffic |
| `/_sw_rpc` kit | First request **12 Dec 15:41 UTC**, three versions in under seven hours, 48 relays (39 networks, 20 countries). Collects Claude Code (incl. macOS Keychain), Codex, Antigravity, Gemini CLI, cloud keys, SSH keys |
| Exposure | Censys counted **40,176 web properties** (15–16 Dec, hostname + port) — 443 **54%**, 80 10%, 5173 4%, 3000 3%. 8,859 hosts on the Censys screenshot. Version is invisible from outside, so every exposed server is treated as potentially vulnerable |
| Check script | Read-only `check_vite_exposure.sh` (`--self-test` **56/56**, `--json`, exit codes 0/1/2) |

## 1. Timeline

| Date (2026) | Event | Source |
| --- | --- | --- |
| 11-09 | Fixed releases on npm — 8.3.7 (10:25 UTC), 8.2.6 (11:00), 7.3.8 (11:01), 8.1.7 (11:02), 6.4.6 (11:06) | registry.npmjs.org |
| 11-10 | Vite advisory GHSA-p4f5-76q4-ffq7 published (CVSS 9.1, file-read PoC) | GitHub Advisory |
| 11-15 15:17 UTC | First exploit request on Lupovis sensors; the first family calls itself **LILITH_VITE_V3** | Lupovis 12-14 |
| 11-18 04:09 UTC | First backdoor installer (in-memory hook woken by a fake `X-Amzn-Trace-Context` header, replies `[GHOST_OK v3=True]`) | Lupovis 12-14 |
| 11-30 | CVE ID published (GitHub as CNA) | Lupovis, Barrack |
| 12-01 / 12-02 | VulnCheck observes exploitation (12-01) and a full backdoor (12-02) | Help Net Security, VulnCheck |
| 12-10 | Palo Alto Unit 42 documents an exploitation chain — `cellbudget.exe` Rust loader → Havoc Demon in memory | Censys advisory |
| 12-11 | CISA adds the CVE to KEV, federal due date 12-14 | cisa.gov |
| 12-12 15:41 UTC | Second family `/_sw_rpc` kit v1 → v2 (19:14) → v3 (22:34), three versions in seven hours, 48 relays | Lupovis 12-13 |
| 12-13 | Public exploit code claiming command execution appears on GitHub | Censys advisory |
| 12-15~16 | Censys measures **40,176** internet-facing Vite dev-server web properties | Censys 12-16 |
| 12-20 | Cyber Security News and others cover the campaign again | cybersecuritynews.com |

## 2. Root cause — a module name pasted into JavaScript unescaped

- Vite's resolver plugin has two virtual modules, `__vite-browser-external:<suffix>` and `__vite-optional-peer-dep:<suffix>`. Both build their source by pasting the URL-derived module ID into a JavaScript template **without escaping**. `<suffix>` can be anything, so an attacker can inject code into a module Vite trusts.
- Because Vite trusts the module source it generates, two things follow.
  1. Files referenced by that module pass the `server.fs` check. Injecting `import '/path/to/file'` lets the attacker fetch files outside the allow list (`/proc/self/environ`, `.env`, `/root/.claude/.credentials.json`, …) through `/@fs/`.
  2. Vite evaluates the arguments of `new Worker` and `import.meta.glob` (`eval`) to decide what to load. Code hidden in those arguments runs **inside the Node process as the developer's user** (e.g. `globalThis.process.getBuiltinModule` reaches `require`, then `child_process`).
- No login, click or project knowledge is needed. The only condition: **the dev server is reachable over the network**.
- **Unit 42 sees a wider exposure than the advisory**: the advisory names `--host` / `server.host`, but Unit 42 reports reverse proxies and tunnels reaching dev servers bound to localhost. Vite's default is localhost, and a site serving `vite build` output has no dev server, so it is not in scope.
- Where exposure happens in practice (Lupovis, StepSecurity, Censys): cloud dev VMs that look like production but answer as dev servers, dev containers (Docker's own React guide binds `0.0.0.0`), dev tools that set `server.host: '0.0.0.0'`, preview environments, and laptops started with `--host`.

## 3. Attack flow and collection targets (Lupovis analysis)

### 3.1 Request sequence (one run ≈ 40 requests, sent twice)

1. **Fingerprint**: `GET /`, `/@vite/client`, `/package.json`, `/.well-known/appspecific/com.chrome.devtools.json` to confirm a Vite dev server and learn the absolute project path.
2. **Inject / execute**: hide an `import.meta.glob(...)` call inside `/@id/__vite-browser-external:`… to run a 5–9 KB payload, or use the `__vite-optional-peer-dep` + `new Worker` variant. v3 ships a 560-character loader that takes the payload as a base64url argument.
3. **Harvest**: read the files and environment variables listed in 3.3 and return them in the same HTTP response.
4. **Persist / hide**: patch `http.Server.prototype.emit` and `https.Server.prototype.emit` so `POST */_sw_rpc` (raw-deflate body) is intercepted before Vite's middleware, executed as JavaScript and answered with `RCE_B64:<base64>`. The code lives in memory only and the process **ignores SIGINT, SIGTERM and SIGHUP**, so Ctrl+C and a plain `kill` do not stop it (`kill -9` does).

### 3.2 Privilege escalation and persistence

- If `sudo -n true` works, it uses sudo. Otherwise, since developers are often in the `docker` group, it runs `docker run --rm --privileged -v /etc:/he <local image> sh -c "echo '<user> ALL=(ALL) NOPASSWD:ALL' > /he/sudoers.d/99-<user>"` using an image already on the machine (no registry pull to log).
- It appends the operator's `ssh-ed25519` key (comment `<user>@<hostname>`) to `~/.ssh/authorized_keys` and `/root/.ssh/authorized_keys`. It also appends the victim's own public key to `authorized_keys` and exfiltrates the matching **private key as `NODE_SSH_PRIV_B64:`**, so removing the planted key later does not lock the operator out of other servers the user can reach.
- **No C2 callback.** Results come back inside the same HTTP exchange (Vite error text, a `//` comment in front of the next response, or the `/_sw_rpc` reply), which avoids egress filtering and network indicators.

### 3.3 Collection list (from the Lupovis 12-13 and 12-14 posts)

| Category | Paths / items |
| --- | --- |
| Claude Code | `~/.claude/.credentials.json`, `~/.claude.json`, macOS Keychain item `Claude Code-credentials` |
| OpenAI Codex | `~/.codex/auth.json`, Codex CLI OAuth client ID (`app_EMoamEEZ73f0CkXaXp7hrann`), `refresh_token`, `id_token`, `access_token`, `account_id` |
| Google | Antigravity `state.vscdb` refresh tokens (`1//0…`) and access tokens (`ya29.…`), Gemini CLI, gcloud application default credentials |
| Other AI tools | `~/.gemini`, `~/.cursor`, opencode, OpenClaw, Hermes, `mcp*.json`, API-relay configs (`cli-proxy-api`, `9router`, `sub2api`, `antigravity-claude-proxy`) |
| Cloud / dev | `.env*` (working dir, parents, siblings, `/root`, `/home`, `/opt`, `/var/www`, `/srv`), Docker Compose, `*config*.yaml` / `*config*.ini`, `~/.aws`, `~/.kube/config`, `~/.n8n/config`, `~/.config/gh/hosts.yml` |
| SSH / env | `~/.ssh/id_ed25519`, `id_rsa` (private key exfiltrated), `/proc/[0-9]*/environ` of every process |
| Scanner accounts | FOFA, Shodan, Censys, Hunter, Quake, ZoomEye, SecurityTrails configs (to find the next victims) |

- The filter keeps only lines matching `sk-`, `AIza`, `AKIA`, `ghp_` / `github_pat_`, `glpat-`, `1//0`, `ya29.`, `client_secret`, `claudeAiOauth`, `encryptionKey`, `ANTHROPIC`, `OPENAI`, `GEMINI`, `BEDROCK`, `LITELLM`, `OPENROUTER` and caps output at 220 lines / 4.8 seconds.
- From v2 (12-12 19:14 UTC) it dumps the Codex and Claude credential files whole (first 5,000 bytes) without filtering; Lupovis reads this as the operator learning within 3.5 hours that the single-line filter missed JSON tokens.

### 3.4 Two families

| | LILITH_VITE_V3 (11-15~) | `/_sw_rpc` kit (12-12~) |
| --- | --- | --- |
| Wake-up | Fake `X-Amzn-Trace-Context: Root=1-672e9988-<base64 JS>` header | `POST */_sw_rpc` with a raw-deflate body |
| Hook point | `http`, `https`, `tls` servers | `http.Server.prototype.emit`, `https.Server.prototype.emit` |
| Response channel | `[GHOST_OK v3=True]`, `LB64_…` markers | Vite error text, `//` comment on the next response, `RCE_B64:` |
| Privilege escalation | Not seen | sudo or Docker socket → sudoers file |
| Persistence | `/tmp` marker file | Operator SSH key, victim private key, sudoers file |
| Rival handling | Deletes its trigger header and returns 404 to other attackers' Vite exploits (an infected server looks patched) | Not seen |
| Sources | 27 addresses, mostly rented servers | 48 relays in 20 countries; 33 run their own web apps (DigitalOcean, Hostinger, OVH, Contabo, Azure, Tencent Cloud, some Korean broadband) — suspected compromised servers |

## 4. Exposure (Censys, 15–16 December 2026)

- Censys searched for Vite dev-server markers (`type="module" src="/@vite/client"`, the `server.allowedHosts` hint) and found **40,176 web properties**. A web property is a hostname + port pair, so the number of distinct machines is lower (**8,859 hosts** on the Censys screenshot).
- Port split: **443 54%**, 80 10%, 5173 (Vite default) 4%, 3000 3%. Ports 443 and 80 account for about **25,700 (64%)** — answering on standard web ports suggests a reverse proxy, tunnel or container in front.
- A dev server does not reveal its version, so Censys treats every exposed server as potentially vulnerable. **This is an exposure measurement, not a count of compromised servers (unconfirmed).**

## 5. Affected and fixed versions

| Line | Affected | Fixed | Notes |
| --- | --- | --- | --- |
| 8.3 | 8.3.0 – 8.3.6 | **8.3.7** | relies on the Rolldown 1.2.17 fix |
| 8.2 | 8.2.0 – 8.2.4 | **8.2.6** | advisory lists 8.2.5, which was never published to npm |
| 8.0 – 8.1 | 8.0.0 – 8.1.6 | **8.1.7** | relies on the Rolldown 1.1.7 fix |
| 7.x | 7.0.0 – 7.3.7 | **7.3.8** | |
| 4.x – 6.x | 4.0.0 – 6.4.5 | **6.4.6** | no fix for Vite 4 and 5 → upgrade to 6.4.6+ |
| vite-plus | ≤1.5.0 | **1.5.1** | |

- All fixed releases were published to npm on 2026-11-09 (registry.npmjs.org: 8.3.7 at `10:25Z`, 8.2.6 `11:00Z`, 7.3.8 `11:01Z`, 8.1.7 `11:02Z`, 6.4.6 `11:06Z`). **8.2.5 is not in the npm version list** — the Censys advisory says "The Vite advisory lists 8.2.5, which was not published to npm", and Cyber Security News cites StepSecurity's npm review for the same point.
- Check the **resolved version** in `package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `bun.lock` and rebuild container images and CI caches.
- Vite 8 fixes live in the Rolldown binary; check that `overrides` / `resolutions` do not pin an older Rolldown (8.2/8.3 need 1.2.17, 8.1.7 needs 1.1.7).

## 6. Confirmed vs unconfirmed

| | |
| --- | --- |
| Confirmed | Advisory, affected/fixed ranges, npm publish times (no 8.2.5), CISA KEV 12-11 (due 12-14), Lupovis first exploitation 11-15 and LILITH_VITE_V3, VulnCheck 12-01/12-02, Unit 42 12-10 Havoc chain, `/_sw_rpc` kit 12-12 15:41 UTC · v1–v3 · 48 relays · collection paths · hook method, Censys 40,176 (12-15~16) · port split · 8,859 hosts, advisory file-read PoC and 12-13 public exploit code |
| Unconfirmed | Number of compromised servers, share of exposed servers on vulnerable versions, resale or reuse of stolen AI logins/keys, Korean exposure numbers, how many of the 48 relays are compromised hosts (inferred), whether LILITH_VITE_V3 and the `/_sw_rpc` kit are the same operator (Lupovis: "almost everything is different") |
| Caveat | Lupovis sensors do not run Vite; they analysed payloads carried in requests (no sensor was infected). "Compromised" here means request/artifact evidence. |

## 7. 3-minute check and fix

```bash
# 1) project Vite version and host setting
npx vite --version
grep -RnE -- "--host|host: *(true|'0.0.0.0')" package.json vite.config.* 2>/dev/null

# 2) is anything listening on dev/proxy ports on this host
ss -lntp | grep -E ':(5173|443|80)\b'

# 3) upgrade to a fixed release (e.g. 8.3 line) and rebuild lockfile / containers / CI cache
npm i -D vite@8.3.7
npm ci && docker build --no-cache .
```

- Bind the dev server to `127.0.0.1` (`vite --host 127.0.0.1`, `server.host: '127.0.0.1'`) or place it behind a VPN or authenticating proxy. On cloud dev VMs check security groups / firewalls for 5173 and 443.
- **If it was ever reachable from outside, treat it as compromised.** Upgrading closes the entry point; it does not undo stolen tokens.

### If it was exposed

```bash
# logs — proxy / access log (injection, implant call, 2025 file-read bypasses)
grep -F -e '__vite-browser-external:`' -e '__vite-browser-external:%60' \
       -e '__vite-optional-peer-dep:`' -e '__vite-optional-peer-dep:%60' access.log
grep -E 'POST [^ ]*/_sw_rpc' access.log
grep -F -e '.env?raw??' -e '.env?.svg?.wasm?init' -e '?inline=1.wasm?init' -e '.env::$DATA' access.log

# host — operator key, sudoers, privileged containers
grep -rF "IlzpWhlT3hHat" /root/.ssh /home/*/.ssh ~/.ssh
ls -la /etc/sudoers.d/ && grep -l "NOPASSWD:ALL" /etc/sudoers.d/99-*
docker events --since 2026-12-12 --until now --filter event=start
journalctl -u docker --since 2026-12-12 | grep -i privileged

# stop the dev server first (SIGTERM is ignored)
kill -9 <pid>
```

1. Kill the dev server with `kill -9` and restart only the patched version, never exposed again.
2. Remove unfamiliar keys from `authorized_keys` and any `/etc/sudoers.d/99-*` you did not create; drop unnecessary users from the `docker` group.
3. **Treat every SSH private key on that machine as stolen**: generate new keys, replace the public key on every server and Git host where the old one was trusted, and check those servers' logs for logins with the old key.
4. Reissue AI logins: Claude Code sign out and back in, revoke API keys in the Anthropic Console. Codex `codex logout`, revoke sessions and API keys in the OpenAI account. Google (Antigravity, Gemini CLI, gcloud) remove app access at `myaccount.google.com/permissions` (revokes refresh tokens) and rotate service-account keys.
5. Rotate every key in `.env`, Compose, config files and process environments (cloud, DB passwords, Supabase, Firebase, Stripe, GitHub, GitLab tokens, Vault tokens, API-relay keys) and **scanner keys such as FOFA, Shodan and Censys**.

### Harmless probe (local only)

```bash
# sends raw-deflate("return \"alive\"") to the local dev server's /_sw_rpc
python3 -c 'import zlib,sys
c=zlib.compressobj(9,8,-15)
d=c.compress(b"return \"alive\"")
sys.stdout.buffer.write(d+c.flush())' \
 | curl -s -X POST -H "Content-Type: application/octet-stream" --data-binary @- \
   http://127.0.0.1:5173/_sw_rpc
# infected: RCE_B64:YWxpdmU= — clean: Vite's normal page or 404. If Ctrl+C will not stop it, that is a second sign.
```

### Read-only check script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/88_vite_dev_server_ai_key_backdoor_dec2026/check_vite_exposure.sh
bash check_vite_exposure.sh --self-test                          # 56 self-tests
bash check_vite_exposure.sh --dir . --log access.log             # project + log (+ --json)
bash check_vite_exposure.sh --dir ./web --home /home/dev --log /var/log/proxy.log --json
```

- What it looks at: resolved Vite versions in `package.json` and lockfiles (8.2.5 unpublished → 8.2.6+) and Rolldown version · `--host` in `scripts` · `host: true/0.0.0.0/::` in `vite.config.*` · `Dockerfile EXPOSE 5173`, compose ports, devcontainer `forwardPorts` · **existence only** of the credential files the kit reads (contents and key values are never read) · `/etc/sudoers.d/99-*` · recently changed `authorized_keys` · `docker` group · `/tmp/.ls1a` · `__vite-browser-external`, `__vite-optional-peer-dep`, `POST /_sw_rpc`, `.env?raw??` in `--log`.
- It changes nothing and prints no file contents. Exit codes: 0 (no WARN/FAIL), 1 (WARN/FAIL), 2 (usage error).
- What it does not do: revoke or rotate credentials, change firewalls/security groups, or block a running server. Use it together with "If it was exposed" above.

### What a person still has to check

1. Cloud security groups, firewalls, reverse proxies and tunnels: is there any path to a dev server on 5173 or 443 that must stay open?
2. Container and preview-environment port publishing, and templates that default to `host: 0.0.0.0`.
3. Lockfile, image and CI cache all rebuilt with a fixed version (Rolldown included).
4. If it was ever open: rotate credentials as above and keep the access logs.

## 8. Related coverage (NewsPick Partners)

- WikiTree, 2026-12-15 (Korean): "Vite 취약점 노린 백도어 변종 3종이 7시간 만에 등장…클로드 코드·코덱스 토큰 털었다" — https://im.newspic.kr/tWUBeCl

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

## 9. Sources

- Vite GHSA-p4f5-76q4-ffq7 (2026-11-10) — https://github.com/vitejs/vite/security/advisories/GHSA-p4f5-76q4-ffq7
- CVE record — https://www.cve.org/CVERecord?id=CVE-2026-140097
- npm vite versions and publish times — https://registry.npmjs.org/vite
- CISA KEV alert (2026-12-11) — https://www.cisa.gov/news-events/alerts/2026/12/11/cisa-adds-one-known-exploited-vulnerability-catalog
- Lupovis, "A second Vite backdoor: `_sw_rpc` …" (2026-12-13) — https://www.lupovis.io/blog/vite-sw-rpc-backdoor-claude-codex-antigravity
- Lupovis, "Vite CVE-2026-140097: a dev-server backdoor in the wild two weeks before the CVE" (2026-12-14) — https://www.lupovis.io/blog/vite-cve-2026-140097-backdoor-two-weeks-before-cve
- Censys advisory (2026-12-16) — https://censys.com/advisory/cve-2026-140097/
- Cyber Security News (2026-12-20) — https://cybersecuritynews.com/critical-vite-flaw-exploited/
- The Hacker News (2026-12-14) — https://thehackernews.com/2026/12/attackers-exploit-critical-vite-bug-to.html
- Help Net Security (2026-12-15) — https://www.helpnetsecurity.com/2026/12/15/cve-2026-140097-vite-dev-server-vulnerability-exploited/
- SecurityWeek (2026-12-14) — https://www.securityweek.com/critical-vite-vulnerability-exploited-before-cve-publication/
- Barrack AI analysis (2026-12-17) — https://blog.barrack.ai/vite-cve-2026-140097-dev-server-ai-credential-theft/
- WikiTree (2026-12-15, NewsPick Partners) — https://im.newspic.kr/tWUBeCl
