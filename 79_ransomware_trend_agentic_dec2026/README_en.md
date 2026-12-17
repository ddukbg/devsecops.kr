# 2026 Ransomware Trends — AI Agents · 57 Seconds · Double Extortion (2026-12-17)

[한국어](README.md) | [English](README_en.md)

In 2026, ransomware is no longer just a tool that locks files and demands a payment. It has become **an operation where AI coding agents write intrusion scripts, steal data, pressure victims, and automate leak deadlines and payment handling**. Using public sources available as of 2026-12-17, this document covers ① why attacks are converging on ransomware, ② how short the path from intrusion to encryption has become, ③ how Korea's December incidents were entered, and ④ four practical defense pillars — plus a read-only readiness script, `check_ransomware_readiness.sh`.

This is the detailed companion for Instagram card news episode 79. Comment `RANSOM26` and we will send this document and the check script by DM.

## At a glance

| Item | Summary |
| --- | --- |
| Global claims, Nov 2026 | **1,123** — **+54%** year over year, an all-time monthly high · 88 groups (Check Point Research) |
| Growth curve | 824 in September → 1,063 in October → 1,123 in November (+36.3% in two months) |
| AI group `n0n` | First seen in September; **10.5%** share and No. 1 in November · coding-agent framework configured across 150+ LLMs |
| `n0n` cost and demands | **$7,216** in AI API spend · **$283.7M** (about KRW 400bn) demanded from 93 listed companies |
| Leak-site posts, trailing year | **9,471** (+43.8%) · Manufacturing/Industrial **1,396**, No. 1 for four consecutive years (AhnLab, Oct 2025–Sep 2026) |
| Speed | **NemesIIS** (`CVE-2026-142748`) connection → **57 seconds** to first Weaxor detection (232 files) → 441 files 11 seconds later |
| Spread | First exploitation 08:44 UTC Dec 9 → **+4 h 25 min** ARTEX-style deployment in 66 organizations (Bitdefender) |
| Korea | KISA H1 reports **145** (+76.8%) · Fortinet Korea-targeting groups **11 → 24** · December: LG Energy Solution, 136 clinics, Jeju City Gas, Bon Group, Incheon Airport Security |
| 2027 keyword | **AGENT** — Autonomous Attack · Granted Access · Extortion Evolution · Neutralized Defenses · Trust Exploitation |
| Check | `check_ransomware_readiness.sh` (read-only, `--self-test` 28/28) |

## Why attacks now converge on ransomware

Previously, a person handled vulnerability scanning, initial access, privilege escalation and building an encryptor step by step. In 2026, **AI coding agents handle writing, debugging and revising the tooling, and even the extortion emails**. A human sets the target and steers; after one foothold, the path to payment is automated.

1. **The barrier is gone.** `n0n` wired `opencode`, an AI coding agent, to 154 model entries across 7 providers and produced **829 scripts** (589 Python, 207 shell, 28 PowerShell) plus 5 C++ encryptor sources. By 22 October, AI API spend was $7,216 (about KRW 9.56 million) (SOCRadar / Boan News). Initial access relied more on **weak or stolen credentials** (FortiGate VPN credential stuffing, weak RDP passwords, exposed cloud keys) than on exploited vulnerabilities.
2. **There is money in it.** As of 19 October, `n0n` had listed 93 companies on its leak site with total demands of **$283.7 million**. Its leak portal showed a four-day countdown and auto-published data, with a per-victim Bitcoin wallet generated automatically — a RaaS-style backend.
3. **Speed has passed humans.** Mass exploitation began the day after the patch, and the first request to encryption took 57 seconds. Bitdefender recorded the first ARTEX-style deployment (AV killer + `v8agent` remote access tool) 4 h 25 min after first exploitation, reaching 66 organizations. Symantec published sessions with more than 100 scripts of 500+ characters over seven and a half hours with no typos, and 480 commands in nine minutes at a median gap of one second (Taiwan, CyberStrikeAI).

> SOCRadar assessed `n0n` not as a fully autonomous attack system but as **human-directed, with AI helping develop tools and automate work**. AhnLab likewise said that through 2026, humans deciding final execution has remained the norm. The documented facts support "one person can now do the work of several, much faster" more than "AI hacks on its own".

## 1. The numbers behind 2026

### Check Point Research — November 2026 threat landscape (2026-12-08)

- Ransomware groups publicly claimed **1,123 victims** in November 2026, **54% more** than November 2025 and the highest monthly figure to date. 88 unique groups were active.
- Monthly volume rose from 824 in September to 1,063 in October and 1,123 in November (+36.3% over two months).
- By industry: **Business Services 27.3%**, Consumer Goods & Services 14.0%, Industrial Manufacturing 12.5%, Healthcare 8.8%, Financial Services 7.1%. Business services providers often hold data or system access for several clients at once, so one breach can spread to customers.
- By region: North America 54%, Europe 20%, APAC 17%.
- **`n0n` took first place with 10.5%**, only two months after it first appeared; The Gentlemen followed at 10.4%. INC Ransom was third and Qilin fell to fourth at 7.3%.
- `n0n` ran a coding-agent framework configured across more than 150 LLMs; observed initial access relied on **weak or stolen credentials** rather than exploited vulnerabilities.
- These figures come from double-extortion groups' public leak sites ("shame sites"). They carry inherent bias and are not the same as confirmed victim counts. AhnLab and SOCRadar use different scopes.

### AhnLab — 2026 Cyber Threat Trends and 2027 Outlook (2026-12-08)

- From October 2025 through September 2026, ransomware leak-site (DLS) posts totaled **9,471**, up **43.8%** year over year.
- **Manufacturing/Industrial was the top sector at 1,396**, with manufacturing No. 1 for **four consecutive years**. The number of victim organizations shown on leak sites rose from 96 to 139 (+44.8%) (E-Daily graphic).
- Public CVEs through November 2026 grew to **2.2×** the prior year.
- The 2027 keyword is **AGENT**: Autonomous Attack, Granted Access, Extortion Evolution, Neutralized Defenses, Trust Exploitation.
- AhnLab says ransomware is shifting weight from file encryption to **data theft and public pressure**, with the ecosystem dividing work across multiple crews. The ARTEX infrastructure was observed on 900+ IP addresses worldwide as of mid-October 2026.

### SOCRadar — Agentic Ransomware Report 2026 (Boan News 2026-12-01 · SOCRadar 2026-10-28)

- An exposed staging server of a `n0n` operator (1,719 files) held **829 attack scripts** (589 Python, 207 shell, 28 PowerShell), 5 C++ encryptor sources and the `opencode` AI coding agent, configured with **154 model entries across 7 providers**.
- Model API spend was **$7,216+** as of 22 October (about KRW 9.56 million), mostly on uncensored/abliterated models.
- As of 19 October, the leak site listed **93 companies** with total demands of **$283.7 million** (about KRW 400bn). That is the sum of claimed demands, not what was paid.
- The exposed server tied the operation to **23 organizations across 14 countries**. Initial access included credential stuffing against about 305 FortiGate SSL-VPN devices, RDP/WinRM, exposed cloud keys and stolen admin accounts.
- SOCRadar's list of agent mistakes: encryptor glitches, the same key reused for multiple victims, extortion letters sent to the wrong company, and **AI session logs left on an attacker server exposing the whole operation**. Those mistakes are leads for defenders.

### Symantec — Machine Speed: AI-Assisted Attacks in the Wild (2026-12-15)

- A U.S. web services provider was breached via password-protected web shells on an IIS server and, 10 days later, hit with WallStreet ransomware. After the first hour looked hands-on, attackers submitted **100+ distinct scripts of 500+ characters over about seven and a half hours** with **no typos across hundreds of commands** — assessed with high confidence as AI-assisted.
- At a Taiwan organization, an operator ran **480 commands in about nine minutes** with a median gap of one second through a web shell; evidence pointed to the open-source AI framework CyberStrikeAI.
- At a South Asian IT services company, attackers ran 19 reconnaissance commands in about 20 seconds.
- Symantec's AI honeypot recorded **127,000+ external events from 32,000+ IPs in 134 countries** between May and September 2026.

## 2. The 57-second kill chain — NemesIIS to Weaxor

### The vulnerability

| Item | Detail |
| --- | --- |
| Name / ID | **NemesIIS** · **CVE-2026-142748** (patched in the 2026-12-08 .NET Framework security update) |
| Type | Code injection in the ASP.NET runtime compilation pipeline → pre-auth remote code execution (CVSS 3.1 **9.8**, Critical) |
| Affected | .NET Framework **3.5, 4.6.2–4.8.1** (Windows 10/11, Windows Server 2016–2025) serving classic ASP.NET (System.Web) on IIS. **ASP.NET Core and .NET 5+ are not affected** |
| Surface | No custom app needed: any IIS server with ASP.NET enabled is exposed, including Exchange Server, SharePoint Server and third-party ASP.NET apps on the same stack |
| Status | Patched Dec 8 → **CISA KEV added Dec 9** → Microsoft Security Blog confirmed mass exploitation Dec 11; its Dec 15 update reported a **self-propagating worm** exploiting NemesIIS against internet-facing IIS servers |
| Fix | Install the applicable .NET Framework update and **reboot the server** (restarting IIS or recycling app pools is not enough). The separate IIS flaw `CVE-2026-105519` has its own out-of-band update dated Dec 10 |

> Naming note: `CVE-2026-105519` (an IIS vulnerability also referred to as NemesIIS in early reports) is **a different vulnerability** from `CVE-2026-142748`. Microsoft says each CVE needs its own update. In this document, "NemesIIS" refers to `CVE-2026-142748`, as named by ThreatDown, Bitdefender and Microsoft.

### The 57 seconds captured by ThreatDown EDR (incident of 2026-12-10)

| Time (UTC) | Event |
| --- | --- |
| 08:38:00 | External IP `103.96.1.40` opens a TCP connection directly to IIS worker `w3wp.exe` |
| 08:38:00+ | `w3wp.exe` spawns the VB compiler `vbc.exe` and `cvtres.exe` as SYSTEM, writing a DLL into the Temporary ASP.NET Files folder. A Base64 .NET loader is executed in memory from the `X-P` request header — no conventional web shell on disk |
| 08:38:57 **(+57 s)** | First Weaxor ransomware detection: **232 files** encrypted with the `.ROX` extension |
| 08:39:08 **(+11 s)** | **441 files** encrypted. Same time: attempt to clear Windows Event Logs |
| Later | Creates `C:\Windows\System32\svchost.<5 random chars>.exe` and runs it as SYSTEM |

Source: ThreatDown, "From NemesIIS exploit to Weaxor ransomware in 57 seconds" (2026-12-14) · CSO Online (2026-12-15). ThreatDown says EDR detected and remediated before the encryption spread further. The 57 seconds is **one incident's telemetry**, not a general timeline for every attack.

### The same-day spread — Bitdefender (2026-12-10)

- First exploitation at 08:44 UTC on 9 December → **+3 h 16 min** first hands-on activity (probe for writable directories) → **+4 h 25 min** first **ARTEX-style deployment** (AV-killer kit + `v8agent` remote access tool), reaching **66 organizations** by the data cutoff.
- Through 07:38 UTC on 10 December it analyzed 655 organizations in 62 countries and rated 96 High and 4 Medium as "suspected agentic". In one case a single script installed an AV killer and v8agent, created six persistence entries and called back to C2 in **87 seconds**.
- Bitdefender notes that most High ratings rest on framework markers such as ARTEX status labels, that publicly reported ARTEX indicators did not appear as-is on these servers, and that **it did not measure a human-operator baseline** for speed.
- Symantec notes that the chain of a worker process (`w3wp.exe`) spawning compilers or command interpreters is a behavior signal detectable without a signature. Microsoft lists `w3wp.exe → vbc.exe` and `App_Web_*.dll` loads as compromise evidence. After patching, **rotate ASP.NET machine keys** — a stolen key remains usable until replaced.

## 3. Korea — 145 H1 reports; December incidents enter through vendors and outsourced systems

### Statistics

- **KISA received 145 ransomware reports in H1 2026**, up **76.8%** from 82 a year earlier — about four times the overall breach-report growth rate (19.5%). DDoS reports rose 56.7% while server-hacking reports fell 8.3% (Yonhap / Digital Times, 2026-12-08).
- Ransomware.live counted **93 Korean organizations** publicly listed on leak sites through 5 December 2026, more than double all of last year (45). Manufacturing topped the list with 27 (29%), followed by technology 19, transport 12, healthcare 8.
- S2W: 5,984 victim organizations were publicly listed globally in H1 (+35.1%); Korea-targeted cases were 36, about 3.3×.
- **Fortinet**: Korea-targeting ransomware groups grew from 11 last year to 24 this year. Publicly listed Korean victims rose from 18 to 43 (Jan–Oct), 2.4×. Qilin was most active in Korea; in October `n0n` named 12 Korean maritime, port and logistics companies (Yonhap 2026-11-24, Boan News).

### December 2026 cases — most began at maintenance vendors or outsourced systems

| Date | Target | What is confirmed |
| --- | --- | --- |
| Dec 6 | **LG Energy Solution** | Suspected ransomware forced a halt at **15 production sites in 6 countries**; 13 resumed by Dec 8. Brokerages estimated Q4 average daily revenue at about KRW 100bn — a simple three-day halt estimate is KRW 300bn, not an official company figure. Attacker, data theft status: unconfirmed |
| Dec 8 | **136 clinics · NightSpire** | Police, KISA and KOSIS: attackers first breached the internal systems of EMR·PACS·OCS maintenance vendors, installed remote-control tools, then used hospital access to spread ransomware. **6.27 million encrypted files** from 5 hospitals recovered; **136 additional clinics** found intruded and in preparation. Double extortion: data stolen first, **10% of revenue** demanded in Bitcoin; a decryptor is being provided |
| Dec 10 | **Jeju City Gas** | Unauthorized access around 22:00 through an outsourced infrastructure operating the information system. Potentially exposed: name, birth date, gender, contact, address, email, customer number, and for auto-pay customers bank, account number and holder. Actual leakage and scale unconfirmed; reported to PIPC and KISA |
| Dec 12 | **Bon Group (Bonjuk·Bondosirak)** | Server ransomware at 23:01; notified by a monitoring vendor 24 minutes later (23:25), access blocked. Some stores' kiosks and POS, and the Bonorder app, disrupted. Potentially exposed: customer name, birth date, ID, phone, email, address; employees' encrypted resident registration numbers (investigation ongoing) |
| Dec 10 | **Incheon Airport Security (Incheon Airport subsidiary)** | Ransomware infected one AP server of a Douzone BizOn cloud-hosted ERP. The ERP DB was not infected and the company says no personal-data leak is confirmed, but because the AP server is linked to the DB it pre-notified possible exposure of employees' names, resident numbers, contacts and salary data. No impact on airport operations or passengers, the company said. Earlier, on Nov 20, Incheon Airport Facilities Management's backup server was breached with signs of encrypted data exfiltration |

> Police 「NightSpire Threat Information and Recommendations」 (2026-12-09, TLP:CLEAR) intrusion flow: externally exposed DB flaws (SQL injection, auth bypass) or a security-device flaw (FortiOS `CVE-2024-55591`) → AnyDesk installed for persistence → Mimikatz dumps LSASS credentials → Advanced IP Scanner, RDP and PsExec for lateral movement → database services stopped, encryption using conhost.exe etc. → exfiltration via WinSCP and MEGACmd. Recommendations: medical-system network separation, remote-access management and MFA, off-site/offline backups, patching. Published IoCs include `158.173.89.26` and `158.173.89.17`.

## 4. Four practical defense pillars

### ① Edge and web-server patching — in hours, not days

- NemesIIS was patched on Dec 8, added to KEV on Dec 9, and mass exploited with a worm the next day. Internet-facing IIS/ASP.NET servers should run **isolate → patch → reboot → verify** in hours, not wait for a maintenance window.
- Patching requires a **server reboot**; restarting IIS alone leaves the temporary compiled files stale. Check .NET Framework 3.5/4.x versions and patch state; **ASP.NET Core and .NET 5+ are unaffected**.
- After patching, look for `w3wp.exe → vbc.exe/csc.exe`, `App_Web_*.dll` creation, or suspicious child processes of the worker. If compromise is suspected, remove web shells and persistence, then **rotate ASP.NET machine keys, connection-string passwords and other secrets in web.config**.
- Check other apps on the same .NET Framework stack (Exchange, SharePoint).

### ② Vendor and outsourced-account control

- NightSpire did not start at the clinics — it started at the **EMR·PACS·OCS maintenance vendor**. Incheon Airport Security started at a **hosted ERP**, and Jeju City Gas at an **outsourced operations system**.
- Inventory remote-access credentials and accounts held by maintenance vendors; separate accounts by vendor and duty. Narrow external access with **MFA, limited systems/accounts, and time-bound access that expires after approval**; revoke afterward.
- Restrict unnecessary remote-control tools (AnyDesk etc.) and prohibit storing access credentials on PCs or config files. Reclaim accounts of leavers and ended contractors.
- When a supply-chain incident is reported, check sister companies and subsidiaries using the same provider (two Incheon Airport subsidiaries both use Douzone services).

### ③ Immutable backups separated from the operational network, with restore drills

- Keep off-site/offline copies, protected by **Object Lock / WORM / immutability policies**. Keep backup accounts separate from the operational domain and credentials.
- Backup servers are targets too — Incheon Airport Facilities Management's **backup server** showed signs of encrypted data exfiltration.
- **Run a restore drill** and measure RTO/RPO. A green backup dashboard is worthless if restore fails.

### ④ Detect before encryption

- NightSpire used **AnyDesk, Mimikatz, Advanced IP Scanner, PsExec, WinSCP and MEGACmd** before encryption; `n0n` set a four-day countdown after mass theft. Once encryption starts it is late.
- Signals to watch: abnormal mass queries, archive creation (zip·rar·7z), bulk outbound transfers (WinSCP·MEGACmd·cloud sync), IIS worker spawning compilers/interpreters, Windows Event Log clearing attempts.
- Keep **AI session logs** too. `n0n` was exposed by AI session logs left on an attacker server. Attacker mistakes — retries, failed encryption, a misdirected extortion email — are investigative leads.
- Turn on behavior-based EDR blocking (process lineage). Before patching, preserve Windows Event Logs, memory and network logs to reconstruct the extortion/exfiltration stage.

## 5. Check script — `check_ransomware_readiness.sh`

Read-only. It installs nothing, stops or restarts no services, and changes no firewall or files.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/79_ransomware_trend_agentic_dec2026/check_ransomware_readiness.sh
bash check_ransomware_readiness.sh --self-test      # 28/28 rule fixtures
bash check_ransomware_readiness.sh                   # this host (--json, --root, --ss-file, --ps-file, --ssh-config)
```

| Option | Description |
| --- | --- |
| `--self-test` | Validates 28 rule assertions against good and bad fixtures |
| `--json` | JSON output |
| `--root DIR` | Check a different root (fixture) |
| `--ss-file PATH` / `--ps-file PATH` | Feed `ss -lnt` / `ps -eo user,args` output from a file for offline checks |
| `--ssh-config PATH` | Use a specific `sshd_config` |
| Exit code | `0` check complete (regardless of warnings), `2` usage error |

Checks:

1. Automatic security updates (unattended-upgrades / dnf-automatic)
2. SSH `PermitRootLogin`, `PasswordAuthentication`, PAM MFA
3. NOPASSWD sudo entries
4. Wildcard listeners on RDP (3389), SMB (445), WinRM (5985/5986), Docker API (2375), Telnet (23) — SSH 22 is informational
5. Remote-support tools (AnyDesk, TeamViewer, RustDesk, ToDesk, ScreenConnect)
6. Backup configs and timers; off-site/immutable (Object Lock/WORM) keywords
7. EDR/AV processes (falcon-sensor, SentinelOne, mdatp, osqueryd, Wazuh, clamd, etc.)
8. auditd execve audit rules
9. Info: web server/proxy processes (NemesIIS patch and child-process reminder)

Verification: `bash -n` passes, `--self-test` **28/28**, bad fixture yields 11 warnings and 2 notes while the good fixture yields zero warnings. Running it in this container shows warnings for auto-update, EDR and auditd — expected for a container; run it on a real server.

## What we could not confirm

- **1,123 / 9,471 / 93** come from leak-site claims and differing vendor scopes; they are not confirmed victim counts.
- Autonomy of `n0n`: SOCRadar assesses a human-directed operation supported by AI. A fully autonomous attack system was not confirmed.
- LG Energy Solution attacker, data theft, exact loss; actual leak scale and attacker of Bon Group and Incheon Airport Security; actual leak status and scale at Jeju City Gas — all unconfirmed.
- The 136 clinics are places where attackers were found to have intruded and were preparing further attacks, separate from the 5 hospitals whose 6.27 million files were recovered.
- KISA's H2 ransomware figures had not been published at the time of writing.
- Bitdefender's "ARTEX-style" label does not fully match publicly reported ARTEX indicators; Symantec's AI authorship assessments rest on behavioral evidence.

## Sources

- Check Point Research, "November 2026 Cyber Threat Landscape: Record Ransomware, Rising GenAI Risk and n0n Taking the Top Spot" (2026-12-08): https://blog.checkpoint.com/security/november-2026-cyber-threat-landscape-record-ransomware-rising-genai-risk-and-n0n-taking-the-top-spot/
- News1, "Ransomware attacks hit record high … AI-agent era exposes more gaps" (2026-12-15): https://www.news1.kr/it-science/security-hacking/6387572
- E-Daily, "Factory-halting AI hacking … ransomware surges 43.8%" (2026-12-08): https://www.edaily.co.kr/News/Read?newsId=03630966645676552
- Yonhap, "'AI hacks and gets hacked' … next year's cyber threat shift" (2026-12-08): https://www.yna.co.kr/view/AKR20261208091300017
- AhnLab, 2026 Threat Trends & 2027 Outlook: https://www.ahnlab.com/ko/contents/content-center/36434
- AhnLab, "NightSpire that penetrated Korean clinics — who are they" (2026-12-09): https://www.ahnlab.com/ko/contents/content-center/36435
- Yonhap, "Ransomware targeting Korea surges … three in ten exposed victims are manufacturers" (2026-12-08): https://www.yna.co.kr/view/AKR20261208071800017
- Digital Times, "Ransomware damage up 77% … K-manufacturing becomes a hacking playground" (2026-12-08): https://www.dt.co.kr/article/12099618
- Yonhap, "Ransomware groups targeting Korea more than doubled in a year" (2026-11-24): https://www.yna.co.kr/view/AKR20261124138700017
- Boan News, "Fortinet: 10-month damage already 2.4× last year … Korea becomes ransomware prey" (2026-11-24): https://www.boannews.com/news/articleView.html?idxno=147499
- SOCRadar, "Agentic Ransomware Report 2026": https://socradar.io/resources/report/agentic-ransomware-report-2026.html
- SOCRadar, "Dark Web Profile: n0n Ransomware" (2026-11-12, updated 2026-11-17): https://socradar.io/blog/dark-web-profile-n0n-ransomware/
- Boan News, "Extortion automated too … the 2026 AI ransomware landscape" (2026-12-01): https://www.boannews.com/news/articleView.html?idxno=147648
- Boan News, "n0n, top attacker of Korean firms, spent only KRW 10m a month on AI" (2026-10-31): https://www.boannews.com/news/articleView.html?idxno=146900
- DailySecu, "n0n hit 23 organizations in 14 countries … demands approach KRW 400bn" (2026-10-28): https://www.dailysecu.com/news/articleView.html?idxno=209146
- ThreatDown, "From NemesIIS exploit to Weaxor ransomware in 57 seconds" (2026-12-14): https://www.threatdown.com/blog/from-nemesiis-exploit-to-weaxor-ransomware-in-57-seconds/
- CSO Online, "Hackers turn NemesIIS exploit into ransomware attack in 57 seconds" (2026-12-15): https://www.csoonline.com/article/4261231/hackers-turn-nemesiis-exploit-into-ransomware-attack-in-57-seconds.html
- Bitdefender, "NemesIIS: AI Agents Joined the Edge Exploitation Playbook in Four Hours" (2026-12-10): https://www.bitdefender.com/en-us/blog/businessinsights/nemesiis-ai-agents-join-edge-exploitation-playbook-in-four-hours
- The Hacker News, "NemesIIS Hackers Use ARTEX AI to Hunt for ASP.NET Keys That Could Preserve Post-Patch Access" (2026-12-12): https://thehackernews.com/2026/12/nemesiis-hackers-use-artex-ai-to-hunt.html
- Symantec (SECURITY.COM), "Machine Speed: AI-Assisted Attacks in the Wild" (2026-12-15): https://www.security.com/blog-post/ai-assisted-attacks-machine-speed
- Microsoft Security Blog, "Critical ASP.NET and IIS vulnerabilities: Exploitation, mitigation, and Microsoft Defender guidance" (2026-12-11, updated 12-15): https://www.microsoft.com/en-us/security/blog/2026/12/11/critical-asp-net-iis-vulnerabilities-exploitation-mitigation-microsoft-defender-guidance/
- CERT-EU Security Advisory 2026-024: https://cert.europa.eu/publications/security-advisories/2026-024
- Yonhap, "Ransomware targeting small clinics … medical data inaccessible, clinics closed" (2026-12-08): https://www.yna.co.kr/view/AKR20261208083000004
- Korean National Police Agency, KISA, KOSIS, "NightSpire Ransomware Threat Information and Recommendations" (2026-12-09): https://www.korea.kr/common/download.do?fileId=198605290&tblKey=GMN
- Yonhap, "Bon Group: ransomware may have exposed customer and employee data" (2026-12-16): https://www.yna.co.kr/view/AKR20261216043000030
- Yonhap, "Two Incheon Airport subsidiaries possibly exposed … no passenger impact" (2026-12-16): https://www.yna.co.kr/view/AKR20261216084600065
- Financial News, "Jeju City Gas hit by ransomware … customer data may be exposed" (2026-12-15): https://www.fnnews.com/news/202612151002088333
- E-Daily, "Incheon Airport security contractor server hacked, ransomware infection feared" (2026-12-16) — Newspic Partners: https://im.newspic.kr/B9Z8cBa
  - [Notice] Newspic Partners affiliate link; clicking may earn a commission.
