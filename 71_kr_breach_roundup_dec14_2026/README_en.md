# Korea breach roundup — 7 cases (2026-12-14)

[한국어](README.md) | [English](README_en.md)

Seven Korean data-breach and intrusion cases disclosed or reported between 7 and 14 December 2026. Verified against each organisation's own notice and the original reporting as of **2026-12-14 17:00 KST**. Anything the organisations have not confirmed is marked **unconfirmed**.

Detailed companion to episode 71 of the `@devsecops.kr` card news. Comment `KR1214` on the post to receive this document and the check script by DM.

## At a glance

| Case | Confirmed | Not yet confirmed |
| --- | --- | --- |
| **Hanmi Science** (customer notice, 12-14) | Unusual external access at 03:00 on 12-10 → leak confirmed 12-11, attacking IP blocked → customers notified 12-14. Six categories of customer and clinician data. For clinicians: workplace, workplace-change history, title, department, and **physician licence number, internal-medicine specialist number, subspecialty number**, plus seminar applications, attendance and credit hours. For some customers, **resident registration numbers and bank account numbers** may be included | Total number of people, volume of leaked documents, per-customer items (individual notices to follow), intrusion path |
| **Bon IF (Bonjuk, Bon Dosirak)** (reporting, 12-14) | Ransomware confirmed at 23:00 on 12-12 → all related servers **cut off**, reported to authorities. Own ordering service **Bon Order** down, kiosks and POS terminals unavailable at some franchise stores. Emergency recovery under way | Whether personal data leaked, scale, number of affected stores, recovery date, ransomware group and demand |
| **Daol Investment & Securities** (emergency notice, 12-14) | Since 12-13 the website and linked services are suspended until recovery. Identity-verified tasks such as account opening and service applications limited; **all channels blocked from overseas IPs**; **Fi PRO, TradingView and MCP** unavailable. Trading, balances and fills via HTS/MTS "Daol Fi" remain normal | Recovery date (the company said "a day or two"), path of the intrusion attempt |
| **Press Arbitration Commission e-filing** (notice, 12-14) | Suspected intrusion **12-10 01:22**, detected **12-11 17:38** (40 h 16 min). OS vulnerability exploited → unauthorised server access → malicious program execution → **database queried**. Scope: applicants, submitting agents, mediation agents and respondents in e-filed or draft applications (email, post and oral filings excluded). Cases filed in 2026 may also include **copies of resident registration cards, driver's licences, passports and family relation certificates** | Whether data actually left (the notice says "suspected"), which OS vulnerability, server OS, number of people |
| **Busan Facilities Corporation public parking** (notice 12-07, expanded 12-14) | Anomaly on the legacy parking-information server at 09:30 on 12-04 → malware confirmed → blocked and isolated at 11:00. Notified people **22,000 → 26,000** (4,000 more found during vendor review). Items: name, vehicle number, mobile number, and some card numbers (**60 records collected 2011–2016, full 16 digits**) | Whether data actually left, how it was infected (police investigation) |
| **Onglyph (VoyagerX)** (notices 12-10, 12-12, 12-14) | A **database access misconfiguration** let unauthenticated clients read font records. Automated downloads ran **10-31 to 11-29**, and the 12-14 notice adds a **09-24 21:00 sample-font list retrieval**. Items: name, email, phone, date of birth, cash-receipt details. Includes some **2023 Galaxy S23 event and Wadiz funding** participants | Number of people affected, when the company learned of it |
| **Greenpeace Seoul** (notice 12-11) | Hacking of the counselling system at outsourced vendor **MetaM**. MetaM detected the intrusion 11-12, confirmed the leak 12-08, told Greenpeace 12-09 10:27. Affected: **15 donors** who received donation-increase calls between July and October 2024; item: **mobile phone number**. Data was purged after the contract ended, but **counselling records remained on the system** | Whether anything beyond mobile numbers leaked |

## Four entry points

Where the cause is known, every case started at a gap created during normal operations — not at a newly opened door.

1. **An unpatched OS** — the Press Arbitration Commission's e-filing server was accessed through an OS vulnerability and the database was queried. The commission says it patched, isolated malicious files and reported to KISA on 12-11, but did not disclose which vulnerability or which OS.
2. **A legacy server still running** — Busan Facilities Corporation built a new parking system in 2023 but kept **one old server** for a few remaining functions. That server still held 60 full 16-digit card numbers collected in 2011–2016.
3. **A store readable without login** — Onglyph's database misconfiguration left font records readable and downloadable **for nearly a month**, and monitoring did not catch the repeated automated access.
4. **Records left after the contract ended** — Greenpeace's data sat at a vendor whose engagement ended in October 2024, and Onglyph kept February 2023 event participants' data for almost three years.

Bon IF was hit by ransomware and Daol stopped services after detecting an **attempt**. Both are still investigating cause and scope.

## Practical checks

### Read-only script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/71_kr_breach_roundup_dec14_2026/check_kr_breach_hygiene.sh
bash check_kr_breach_hygiene.sh --self-test        # 21 rule checks

bash check_kr_breach_hygiene.sh                    # OS/kernel, management ports bound externally
bash check_kr_breach_hygiene.sh --webroot /var/www # .env/.sql/.bak downloadable from the web root
bash check_kr_breach_hygiene.sh --legacy /srv/old  # personal-data files untouched for 2+ years
bash check_kr_breach_hygiene.sh --json             # for CI (exit 1 when HIGH is found)
```

It judges: end-of-life OS families, days since the last package operation, management ports (22, 3306, 5432, 6379, 9200, 27017, 3389, …) bound to `0.0.0.0`/`[::]`, backup and config filenames under a web root, and stale personal-data files. It **writes nothing**.

### Check by hand in the console

- **Object storage public read** — `AllUsers`/`AuthenticatedUsers` grants in bucket ACLs and policies, and the public-access block. The Onglyph pattern (unauthenticated listing and download) is closed by this one setting.
- **DB and search-engine accounts without authentication** — host scope of read-only accounts, `0.0.0.0/0` inbound rules, and authentication on admin consoles (Elasticsearch, Kibana, Mongo Express).
- **Data left after a contract or event** — compare contract end dates with the retention list, and collect deletion evidence. "We ran a purge" is not the same as "it is gone from the system".
- **Legacy server inventory** — list servers kept after a rebuild, and keep them inside the patch and access-control scope.
- **Backup isolation** — keep backups off the production network and verify offline or immutable retention.
- **Segmentation** — separate web and identity-linked services from trading or business-critical systems. Daol kept HTS/MTS trading running while web and identity links were down.
- **Impersonation** — phishing follows every leak notice. Publish the official channel first, as Hanmi Science (1588-9708), the Press Arbitration Commission (02-397-3035), Onglyph (privacy@voyagerx.com) and Greenpeace did.

## Files

- `check_kr_breach_hygiene.sh` — read-only check script (`--self-test` 21/21)
- `slides/` — 7 card-news slides (1080×1350)
- `caption.txt` — Instagram caption

## Sources

- Hanmi Science: Maeil Business 2026-12-14 15:59 · Chosun Biz 16:30 (based on the company's customer notice)
- Bon IF: Newsis 12-14 10:01 · ETNews 15:34 · Newspim 14:36 · NoCut News 14:28
- Daol: MoneyToday 11:17 · MTN 12:25 · Etoday 13:46 · Metro Seoul 14:07
- Press Arbitration Commission: commission notice 2026-12-14 · Yonhap 09:11 · Digital Times · Asia Economy
- Busan Facilities Corporation: Busan Ilbo 12-07 · NoCut News · Pressian · Sisajournal 12-14 14:13
- Onglyph: VoyagerX notices 12-10, 12-12, 12-14 · Donghaeng Ilbo · Medical Today
- Greenpeace: Greenpeace Seoul notice 2026-12-11

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

- Press Arbitration Commission hacked: mediation filings and ID copies may have leaked (Asia Economy, 2026-12-14) — https://im.newspic.kr/6U8FTKJ
