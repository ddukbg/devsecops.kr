# Five Korean breaches from 4 December 2026 — Korea Post, Segye Ilbo, FreeT, Hyosung FMS, SNU Central Library

[한국어](README.md)

Five Korean breach notices were published on 4 December 2026. In every case the entry point named was **a screen beside the main service**, not its own authentication: a delivery lookup page, a recruiting system, a work system, an integration program, and a library homepage. Verified 2026-12-05.

- Published: which screen was used, what data left, the confirmed size, and when it was noticed and blocked
- Not published: the specific vulnerability, the attacker, and secondary misuse. FreeT, Hyosung FMS and the SNU library did not publish sizes either

## At a glance

| Target | Entry point | Size | Published |
| --- | --- | --- | --- |
| Korea Post (Internet Post Office) | Recipient delivery-location lookup, open without sign-up | **~730,000** | 11-30 (one day's 113,855 on 11-28) |
| Segye Ilbo | Recruiting system, applications written without an account | Every application from 09/2016 to 2026, total unpublished | 12-04 |
| FreeT (Free Telecom) | Database reached through the work system | **57,731** | 12-04 (size added to a revised notice) |
| Hyosung FMS | Integration program access information | Undisclosed | 12-04 |
| SNU Central Library | Library homepage | Undisclosed | 12-04 |

## 1. Korea Post — 13-digit waybill numbers turned over for eight days

| Item | Detail |
| --- | --- |
| Window | 2026-11-17 to 11-24 (eight days) |
| Data | Sender (organisation) and recipient names, addresses and phone numbers of registered mail in transit. No financial data |
| Method | **100+ overseas IPs** (US, Japan, Hong Kong, Europe) making distributed requests, repeatedly submitting **randomly generated 13-digit waybill numbers** — suspected distributed scraping |
| Detection | Traffic monitoring flagged abnormalities on 11-23; the leak was confirmed at 10:30 on 11-25 |
| Blocking | Some overseas IPs on 11-24, all overseas IPs on 11-25; the delivery-location change and guest login services were suspended |
| Size | 113,855 for a single day announced 11-28, then **~730,000** on 11-30 after all eight days were analysed |
| Response | Reported to the PIPC and police, text notices sent, full rebuild of the service announced |

> **Read**: the screen answered anyone who supplied a waybill number. A 13-digit number brute-forced from one IP shows up as a spike in traffic, but split across 100 IPs it does not cross per-IP thresholds. Rate limits counted only per IP will miss this shape.

## 2. Segye Ilbo — ten years of applications, including drafts never submitted

| Item | Detail |
| --- | --- |
| Timeline | 11-21 first intrusion through a vulnerability in the company-introduction homepage → 12-01 evening access to the recruiting admin screen → 12-02 early morning database export, leak confirmed that morning → 12-04 17:15 notice emailed in the CEO's name |
| Scope | Anyone who wrote or **saved a draft** of an application from **September 2016 to 2026** |
| Data | Name, date of birth, gender, mobile and home phone, email, address, exam number, **ID photo**, education, career, overseas training, language and certifications, **cover letter**, military service, disability and veteran status, CI, screening result |
| Not collected | Resident registration number, password, bank account number |
| Retention | HR deleted applications within a year of closing a recruitment; the company said its operations team was unaware that records remained on the server |

- Applications could be written without creating an account, and drafts that were never submitted were in scope.
- Article 21 of the Personal Information Protection Act requires destruction without delay once the purpose is served. The enforcement decree requires electronic files to be destroyed irrecoverably, and the PIPC standard guideline sets five days as the benchmark.
- The company says it deleted historical applicant data from production after the incident and will destroy current applicants' data once screening ends. The PIPC has not confirmed whether it will open an investigation.

> **Read**: deleted from a screen is not deleted from a database. Check the draft table, the attachment storage holding ID photos, and the backup sets separately. If the destruction procedure lives only in HR's workflow, nobody is watching what the server keeps.

## 3. FreeT — an account route into the database, and a size published later

| Item | Detail |
| --- | --- |
| Timeline | 11-30 unauthorised third party reached and exported data through the work system; 12-01 confirmed while analysing server logs; notice posted 12-04 10:52 |
| Size | **57,731** = 57,665 homepage members + 37 billing records + 29 self-activation orders, added to a revised notice |
| Data | ID, password (encrypted), name, email, CI, DI, date of birth, gender, address, phone number, resident registration number, account number, card number and driver's licence number (all encrypted) |
| Sensitive counts | Account and card numbers for 36 people, resident registration numbers for 19 |
| Response | Attacking IP and path blocked, systems reviewed, reported to KISA and the PIPC, lookup page for affected customers |

- The company says budget-phone subscription data was not included. Billing and self-activation order records were included, which widened the scope beyond the initial "homepage member information" description.
- The incident came about 15 months after ISMS certification that covered budget-phone specific items in August 2025.

> **Read**: CI identifies the same person across sites and DI detects duplicate sign-ups. Together with a name and phone number they are the material for impersonation attempts that were not previously possible. For the encrypted identifiers, ask whether encryption is reversible and where the key lives.

## 4. Hyosung FMS — the integration program's access information leaked first

| Item | Detail |
| --- | --- |
| Event | 2026-11-28 11:09, access information for a program integrated with company systems was exposed externally, followed by abnormal access |
| Data | Name, mobile or phone number, some registered email addresses and addresses, **masked account numbers** (e.g. `123****123456`) and **masked card numbers** (e.g. `1234657******123`) |
| Size | Undisclosed, including the number of client companies |
| Response | Access path blocked, system and integration program credentials changed, reported to authorities, further review under way |
| Unverified | When the incident was noticed, which authority and when it was reported, the name and path of the exposed integration program, and whether the 72-hour notification requirement was met |

> **Read**: direct-debit and payment providers have many links into client systems. Those credentials usually survive in a config file, a deployment script or an engineer's notes. What has to change after exposure is not one password but every integration path that account reaches.

## 5. SNU Central Library — an auxiliary site still holds campus identities

| Item | Detail |
| --- | --- |
| Timeline | 11-20 homepage hacked → 12-01 noticed → 12-04 affected users notified and the PIPC informed |
| Data | ID, name, email, date of birth, user type, affiliation, department, student or staff number, mobile number, address |
| Size | Undisclosed (students and staff) |
| Response | Attacking IPs blocked, attack-detection monitoring strengthened |
| Background | 28 hacking incidents and 1,132 leaked personal data records at SNU between 2021 and 2026 (data submitted to the National Assembly, 2026-10-11) |

> **Read**: a student or staff number with an affiliation and a date of birth is enough to write a phishing message only an insider could produce. IP blocking is temporary; pair it with session invalidation, password reset guidance and an inventory of auxiliary site accounts.

## Three common defences

1. **Inventory every query and update screen that opens without authentication.**
   - Record which fields the response carries, and mask anything that returns personal data from an identifier alone.
   - Rate-limit by account, session and response count as well as by IP. Distributed lookups only show up when the whole pattern is watched.
2. **Actually delete applications and member records past their retention period.**
   - Screen deletion is not data deletion. Check the draft table, attachment storage and backup sets separately.
   - Put legacy admin and recruiting pages left in the system on the same list.
3. **Revoke and rotate integration credentials.**
   - Find credentials left in code, configuration and deployment scripts; reclaim unused integration accounts and API keys.
   - After an incident, change every path that account reaches, not just the password.

## Check script

`check_edge_exposure.sh` — read-only. It changes nothing.

```bash
# 1) verify the decision logic offline
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/kr-edge-breach-dec2026/check_edge_exposure.sh
bash check_edge_exposure.sh --self-test

# 2) local code and files (hardcoded credentials, applicant and legacy artefacts, git tracking)
bash check_edge_exposure.sh --repo . --csv

# 3) surfaces on a service you own or are authorised to test (read-only GET, one request per path)
bash check_edge_exposure.sh --target https://my.example --i-own-this

# 4) rate limiting and enumeration defence on a guest lookup (at most 20 requests)
bash check_edge_exposure.sh --target https://my.example --i-own-this \
     --probe-path "/tracking?id=" --count 5
```

- `--target` refuses to run without the ownership flag `--i-own-this`.
- The enumeration check appends random 13-digit values to `--probe-path` and sends only a small number of requests. Check the target's terms and get approval before using it.
- Exit codes: `0` no warnings, `1` warnings found, `2` cannot run.

## What remains unverified

- None of the five published the specific vulnerability or the attacker.
- FreeT did not describe how the encrypted fields are encrypted (one-way or reversible, key separation).
- Hyosung FMS did not publish the size of the leak, when it noticed the incident, or the name of the exposed integration program.
- SNU Central Library did not publish the size or whether data is retained past account expiry.
- Segye Ilbo did not say whether the recruiting system held anything beyond applicant data, or how copies in backups were handled.

## Sources

| Incident | Sources |
| --- | --- |
| Korea Post | Hankook Ilbo 2026-12-04 (100+ overseas IPs, 13-digit numbers), Yonhap 2026-11-30 and 12-01, IT Daily 2026-12-01, Segye Ilbo 2026-11-30, KBS 2026-12-01, Korea Herald 2026-11-28 |
| Segye Ilbo | TV Chosun 2026-12-04, Kuki News 2026-12-04 (drafts, retention duty) |
| FreeT | IT Daily 2026-12-04, NBN TV 2026-12-04 (revised notice, 57,731), Free Telecom notice 2026-12-04 |
| Hyosung FMS | Digital Today 2026-12-05, NBN TV 2026-12-04, Daily Secu 2026-12-04 |
| SNU Central Library | Kookmin Ilbo 2026-12-04, Newsis 2026-10-11, Money Today 2026-10-11 |
