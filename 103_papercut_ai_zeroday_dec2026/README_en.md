# PaperCut NG/MF AI-Generated Multi-Step Zero-Day — Targeted Exploitation of Internet-Facing Servers (as of 2026-12-25)

[한국어](README.md) | [English](README_en.md)

**PaperCut NG/MF** issued an advance notice on 2026-12-24 warning that **complex AI-generated multi-step attacks are being developed and used against PaperCut NG/MF** and that it is **aware of targeted exploitation of servers reachable from the internet**. The company received confidential briefings from security intelligence groups and **Anthropic's security research lab**; Anthropic's researchers detected suspicious activity on their own, used **Claude** to identify potential exploits and reproduce them in their lab, and reported it under their Coordinated Vulnerability Disclosure (CVD) policy. Patch versions **26.0.8 and 25.0.15** are scheduled for **2026-12-29 08:00 KST (2026-12-28 23:00 UTC, 10:00 AM AEDT)**.

> Bottom line: **Internet-facing PaperCut NG/MF servers are a target right now. Not using a feature does not protect you, and a reverse proxy is not protection by itself. Until the patch: block inbound internet access, check the 8 IoCs, and book a maintenance window for 12-29 08:00 KST.** Even the latest 26.0.7 and 25.0.14 need to upgrade again.

## At a glance

| Item | Detail |
| --- | --- |
| **Product** | PaperCut NG / MF (Application Server, self-hosted) |
| **Official notice** | PaperCut "Advance notice: PaperCut NG/MF security update scheduled for Tuesday, 29 December 2026" — published 2026-12-24 16:00 AEDT, last updated 2026-12-24 |
| **Attack** | Complex AI-generated multi-step attacks being developed and used against internet-facing NG/MF servers; targeted exploitation of internet-reachable servers acknowledged |
| **Reporting path** | Anthropic security research lab detected suspicious activity → used Claude to identify potential exploits → reproduced in their own lab → reported under CVD · confidential briefings from security intelligence groups and external experts |
| **Patch** | **26.0.8 · 25.0.15** — **2026-12-29 08:00 KST** (2026-12-28 23:00 UTC) via in-product "check for upgrades" |
| **Affected** | 26.0.7 and 25.0.14 included (must upgrade again) · no backport to 24 or earlier → upgrade to 26.x first, then patch |
| **Not affected** | PaperCut **Hive · Pocket · Mobility Print · Print Deploy** (FAQ: "No.") |
| **Immediate action** | Block all inbound internet access (including through a reverse proxy) · check IoCs · prepare a maintenance window · use VPN for remote access |
| **After patch** | Automated bots reverse-engineer and weaponize fixes within **24–48 hours** → apply on patch day |
| **Unconfirmed** | CVE IDs and technical details (to be published with the release) · attacker identity · number of compromised servers · link to the August campaign |
| **Check script** | Read-only `check_papercut_exposure.sh` (`--self-test` **31/31**, `--json`, exit codes 0/1/2, no network calls) |
| **DM keyword** | `PAPERCUT` |

## 1. What happened — PaperCut notice, 2026-12-24

From PaperCut's official advance notice (2026-12-24).

- **Confidential briefings**: "We have received confidential briefings from security intelligence groups and Anthropic's security research lab, that complex AI generated multi-step attacks are currently being developed and used against PaperCut NG/MF. We are aware of targeted exploitation of servers that can be reached from the internet."
- **Patch schedule**: Tuesday, 29 December 2026 at 10:00 AM AEDT (**23:00 UTC Monday, 28 December** = **08:00 KST 29 December**), versions **26.0.8** and **25.0.15**. Available via the in-product "check for upgrades" feature and linked security bulletin. Any timing change will be posted on the notice page.
- **Three things to do now (notice)**:
  1. **Consider taking internet-facing servers off the internet now** until the fix is released.
  2. **Check for signs of compromise** using the IoC list.
  3. **Get ready to upgrade on 29 December** (reserve a maintenance window, etc.).
- **Anthropic Claude**: "Anthropic's security researchers, via their own detection mechanisms, became aware of problematic activity and investigated. With the assistance of Claude, they were able to identify potential exploits and reproduce them in their own lab environment. They provided this information to us under their Coordinated Vulnerability Disclosure (CVD) Policy." PaperCut says it developed fixes for the exploit chains found by Anthropic's lab and external security experts, and continues hardening its perimeter with AI-assisted exploration.
- **24–48 hour warning**: "The industry is finding that within 24 to 48 hours automated bots are reverse engineering and weaponizing fixes."
- **Second AI-assisted attack**: "We know this is the second significant AI-assisted attack targeting PaperCut in the past few months." On whether it is the same actor as in August: "PaperCut does not have any knowledge of, and has not been briefed on, the identity of the attackers." (unconfirmed)
- **Timing**: "It is likely that this attack is deliberately timed at this time of year to take advantage of low staffing."
- **CVE IDs**: "We'll publish the details in the security bulletin with the release. The attack chain is sophisticated and complex, chaining multiple CVEs. We will also be disclosing additional CVEs that have been identified during the internal security uplift and perimeter and adjacency review." → **not yet public**.

> **Separate items**: The 2026-12-10 PaperCut security bulletin (CVE-2026-94182 and others, fixed in 26.0.7 / 25.0.14) and the 2026-08 campaign (CVE-2026-81578 / CVE-2026-82078) are **separate from this advance notice**. However, this upcoming release includes 26.0.7 and 25.0.14, so being on the 12-10 update is not enough.

## 2. Timeline (2026-08 to 2026-12-29)

| Time (KST) | Event |
| --- | --- |
| 2026-08-27 | PaperCut publishes August security advisory (CVE-2026-81578 auth bypass · CVE-2026-82078 RCE) — **separate** |
| 2026-08-31 | GreyNoise: likely Russian-speaking actor used AI agents (Codex harness + DeepSeek model) to compromise 440+ PaperCut NG/MF instances across 48 countries (GreyNoise 2026-09-09 · The Hacker News 2026-09-10) |
| 2026-12-10 | PaperCut December security bulletin — 26.0.7 · 25.0.14 etc. (CVE-2026-94182 improper authorization in XML-RPC endpoint, CVSS 9.3, and others) — **separate** |
| 2026-12-24 16:00 AEDT | PaperCut **advance notice published** — AI-generated multi-step attacks, targeted exploitation, 26.0.8 · 25.0.15 announced |
| 2026-12-24 | BleepingComputer (08:02 ET) and The Hacker News reports |
| **2026-12-29 08:00** | **Patch 26.0.8 · 25.0.15 scheduled** (2026-12-28 23:00 UTC · 10:00 AM AEDT) |
| 24–48 hours after patch | Bots may reverse-engineer and weaponize the fix (PaperCut warning) |

## 3. Root cause — why a print server matters, and why AI multi-step now

- **PaperCut NG/MF is a Java web application managing office printing, copying, and scanning.** It is often domain-joined and integrated with directory services and file shares; on Windows it commonly runs with SYSTEM-level privileges (GreyNoise 2026-09). A compromised print management server can become a foothold into the internal network.
- **Border products are targeted**: the notice FAQ says products that border internal and external networks (border gateways, network security products, self-hosted products like PaperCut NG/MF) "are actively being targeted".
- **Why AI multi-step is different**:
  - The exploit chain is sophisticated and **chains multiple CVEs** — a single-vulnerability patch may not end it.
  - Anthropic says it used a model (Claude) to **identify potential exploits and reproduce them in a lab**. In the August campaign, AI agents also diffed patched and unpatched builds to develop exploits and scaled an automated pipeline (GreyNoise).
  - After release, **automated bots reverse-engineer and weaponize fixes within 24–48 hours**. That is why PaperCut pre-announces the release and asks customers to reserve a maintenance window.
- **Reverse proxy / port change is not protection**: FAQ — "We use a reverse proxy. Does that protect us? **Not on its own. If people can reach PaperCut through it from the internet, treat your server as public and block that access.**" / "Use a VPN, so that the server itself isn't open to the internet. **Hiding the address or changing the port doesn't protect it.**"

## 4. Who is exposed

| Version / environment | Status | Action |
| --- | --- | --- |
| **26.0.8 · 25.0.15** | Scheduled patch, 2026-12-29 08:00 KST | Apply on patch day |
| **26.0.7 · 25.0.14** | **Affected** — "Those versions don't include everything in the upcoming release." | Upgrade to 26.0.8 / 25.0.15; block internet until then |
| **24 or earlier** | **No backport** — "not technically feasible to backport the fixes to version 24 or earlier." | Upgrade to 26.x first, then apply 26.0.8 (24.x reaches EOL in 2027) |
| **Hive · Pocket · Mobility Print · Print Deploy** | **Not affected** (FAQ: "No.") | — |
| **Internet-reachable server** | Targeted — firewall rules, port forwarding, reverse proxies, load balancers, published services | Block all inbound internet access; use VPN for remote access |
| **Not using a feature** | "Not using a feature doesn't protect your server." | Still affected |
| **Internal-only server** | Lower risk, not zero — in August many customers found their ports exposed by accident; priority if students, guests, or unmanaged devices share the network | Confirm with network/IT team first |

## 5. The 8 IoCs — check for compromise

From PaperCut's notice (2026-12-24), "Indicators of compromise (IoC)".

| # | IoC |
| --- | --- |
| 01 | PaperCut administrators or user accounts you don't recognize |
| 02 | App log entries indicating accounts were created and later deleted, or unexpected changes to administrator rights |
| 03 | Scan actions, Site Servers or configuration changes that your team didn't make |
| 04 | Plugin files you didn't install in `[install dir]/server/lib-ext/` |
| 05 | A server.log file that is missing, cut short or edited |
| 06 | Unexplained service restarts |
| 07 | Network logs showing outbound connections from the Application Server to unfamiliar addresses |
| 08 | Alerts from your endpoint protection or network monitoring tools (for example WAF, SIEM, IDS/IPS) that involve the PaperCut Application Server |

**If you suspect compromise (notice FAQ)**:
1. Secure current server backups.
2. **Completely wipe and rebuild** the Application Server.
3. Restore a **clean backup taken before any suspicious behavior was detected**.
4. Activate your organization's security response procedures. PaperCut says its insight into individual environments is limited and it cannot confirm or assess the full scope of impact from a compromised server.

## 6. Checklist before and after the patch

| When | Action | How to verify |
| --- | --- | --- |
| **Now (before patch)** | Check whether the server can be reached from the internet — firewall rules, port forwarding, reverse proxies, load balancers, published services | Ask network/IT team |
| **Now** | If reachable: **block all inbound connections from the internet** (including through a reverse proxy); remote management via VPN | Firewall / reverse proxy policy |
| **Now** | Review the 8 IoCs; make sure EDR/SIEM/IDS/IPS monitoring is active and up to date | Section 5 · `check_papercut_exposure.sh` |
| **Now** | Review `[install dir]/server/lib-ext/` and continuity of `server/logs/server.log` | Owner review · script |
| **Now** | On 24 or earlier: plan upgrade to 26.x (no backport) | Admin UI: About > Version info |
| **2026-12-29 08:00 KST** | Apply **26.0.8 · 25.0.15** via in-product check for upgrades (26.0.7 · 25.0.14 included) | About > Version info |
| **24–48 h after patch** | Bots may weaponize the patch — apply on patch day and re-check when unblocking | CVE details in the security bulletin |
| **After patch** | Read the published CVE details and bulletin; update IoCs and mitigations | PaperCut notice page · security bulletin |

```bash
# Read-only local check before the patch
bash check_papercut_exposure.sh --path "/opt/PaperCut NG"
bash check_papercut_exposure.sh --path "/opt/PaperCut NG" --json
```

## 7. Check script — `check_papercut_exposure.sh`

The script only reads local PaperCut files and the local listening-socket table (`/proc/net/tcp`, `/proc/net/tcp6`, or `lsof` if unavailable). It **changes nothing and makes no network calls**. It does not attack PaperCut or modify configuration.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/103_papercut_ai_zeroday_dec2026/check_papercut_exposure.sh
bash check_papercut_exposure.sh --self-test                  # 31 built-in checks
bash check_papercut_exposure.sh --path "/opt/PaperCut NG"   # auto-detects default paths too
bash check_papercut_exposure.sh --path "/opt/PaperCut NG" --json
```

| Check | What it does | Result codes |
| --- | --- | --- |
| Path | Default candidates (`/opt/PaperCut NG`, `/opt/PaperCut MF`, `/Applications/...`, `C:\Program Files\...`) or `--path` (looks for `server/`) | exit 2 if not found |
| Version | Parses `server/version.txt` (`version-major/minor/patch`) — 26.x below 26.0.8, 25.x below 25.0.15, 24 or earlier separately | `PC-VERSION-UNPATCHED-26` · `PC-VERSION-UNPATCHED-25` · `PC-VERSION-LEGACY-24` (HIGH) / `PC-VERSION-PATCHED` |
| `server/lib-ext/` | Lists files other than standard DB drivers (`mssql-jdbc-*.jar`, `postgresql-*.jar`, `mysql-connector*.jar`, `mariadb-java-client*.jar`, `ojdbc*.jar`, `sqlite-jdbc*.jar`) and `ext-payment-gateway-version.txt` | `PC-LIBEXT-REVIEW` (WARN — confirm you installed them) |
| `server.log` | Existence, size, trailing newline, first/last timestamp order of `server/logs/server.log` (or `server/server.log`) | `PC-LOG-MISSING` · `PC-LOG-EMPTY` · `PC-LOG-SHORT` · `PC-LOG-TRUNCATED` · `PC-LOG-EDITED` (WARN) / `PC-LOG-OK` |
| Ports | Local LISTEN address for 9191 (HTTP) · 9192 (HTTPS) · 9193 (device RPC) · 9195 (HTTPS, always listening) | `0.0.0.0`/`::` → `PC-PORT-EXPOSED` (HIGH — verify firewall), specific address → `PC-PORT-LISTEN` (WARN), loopback → INFO |

- Output: `[HIGH]`/`[WARN]`/`[OK]`/`[INFO]` text or `--json`; `--quiet` suppresses text output · exit codes **0** (no action found) / **1** (action needed) / **2** (cannot determine — path, version, or ports unknown).
- Limits: reads local files and local sockets only. **It cannot see firewall, reverse proxy, or cloud security group exposure to the internet.** Admin accounts, app logs, scan actions, and Site Server history must be reviewed in the admin UI. If the version file is elsewhere, pass `--path` and cross-check About > Version info.

## 8. Confirmed / Unconfirmed

- **Confirmed (directly retrieved 2026-12-25 06:10–06:15 KST)**: PaperCut notice 2026-12-24 (Summary, Okay so what's happening, What to do now, IoC, FAQ, Updates) · BleepingComputer 2026-12-24 · The Hacker News 2026-12-24 · PaperCut 12-10 security bulletin · GreyNoise 2026-09-09 · PaperCut "Firewall Ports used by NG & MF" (2026-12-09) · "How to check PaperCut NG/MF component version numbers".
- **Confirmed facts**: 26.0.8 · 25.0.15 announced for 2026-12-29 08:00 KST · 26.0.7 · 25.0.14 included · no backport to 24 or earlier · Hive/Pocket/Mobility Print/Print Deploy unaffected · reverse proxy alone not protection · VPN recommended · 8 IoCs · wipe/rebuild and restore clean backup if compromised · 24–48 h bot weaponization warning · Anthropic Claude identification, lab reproduction, CVD report.
- **Unconfirmed**: CVE IDs and technical details (to be published with the release) · attacker identity (including link to August; PaperCut says it has no knowledge) · number of compromised servers · success rate · specific countries or sectors targeted · public PoC/exploit availability · domestic exposure.
- **Source quality**: the official notice is the primary source; press reports are for cross-checking only. Follow your organization's security policy for patch and operational decisions.

## 9. Sources

- PaperCut, "Advance notice: PaperCut NG/MF security update scheduled for Tuesday, 29 December 2026" (published 2026-12-24, last updated 2026-12-24) — https://www.papercut.com/kb/Main/advance-notice-papercut-ng-mf-security-update-scheduled-for-tuesday-29-december-2026/
- BleepingComputer, "PaperCut NG, MF servers targeted in AI-assisted zero-day attacks" (Bill Toulas, 2026-12-24) — https://www.bleepingcomputer.com/news/security/papercut-ng-mf-servers-targeted-in-ai-assisted-zero-day-attacks/
- The Hacker News, "PaperCut Warns of Active Exploitation of Multiple Unpatched Flaws in Internet-Facing NG/MF Servers" (Ravie Lakshmanan, 2026-12-24) — https://thehackernews.com/2026/12/papercut-warns-of-ai-generated-attacks.html
- PaperCut, "PaperCut NG/MF Security Bulletin (10 Dec 2026)" — https://www.papercut.com/kb/Main/security-bulletin-dec-2026/
- GreyNoise, "Agents Gone Wild: An AI-Orchestrated Global Campaign Against PaperCut NG/MF" (2026-09-09) — https://www.greynoise.io/blog/ai-orchestrated-campaign-against-papercut-ng-mf
- PaperCut, "Firewall Ports used by NG & MF" (last updated 2026-12-09) — https://www.papercut.com/kb/Main/FirewallPorts/
- PaperCut, "How to check PaperCut NG/MF component version numbers" (last updated 2026-12-09) — https://www.papercut.com/kb/Main/how-to-check-version-numbers/
- PaperCut, "Important Log Files to Check" (last updated 2026-12-09) — https://www.papercut.com/kb/Main/ImportantLogsToCheck/
