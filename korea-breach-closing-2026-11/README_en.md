# November 2026 in review — 15 confirmed breaches, and the paperwork that passed

[한국어](README.md)

- **Verified as of**: 2026-11-30 (KST)
- **Reel**: episode 15 — comment keyword `NOV30`
- Compiled from press reports, regulator notices and company disclosures. Items still under investigation are marked as unconfirmed, and confirmed facts are separated from unknowns.

## At a glance

| Item | Value | Source |
| --- | --- | --- |
| Data-breach reports, Jan–Oct 2026 | **1,019** (2.3× all of 2025's 447; public 271 / private 748) | PIPC, 2026-11-27 |
| Monthly trend | Jul 67 → Aug 112 → Sep 175 → **Oct 233** | PIPC chart |
| Major Korean cases in Nov | KEPCO **1.52M**, Korea Post **113,855** (one day), Olive Young **790 + 2,406,338 member-number records**, Danawa **size undisclosed** | company notices |
| Financial sector | **37 firms / 40 incidents**, 473,000 records (Sep 30 – Nov 3) | FSC, 2026-11-06 |
| Five international cases | 1Password · Rackspace Spot · Cacti `4HTTP2ROOT` · KARTE · CISA KEV/ARTEX | vendor notices, CISA |

> November is not yet in the monthly statistics. The "November" numbers here are a sum of individual disclosures, not the PIPC's reporting count.

## 1. Ten Korean cases — the entry point was mostly a query window

| # | Case | Date | Confirmed scale | Entry point |
| --- | --- | --- | --- | --- |
| 1 | **KEPCO** (KEPCO ON · SRM e-procurement) | found 11-20, disclosed 11-22 | **1,520,248 people** (650,487 customers with 12 fields; 869,761 SRM users) | Public web/API. Encrypted at rest, but **decrypted plaintext** at the moment of exfiltration |
| 2 | **Korea Post ePost** | detected 11-25 10:30 | **113,855** for one day (8 days under review) | Mobile "change delivery address" and **non-member login** looked up name, address, phone |
| 3 | **CJ Olive Young** | intrusion 11-23 | **790 people** + **2,406,338** internal member-number records | Back-office system **outside** the ISMS-P certification scope |
| 4 | **Danawa** | intrusion 11-25, outage 11-26 02:00 | **Undisclosed** — name, ID, mobile and landline confirmed; orders, settlement accounts, ID scans under review | External intrusion suspected; partial restoration from 11-29 |
| 5 | **FSEC** continuous-assessment support system | intrusion 11-09 | **48 firms, ~130 files** | A **forged FSS account** gained full read scope, spread across ~230 IPs |
| 6 | **Samsung Securities** VOC | 11-21 | **8,241** | Missing authorization check on VOC attachments |
| 7 | **Daishin · Mirae Asset** | 10-17 · 11-04~05 | **~77,000** | Admin API-key theft, parameter tampering, SQL injection |
| 8 | **Jeonbuk Bank** | Nov | **467** | Non-face-to-face signup server; service-code brute force suspected |
| 9 | **E9pay** | 11-27 | **~KRW 2.5bn** (not personal data) | ~90 attacks on remittance flows |
| 10 | **KOFST** | 11-08 | **210,000 records** | Vulnerability type undisclosed; 17 hours to detection |

## 2. Five international cases — all started with credentials or an unpatched exposure

| # | Case | Date | Confirmed | Start point |
| --- | --- | --- | --- | --- |
| 11 | **1Password** | 11-19 | Customer names, login emails, invite/recovery tokens; vaults and keys not exposed | An employee's corporate GitHub account → CI/CD and backend malware |
| 12 | **Rackspace Spot** | 11-17 → **service ends 12-08** | Customer pod creation and Secret reads | Stolen credentials |
| 13 | **Cacti `4HTTP2ROOT`** | exploitation seen 11-27 | RCE from a guest account in four requests; ≤1.2.31; no CVE, no 1.2.32 | Unvalidated profile save + poller `popen()` |
| 14 | **KARTE (PLAID)** | 11-13 → results 11-20 | Synced data **570 firms**, analytics 487, cache up to 409, integration credentials **754** | Connector internal flaw → stolen credentials reached the admin console |
| 15 | **CISA KEV · ARTEX** | 11-20 · 11-25 · 11-27 | Drupal Core (CVSS 9.8, **federal patch deadline 11-30**), GeoServer ×2, VMware vCenter, Xen Orchestra, Mitel MiCollab | Real-world exploitation. The EU Commission, the U.S. College Board and ~20 Korean universities are linked to ARTEX-family AI agents |

## 3. Also confirmed in November

- **KICC** — merchant and seller data, partner simple-payment transaction history
- **Bithumb** — groupware and outsourced-consultant path; passport and bank data additionally exposed
- **~20 Korean universities** — chained intrusions and web defacement across research administration (rERP) and accounting (UNIVais)
- **Sh Suhyup Bank** — 54 customers; resident number plus brute-forced service code
- **Hotel Story** — second intrusion 27 days after the first; scale undisclosed

## 4. The checklist passed; the reality was breached

| What the paperwork says | Where it actually broke | Case |
| --- | --- | --- |
| Privacy impact assessment: **"no deficiencies"** | What left was **decrypted plaintext** | KEPCO — no key leakage, plaintext still exported |
| **ISMS-P certified** | A back-office account **outside the scope** | Olive Young — certification covered the storefront |
| **Approval and 2FA in place** | A flaw that **bypassed** both | FSEC — the process could not have been followed as designed |
| **Core banking stays segregated** | **Query APIs** around it lacked authorization | 37 financial firms — sales-support and loan-broker APIs |

Why it repeats:

1. **Encryption ends at storage; plaintext is created in processing and responses.** Encryption at rest does not close the interval where the application decrypts to serve a request.
2. **Certification scope and the real data flow diverge.** A certificate covers the service you applied for; personal data travels through the systems next to it.
3. **Query windows are open without a call ceiling.** Convenience features become bulk-read APIs. Without per-user limits and anomaly detection, 113,855 records in a day look like normal traffic.
4. **Attack runs at machine speed; defense is a post-incident notice.** Agentic tooling parallelizes recon, exploitation and cleanup while response is still detect → report → emergency audit.

## 5. Three practices

### ① Inventory the decryption points
- List every moment sensitive data exists as plaintext: query API responses, batch and settlement files, downloads (CSV/PDF), external payloads, admin screens.
- For each: only necessary fields? masked or tokenized? plaintext in logs?

### ② Object-level authorization (BOLA/IDOR) on every lookup
- Any lookup that names a target by path or query parameter needs an owner/tenant check on the server.
- Non-member features are not an exception: "non-member" should mean a narrower scope, not no authorization.

### ③ Bind request volume and keys together
- Per-user/IP/device rate limits, failure delays, bulk-read approvals.
- Keep admin and audit accounts minimal, and review account-creation and privilege-escalation paths separately — a forged account is a creation-path problem.

### Check script

```bash
curl -sO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/korea-breach-closing-2026-11/check_app_dataflow.sh
bash check_app_dataflow.sh --repo /path/to/your/api        # static search only, read-only
bash check_app_dataflow.sh --repo . --strict               # exit 1 when lookups exist with no ownership checks
```

It prints decryption call sites, entities returned directly, path-variable lookups, ownership-check traces, non-member routes, rate-limit configuration and masking traces. It lists traces; **it does not judge vulnerabilities.** Read the code context and deployment config alongside it.

## 6. Confirmed / not confirmed

**Confirmed**: KEPCO 1,520,248 people and 12 plaintext fields with no key leakage; Korea Post 113,855 for one day; Olive Young 790 + 2,406,338 records with no payment data; Danawa's four confirmed fields; FSEC's 48 firms and ~130 files with no real FSS account stolen; KARTE's 570/487/409/754 firms; CISA's 11-30 federal deadline.

**Not confirmed**: at which stage KEPCO's data was decrypted; Korea Post's full 8-day scale; Danawa's scale and intrusion path; how the forged FSEC account bypassed approval and 2FA; whether Olive Young's scope exclusion was appropriate.

## 7. Sources

- PIPC, breach reports Jan–Oct 2026 (2026-11-27) — https://www.korea.kr/news/policyNewsView.do?newsId=148976669
- Yonhap, KEPCO 1.52M records (2026-11-22) — https://www.yna.co.kr/view/AKR20261122042851003
- ZDNet Korea, KEPCO plaintext leak (2026-11-28) — https://zdnet.co.kr/view/?no=20261128120805
- Seoul Economic TV (2026-11-29) — https://www.sentv.co.kr/article/view/sentv202611290028
- Yonhap, Korea Post (2026-11-28) — https://www.yna.co.kr/view/AKR20261128000900017
- Hankyung, Korea Post (2026-11-30) — https://www.hankyung.com/article/2026112972501
- CJ Olive Young notice (2026-11-26) — https://corp.oliveyoung.com/ko/newsroom/press/383
- IT Chosun, Danawa (2026-11-29) — https://it.chosun.com/news/articleView.html?idxno=3000000002089
- FSEC notice (2026-11-17) — https://www.fsec.or.kr/bbs/detail?bbsNo=12146&menuNo=66
- Financial News, FSEC breach (2026-11-11) — https://www.fnnews.com/news/202611111639031173
- FSC, financial-sector audit (2026-11-06) — https://www.fsc.go.kr/no010107/88096
- nowledge, KARTE investigation (2026-11-21) — https://www.nowledge.co.jp/security-news/2026-11-21-jp-plaid-karte-investigation-resume-2027/
- CISA KEV additions (2026-11-20 / 11-25 / 11-27) — https://www.cisa.gov/news-events/alerts/2026/11/27/cisa-adds-three-known-exploited-vulnerabilities-catalog

Related: [KEPCO plaintext](../kepco-plaintext-exfiltration/README_en.md) · [Four Korean breaches](../kr-breach-domino-2026-11-28/README_en.md) · [Korea breach tracker 2026-11](../korea-breach-tracker-2026-11/README_en.md) · [AI agent attacks](../ai-agent-attacks/README_en.md)
