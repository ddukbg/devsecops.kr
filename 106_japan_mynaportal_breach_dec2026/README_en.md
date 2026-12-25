# Japan MynaPortal data breach (potential) — unauthorized access to the e-application and corporate one-stop services, ~300k people, 9k My Numbers, 11k account numbers (2026-12-25)

[한국어](README.md) | [English](README_en.md)

Japan's Digital Agency (デジタル庁) announced on 2026-12-25 that **「電子申請システム（ぴったりサービス）」** and **「法人設立等ワンストップサービス」**, which are used through MynaPortal (マイナポータル), received **unauthorized access from outside**, and that **personal information of about 300,000 people may have leaked** ([press release](https://www.digital.go.jp/press/20261225_01), [FAQ](https://www.digital.go.jp/press/20261225_01/FAQ)). The Agency detected **multiple errors** in the application system on **December 19**, found unauthorized access, **cut external communication and suspended both services the same day**. The potentially exposed data covers names and addresses of about 300,000 people, including **My Numbers of 9,000 people (0.9万)** and **account numbers of 11,000 people (1.1万)**; email addresses and phone numbers are still being counted. Most of the data is **application data left behind when an application was interrupted before completion**.

> One-line summary: **The target was not MynaPortal itself but the connected e-application and corporate one-stop systems. About 300k people may be affected (9k My Numbers, 11k account numbers); detected 12-19, blocked the same day, services suspended, recovery targeted for as early as January 2027. The cause, intrusion route and attacker are under investigation; no secondary harm was confirmed at the time of announcement. MynaPortal itself, the Myna insurance card, the My Number card and registered public-fund receiving accounts are not affected.**

On the same day (Dec 25) Korea Customs Service announced that about **860,000 people's** information may have been exposed in its traveler goods declaration web service. No official statement links the two incidents; this document keeps to each agency's own announcements.

## At a glance

| Item | Detail |
| --- | --- |
| Announcement | Digital Agency, 2026-12-25 press release · Minister Toshiharu Furukawa post-cabinet press conference |
| Affected systems | **電子申請システム（ぴったりサービス）** and **法人設立等ワンストップサービス** used via MynaPortal (not MynaPortal itself) |
| Detection & response | 12-19: multiple errors detected in the application system → investigation found unauthorized access → external communication cut and both services suspended the same day (12-22 first public mention; 12-25 leak possibility announced) |
| Possibly leaked data | ~**300,000** total — names/addresses ~300k; **My Number 9,000**; **account numbers 11,000**; email/phone etc. still being counted (numbers may change) |
| Main data set | **Data from applications interrupted before completion** — application data entered into municipal e-application and corporate one-stop services |
| Account numbers | Numbers the applicant wrote on forms submitted to municipalities. **Deposit balances and other financial data were not leaked** |
| Suspended | **18 citizen-facing functions** (17 in MynaPortal + 1 corporate one-stop) + **7 APIs** for businesses/municipalities |
| Recovery target | **As early as possible in January 2027** (after the investigation is complete) |
| Not affected | MynaPortal itself · **Myna insurance card** · **My Number card** · **registered public-fund receiving accounts** · viewing your own medical/tax info |
| Secondary harm | **None confirmed** at announcement · affected people to be notified **sequentially (timing undecided)** |
| Cause | **Under investigation** — intrusion route, method and attacker not disclosed |
| Contact | My Number general toll-free **0120-95-0178** (weekdays 9:30–20:00 / weekends & holidays 9:30–17:30 / closed 12-29 to 1-3) |
| Audit script | Read-only `check_portal_access_audit.sh` (`--self-test` **62/62**, `--json`, `--quiet`, exit codes 0/1/2, no network calls) |
| DM keyword | `MYNA300K` |

## 1. What happened

- **Target**: **電子申請システム（ぷったりサービス）** and **法人設立等ワンストップサービス**, reachable from MynaPortal. The Agency said there was **no unauthorized access to MynaPortal itself or to the Myna insurance card mechanism** (FAQ).
- **Detection (12-19)**: On December 19 the Digital Agency detected **multiple errors** in the application system, started an investigation and found unauthorized access. The same day it **suspended the e-application service and the corporate one-stop service** (including preventive measures) and **cut external communication**. According to ITmedia, e-applications became unavailable from about **23:30 on 12-19**.
- **First disclosure (12-22)**: Minister Furukawa announced the unauthorized access at a press conference after the cabinet meeting on December 22; at that point whether data leaked was still under investigation.
- **Leak possibility announced (12-25)**: The Agency published its press release and FAQ confirming that **some personal information may have leaked** outside. Minister Furukawa apologised deeply.
- **Cause**: The Agency said only "外部からの不正アクセス" (unauthorized access from outside); the FAQ says the cause is **currently under investigation**. The intrusion route, method and attacker have not been published.
- **Note**: The Digital Agency also disclosed possible data leaks from the government common platform (GSS) in September and November 2026; the 12-25 announcement did **not** state any link to those incidents.

## 2. Why the connected application system — the official diagram in plain terms

- From the internet, **不正アクセス** points to the orange system (電子申請システム / 法人設立等ワンストップサービス).
- There is a **遮断 (blocked)** marker between that orange system and **MynaPortal itself (情報提供等記録開示システム等 — Myna insurance card, public-fund accounts, tax returns etc.)**.
- There are also **遮断** markers towards the **closed network (閉域網)** to municipalities and ministries (**マイナポータル申請管理 / 省庁連携機能**).
- Other backend systems are operating normally.

**Plain-language analogy**: even if you close an online government form halfway through, the draft stays in the warehouse. An outsider got into that warehouse (the e-application system) and saw 300,000 unfinished forms. The main building (MynaPortal itself) was walled off, but the warehouse held names and addresses, 9,000 My Numbers and 11,000 account numbers.

- Per the official release, the main target is **「申請を完了せずに中断した際のデータ等の一部」** (part of the data from applications interrupted before completion). The Agency said completed applications leave no data and are out of scope; **corporate one-stop application data** is also included.
- Asahi Shimbun reported that data from about **five years ago** may be included, and that interrupted data may have been kept for a long time.
- Account numbers are those **written by applicants on forms submitted to municipalities**; **no deposit balances or other financial data were leaked**. Registered public-fund receiving accounts (公金受取口座) are separate and **not affected** (FAQ).
- MynaPortal's login history does not tell you whether the application system's data was viewed.

## 3. Possibly leaked information (Digital Agency, 2026-12-25)

| Data type | People (as of 2026-12-25) | Notes |
| --- | --- | --- |
| **Total** | **~300,000** | may change as investigation continues |
| Names, addresses etc. | ~300,000 | Asahi lists email, phone, date of birth, gender etc. |
| **My Number** | **9,000** | 0.9万 |
| **Bank account numbers** | **11,000** | 1.1万; written on application forms; no deposit balance etc. |
| Email addresses, phone numbers etc. | **being counted** | — |

- **A My Number alone cannot be used to verify identity or pull tax/pension information**, the Agency said (FAQ). Because names, addresses and account numbers may have leaked together, it asked people to watch out for impersonation and phishing.
- Affected people will be **identified and notified sequentially**; the notification timing is **not yet fixed**. Not having received a notice does not mean you are out of scope.
- **No secondary harm had been confirmed as of the 2026-12-25 announcement.**

## 4. Suspended services and recovery target (as of 2026-12-25)

**Citizen-facing — 18 functions (17 in MynaPortal + 1 corporate one-stop)**

- Moving (引越し) applications / to-do; procedure e-applications (手続き・電子申請) / to-do
- Public-fund receiving account registration/change
- Driver's licence registered domicile change / to-do
- Passport applications / photo creation / to-do
- Electronic family-register certificate (戸籍電子証明書) use / to-do
- Electronic signature in medical fields / to-do
- Pension applications / to-do
- Hello Work (separation certificate issuance)
- Corporate establishment one-stop service — applications / inquiries

**Business / municipal — 7 APIs**: procedure search & e-application, MynaPortal application management, corporate establishment API, social insurance & tax API, residence-status API, e-application API, e-application information receipt API.

**Still available**: viewing your own information in MynaPortal (health insurance card, medical expenses, etc.), **Myna insurance card**, **My Number card**, registered public-fund receiving accounts.

**Recovery**: targeted for **as early as possible in January 2027**, once the investigation is fully understood. Until then use municipal counters or mail; passports at the passport counter. Already-submitted applications will not show in MynaPortal, so contact the receiving office if a deadline is near.

## 5. What to do

### Residents, visitors and travellers in Japan

1. **Beware of impersonation emails, calls and SMS** — do not open links or attachments, or enter passwords or card details. **The Digital Agency never asks for passwords or credit-card details by email or phone.** Check the official MynaPortal/Digital Agency site directly.
2. **A My Number alone cannot be used to verify identity or view personal data** (FAQ). Still watch for messages asking you to click links or install apps, since name, address and account number may have leaked together.
3. **Use counters or mail for suspended procedures, before the new-year holidays** — Japanese government offices are closed 12-29 to 1-3. Procedures with a deadline are safer done by **Monday, Dec 28** at the counter. Passports at the passport counter.
4. **Applications sent between the evening of Dec 18 and about 23:30 on Dec 19** — they may not have reached the destination. Call the municipality with your name, procedure and submission time.
5. **Contact** — My Number general toll-free **0120-95-0178** (weekdays 9:30–20:00, weekends/holidays 9:30–17:30, closed 12/29–1/3).

### Practitioners — 3-minute check for public application/lookup portals

The first signal the Digital Agency saw was **"multiple errors" on 12-19**, followed the same day by **cutting external communication and suspending the application service**.

| Axis | Check | Link to this incident |
| --- | --- | --- |
| **1. Abnormal access** | Alert on **5xx bursts (≥8/min)**, **distinct 404 path enumeration (≥20 paths)**, **lookup/application API volume (≥120 req/min, ≥40 on lookup paths)** from one client | The "multiple errors" signal the Agency detected |
| **2. Session** | No session tokens in URLs (`jsessionid`, `phpsessid`, `session=`, `sid=`); detect **the same session token used from ≥3 IPs**; cut external communication / suspend intake on anomaly | Also consider separating intake and delivery so already-accepted applications are not lost when a portal is suspended, with receipt numbers and HMAC fingerprints kept in a separate ledger |
| **3. Sensitive-field masking** | Mask/remove **12-digit My Numbers, Korean RRN-like numbers and account numbers** from logs. Minimise retention, encrypt and restrict access to **abandoned (incomplete) application drafts** | The leaked data was interrupted applications, possibly including data from about five years ago. Keep `$request_body`, `$args`, `$http_cookie`, `$http_authorization` out of `log_format` |

## 6. Audit script — `check_portal_access_audit.sh`

Read-only. Reads one access log (nginx combined/common format) and, optionally, an nginx config snippet. Changes nothing, makes no network calls.

- **A. Access anomaly**
  - `PORTAL-ERR-BURST` (WARN): ≥8 responses with 5xx in one minute
  - `PORTAL-404-SCAN` (WARN): one IP hits ≥20 distinct 404 paths
  - `PORTAL-RATE-ABUSE` (WARN): one IP ≥120 requests/min, or ≥40 requests/min on `/apply`, `/search`, `/lookup`, `/mypage`, `/export`, `/api`
- **B. Session**
  - `PORTAL-SESSION-URL` (WARN): session token (`jsessionid`, `phpsessid`, `sessionid`, `session`, `sid`) in the query string or path parameter
  - `PORTAL-SESSION-REUSE` (WARN): same session token seen from ≥3 distinct IPs
- **C. PII masking**
  - `PORTAL-PII-MYNA` (HIGH): 12-digit My Number-like number in the log (4-4-4, space/hyphen allowed)
  - `PORTAL-PII-RRN` (HIGH): Korean RRN-like number (6 digits - 7 digits)
  - `PORTAL-PII-ACCOUNT` (WARN): account-number-like number next to account / 계좌 / 口座
- **D. Config (`--nginx-conf`)**
  - `PORTAL-CONF-NO-RATE` (WARN): no `limit_req` / `limit_conn` directive
  - `PORTAL-CONF-LOG-BODY` (WARN): `log_format` uses `$request_body`, `$args`, `$arg_*`, `$http_cookie` or `$http_authorization`
- **Exit codes**: `0` no finding · `1` finding (WARN/HIGH) · `2` cannot determine (missing/unreadable log, 0 parseable lines, unreadable config, bad option)
- **Options**: `--log FILE` · `--nginx-conf FILE` · `--json` · `--quiet` · `--self-test` (**62 checks**) · `--help`
- **Limits**: nginx combined log only; without bodies/cookies in the log, session reuse is visible only through query/path tokens. Rotated logs and upstream WAF/proxy blocks are not seen. Preserve logs first in a real incident.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/106_japan_mynaportal_breach_dec2026/check_portal_access_audit.sh
bash check_portal_access_audit.sh --self-test        # 62 checks
bash check_portal_access_audit.sh --log /var/log/nginx/access.log
bash check_portal_access_audit.sh --log access.log --nginx-conf /etc/nginx/conf.d/portal.conf --json
```

## 7. Confirmed / unconfirmed

**Confirmed (opened and captured the originals 19:40–19:45 KST, 2026-12-25)**

- Digital Agency press release (2026-12-25) and FAQ: 12-19 multiple errors detected → unauthorized access found → same-day suspension of e-application and corporate one-stop services; ~300k people in total (names/addresses ~300k, My Number 9k, account numbers 11k, email/phone being counted); mostly data from applications interrupted before completion; account numbers written on applicant-submitted forms, no deposit balances; no secondary harm at announcement; sequential notification (timing undecided); 18 functions + 7 APIs suspended; recovery target early January 2027; MynaPortal itself, Myna insurance card, My Number card and public-fund accounts unaffected; contact 0120-95-0178.
- Official overview diagram: internet → 電子申請システム・法人設立等ワンストップサービス; 遮断 markers toward MynaPortal itself and the closed network; other backends normal.
- ITmedia 15:35, Asahi 13:51, Nikkei 13:46, Jiji 16:47, Sankei 14:35, FNN 15:12, Jiji Press (EN), NHK 13:39, YTN 16:36: consistent numbers and timeline; Asahi adds possible data from about five years ago and long retention of interrupted data.
- Korea Customs Service (Yonhap 14:43, Hankyoreh 14:59, YTN 16:36): 12-22 abnormal access and emergency block, 12-24 emergency meeting and joint inspection request to NIS/KISA, 12-25 press release, ~860k people, items listed.
- NewsPick Partners: `partners.newspic.kr/search/searchWord?word=마이나포털` → `login?ref=NO_LOGIN` redirect — skipped, no affiliate link.

**Unconfirmed**

- Cause, intrusion route, method and attacker (Digital Agency: under investigation).
- Final numbers / confirmed affected count; email and phone counts.
- Notification timing; actual misuse or secondary harm.
- Any link between the Korea and Japan incidents (no official statement).
- Any link to the Digital Agency's September/November GSS incidents.
- Further updates after 2026-12-25.

**Sources**

- Digital Agency press release — https://www.digital.go.jp/press/20261225_01 · FAQ — https://www.digital.go.jp/press/20261225_01/FAQ · diagram — https://www.digital.go.jp/assets/contents/node/basic_page/field_ref_images/2011e92f-55da-46b2-8112-cadf59f8eb81/7a997b1d/20261225_01.png
- ITmedia NEWS — https://www.itmedia.co.jp/news/article/2612/25/2000004415/
- Asahi — https://www.asahi.com/articles/ASVDT1GWVVDTUSPT00NM.html · Nikkei — https://www.nikkei.com/article/DGXZQOUA253Z60V21C26A2000000/ · Jiji — https://www.jiji.com/jc/article?g=eco&k=2026122500572 · Sankei — https://www.sankei.com/article/20261225-4HRWYVXTFBPLTCBZGBBSYHCIXE/ · Nikkei xTECH — https://xtech.nikkei.com/atcl/nxt/news/24/03521/
- YTN — https://www.ytn.co.kr/_ln/0104_202612251636332570 · Yonhap — https://www.yna.co.kr/view/AKR20261225038000002 · Hankyoreh — https://www.hani.co.kr/arti/economy/economy_general/1293689.html
- NHK — https://news.web.nhk/newsweb/na/nd-20261225de97443 · NHK WORLD KO — https://www3.nhk.or.jp/nhkworld/ko/news/nd-20261225de97443/ · Jiji Press EN — https://jen.jiji.com/business/economy/2026122500684/

> **NewsPick Partners**: no affiliate link was included in this post (partner search returned `NO_LOGIN`).
