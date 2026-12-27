# "A PowerShell vulnerability is out" — but the version you need to check is a different one: Microsoft PowerShell December 2026 patch fact-check (2026-12-27)

[한국어](README.md) | [English](README_en.md)

Around 2026-12-26~27 summary pages saying "a Microsoft PowerShell vulnerability is out" circulated again. Checked against the official sources, **this is not a new zero-day**. Four PowerShell vulnerabilities **published and patched on 2026-12-08 (US time)** came back onto aggregator sites after **CVE.org records were updated on 12-22 and the NVD record was updated on 12-27**. They are **not in CISA KEV, MSRC says Exploited = No, and no public PoC exists**. The confusion comes from a third-party site (wasteland.me) mislabelling the CVE with an "Active KEV" badge, and from the split score — **NVD 9.8 vs Microsoft 8.8** — for the same flaw.

> In one line: **these are the PowerShell vulnerabilities already fixed on December 8 that reappeared in listings when the NVD record was updated on December 27. There is no exploitation, no KEV entry and no public PoC; all you need to check is the version of your two PowerShells and the Windows cumulative update (KB).**

## At a glance

| Item | Detail |
| --- | --- |
| What | Four Microsoft PowerShell vulnerabilities — PowerShell 7.6·7.7 (`pwsh`) and Windows PowerShell 5.1 (`powershell.exe`) |
| When published | **2026-12-08** (MSRC, US Pacific / 12-09 01:00 KST) · one October item (CVE-2026-83578) on 2026-10-13 |
| Why it resurfaced | CVE.org records updated 12-22 → NVD `lastModified` 12-27 03:24 UTC (12:24 KST) → aggregators and summary pages re-listed it |
| Exploitation | MSRC Exploited **No** · Publicly disclosed **No** · Exploitation Less Likely · **none of the four in CISA KEV** · no public PoC |
| Score (CVE-2026-142658) | Microsoft CNA **8.8 High (UI:R)** vs **NVD 9.8 Critical (UI:N)** — the only difference is `UI:N` vs `UI:R` |
| PowerShell 7 fix | **7.6.11** (7.6 branch) · **7.7.1** (7.7 branch) — GitHub release 2026-12-08 · Windows, macOS and Linux all affected |
| Windows PowerShell fix | Windows December cumulative update — e.g. Windows 11 24H2·25H2·26H2 **KB5135566** (build 10.0.26100.10248 etc.) |
| How to check | `pwsh --version` (7.6.11 / 7.7.1 or later) · Windows Update KB list |
| Check script | [check_powershell_cve.sh](check_powershell_cve.sh) — read-only, no network, `--self-test` 40/40 |
| Fact-check & sources | [sources.md](sources.md) (cross-checked 2026-12-27) |
| DM keyword | `PWSH` |

## The four CVEs

| CVE | Product | Type (CWE) | CVSS 3.1 | Published (MSRC) | Fixed |
| --- | --- | --- | --- | --- | --- |
| **CVE-2026-142658** | PowerShell 7.6 · 7.7 (`pwsh`) | Improper input validation (CWE-1287) · RCE | **8.8 High (UI:R)** / **NVD 9.8 Critical (UI:N)** | 2026-12-08 | **7.6.11** · **7.7.1** |
| **CVE-2026-125567** | Windows PowerShell 5.1 (`powershell.exe`) | Heap-based buffer overflow (CWE-122) · RCE | 8.8 High (UI:R) | 2026-12-08 | Windows December cumulative update |
| **CVE-2026-125558** | Windows PowerShell 5.1 | Heap-based buffer overflow (CWE-122) · RCE | 8.8 High (UI:R) | 2026-12-08 | Windows December cumulative update |
| **CVE-2026-83578** | Windows PowerShell 5.1 | Integer underflow (CWE-191/190/122) · RCE | **9.8 Critical (UI:N)** | **2026-10-13** | Windows October cumulative update |

- All four are MSRC severity **Important**, Exploited **No**, Publicly disclosed **No**, Exploitability **Exploitation Less Likely**.
- The same December PowerShell 7 bundle (7.6.11·7.7.1) also patches **CVE-2026-142659** (EoP, TOCTOU race, 8.8), **CVE-2026-141674** (security feature bypass, 8.8) and **CVE-2026-142657** (PowerShell.PlatyPS code injection, 1.0.0–1.0.3 → 1.0.4).

### Timeline (KST)

| Time | Event |
| --- | --- |
| 2026-12-08 (US Pacific) / 12-09 01:00 KST | MSRC release (2026-Dec) · PowerShell `v7.6.11`·`v7.7.1` GitHub releases · Windows December cumulative updates |
| 2026-12-08 18:23 UTC | NVD first published (CVE-2026-142658) |
| 2026-12-22 15:55–16:05 UTC | CVE.org (CNA Microsoft) records updated — 142658 · 125567 · 125558 |
| 2026-12-26 | wasteland.me reposts it with a "⚡ Active KEV" badge — the same article says "not in the CISA Known Exploited Vulnerabilities catalog" |
| **2026-12-27 03:24 UTC = 12:24 KST** | **NVD `lastModified` updated** (status Analyzed) |
| 2026-12-27 | Aggregators re-list it — cvedato · MetaDefender · dawnsentry |
| (search) 12-26~27 | **No new PowerShell CVE or zero-day** — results are PowerShell command injection in ManageEngine ADManager Plus, Vim `ps1.vim`, etc., not Microsoft PowerShell itself |

## The "Active KEV" badge is a false positive — checked against the official feed

Downloading and parsing the CISA KEV JSON feed (`catalogVersion 2026.12.23`, `count 1867`) directly, **none of the four CVEs is in the catalog**.

- wasteland.me/intel/CVE-2026-142658 (12-26): top badge `ACTIVE KEV` ↔ the body text says "The CVE is **not** in the CISA Known Exploited Vulnerabilities catalog".
- MSRC: `exploited: No` · `publiclyDisclosed: No` · Exploitation Less Likely · Temporal `E:U`.
- CISA ADP SSVC (12-08): Exploitation **none** · Automatable **no** · Technical impact **total**.
- FIRST EPSS (as of 12-26): 142658 **1.75%** · 125567·125558 0.93% · 83578 1.06%.
- Where an aggregator badge and the official catalog disagree, **the official catalog wins**.

## 9.8 vs 8.8 — one field apart

| Source | Score | Vector |
| --- | --- | --- |
| **NVD (Primary)** | **9.8 CRITICAL** | `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` |
| **Microsoft (CNA)** | **8.8 HIGH** (temporal 7.7) | `CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:U/C:H/I:H/A:H/E:U/RL:O/RC:C` |

- The only difference is **`UI:N` (no user interaction) vs `UI:R` (user interaction required)**. `AV:N·AC:L·PR:N·S:U·C:H·I:H·A:H` are identical.
- 125567 and 125558 are 8.8 on both sides; 83578 is 9.8 on both sides.

## Two PowerShells · fixed versions · KBs

### PowerShell 7 (`pwsh`) — CVE-2026-142658 (+ 142659 · 141674)

- Affected: **7.6 < 7.6.11**, **7.7 < 7.7.1** — Windows, macOS and Linux
- Fixed: **7.6.11** / **7.7.1** (GitHub release 2026-12-08, also shipped via Microsoft Update)
- Check: `pwsh --version` (or `$PSVersionTable.PSVersion`)
- 7.4 and 7.5 are not in the affected list for this CVE (the script reports them as INFO only).

### Windows PowerShell 5.1 (`powershell.exe`) — December (CVE-2026-125567 · 125558)

| Target | KB | Fixed build |
| --- | --- | --- |
| Windows 11 24H2 · 25H2 · 26H2 | KB5135566 (hotpatch KB5135659) | 10.0.26100.10248 / 26200.10248 / 26300.10248 (hotpatch .10185) |
| Windows 11 26H1 | KB5135564 | 10.0.28000.3779 |
| Windows Server 2025 | KB5134635 (hotpatch KB5134633) | 10.0.26100.34029 (hotpatch 33917) |
| Windows Server 2022 | KB5133464 | 10.0.20348.6016 |
| Windows 10 21H2 · 22H2 | KB5134642 | 10.0.19044.7940 / 19045.7940 |
| Windows 10 1809 · Server 2019 | KB5134640 | 10.0.17763.9623 |
| Windows 10 1607 · Server 2016 | KB5134786 | 10.0.14393.9782 |

- Windows 11 23H2 (22631) is not in the December list (it is in the October 83578 list).
- Hotpatch builds (KB5135659·KB5134633) display a lower build number than the cumulative update, so the script reports them as a separate INFO.

### Windows PowerShell October (CVE-2026-83578)

| Target | KB | Fixed build |
| --- | --- | --- |
| Windows 11 24H2 · 25H2 · 26H2 | KB5127648 | 10.0.26100.9711 / 26200.9711 / 26300.9711 |
| Windows 11 26H1 | KB5127646 | 10.0.28000.3231 |
| Windows 11 23H2 | KB5126653 | 10.0.22631.7652 |
| Windows Server 2025 | KB5126646 | 10.0.26100.33650 |
| Windows Server 2022 | KB5126655 | 10.0.20348.5761 |
| Windows 10 21H2 · 22H2 | KB5126657 | 10.0.19044.7807 / 19045.7807 |
| Windows 10 1809 · Server 2019 | KB5126651 | 10.0.17763.9376 |
| Windows 10 1607 · Server 2016 | KB5126868 | 10.0.14393.9612 |
| Windows Server 2012 R2 / 2012 | KB5126836 / KB5126835 | 6.3.9600.23470 / 6.2.9200.26434 |

## Exploit conditions (per MSRC FAQ)

- **CVE-2026-125567 / 125558 (Windows PowerShell 5.1)** — MSRC FAQ: *"An attacker could provide a specially crafted binary log file and convince a user to import it using Windows PowerShell. Successful exploitation could execute code with the permissions of the user processing the file."* → user interaction required (UI:R), code runs with the user's privileges. The scenario is luring a user to import an untrusted log or attachment with PowerShell.
- **CVE-2026-142658 (PowerShell 7)** — MSRC summary: *"Improper input validation in Microsoft PowerShell allows an unauthorized attacker to execute code over a network."* · vector UI:R. **MSRC has not published a FAQ with the concrete attack path, so it is marked unconfirmed.**
- **CVE-2026-83578 (Windows PowerShell, October)** — MSRC FAQ: *"An unauthenticated attacker could exploit this vulnerability by sending a specially crafted packet to an affected service over the network. ... No authentication or user interaction is required."* → UI:N · 9.8, patched October 13.

## Confirmed · unconfirmed (as of 2026-12-27)

**Confirmed**
- Published 12-08; fixed in PowerShell 7.6.11·7.7.1 and the Windows December cumulative updates.
- MSRC Exploited No · no public PoC · none of the four in CISA KEV (2026.12.23, 1,867 entries).
- Affected scope: PowerShell 7.6·7.7 and the built-in Windows PowerShell (5.1), plus 83578 from October.
- NVD record updated 2026-12-27 03:24 UTC (status Analyzed) — the change itself is not visible through the public API.

**Unconfirmed**
- The concrete attack path for CVE-2026-142658 (no MSRC FAQ), and the exact binary log file format and trigger.
- The "affected service" details for CVE-2026-83578 (not published by Microsoft).
- Any actual exploitation or zero-day activity.

## Check today

1. **PowerShell 7** — `pwsh --version` → on 7.6, is it **7.6.11 or later**; on 7.7, is it **7.7.1 or later**.
2. **Windows PowerShell** — check Windows Update history for the December cumulative update (KB5135566 etc.).
3. **Do not import crafted binary log files** — only import files from a trusted source into Windows PowerShell.

```bash
# Read-only, no network — checks the local pwsh version and Windows build number only
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/115_ms_powershell_dec2026/check_powershell_cve.sh
bash check_powershell_cve.sh --self-test      # 40 self-test checks
bash check_powershell_cve.sh                  # exit 0 (no HIGH) / 1 (HIGH) / 2 (bad option)
bash check_powershell_cve.sh --print-kb       # print the KB table
bash check_powershell_cve.sh --win-build 10.0.26100.10000   # specify the Windows build
```

- Options: `--root DIR` · `--win-build 10.0.26100.10000` · `--json` · `--quiet` · `--print-kb` · `--no-exec` · `--no-path` · `--no-win`
- Windows build auto-detect: `cmd.exe /c ver` from WSL (prints guidance otherwise)
- Check IDs: `PWSH-VULN-142658` · `PWSH-OK` · `PWSH-OTHER-BRANCH` · `WINPS-VULN-83578` · `WINPS-VULN-125567` · `WINPS-HOTPATCH-RANGE` · `WINPS-SERVER-RANGE` · `WINPS-OK` · `WINPS-UNKNOWN`

## Sources

- Cross-check table and claim-by-claim verdicts: [sources.md](sources.md)
- MSRC: https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142658 · https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125567 · https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125558 · https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-83578
- NVD: https://nvd.nist.gov/vuln/detail/CVE-2026-142658 (NVD 9.8 · CNA 8.8)
- CVE.org: https://www.cve.org/CVERecord?id=CVE-2026-142658
- PowerShell Advisory: https://github.com/PowerShell/Announcements/tree/main/pwsh/2026/12 (CVE-2026-142658.md · 142659 · 141674 · 142657)
- PowerShell releases: https://github.com/PowerShell/PowerShell/releases/tag/v7.6.11 · https://github.com/PowerShell/PowerShell/releases/tag/v7.7.1
- CISA KEV feed: https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json (catalogVersion 2026.12.23, count 1867)
- FIRST EPSS: https://api.first.org/data/v1/epss?cve=CVE-2026-142658 (2026-12-26)
- Secondary (contradiction and aggregators): https://wasteland.me/intel/CVE-2026-142658 · https://cvedato.com/cve/CVE-2026-142658 · https://tri.opswat.com/vulnerabilities/CVE-2026-83578 · https://dawnsentry.com/cve/microsoft-powershell/
- GHSA: https://github.com/advisories/GHSA-qg5r-v5w2-75m5 (125567) · https://github.com/advisories/GHSA-283v-gp77-xx2v (PlatyPS 142657)

## Slides (9 · 1080×1350 · slides 1–2 are MP4)

| Slide | No. | Title | Content |
| --- | --- | --- | --- |
| [1](slides/slide_01_cover.mp4) ([PNG](slides/slide_01_cover.png)) | Cover | "A PowerShell vulnerability is out?" / the version to check is separate | Blurred MSRC 142658 page · `Microsoft PowerShell` · three columns (7.6.11·7.7.1 / December KB / no exploitation) |
| [2](slides/slide_02_timeline.mp4) ([PNG](slides/slide_02_timeline.png)) | 01 / TIMELINE | This is not a vulnerability that appeared today | 12.08 MSRC release and patch → 12.22 CVE.org record update → 12.27 NVD record update and re-listing |
| [3](slides/slide_03_kev_check.png) | 02 / KEV CHECK | The Active KEV badge is a false positive | wasteland.me badge capture ↔ body text "not in CISA KEV" · all four absent from CISA KEV · SSVC none · EPSS 1.75% |
| [4](slides/slide_04_two_powershells.png) | 03 / Two PowerShells | There are two PowerShells and two patch paths | PowerShell 7.6·7.7 / Windows PowerShell 5.1 / October 83578 |
| [5](slides/slide_05_score_gap.png) | 04 / Score gap | 9.8 and 8.8 differ by one field | NVD 9.8 (UI:N) vs Microsoft 8.8 (UI:R), plus the NVD score-row capture |
| [6](slides/slide_06_exploit_condition.png) | 05 / Exploit condition | This is the condition | Windows PowerShell December · PowerShell 7 December · Windows PowerShell October — per MSRC FAQ |
| [7](slides/slide_07_confirm_unknown.png) | 06 / Confirmed · unconfirmed | How far has this been confirmed | 3 confirmed lines / 3 unconfirmed lines |
| [8](slides/slide_08_today_check.png) | 07 / Check today | Just check the version and KB | `pwsh --version` · Windows Update KB · no importing crafted binary log files |
| [9](slides/slide_09_script_dm.png) | 08 / Script · DM | One-line check and get the summary by DM | `check_powershell_cve.sh` 40/40 · `PWSH` · GitHub path |

## DM

Leave **`PWSH`** in a comment on the Instagram post and this summary and the check script come to you by DM.
