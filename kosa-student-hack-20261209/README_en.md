# Korea Science Academy Student Breach of School Servers (Dec 2026)

[한국어](README.md)

A first-year student at the Korea Science Academy of KAIST (KSA, Busan), the only gifted school under the Ministry of Science and ICT, accessed school servers from August 2026 over roughly four months. The school learned of it from a student tip on 5 December 2026, days before final exams (7–11 December), and reissued all exam questions after allegations that exam papers and admissions material had leaked.

This document separates **what is confirmed from what is still alleged**, then lists checks and a read-only script for systems with the same structure. Facts verified as of **2026-12-09 08:00 KST**.

## At a glance

| Item | Detail |
| --- | --- |
| Target | Korea Science Academy of KAIST (KSA) — the only gifted school under the Ministry of Science and ICT |
| Actor | One first-year student |
| Period | First intrusion August 2026, about four months before detection |
| Systems | Internal messenger, academic affairs system, dormitory leave system |
| Confirmed disclosure | Some grades in non-exam subjects (music and other arts) for about 10 students |
| Confirmed tampering | Dormitory leave and overnight-stay records |
| Detection | Student tip on 5 Dec → investigation of the student on 6 Dec |
| Reporting | 7 Dec to MSIT, KAIST and the cyber safety center → task force on 8 Dec |

## Intrusion path (as the school described it to students)

1. **SQL injection in the academic system** — teacher accounts were identified at a query built from unescaped input.
2. **Teacher accounts still on the initial password** — at least three accounts kept the password issued with the ID.
3. **Admin account, then an org-chart flaw** — after obtaining an admin account, the student manipulated requests with browser developer tools to **switch into other teachers' sessions**.
4. **Access and tampering** — teachers' letters, dormitory leave records, and non-exam subject grades.

> **Accounts differ**: the ministry's initial finding describes access "using a teacher's ID and password", not exploitation of a system vulnerability. The SQL injection and session switching come from the school's own notice to students, and the student council describes portal vulnerabilities used to reach other staff accounts (Kookje Ilbo, 8 Dec 2026). This may change as the investigation proceeds.

## Confirmed vs. not confirmed

| Status | Item | Basis |
| --- | --- | --- |
| Confirmed | Some non-exam subject grades (about 10 students) | School statement, Yonhap, Chosun |
| Confirmed | Dormitory leave/overnight records altered | School confirmed (Yonhap); ministry treats testimonies as credible (Donga) |
| Confirmed | Teachers' letters and staff messenger messages viewed | Yonhap, Donga |
| **Unconfirmed** | Mid-term exam papers for some subjects | Student claims. School: final exam papers are not on that server; any questions shared over messenger or cloud were fully rewritten |
| **Unconfirmed** | 2028 admissions guidelines shared in the private tutoring market | School: not yet approved, not discussed by the selection committee, shared only with outside members, not on the internal messenger |
| Unconfirmed | Full extent of the disclosure | Four months of records make the scope hard to determine (Yonhap) |

The actual leakage of exam papers or admissions material **has not been confirmed by the investigation**. Do not quote it as fact.

## Why it went unnoticed for four months

- The access used **valid teacher accounts**, so it looked like normal sign-in. Donga reported the school "did not detect the intrusion because it looked like a normal login" until the 5 December tip.
- With four months of activity, the school says it is struggling to determine what was taken and how far.
- Detection started with a **victim's report**, not with a control.

## Practitioner checklist

### 1) Accounts — initial passwords and admin separation
- [ ] Inventory accounts whose password equals the ID or is a common password (IdP, LDAP, DB, each legacy system).
- [ ] Force a change at first login; verify expiry and reuse rules actually apply, including exception accounts.
- [ ] Separate admin accounts from daily accounts; put admin consoles behind a separate path and MFA.
- [ ] MFA for staff and vendor accounts; offboarding for leavers and expired contracts.

### 2) Authorization — sessions and object IDs
- [ ] Check whether org-chart and user lookup APIs **trust a user/session ID from the request** (BOLA/IDOR).
- [ ] Verify that "view as another user" features enforce authorization server-side.
- [ ] List every endpoint that accepts a session ID in URL or body and compare it with the server session.
- [ ] Rotate the session ID at login and invalidate sessions on privilege change.

### 3) Input — SQL injection
- [ ] No string-built queries; use **parameter binding** or an ORM.
- [ ] Least privilege for DB accounts (a read-only screen account has no DDL or file privileges).
- [ ] Error messages must not expose queries or schema.
- [ ] Treat WAF as a supplement only; fix the code as if it will be bypassed.

### 4) Detection — successful logins are not enough
- [ ] Log **account switching, privilege changes, and admin function calls** as separate events, with alerts.
- [ ] Watch for odd hours, new IPs, concurrent sessions, and bursts of object lookups from one account.
- [ ] Track how many distinct values appear for parameters such as `uid`, `userNo`, `sessionId` in access logs.
- [ ] Keep logs for at least 12 months — a four-month detection delay needs that much history.

## Script

`check_default_creds_and_session.sh` reads files only. It makes no network requests and changes nothing.

```bash
# 1) Password equals ID / common passwords (CSV: id,password)
./check_default_creds_and_session.sh --accounts accounts.csv

# 2) Session cookie flags (save the login response headers)
curl -sD headers.txt -o /dev/null https://internal.example/login
./check_default_creds_and_session.sh --headers headers.txt

# 3) Object-ID enumeration in access logs
./check_default_creds_and_session.sh --log access.log

# Verify
./check_default_creds_and_session.sh --self-test   # 7/7
```

Exit codes: `0` clean, `1` findings, `2` usage error. `accounts.csv` holds plaintext passwords — never commit it, delete it after the check. The script does not compare hashes; leave the password blank for accounts you cannot verify.

## Sources

- Yonhap, "Gifted school unaware of student hack for four months… allegations of admissions data leak" (9 Dec 2026 07:00) — https://www.yna.co.kr/view/AKR20261209000900017
- Yonhap, "Gifted school student hacked campus server before finals; exams go ahead" (8 Dec 2026 06:00) — https://www.yna.co.kr/view/AKR20261207152500017
- Chosun Ilbo (9 Dec 2026 00:45) — https://www.chosun.com/national/education/2026/12/09/YMPBCVJED5FF3MQOYBP3U7VEDA/
- Donga Ilbo (9 Dec 2026 04:30) — https://www.donga.com/news/Society/article/all/20261209/135165430/2
- Maeil Business (8 Dec 2026) — https://www.mk.co.kr/news/society/12228932
- Kookje Ilbo (8 Dec 2026) — https://www.kookje.co.kr/news2011/asp/newsbody.asp?code=00&key=20261209.22006002735
- NewsPic / Kyeonggi Ilbo — https://im.newspic.kr/F1CcmDO

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

## Scope

- Facts cross-checked against the six reports above as of 2026-12-09 08:00 KST. School and ministry statements are distinguished from student and student-council claims.
- The checklist is derived from the failure points observed in this case (initial passwords, session switching, SQL injection, detection gap). It is not an audit of the school's actual implementation.
