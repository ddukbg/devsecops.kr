# Korea Federation of Banks — loan solicitor lookup system breached, personal data of about 59,000 loan solicitors exposed (2026-12-24)

[한국어](README.md) | [English](README_en.md)

On 2026-12-24, the **Korea Federation of Banks (KFB, 전국은행연합회)** said it had confirmed a personal data leak involving about **59,000 loan solicitors** after an external intrusion into its **loan solicitor lookup system**. KFB said that on **2026-12-21** an outside party accessed the loan solicitor lookup system in an abnormal way and that data was leaked, that its security monitoring detected abnormal signs early on **2026-12-22** and it became aware of the leak at about **02:31** that day, after which it blocked the IP address used in the attack. The leaked data included **resident registration numbers**, addresses, and for some solicitors, details from supporting documents submitted for registration review (such as a copy of an ID card). [^1] [^2] [^3]

> The leaked list is what the **lookup system itself was holding**. Names were not the only thing there: resident registration numbers, addresses and supporting-document details were all kept in one lookup system, and that system received abnormal access from outside. KFB has only said the intrusion route, the attacker and the method are "under investigation". [^1]

## At a glance

| Item | Detail |
| --- | --- |
| Incident | Personal data leak after an external intrusion into KFB's loan solicitor lookup system |
| Disclosed | **2026-12-24** (KFB notice · Yonhap 11:30 · News1 11:18 · Etoday 11:23) |
| Access date | **2026-12-21** — outside party accessed the loan solicitor lookup system in an abnormal way (KFB notice) |
| Detection / block | Early **2026-12-22** security monitoring detected abnormal signs → leak recognized at about **02:31** → the attacking IP was blocked |
| Affected | **About 59,000 loan solicitors** (individual sets of leaked fields differ) |
| Leaked fields | Name, **resident registration number**, mobile phone number, loan solicitor registration number, affiliated financial company and contract information, address. For some solicitors, details from registration-review supporting documents (ID card copy, etc.) |
| Secondary harm | None confirmed so far (KFB) |
| Route / cause | Abnormal access to the lookup system from outside. **Details and attacker not disclosed; under investigation** |
| Response | Attacking IP blocked, monitoring strengthened, system-wide vulnerabilities being checked and fixed. Reported to the Personal Information Protection Commission and other authorities; individual notices sent to loan solicitors |
| Checked at | 2026-12-24 12:15 KST (KFB notice text, Yonhap, News1, Etoday, MK English reviewed directly) |

## Timeline

- **2026-12-21** — An outside party accessed the loan solicitor lookup system in an abnormal way and loan solicitor information was leaked, KFB said. [^1]
- **Early 2026-12-22** — Security monitoring detected abnormal signs; KFB recognized the leak at about **02:31** that day. [^1] [^4]
- **Right after detection** — The IP address used in the attack was blocked, monitoring was strengthened, and system-wide vulnerabilities began to be checked and fixed. [^1]
- **2026-12-24** — KFB reported the leak to the Personal Information Protection Commission and other authorities, sent individual notices with the leaked fields to the affected solicitors, posted the notice on the integrated loan consultant lookup site and disclosed the incident. [^1] [^2] [^3]
- **2026-12-24 11:11–11:47** — Yonhap (11:11 first, 11:30 combined), News1 (11:18), Etoday (11:23), Sidae (11:21), MK English (11:20) and Yonhap English (11:47) reported the incident. [^2] [^5] [^4] [^6] [^7] [^8]

## Leaked fields

| Category | Fields |
| --- | --- |
| Confirmed leaked | Name, resident registration number, mobile phone number, loan solicitor registration number, affiliated financial company and contract information, address |
| Some solicitors only | Details in registration-review supporting documents (copy of ID card, etc.) |
| Field notices | Each solicitor's leaked fields differ; KFB sent individual notices of the fields that apply |
| Secondary harm | None confirmed so far |

- The KFB notice lists "성명, 주민등록번호, 휴대전화번호, 대출모집인 등록번호, 금융회사 소속·계약정보, 주소 / 등록심사 관련 증빙서류(신분증 사본 등)내 기재사항(일부 대출모집인에 한함)". [^1]
- The Yonhap combined report summarizes the leaked fields as "name, resident registration number, mobile phone number, loan solicitor registration number, contracting financial company, etc." [^2]
- Detailed fields can be checked on the integrated loan consultant lookup site (`www.loanconsultant.or.kr`). [^1]

## Why it happened (what is confirmed and what is not)

1. **The entrance was the loan solicitor lookup system, reachable from outside** — KFB said it concluded that an outside party "accessed the loan solicitor lookup system in an abnormal way and leaked loan solicitor information". How the party got in and who it was have not been disclosed; KFB says details are "under investigation". [^1]
2. **The lookup system held resident registration numbers, addresses and supporting-document details** — The leaked list went beyond contact details: resident registration numbers, addresses and, for some, details from registration-review documents such as ID card copies. When a lookup or workflow support system also holds sensitive identity data, one breached system immediately widens the damage. [^1] [^2] [^3]
3. **Blocking the IP is the first step; the remaining checks come after** — KFB's stated response is blocking the attacking IP, strengthening monitoring and checking and fixing system-wide vulnerabilities. After the IP block, sessions and tokens that may have been stolen, issued API keys, account permissions and abnormal bulk-lookup records all need to be reviewed. [^1]

Context: MK's English edition reported an earlier leak of more than **800,000** merchant records at Hyundai Card this month and **14,175** records of Woori Bank employees and partner-service applicants confirmed on 12-17, along with attacks on the Korea Exchange, the Korea Financial Investment Association, the Financial Security Institute and the Korea Securities Depository (per press reports). [^7]

> **Not confirmed**: intrusion route and method, attacker identity, whether the data is being sold or abused, exact headcount per field, the authentication and authorization setup of the lookup system at the time, and investigation or sanction results.

## Three practical checks

1. **Lookup APIs and portals: minimize responses and mask** — Check whether lookup results return raw resident registration numbers and addresses; send only masked values or replace them with tokens or internal identifiers. Functions that truly need the raw value should get separate permissions and audit logs. Put authentication, IP allowlists, rate limits (`limit_req`, etc.) and detection of bulk lookup or scanning on lookup paths. [^1]
2. **Check everything after blocking the abnormal IP** — An IP block is a starting point. Revoke stolen sessions and tokens, rotate API keys, review account permissions, and inspect abnormal bulk lookups and access logs. For documents that must be kept in original form, such as registration-review supporting documents, re-check retention limits and access controls. [^1]
3. **Guidance for loan solicitors and financial consumers** — Solicitors worried about identity theft can check accounts in their own name through the Korea Financial Telecommunications and Clearings Institute's **Account Info** (`www.payinfo.or.kr`) and check or restrict mobile phone registrations through **MSafer** (`www.msafer.or.kr`). If an ID card copy was leaked, they can report the loss and request a reissue at a community center and apply for a resident registration number change. Financial consumers should watch for impersonation demanding advance payment or loan repayment, or pushing an app install, and confirm a solicitor's affiliation through the financial company's official number. [^1] [^2] [^3]

## KFB notice on texts, calls and the helpline

- KFB says its **leak notice texts contain no URL or link, and it does not ask for passwords, verification codes or card numbers.** Do not respond to texts or calls of unclear origin, and do not press links in them. [^1]
- Leak status can be checked at any time on the **integrated loan consultant lookup site** (`www.loanconsultant.or.kr`) and the KFB website. [^1] [^3]
- **KFB loan solicitor data leak helpline: 02-3705-5021 (weekdays 09:00–18:00)** [^1] [^6]
- Chairman Park Jong-bok said: "I deeply apologize for the inconvenience and concern caused to loan solicitors and financial consumers" and "we will work closely with the relevant authorities to thoroughly establish how the incident happened and do everything possible to prevent a recurrence." [^2]

## Check script

`check_lookup_portal_security.sh` in this folder **changes nothing** and only reads text files under the paths you give it, looking for resident registration number patterns in logs and configs and for lookup paths without authentication or rate limits.

```bash
chmod +x check_lookup_portal_security.sh
./check_lookup_portal_security.sh                    # current directory
./check_lookup_portal_security.sh /srv/app /etc/nginx
./check_lookup_portal_security.sh --json
./check_lookup_portal_security.sh --self-test        # rule self-test (21/21)
```

Exit codes: `0` nothing found · `1` risk or warning found · `2` files could not be read · `3` usage error.

Rules:
- `RRN-IN-LOG` (risk) — Korean resident registration number pattern (`######-#######`) or a label such as `resident_number=`/`주민등록번호=` followed by digits in logs, CSV/TSV, SQL or dumps
- `REQUEST-LOG-PII` (risk) — nginx `log_format`/`access_log` etc. containing `$request_body`, `$args`, `$arg_`, `$http_authorization` or `$cookie_`
- `LOOKUP-PATH-PUBLIC` (risk) — nginx `location` or Apache `<Location>` lookup-style paths (`/lookup`, `/loan`, `/consultant`, `/search`, `/query`, `/member`, `/api/loan/...`) with no `auth_basic`, `auth_request`, `allow/deny`, `Require`, `return 403/404/444` or `internal`
- `LOOKUP-NO-RATELIMIT` (warning) — the same lookup path without `limit_req`, `limit_conn`, `ratelimit`, etc.
- `MASKING-OFF` (warning) — settings such as `masking.enabled=false`, `pii.mask=false`, `MASK_PII=off`
- `CORS-ANY` (warning) — `Access-Control-Allow-Origin: *`
- `DEBUG-ON` (warning) — `DEBUG=true`, `NODE_ENV=development`

> This script is a supplementary check. Actual action, reporting duties and internal standards follow your organization's security policy and applicable law.

## Confirmed and unconfirmed

**Confirmed** — abnormal external access to the loan solicitor lookup system on 12-21; detection of abnormal signs during security monitoring early on 12-22 and awareness of the leak at about 02:31; blocking of the attacking IP; strengthened monitoring and system-wide vulnerability checks; report to the Personal Information Protection Commission and other authorities; individual notices to loan solicitors; about 59,000 loan solicitors affected; leaked fields (name, resident registration number, mobile phone, registration number, financial company affiliation/contract information, address, some supporting-document details); no secondary harm confirmed; no URLs or links in notice texts and no requests for passwords; helpline 02-3705-5021.

**Unconfirmed** — intrusion route, method and attacker ("details under investigation"), whether the data is being abused or sold, exact headcount per field, the system's authentication and permission setup at the time, and investigation or sanction results. Newspic Partners was not checked for this task, so no official short link is included.

## Links

- KFB notice "대출모집인 개인정보 유출 사실 안내" — popup on the integrated loan consultant lookup site (2026-12-24): <https://www.loanconsultant.or.kr/loan_main.do>
- Yonhap combined (2026-12-24 11:30): <https://www.yna.co.kr/view/AKR20261224070551002>
- Yonhap first (2026-12-24 11:11): <https://www.yna.co.kr/view/AKR20261224070500002>
- News1 (2026-12-24 11:18): <https://www.news1.kr/finance/general-finance/6397778>
- Etoday (2026-12-24 11:23): <https://www.etoday.co.kr/news/view/2665066>
- Sidae (2026-12-24 11:21): <https://www.sidae.com/article/2026122411110037320>
- Weekly Hankook (2026-12-24 11:18): <https://weekly.hankooki.com/news/articleView.html?idxno=7200510>
- MK English (2026-12-24 11:20): <https://www.mk.co.kr/en/economy/12242066>
- Yonhap English (2026-12-24 11:47): <https://en.yna.co.kr/view/AEN20261224003200320>
- SBS English (2026-12-24 11:30): <https://news.sbs.co.kr/english/article.do?news_id=N1008908323>

[^1]: KFB notice "대출모집인 개인정보 유출 사실 안내", 2026-12-24, popup on the integrated loan consultant lookup site. <https://www.loanconsultant.or.kr/loan_main.do>
[^2]: Yonhap, "은행연합회 해킹에 5만9천명 정보 유출…주민번호 포함(종합)", 2026-12-24 11:30. <https://www.yna.co.kr/view/AKR20261224070551002>
[^3]: News1, "은행연합회 해킹에 대출모집인 5.9만명 정보 유출…주민번호 포함", 2026-12-24 11:18. <https://www.news1.kr/finance/general-finance/6397778>
[^4]: Etoday, "은행연합회, 대출모집인 5만9000여명 개인정보 유출", 2026-12-24 11:23. <https://www.etoday.co.kr/news/view/2665066>
[^5]: Sidae, "은행연합회 해킹…대출모집인 5만9000명 정보 유출", 2026-12-24 11:21. <https://www.sidae.com/article/2026122411110037320>
[^6]: Weekly Hankook, "은행연합회도 당했다…대출모집인 5만 9000명 개인정보 유출", 2026-12-24 11:18. <https://weekly.hankooki.com/news/articleView.html?idxno=7200510>
[^7]: MK English, "Korea Federation of Banks Breach Exposes Data of More Than 59,000 Loan Solicitors", 2026-12-24 11:20. <https://www.mk.co.kr/en/economy/12242066>
[^8]: Yonhap English, "Personal info of nearly 60,000 loan brokers leaked", 2026-12-24 11:47. <https://en.yna.co.kr/view/AEN20261224003200320>
