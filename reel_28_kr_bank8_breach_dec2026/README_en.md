# 2026-12-17 — Eight Korean banks breached: Woori Bank 14,175 records, SC First Bank 236 customers, and a 2FA that did not hold

Companion notes for Reel 28. Facts follow disclosures and reporting dated 2026-12-17, with confirmed and unconfirmed items kept apart. DM keyword: **`BANK8`**.

## 1. At a glance

| Item | Detail |
| --- | --- |
| Woori Bank | External partner-service application system compromised, **14,175 records** (13,437 employees + 738 partner applicants) |
| Data exposed | Name, user ID, phone number, email (resident registration number and financial data not included) |
| Attack | Described as AI-assisted; source IPs in South America and Europe. The **2FA added after the October attempt is believed to have been bypassed** |
| SC First Bank | Abnormal queries on an internet-banking value-added service on the evening of 12-13, detected 12-14; **236 customers** affected |
| SC exposed data | Internet banking user numbers and deposit/withdrawal account numbers; individual notices completed |
| Korean banking total | **8 banks, 42,718 records** (Shinhan 25,727 down to BNK Busan 11) |
| Regulator tally | 40 incidents at 37 financial companies reported between 2026-09-30 and 11-03, about **473,000 records** |

All eight incidents started at **external touchpoints** — partner onboarding, loan-broker lookup, employee support systems, internet-banking add-on services and self-service lookups — not in core banking. No institution has published the intrusion path or how AI was used.

## 2. Woori Bank — 14,175 records

- Entry point: an **external partner-service application system**, not the bank's core banking platform.
- Volume: **14,175** = **13,437** employees + **738** partner-service applicants.
- Fields: name, user ID, phone number, email. Resident registration numbers and financial data were not exposed.
- Attack: assessed as AI-assisted, with source IPs in South America and Europe.
- Response: the system was shut down and external-access systems are being inspected. The bank sent notice emails to affected parties and said it will compensate later. No secondary damage has been reported.
- Why it matters: at a 2026-10-19 National Assembly audit, Woori's CEO cited **two-factor authentication** — registered PC identifiers plus biometrics — as the reason the October attack caused no loss. On this incident a bank official said, "2FA was applied, but it appears to have been bypassed by an AI-assisted attack." **How it was bypassed has not been disclosed.**
- Affected parties are partner-company staff, not bank customers.

## 3. SC First Bank — 236 customers

- Timeline: abnormal queries on an internet-banking value-added service on the evening of **12-13**; detected on **12-14**.
- Response: service suspended, suspicious IPs blocked, new security policies applied, detection scenarios raised to the highest level, and a full review of related and other systems under way.
- Exposed: **internet banking user numbers** and **deposit/withdrawal account numbers** for **236** customers. Individual notices are complete.
- Abuse: no evidence yet that the data was used externally or in actual transactions.
- Redress: full compensation if loss is confirmed; statutory damages and dispute mediation were also explained.
- Unlike the Woori case, these are identifiers that **cannot be reissued**. A password reset does not end the exposure.

## 4. The eight banks

| Bank | Volume | Disclosed | Primary channel |
| --- | --- | --- | --- |
| Shinhan Bank | 25,727 | 2026-10-01 | Loan-broker lookup service, authentication bypass |
| Woori Bank | 14,175 | 2026-12-17 | External partner-service application system |
| KB Kookmin Bank | 2,210 | 2026-10-02 (revised 11-26) | Employee mobile work-support system |
| SC First Bank | 236 | 2026-12-17 | Internet banking value-added service |
| Korea Development Bank | 216 | notice 2026-12-04 | Public retirement-pension/banking page, login bypass |
| Hana Bank | 89 | 2026-10-02 | Sales support system (ODS) |
| Sh Suhyup Bank | 54 | 2026-11-26 | Homepage self-service lookup |
| BNK Busan Bank | 11 | 2026-10-02 | Employee mobile sales-support system (contract developers) |
| **Total** | **42,718** | | |

- KB Kookmin first reported **119** people and later revised the figure to **2,210**. The first number is not the final number.
- The regulator's tally is not banks only: 37 companies, 40 incidents and roughly 473,000 records, more than four times the initial 100,000 count.
- Savings banks and capital companies are counted separately, so "eight" refers to banks and mutual-finance institutions.

## 5. Why the edge

Every one of the eight incidents landed on a system that faces outward but sits outside core banking: partner onboarding, loan-broker lookup, employee support, add-on banking services, public self-service lookups. Three factors overlap.

1. **Weaker authorization boundaries.** These screens mix external users and staff, and object-level authorization (BOLA/IDOR) plus rate limiting are often thinner than on core systems.
2. **Automation changes attempt volume.** Logins and lookups a person performed a few times a day can be repeated all night. Thresholds set per account or per IP miss it.
3. **A defence that worked once does not stay valid.** Woori stopped the October attempt with 2FA and is now believed to have been breached by a related technique two months later.

## 6. Three things to check

**① Object-level authorization and rate limits on partner and add-on APIs**
- Verify server-side that a broker lookup cannot read another customer's number or account. Hiding fields in the front end is not authorization.
- For lookups that take an identifier in the path, enforce owner/tenant conditions in SQL or the ORM.
- Put per-second limits (`limit_req` in nginx, `limit-rps` on Ingress) and source restrictions on external routes.
- Check that no externally reachable path in your OpenAPI document is missing a `security` scheme.

**② Detect repetition per account, session and IP**
- Aggregate authentication failures, lookup volume and target churn by account, session and IP. A single axis is not enough.
- Confirm that WAF and gateway logs retain **requests that were not blocked**; block logs alone miss what passed.
- Confirm no system has access logging turned off, which makes after-the-fact analysis impossible.

**③ Numbers cannot be rotated — monitor abuse**
- User numbers and account numbers cannot be reissued. Pair prevention with fraud and identity-theft detection.
- Do not log plain account numbers; a log leak becomes a second breach.
- Include impersonation-phone and phishing guidance in customer notices, as SC First Bank did.

## 7. Read-only check script

`check_bank_edge_auth_hygiene.sh` lists the three axes from repository and server configuration. It **changes nothing**: no file creation, modification or deletion; no network requests; no service restarts.

```bash
bash check_bank_edge_auth_hygiene.sh --self-test
bash check_bank_edge_auth_hygiene.sh --dir .            # human-readable
bash check_bank_edge_auth_hygiene.sh --dir . --json     # for pipelines
bash check_bank_edge_auth_hygiene.sh --dir . --quiet    # FAIL/WARN only
```

| Code | Severity | Checks |
| --- | --- | --- |
| `EDGE-NO-RATELIMIT` | FAIL | Partner/lookup/support location without `limit_req` or `limit_conn` |
| `EDGE-NO-ALLOWLIST` | WARN | External route without source restriction or `auth_request` |
| `EDGE-ACCESSLOG-OFF` | FAIL | `access_log off` |
| `EDGE-AUTH-DISABLED` | FAIL | Authentication disabled in configuration (`auth: none`) |
| `INGRESS-NO-RATELIMIT` | FAIL | Ingress for external routes without `limit-rps` |
| `INGRESS-NO-AUTH` | WARN | Ingress for external routes without `auth-url` |
| `OPENAPI-NO-SECURITY` | FAIL | API document with external routes but no security scheme |
| `OPENAPI-IDOR-HINT` | WARN | Path parameter selects the object — verify ownership checks |
| `LOG-ACCOUNT-PII` | FAIL | Code logs account or customer numbers without masking |
| `LOG-AUDIT-OFF` | WARN | Audit or security logging disabled |
| `ABUSE-MONITOR-OFF` | FAIL | Fraud/anomaly detection disabled |
| `NET-ADMIN-OPEN` | FAIL | Admin ports (22, 3389, 5432, 3306, 1521, 6379) open to 0.0.0.0/0 |
| `NET-WILDCARD` | WARN | Security group inbound open to the world |
| `IAM-ACTION-STAR` | WARN | IAM `Action: "*"` |
| `ENV-PLAINTEXT-SECRET` | WARN | Plaintext secret in configuration |
| `CORS-WILDCARD` | WARN | `Access-Control-Allow-Origin: *` |
| `SSH-PASSWORD-AUTH` / `SSH-ROOT-LOGIN` | WARN / FAIL | Password authentication / direct root login |
| `EDGE-PROXY-PLAIN` | INFO | Proxy segment without rate limiting |

Self-test result: `self-test: 26 passed, 0 failed` (run 2026-12-17).

## 8. Confirmed and unconfirmed

**Confirmed**
- Woori Bank: 14,175 records (13,437 employees + 738 applicants), four exposed fields, no resident registration numbers or financial data.
- SC First Bank: 236 customers, user numbers and account numbers, attempt on 12-13 and detection on 12-14, individual notices complete.
- Eight-bank list, per-bank volumes and the 42,718 total.

**Unconfirmed**
- Technical detail of the intrusion path (vulnerability, first foothold) — not disclosed by any institution.
- How Woori's 2FA was bypassed — only a company official's assessment.
- Which AI or automation tooling was used and how.
- Additional exposure and actual financial loss (SC First Bank reports no evidence of abuse).
- Attribution.

## 9. Sources

- Yonhap 2026-12-17 13:01, "Woori Bank partner-service system hacked, 14,000 personal records leaked" — https://www.yna.co.kr/view/AKR20261217100100002
- Yonhap 2026-12-17 13:05, "Woori Bank hit by AI-assisted hack, 14,000 records" — https://www.yna.co.kr/view/AKR20261217100151002
- Yonhap 2026-12-17 13:42, "SC First Bank hacked, 236 customers' data leaked from internet banking" — https://www.yna.co.kr/view/AKR20261217103251002
- Financial News (News1) 2026-12-17 13:41, "2FA shield broken by AI: Woori and SC First Bank disclose leaks" — https://www.fnnews.com/news/202612171341014234
- News1 2026-12-17 13:17, "SC First Bank: 236 customers' data leaked via abnormal internet banking queries" — https://www.news1.kr/finance/general-finance/6390158
- Etoday 2026-12-17 13:42, "SC First Bank leaks 236 customers from internet banking add-on service" — https://www.etoday.co.kr/news/view/2662195
- Yonhap 2026-10-02, "KB Kookmin, Hana and Busan banks also hit as financial-sector breach spreads" — https://www.yna.co.kr/view/AKR20261002086352002
- Financial News 2026-10-19, "Woori Bank stopped the October attack — CEO credits 2FA for all staff" — https://www.fnnews.com/news/202610191744543699
- Newspim (EN) 2026-12-17, "Standard Chartered Bank Korea Internet Banking Hacked, Personal Data of 236 Customers Leaked" — https://global.newspim.com/news/view/20261217000866
- iinfo financial-sector breach log (updated 2026-12-14) — https://blog.iinfo.kr/finance/financial-sector-data-breach-2026/
- Teollimi finance incident list (data as of 2026-12-17) — https://teollimi.com/industry/finance

## 10. Related article (Newspic Partners)

- Yonhap News, "Woori Bank hit by AI-driven breach; 14,175 records leaked", 2026-12-17 13:05 KST — https://im.newspic.kr/cnY1mje

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

Compiled from press reporting and company notices. Operational decisions should follow your own organisation's security policy.
