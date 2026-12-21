# Three Korean "non-login backdoor" incidents — Hyundai Motor Securities 19,225 · SC First Bank 236 · Hosting.kr API (2026-12-21)

[한국어](README.md) | [English](README_en.md)

On **2026-12-21**, three Korean incidents that all began at **lookup endpoints that answered without login or authorization checks ("non-login backdoors")** were disclosed on the same day. ① **Hyundai Motor Securities** had repeated access to a non-login lookup service on its mobile website, exposing 11 data fields of **19,225 clients**; ② **SC First Bank (Standard Chartered Korea)** had a login-free administrative service used to call a withdrawal account-inquiry function on its core mainframe, exposing the internet banking user numbers and deposit account numbers of **236 customers** over **5 hours 37 minutes**; ③ **Hosting.kr (Megazone)** had its "account change inquiry API" called without authorization, exposing **names, email addresses and domain names** (victim count undisclosed).

> In one line: **the vault (core banking and customer databases) was locked tightly, but the side doors built for convenience — the non-login lookup service, the administrative page and the inquiry API — were left open without authentication.** All three started at "a lookup window that responds without authentication," and the pattern that recurs is **authentication omitted · authorization missing · no rate limit**. What each company officially confirmed is only *which window was open*; the exact vulnerability type, attack tools, attacker identity and internal investigation results were not published as of 2026-12-21 (unconfirmed).

## At a glance

| Item | Detail |
| --- | --- |
| Disclosure | **2026-12-21** — Hyundai Motor Securities notice and press (Yonhap 13:28 · Newsis 14:14 · ETNews 14:18) · Donga Ilbo exclusive on SC First Bank incident data (11:09/11:36, data submitted to Rep. Shin Dong-wook of the National Assembly Political Affairs Committee) · Hosting.kr (Megazone) notice and breach notification email (11:28) · NewsS exclusive (11:32) |
| ① Hyundai Motor Securities | Intrusion around **23:00 on 12-18** via the "general customer service" item (non-login lookup service) on the mobile website → abnormal access detected and IP blocked at 23:30 → leak confirmed **12-19 15:30** → site under emergency maintenance from 12-20 14:05 → disclosed 12-21. **19,225 clients · 11 fields** (fields differed per client) |
| ② SC First Bank | **12-13 18:03~23:40 (5 hours 37 minutes)** — access to a **login-free administrative service** the bank built for work convenience → **withdrawal account-inquiry request** sent through the internet web server to the **mainframe** → the mainframe returned internet banking user numbers and deposit account numbers **without checking who was asking**. Noticed 12-14 → disclosed 12-17. **236 customers · 2 fields** |
| ③ Hosting.kr | **12-17** detected an external unauthorized access attempt → breach notification email and notice on 12-21 11:28. The attacker is believed to have **called the account change inquiry API without authorization** and collected domain owner/administrator change applicant data from the response. **Name, email, domain name** exposed; phone numbers, account numbers and passwords not exposed. **Victim count undisclosed** |
| Common gaps | Authentication omitted (answers without login) · authorization missing (no check of requester or target) · no rate limit (repeated lookups / unauthorized calls in a short window). None of the three passed through the front door where a person logs in |
| Confirmed | Incident times, leaked fields and some actions per company notices and reports. SC First Bank: two accounts had transfer attempts, all failed, no actual withdrawal (bank) |
| Unconfirmed | For all three: vulnerability type, attack tools, attacker identity/motive, internal investigation, sanctions. Hosting.kr: victim count. SC First Bank: basis for the 236 count and number of lookups, how the admin page was found. Hyundai Motor Securities: internal details of the leak path, encryption strength (no independent confirmation beyond the company's statement) |
| Check script | Read-only `check_noauth_endpoints.sh` (`--self-test` **27/27**, `--json`, exit codes 0/1/2) |

## 1. What happened

### ① Hyundai Motor Securities — 19,225 clients through the "non-login lookup service"

- Hyundai Motor Securities said on 12-21 that an intrusion occurred around **23:00 on 12-18 through the "general customer service" item on its mobile website** (Yonhap, Newsis, ETNews). Newsis, iNews24 and KBS described the window as a **"non-login lookup service" on the website**.
- The company detected abnormal access attempts **30 minutes later, at 23:30**, blocked the IP and suspended the service, then confirmed the leak during a system review at **15:30 on 12-19**.
- **19,225 clients** were affected. The **11 fields** were: user ID, account number, Korean name, English name, date of birth, mobile phone, home phone, home address, email, real-name verification number and account password. **The actual fields leaked differed by client** (Edaily, Herald, Newspim).
- The company said the **real-name verification numbers and account passwords were encrypted** "in a way that cannot be decrypted", and that "no financial or secondary damage has been confirmed so far." It stated that the leaked data alone cannot be used for financial transactions (Yonhap, Newsis).
- The website was taken down for emergency maintenance from **12-20 14:05** ("[Hyundai Motor Securities] Website service temporarily suspended · 2026-12-20 14:05 ~ until restored", checked at hmsec.com 19:11 on 12-21). Some non-login services, including non-face-to-face account opening and ID registration/termination, were also restricted from 18:13 the same day (Newsway). Customers were told to use the MTS for urgent work.
- Actions: IP blocked and service suspended, reported to the FSS and other agencies, full review of other systems, dedicated call center (02-6106-2725·2824), individual notices and leak-item lookup via MTS, advice to change account passwords and to watch for impersonation calls and texts.

### ② SC First Bank — a login-free administrative service, 236 customers over 5 hours 37 minutes

- SC First Bank's official notice dated 12-17 said an **abnormal lookup attempt on an internet banking supplementary service on the evening of 12-13** was noticed on **12-14**, and that **236 customers'** internet banking user numbers and deposit account numbers had been exposed. It said no misuse or use in financial transactions had been confirmed so far.
- Donga Ilbo's exclusive report on 12-21 (citing **incident data SC First Bank submitted to Rep. Shin Dong-wook of the National Assembly Political Affairs Committee**) described the interior of the incident.
  - The intrusion lasted from **18:03 to 23:40 on 12-13, 5 hours 37 minutes**. The bank described the type as **"a supplementary transaction call using an authentication bypass path."**
  - The attacker accessed an **administrative service built for work convenience that required no login** — a service that should **not have been exposed externally and should have been accessible only to administrators**.
  - The attacker sent a **withdrawal account-inquiry request** through the internet web server to the bank's core system (**mainframe**); the mainframe returned internet banking user numbers and deposit account numbers **without checking who was asking**. "There should have been a procedure to verify who made the request, but there was no defence," Donga Ilbo reported.
  - The bank saw the risk of phishing that combines previously obtained resident registration numbers with the leaked account data, and of fraudulent transactions against other internet banking services that take the user number and account number as input.
  - The next day senior executives including the CEO held an emergency meeting, and the day after that the bank launched a crisis management group chaired by the bank's president.
- **Transfer attempts**: ETNews (12-17 14:14) reported that "transfer attempts occurred on two customers' accounts whose account numbers were leaked, and all failed." SBS, Digital Daily and DealSite quoted the bank saying "all confirmed transfer attempts failed and no actual withdrawal has been confirmed." ETNews (12-17 15:06) reported that the bank applies **face authentication for mobile banking transfers** for the affected customers and registered the accounts in its **fraud detection system (FDS)** for monitoring.
- Actions (official notice): suspended the related service, blocked suspicious IPs, applied new security policies, raised detection scenarios to the highest level, reviewed the service and other systems, notified the 236 customers individually, contact center 1588-1599, warnings about smishing and phishing.

### ③ Hosting.kr (Megazone) — account change inquiry API called without authorization

- Megazone, which operates Hosting.kr, said in its official notice on **12-21** ("Notice: Personal information breach notice and apology") that **an external unauthorized access attempt on 12-17** led to data of some customers who **applied to change the domain owner/administrator** being leaked. The company said it immediately applied security measures including **blocking the access path and an emergency security patch**, and is investigating how the breach happened and its scope. Affected customers are being notified by email.
- NewsS (exclusive, 12-21 11:32), citing the notification email, reported: **"The attacker is believed to have called the account change inquiry API without authorization and collected information of domain owner/administrator change applicants from the response data."** The estimated leak time was also 12-17. The company blocked the attacker's IP, applied an **emergency security patch for the API flaw**, reported to related agencies and is analysing the cause. The agencies were not named in the email, and **the number of affected customers was not disclosed**.
- The exposed fields are **name, email and domain name**. Because Hosting.kr does not collect other personal information for domain owner/administrator change requests, **phone numbers, account numbers and passwords were not exposed**, the company said.
- Advice: watch for **impersonation emails** citing domain expiry, renewal payment or ownership confirmation; do not click unknown links or enter account details; **enable domain lock (Lock)**. Inquiries 1644-7378 (weekdays 09:00–18:00).

### Timeline

| Time (KST) | Event | Source |
| --- | --- | --- |
| 2026-12-13 18:03~23:40 | **SC First Bank** intrusion (5h 37m) — login-free admin service → mainframe withdrawal account inquiry | Donga Ilbo (12-21, Rep. Shin's office data) |
| 2026-12-14 | SC First Bank notices the incident → suspends service, blocks suspicious IPs | SC First Bank notice |
| 2026-12-17 | **Hosting.kr** detects external unauthorized access, leak estimated on the same day | Hosting.kr notice, NewsS |
| 2026-12-17 | SC First Bank publishes notice (236 customers, user numbers and deposit account numbers) | SC First Bank notice, Yonhap 13:42 |
| 2026-12-18 23:00 | **Hyundai Motor Securities** intrusion via mobile website "general customer service" (non-login lookup service) | Yonhap, Newsis |
| 2026-12-18 23:30 | Hyundai detects abnormal attempts, blocks IP, suspends service | Yonhap, Newsis |
| 2026-12-19 15:30 | Hyundai confirms the leak (19,225 clients, 11 fields) | Yonhap, ETNews |
| 2026-12-20 14:05 | Hyundai website under emergency maintenance (some non-login services restricted from 18:13) | ETNews, Newsway, hmsec.com |
| 2026-12-21 02:38Z (about 11:38) | Hosting.kr notice posted / 11:28 breach notification email sent | help.hosting.kr, NewsS |
| 2026-12-21 11:09·11:36 | Donga Ilbo exclusive on SC First Bank's admin page and unchecked mainframe call | Donga Ilbo |
| 2026-12-21 13:28·14:14 | Yonhap and Newsis report Hyundai Motor Securities' 19,225-client leak | Yonhap, Newsis |

## 2. What "non-login backdoor" means — vault and side door

- Think of the bank's or company's **core vault (core banking, customer database) locked tightly, while the side doors built for convenience — the non-login lookup service, the administrative page and the account change inquiry API — were left open without authentication.** No matter how thick the vault is, an open side door is a way in.
- Three common patterns appear across the three incidents:
  1. **Authentication omitted** — a lookup window that answers without login: Hyundai's "non-login lookup service", SC First Bank's "administrative service that requires no login", and Hosting.kr's "account change inquiry API".
  2. **Authorization missing** — no check of the requester and the target. For SC First Bank, the mainframe returned account data **"without checking who was asking"**, according to Donga Ilbo. Internal calls (web server → mainframe) were trusted merely because they came from inside.
  3. **No rate limit** — no speed limit on repeated lookups or calls in a short window. Hyundai described **"repeated abnormal access attempts in a short time"** (Newsis, iNews24) and Hosting.kr described an **"account change inquiry API called without authorization"** (NewsS).
- **Do not overstate**: the three patterns summarise common points from each company's notice and the 12-21 reports. What each company officially confirmed goes only as far as *which window was open without authentication*. The specific vulnerability type (authentication bypass, object reference check missing, session check missing, etc.), attack tools, attacker identity and internal investigation results were not disclosed (unconfirmed).

## 3. Confirmed exposure and what is not known

### ① Hyundai Motor Securities — 19,225 clients · 11 fields

| Item | Detail |
| --- | --- |
| Scope | **19,225 clients** (fields leaked differed per client) |
| Exposed fields | **User ID · account number · Korean name · English name · date of birth · mobile phone · home phone · home address · email · real-name verification number · account password (11)** |
| Encryption | Real-name verification numbers and account passwords were **encrypted** (the company says they cannot be decrypted) |
| Damage | No financial or secondary damage confirmed so far (company) |
| Unconfirmed | Internal details of the leak path (which parameters or requests were repeated and how), encryption strength (no independent confirmation), attacker identity and motive, internal investigation |

### ② SC First Bank — 236 customers · 2 fields

| Item | Detail |
| --- | --- |
| Scope | **236 customers** (official notice) |
| Exposed fields | **Internet banking user number · deposit account number (2)** |
| Transfer attempts | Transfer attempts on **two accounts** → all failed, no actual withdrawal (ETNews, SBS, Digital Daily, DealSite) |
| Official notice | "No misuse of the information or use in financial transactions has been confirmed so far" (12-17) |
| Unconfirmed | Basis for the 236 count (deduplication), number of lookups and responses, the admin page URL/screen and how it was found, details of authentication and segmentation controls between web server and mainframe, attacker identity, investigation and sanctions |

### ③ Hosting.kr — scope undisclosed · 3 fields

| Item | Detail |
| --- | --- |
| Exposed fields | **Name · email · domain name (3)** |
| Not exposed | **Phone number · account number · password** — Hosting.kr does not collect other personal data for domain owner/administrator change requests (company) |
| Suspected path | Attacker **called the account change inquiry API without authorization** and collected domain owner/administrator change applicant data from the response (notification email, NewsS) |
| Unconfirmed | **Number of affected customers (undisclosed)**, agencies reported to, further findings, attacker identity |

## 4. Company responses and customer actions

- **Hyundai Motor Securities**: blocked the IP, suspended the service, reported to the FSS and related agencies, reviewed other systems, opened a dedicated call center (02-6106-2725·2824), individual notices and leak-item lookup via MTS, **advised changing account passwords**, warned about impersonation calls/texts. The website has been under emergency maintenance since 12-20 14:05; urgent work via MTS until restored.
- **SC First Bank**: suspended the service, blocked suspicious IPs, applied new security policies, raised detection scenarios and monitoring to the highest level, reviewed the service and other systems, notified the 236 customers individually, contact center 1588-1599. Affected customers get **face authentication for mobile banking transfers** and **FDS registration** (ETNews 12-17 15:06). Warnings about smishing/phishing and unknown links.
- **Hosting.kr (Megazone)**: blocked the access path, **emergency security patch for the API flaw**, blocked the attacker IP, reported to related agencies, cause analysis, individual email notices (online 1:1 inquiry). Advice to **enable domain lock** and watch for impersonation emails; contact center 1644-7378. Note that Hosting.kr had announced on 12-02 that **two-factor authentication (2FA) becomes mandatory for all accounts from 12-03** ([notice](https://help.hosting.kr/hc/ko/articles/64738892069017--%EA%B3%B5%EC%A7%80-12%EC%9B%94-3%EC%9D%BC-%EA%B3%84%EC%A0%95-%EB%B3%B4%EC%95%88-%EA%B0%95%ED%99%94%EB%A5%BC-%EC%9C%84%ED%95%9C-2%EB%8B%A8%EA%B3%84-%EC%9D%B8%EC%A6%9D-2FA-%ED%95%84%EC%88%98-%EC%A0%81%EC%9A%A9-%EC%95%88%EB%82%B4)).

## 5. Practitioner view — trigger conditions and a 3-minute check

- In plain terms, the **trigger condition** is whether "**a window that returns internal lookup results without login or authorization checks** (non-login lookup, administrative page, inquiry API) was reachable from outside." Because the vulnerability type is undisclosed, the checks below are **a first-pass pattern check based on public facts, not a reproduction of the incident**.
- Three things to check first:
  1. **Inventory of non-login lookups and temporary admin pages** — lookup screens/APIs that answer without login, administrative pages built for work convenience that are reachable from outside. Put admin tools behind VPN, SSO or mTLS and remove unused pages and APIs. In nginx, check whether `location /admin`, `lookup`, `search` and `query` blocks have `auth_request`, `auth_basic`, `internal`, `deny` or an IP allowlist.
  2. **BOLA/IDOR object authorization + caller identity on internal calls** — when an object ID such as an account number or user number is changed, does the server compare the requester with the object owner? **Do not treat "the request came from inside" as authentication** — verify the caller (mTLS, signed token, least-privilege service account) on internal calls such as web server → mainframe.
  3. **Rate limit and minimal responses** — limit repeated lookups and calls in a short window (`limit_req`, `limit_conn`, API rate limits), return only required fields, mask sensitive ones, and alert on repeated calls or bulk lookups.
- Also check: error and debug responses for internal information, web root exposure of `.git`, `.env`, `.sql`, `.bak`, and access logs for abnormal volumes or hours of 200 responses on admin pages.

## 6. Read-only check script — `check_noauth_endpoints.sh`

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/93_kr_noauth_backdoor_trio_dec2026/check_noauth_endpoints.sh
bash check_noauth_endpoints.sh --self-test                 # 27 self-test checks
bash check_noauth_endpoints.sh --dir /etc/nginx --dir ./app --webroot /var/www
bash check_noauth_endpoints.sh --dir ./app --json          # machine-readable JSON
```

- **Read-only**: it does not modify files and sends nothing anywhere. It reads text files up to 512KB and prints at most 120 characters per matching line.
- **Checks**
  - `auth.nginx_basic_off` · `auth.satisfy_any` · `web.autoindex_on` — nginx auth settings and directory listing
  - `auth.nginx_location_no_auth` — admin, manage, internal, lookup, search, query or api `location` block without `auth_request`, `auth_basic`, `internal`, `deny` or an IP allowlist
  - `api.nginx_location_no_limit` — the same `location` block has no `limit_req`
  - `auth.sensitive_route_no_guard` — lookup, admin, manage, internal, search or query route with no auth guard within 30 lines above or below
  - `auth.public_marker_on_sensitive` — sensitive route marked explicitly public (`AllowAny`, `permitAll`, `@public`, `auth: false`)
  - `api.idor_request_id` — request values (`acct_no`, `account_no`, `user_no`, `member_id`, `seq`, `domain`, etc.) used directly as the lookup key
  - `api.bulk_account_fields` — one line returning several account or personal fields together (account number, name, date of birth, phone, email)
  - `data.select_star_account` · `data.select_person_columns` — `SELECT * FROM account/member/user/customer/domain`, SELECT listing personal-information columns
  - `web.debug_enabled` — debug mode
  - `web.dot_git_exposed` · `web.webroot_dump` — `.git`/`.svn`/`.hg`, `.sql`, `.bak`, `.zip`, `.env` under `--webroot`
- **Exit codes**: 0 = no WARN/FAIL, 1 = WARN/FAIL found, 2 = usage/runtime error.
- **Limits**: the vulnerability type is not public, so this script is a first-pass check for general traces of non-login lookup and admin windows. It does not perform dynamic testing (replaying requests) or penetration testing.

## 7. Sources

| Date (KST) | Outlet | Title / link |
| --- | --- | --- |
| 2026-12-21 13:28 | Yonhap | Hyundai Motor Securities also hacked… data of about 19,000 clients exposed — https://www.yna.co.kr/view/AKR20261221084700008 |
| 2026-12-21 14:14 | Newsis | Hacking at Hyundai Motor Securities… about 19,000 clients' data exposed (comprehensive) — https://www.newsis.com/view/NISX20261221_0003917610 |
| 2026-12-21 14:18 | ETNews | Hyundai Motor Securities hacked… 19,225 clients' data exposed — https://www.etnews.com/20261221000277 |
| 2026-12-21 15:05 | Edaily | Hyundai Motor Securities hacked, 19,225 clients' data exposed… including account information — https://www.edaily.co.kr/News/Read?newsId=02784726645680816 |
| 2026-12-21 15:45 | Newspim | Another securities hacking… 19,225 Hyundai Motor Securities clients' data exposed — https://www.newspim.com/news/view/20261221000967 |
| 2026-12-21 14:22 | KBS News | Hyundai Motor Securities: 19,225 clients' data exposed… "account numbers, addresses, phone numbers, etc." — https://news.kbs.co.kr/news/pc/view/view.do?ncd=8744191 |
| 2026-12-21 11:09·11:36 | Donga Ilbo (exclusive) | SC First Bank exposed a login-free admin page… and was hacked — https://www.donga.com/news/Economy/article/all/20261221/135236511/1 |
| 2026-12-17 | SC First Bank | Personal (credit) information breach notice — https://www.standardchartered.co.kr/url/lms/notice/privacy/privacy_noti.html |
| 2026-12-17 13:42 | Yonhap | SC First Bank also hacked… 236 customers' data exposed via internet banking service (comprehensive) — https://www.yna.co.kr/view/AKR20261217103251002 |
| 2026-12-17 14:14 | ETNews | SC First Bank: 236 customers' account numbers exposed in hack — https://www.etnews.com/20261217000318 |
| 2026-12-17 15:06 | ETNews | Woori Bank and SC First Bank also breached… all four major commercial banks hit — https://www.etnews.com/20261217000392 |
| 2026-12-17 | SBS News | SC First Bank also hacked… 236 customers' data exposed via internet banking service — https://news.sbs.co.kr/news/endPage.do?news_id=N1008897796 |
| 2026-12-17 13:40 | Digital Daily | SC First Bank: 236 customers' data exposed… transfer attempts also occurred — https://www.ddaily.co.kr/page/view/2026121713391443628 |
| 2026-12-21 | Hosting.kr (Megazone) | Notice: Personal information breach notice and apology — https://help.hosting.kr/hc/ko/articles/65611878527129--%EA%B3%B5%EC%A7%80-%EA%B0%9C%EC%9D%B8%EC%A0%95%EB%B3%B4-%EC%9C%A0%EC%B6%9C-%EC%82%AC%EC%8B%A4-%EC%95%88%EB%82%B4-%EB%B0%8F-%EC%82%AC%EA%B3%BC%EC%9D%98-%EB%A7%90%EC%94%80%EB%93%9C%EB%A6%BD%EB%8B%88%EB%8B%A4 |
| 2026-12-21 11:32 | NewsS (exclusive) | Hosting.kr data breach: names, emails, domain names taken — https://news-s.kr/articles/L261221113226033b |
| 2026-12-02 | Hosting.kr | Notice: Mandatory two-factor authentication (2FA) from December 3 — https://help.hosting.kr/hc/ko/articles/64738892069017--%EA%B3%B5%EC%A7%80-12%EC%9B%94-3%EC%9D%BC-%EA%B3%84%EC%A0%95-%EB%B3%B4%EC%95%88-%EA%B0%95%ED%99%94%EB%A5%BC-%EC%9C%84%ED%95%9C-2%EB%8B%A8%EA%B3%84-%EC%9D%B8%EC%A6%9D-2FA-%ED%95%84%EC%88%98-%EC%A0%81%EC%9A%A9-%EC%95%88%EB%82%B4 |
| 2026-12-21 19:11 | Hyundai Motor Securities website | [Hyundai Motor Securities] Website service temporarily suspended (under maintenance) — https://www.hmsec.com/ |

- Article, notice and notice-page screens were captured by opening them directly in a browser at 19:05–19:20 KST on 2026-12-21 (`shots/`). Hyundai Motor Securities' website showed only the maintenance notice at capture time.
- The 5h 37m duration, login-free administrative service and unchecked mainframe call for SC First Bank come from **Donga Ilbo's exclusive report (data the bank gave Rep. Shin Dong-wook's office)**. The bank's official notice did not disclose the incident times or internal structure.
- Hosting.kr's "account change inquiry API called without authorization" is **NewsS quoting the breach notification email**; the company's public notice does not name the API. The email said the data was collected "as estimated" (추정된다).
- Newspic Partners: the partner dashboard login was `NO_LOGIN` and the Kakao sign-in step showed a DKAPTCHA image challenge that did not clear after a 60-second wait (the challenge was not solved). A fresh session showed the same screen, so the official short link (`im.newspic.kr/...`) **could not be obtained**; no Newspic notice, Threads tail reply or DM link was included.

## 8. Confirmed · unconfirmed summary

- **Confirmed**: three Korean incidents disclosed on 2026-12-21 — Hyundai Motor Securities 19,225 clients, 11 fields (real-name verification number and account password encrypted; intrusion 12-18 23:00 → IP blocked 23:30 → leak confirmed 12-19 15:30; website under maintenance from 12-20 14:05) · SC First Bank 236 customers, internet banking user number and deposit account number (12-13 18:03~23:40, 5h 37m; login-free admin service → mainframe call without requester check; transfer attempts all failed; noticed 12-14; disclosed 12-17) · Hosting.kr name, email and domain name (access attempt noticed and leak estimated 12-17; account change inquiry API called without authorization; phone/account/password not exposed; notice and email 12-21). All three started at a lookup window answering without login or authorization checks.
- **Unconfirmed**: vulnerability type and attack tools, attacker identity and motive, internal investigation results, sanctions or prosecution; Hosting.kr victim count; basis for SC First Bank's 236 count and number of lookups and how the admin page was found; internal details of Hyundai's leak path and encryption strength (no independent confirmation beyond the company statement); circulation of the leaked data and secondary damage.

## 9. Files in this folder

| File | Description |
| --- | --- |
| `README.md` / `README_en.md` | Korean and English summaries |
| `check_noauth_endpoints.sh` | Read-only check for non-login lookup and admin windows (`--self-test` 27/27 · `--json`) |
| `slides/` | 7 card-news slides (1080×1350; slides 1 and 3 are MP4) + `threads_cover.png` |
| `caption.txt` | Instagram caption (499 characters, 5 hashtags) |
| `threads.txt` | Threads copy, 3 posts |
