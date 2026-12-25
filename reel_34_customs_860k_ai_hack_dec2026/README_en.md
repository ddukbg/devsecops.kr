# Korea Customs Service traveler declaration web hack — data of about 860,000 people estimated exposed (2026-12-25)

[한국어](README.md) | [English](README_en.md)

On 2026-12-25, the **Korea Customs Service** said it confirmed on **December 22** an **abnormal access judged to be an AI-assisted hack** on the **traveler personal-effects customs declaration website** and immediately applied emergency blocking and other security measures. The press release, as quoted in Korean press, said "approximately **860,000** people's information is estimated to have been exposed so far." The data estimated exposed: **name, date of birth, first three digits of the passport number, some customs declaration details, number of accompanying family members, and crew status**. [^1] [^2] [^3]

> The **last six digits of the nine-digit passport number were masked** (Hankyoreh), and the first three digits were exposed together with name, date of birth and declaration details. On 12-24 the Service held an emergency countermeasures meeting, announced a precise analysis of the attack and cause, **requested a joint system inspection by the National Intelligence Service and KISA**, and said it will send a **breach notice to every data subject suspected of exposure**. [^3]

## At a glance

| Item | Detail |
| --- | --- |
| Incident | Data exposure estimated from a hack of the Korea Customs Service traveler customs declaration web |
| Public release | **2026-12-25 14:43–14:56** Korean press (Yonhap flash 14:43 · full 14:54 · Hankyoreh 14:59 · MBN 14:54 · MK English 14:47) |
| Detection & block | **2026-12-22** abnormal access judged to be an AI-assisted hack confirmed → immediate emergency block and security measures (Korea Customs Service) |
| Estimated scale | Information of about **860,000 people** estimated exposed so far; exact scale and circumstances under investigation |
| Estimated exposed fields | Name, date of birth, **first three digits of passport number** (last six masked), some declaration details, number of accompanying family, crew status |
| Follow-up | 12-24 emergency meeting, analysis of attack and cause, joint inspection requested from NIS and KISA, breach notice to all possibly exposed data subjects |
| Unconfirmed | Final number of victims, AI techniques/tools used, initial intrusion path and attacker, secondary harm, abuse or sale of data |
| Verification time | 2026-12-25 15:10 KST (Yonhap · Hankyoreh articles read directly in the browser) |

## Timeline

- **2026-12-22** — The Service confirmed abnormal access judged to be an AI-assisted hack on the traveler customs declaration web and immediately applied emergency blocking and other security measures. [^1] [^2]
- **2026-12-24** — The Service held an emergency countermeasures meeting to review the response and additional damage-prevention measures, said it would analyze the hack and cause in detail, and decided to request a joint system inspection from the National Intelligence Service and the Korea Internet & Security Agency (KISA). [^3]
- **2026-12-25 14:43–14:56** — Yonhap flash (14:43) · full (14:54), MK English (14:47), SBS Biz (14:46), MBN (14:54), Hankyoreh (14:59 update), TokenPost (14:56) reported. The Service said the exact scale and circumstances are under investigation, that it will send a breach notice to every possibly exposed data subject, and apologized for causing public concern. [^2] [^3]

## Estimated exposed fields

| Category | Fields |
| --- | --- |
| Estimated exposed | Name, date of birth, first three digits of passport number, some customs declaration details, number of accompanying family members, crew status |
| Passport number | Only the first three of nine digits; the **last six were masked** (Hankyoreh) |
| Scale | About 860,000 people estimated — final count under investigation |

- The Service, as quoted by Yonhap, said "approximately 860,000 people's information is estimated exposed so far." [^2]
- Yonhap listed "some customs declaration details, number of accompanying family members, crew status" among the estimated exposed fields. [^2]
- The Service said it will send a breach notice to every data subject suspected of exposure. [^3]

## Why it matters (confirmed vs unconfirmed)

1. **Abnormal access judged to be an AI-assisted hack** — What the Service officially said goes only as far as "abnormal access judged to be an AI-assisted hack." Which model or tool was used and how, and the initial intrusion path, have not been disclosed and are under investigation. [^1] [^2]
2. **First three passport digits are weak alone, but stronger combined** — The last six of the nine passport digits were masked. Still, name, date of birth, some declaration details, number of accompanying family and crew status are the kind of details used to build trust in impersonation calls and texts. Three digits alone do not immediately allow passport reissue or account takeover, but secondary harm and abuse have not been confirmed. [^2] [^3]
3. **AI automation changes the baseline for public-facing web defenses** — Mass lookup and probing can run faster than a person can review abnormal requests. Public declaration and lookup paths should have authentication/authorisation, rate limits, bot protection, anomaly detection and alerting, and minimal, masked responses as the baseline; after a block, sessions, permissions and logs should be reviewed end to end. [^1] [^3]

> **Still unconfirmed**: final victim count, AI techniques/tools/models, initial intrusion path, attacker identity, abuse/sale/secondary harm of leaked data, actual exposure per field, results of the NIS/KISA joint inspection, the Service's press-release post on its board (latest item at 15:10 was No. 6703 from 12-23).

## Three checks for travelers and practitioners

1. **Travelers: watch for Korea Customs Service / customs impersonation** — The Service does not ask for link clicks or app installs for refunds or unpaid duties. Do not tap links in suspicious texts; verify by calling **125 without an area code** (Korea Customs Service call centre). [^5] [^6]
2. **Block phishing that uses name, birth date or passport fragments** — Texts or calls quoting fragments of your data should be treated as impersonation. Do not click links, install remote-control apps, or provide passwords or verification codes. [^5] [^6]
3. **Practitioners: defend public web against mass lookup and bots** — Put authentication/authorisation and rate limits (`limit_req`, `limit_conn`), bot controls (CAPTCHA, WAF, `user_agent` rules) and abnormal-lookup detection/alerting on public declaration and lookup paths. Return only needed fields and mask or tokenise passport and resident registration numbers. Keep request bodies and auth headers out of access logs and limit retention. [^1]

## Korea Customs Service guidance

- Korea Customs Service call centre: **125 without an area code** (from abroad 82-2-3438-5199, weekdays 09:00–18:00). [^7]
- The Service does not request URL clicks or app installs for unpaid duty notices. If you suspect impersonation, verify with 125 or report to the police (112). [^5] [^6]
- The Service said it will send a breach notice to every data subject suspected of exposure. [^3]

## Check script

`check_web_bot_rate_limit.sh` in this folder is **read-only**: it scans text files under the given paths for rate-limit and bot-control settings on public declaration/customs paths and for passport and resident registration number patterns in logs and settings.

```bash
chmod +x check_web_bot_rate_limit.sh
./check_web_bot_rate_limit.sh                    # current directory
./check_web_bot_rate_limit.sh /srv/app /etc/nginx
./check_web_bot_rate_limit.sh --json
./check_web_bot_rate_limit.sh --self-test        # rule self-test (27/27)
```

Exit codes: `0` no findings · `1` risk or warning found · `2` unreadable file · `3` usage error.

Rules:
- `RRN-IN-LOG` (risk) — resident registration number pattern (`######-#######`) or label + digits in logs, CSV/TSV, SQL or dumps
- `PASSPORT-IN-LOG` (risk) — passport number pattern (`M12345678`) or label + digits in logs or exports
- `REQUEST-LOG-PII` (risk) — `$request_body`, `$args`, `$arg_`, `$http_authorization`, `$cookie_` in nginx `log_format` / `access_log`
- `DECLARE-NO-RATELIMIT` (warning) — declaration/customs path (`/declare`, `/declaration`, `/traveler`, `/passenger`, `/baggage`, `/customs`, `/clearance`, …) without `limit_req` / `limit_conn` / `ratelimit`
- `DECLARE-NO-BOTRULE` (warning) — same path without `bot`, `captcha`, `challenge`, `turnstile`, `waf`, `modsecurity`, `user_agent` rules
- `MASKING-OFF` (warning) — `masking.enabled=false`, `pii.mask=false`, `passport_mask=false`, `MASK_PII=off`
- `CORS-ANY` (warning) — `Access-Control-Allow-Origin: *`
- `DEBUG-ON` (warning) — `DEBUG=true`, `NODE_ENV=development`

> This script is an aid. Actual remediation, reporting duties and internal criteria follow your organisation's security policy and applicable law.

## Confirmed vs unconfirmed

**Confirmed** — 12-22 abnormal access judged to be an AI-assisted hack on the traveler customs declaration web confirmed and immediately blocked; 12-24 emergency meeting, detailed analysis of the hack, joint inspection requested from NIS and KISA; breach notice to all possibly exposed data subjects planned; Service apology; about 860,000 people estimated exposed; estimated fields (name, date of birth, first three passport digits, some declaration details, accompanying family count, crew status); last six passport digits masked; exact scale and circumstances under investigation; call centre 125.

**Unconfirmed** — final victim count, AI techniques/tools/models, initial intrusion path and attacker, abuse/sale/secondary harm, actual exposure per field, the press-release post on the Service board, results of the joint inspection or sanctions. Newspic Partners returned `login?ref=NO_LOGIN`, so there is no official short link attached.

## Links

- Yonhap flash (2026-12-25 14:43): <https://www.yna.co.kr/view/AKR20261225038000002>
- Yonhap full (2026-12-25 14:54): <https://www.yna.co.kr/view/AKR20261225038051002>
- Hankyoreh (2026-12-25 14:59 update): <https://www.hani.co.kr/arti/economy/economy_general/1293689.html>
- MBN (2026-12-25 14:54): <https://www.mbn.co.kr/news/society/5238279>
- MK English (2026-12-25 14:47): <https://www.mk.co.kr/en/society/12242824>
- SBS Biz (2026-12-25 14:46): <https://biz.sbs.co.kr/article/20000355045>
- TokenPost (2026-12-25 14:56): <https://www.tokenpost.com/news/technology/82182>
- Korea Customs Service press releases: <http://customs.go.kr/kcs/na/ntt/selectNttList.do?bbsId=1362&mi=2891>
- Korea Customs Service call centre: <https://www.customs.go.kr/call/main.do>

[^1]: Yonhap, "관세청 여행자 세관신고 웹 해킹…86만명 개인정보 유출 추정", 2026-12-25 14:54 (quoting the Service's 25 December press release). <https://www.yna.co.kr/view/AKR20261225038051002>
[^2]: Yonhap flash, "[속보] 관세청 "여행자 세관신고 웹 AI해킹…86만명 정보 유출 추정"", 2026-12-25 14:43. <https://www.yna.co.kr/view/AKR20261225038000002>
[^3]: Hankyoreh, "관세청 "세관신고 웹 AI 해킹…86만명 개인정보 노출 추정"", 2026-12-25 14:59 update. <https://www.hani.co.kr/arti/economy/economy_general/1293689.html>
[^4]: Maeil Business English, "[Breaking] Korea Customs Service: "AI Hacking of Travelers' Customs Declaration Website ... Information on 860,000 People Estimated to Have Been Leaked"", 2026-12-25 14:47. <https://www.mk.co.kr/en/society/12242824>
[^5]: Korea Policy Briefing (Korea Customs Service), "관세청 사칭 사기에 금전피해 입지 마세요!", 2024-04-29. <https://www.korea.kr/multi/visualNewsView.do?newsId=148928386>
[^6]: Yonhap, "관세청·세관 사칭해 앱 설치 유도…보이스피싱 주의하세요", 2023-06-29. <https://www.yna.co.kr/view/AKR20230629077200002>
[^7]: Korea Customs Service call centre (125, weekdays 09:00–18:00). <https://www.customs.go.kr/call/main.do>
