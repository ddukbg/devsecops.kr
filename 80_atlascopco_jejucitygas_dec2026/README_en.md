# Atlas Copco cyber incident · Jeju City Gas ransomware — two breaches that started at the outside connection (2026-12-17)

[한국어](README.md) | [English](README_en.md)

Two incidents from the same week in December 2026. Swedish industrial equipment maker **Atlas Copco Group** said on **14 December** that it had detected an ongoing cyber security incident and was **temporarily disconnecting internet-facing applications**. The same week, **Jeju City Gas** in Korea found that a **server it outsourced to an external operator** had been hit by ransomware on the night of **10 December**, with customer names, dates of birth and direct-debit bank account numbers among the records that may have been exposed. In both cases the first thing the company touched was not the core plant or internal network but the systems left connected to the outside.

Companion write-up for Instagram cardnews No. 80. Comment `ATLASJEJU` on the post and we DM you this document and the check script.

## At a glance

| Item | Atlas Copco | Jeju City Gas |
| --- | --- | --- |
| Nature | Ongoing cyber security incident (**cause and attacker undisclosed**) | Unauthorized access via **ransomware**, possible personal data exposure |
| Timing | Incident detected and remediation started **14 Dec 2026, 07:00 CET** | Intrusion around **10 Dec 22:00**, found by the outsourced operator, confirmed by the company **11 Dec** |
| First action | **Internet-facing applications temporarily disconnected**, relevant authorities informed | **Attacking IP blocked, infected system isolated**, reported to PIPC and KISA |
| Customer notice | Not applicable (customer service impact not disclosed) | Notice posted **11 Dec**, SMS to customers **14 Dec** |
| Scale | Not disclosed | **Not disclosed** — technical limits prevent per-customer identification |
| Data theft | **Unconfirmed** (reports cite an early assessment of no leak; not confirmed) | Actual scope and records **unconfirmed** |

**Atlas Copco** employs about **56,000** people and owns **Edwards** (semiconductor vacuum pumps and gas abatement) and **CSK** (abatement for semiconductor processes). Edwards produces vacuum pumps and gas abatement systems at plants in **Cheonan and Asan**, Korea, and counts **Samsung Electronics, SK hynix, Intel, Micron and TSMC** as customers. On **9 December 2026** Atlas Copco completed the acquisition of **Novasen**, a Busan-based pressure control valve maker (about 40 employees, 2025 revenue about KRW 3.53 billion), placing it in Semiconductor Chamber Solutions within Vacuum Technique.

**Jeju City Gas**: an information system **operated in connection with external infrastructure** was accessed by an outsider around 22:00 on 10 December. The **outsourced server operator found it first** and told the company; the company confirmed the abnormal access on 11 December. Potentially exposed fields include name (or business name), date of birth, gender, contact numbers, address, email, customer number and corporate registration number; for direct-debit customers, bank name, account number, account holder and the account holder's date of birth and contact; plus gas usage, billing amounts and payment records. Jeju had roughly **57,000** gas households as of June 2025 (figure cited by Jemin Ilbo), but the number of affected households has not been disclosed.

## Why read them together

- **Atlas Copco**: equipment inside a fab runs only on the internal network, so there is no direct path in from outside (industry source, News1). But Edwards **monitors equipment around the clock**, can integrate with the customer's operations and process-management software, and offers remote monitoring such as SMARTLINK. Joint development, performance tuning, technical support and failure analysis mean customer data can be **shared with the overseas parent and affiliates**. Separating the fab does not close that path.
- **Jeju City Gas**: the entry point was not the company's own core but an **outsourced server**. The outsourced operator, not the company, noticed first. Account numbers together with billing and payment records are exactly what **fake arrears, refund or safety-check scams** are built from.
- Both companies' first move was the same: **close what was open to the outside**.

## Three things to check today

1. **Inventory of internet-facing apps and remote maintenance paths**: count customer portals, monitoring and remote tools reachable from the internet, and check whether remote administration ports (22, 3389, 5900, 5985, 5986) are bound to wildcard addresses. For third-party remote support tools (TeamViewer, AnyDesk, RustDesk, VNC), you need a record of **who connects, when and where**.
2. **Data scope and permissions shared with partners and overseas affiliates**: shorten account lifetimes, review registered keys and MFA, minimise what is shared. Shared accounts and world-readable NFS/SMB exports go first.
3. **Detect → disconnect → verify integrity → restore runbook**: cut on the day you detect, confirm backups are offline and immutable, then bring services back in a controlled order. Without audit logs (auditd) and remote log forwarding, tracing the entry path is close to impossible.

## Check script — `check_supplychain_ransomware_hygiene.sh`

Read-only. It reads command output and changes nothing.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/80_atlascopco_jejucitygas_dec2026/check_supplychain_ransomware_hygiene.sh
bash check_supplychain_ransomware_hygiene.sh --self-test      # 19 built-in assertions
bash check_supplychain_ransomware_hygiene.sh                    # check this host
bash check_supplychain_ransomware_hygiene.sh --json             # JSON output
bash check_supplychain_ransomware_hygiene.sh --strict           # exit 1 when any WARN
```

| ID | What it looks at | Verdict |
| --- | --- | --- |
| H1 | Wildcard (`0.0.0.0`, `[::]`) listeners on 22, 3389, 5900, 5985, 5986 | WARN |
| H2 | Running remote support tools (TeamViewer, AnyDesk, RustDesk, Splashtop, VNC) | WARN |
| H3 | `sshd_config` PasswordAuthentication and PermitRootLogin (unset counts as the default `yes`) | WARN/PASS |
| H4 | Recent login source IPs (`last -i`, loopback excluded) | INFO |
| H5 | Interactive human accounts (UID ≥ 1000, nologin excluded) | INFO/PASS |
| H6 | Scheduled jobs that push data out (rclone, rsync, scp, curl -T, ftp, sftp, nc) | WARN |
| H7 | World-readable (`*`) NFS exports | WARN |
| H8 | Backup tooling traces (borg, restic, kopia) and read-only mounts | INFO/WARN |
| H9 | auditd running | PASS/INFO |

You can feed fixtures with `--ss-file`, `--ps-file`, `--passwd-file`, `--last-file`, `--cron-file`, `--sshd-config`, `--exports-file`, `--mounts-file` and `--audit-status`; the built-in `--self-test` exercises 19 verdicts through the same path.

## Not confirmed

- Atlas Copco: **which applications were disconnected, impact on customer services such as SMARTLINK, attack type and actor, data exfiltration, recovery timeline**. None of this is in the company's release, and the authorities it informed were not named.
- Jeju City Gas: **actual scope and records, entry path, outsourcing vendor, threat actor**. The report that the attacker threatened to publish stolen data (Privacy News, 2026-12-16) is a single-outlet report and does not appear in the company notice or regulator statements.
- Gas App: the 11 December notice told customers to change the Gas App password and any reused passwords; the 16 December version of the report carries only the warning not to click links in unknown messages. Whether the company changed the wording, and whether the Gas App is unrelated to this incident, is **not confirmed**. The Gas App is a separate service run by SCG Lab and is joined through PASS identity verification.
- Police referral: reports on 15 December say the company planned to ask police, reports on 16 December say it had done so.

## Sources

1. Atlas Copco Group, "Cyber security incident remediation actions have been activated" (2026-12-14) — https://www.atlascopcogroup.com/en/media/press-releases/2026/20261214-cyber
2. Atlas Copco Group, "South Korean vacuum valve company has become part of Atlas Copco Group" (2026-12-09) — https://www.atlascopcogroup.com/en/media/press-releases/2026/2026-novasen-closing
3. News1, "Cyber incident at the parent of a supplier to Samsung and SK" (2026-12-17 06:30 KST)
4. The Next Web, "Atlas Copco pulls internet-facing apps offline amid ongoing cyberattack" (2026-12-14) — https://thenextweb.com/news/atlas-copco-cyberattack-apps-offline
5. gasworld, "Atlas Copco disconnects systems amid cybersecurity incident" (2026-12-14) — https://www.gasworld.com/story/atlas-copco-disconnects-systems-amid-cybersecurity-incident/2266331.article/
6. CyberSIXT, "Atlas Copco cyberattack: internet-facing apps taken offline" (2026-12-14) — https://cybersixt.com/originals/atlas-copco-cyberattack
7. ebuildersecurity, "Atlas Copco Cyberattack Forces Internet-Facing Apps Offline" (2026-12-14) — https://ebuildersecurity.se/en/cyber-news/atlas-copco-cyberattack-internet-facing-apps-offline/
8. Jeju City Gas, notice "Personal data exposure (possible) — apology and guidance" (2026-12-11)
9. Jemin Ilbo, "Jeju City Gas confirms access suspected to be ransomware" (2026-12-14) — https://www.jejumaeil.net/news/articleView.html?idxno=407735
10. News1, "Jeju City Gas hit by ransomware; customer data may have leaked" (2026-12-15, updated 2026-12-16 14:29 KST)
11. Newsis, "Jeju City Gas: possible data exposure, cannot confirm per customer" (2026-12-15 09:10 KST) — https://www.newsis.com/view/NISX20261215_0003908995
12. KBS News, "Jeju City Gas ransomware attack; customer data may have leaked" (2026-12-14 22:12 KST)
13. Privacy News, "Jeju City Gas ransomware exposes account numbers and dates of birth" (2026-12-16)
14. alryujo.com, full text of the Jeju City Gas notice (2026-12-14) — https://www.alryujo.com/934
15. Skylance, "Jeju City Gas: Media report claims ransomware attack, customer data possibly exposed (unconfirmed)" (2026-12-14) — https://skylancesecurity.com/briefings/global-2026-12-14-jeju-city-gas-ransomware

Compiled from press reports and vendor notices; information cut-off **2026-12-17 09:20 KST**. Apply patches, blocks and operational decisions according to your own security policy.
