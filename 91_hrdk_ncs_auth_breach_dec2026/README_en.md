# HRD Korea NCS and Job Competency Bank — personal data of 80,839 users exposed through access without authentication (2026-12-20)

[한국어](README.md) | [English](README_en.md)

The Human Resources Development Service of Korea (HRD Korea) said on 2026-12-20, in a notice on its website and in press reports, that **an outside party accessed the National Competency Standards (NCS) and Job Competency Bank websites without going through the normal authentication procedure, exposing personal data of 80,839 users**. HRD Korea identified signs of outside abnormal access at **around 09:42 KST on Friday 2026-12-18**, immediately blocked the attacker's IP address and the abnormal access path, and **two days later, on 12-20**, notified every affected user individually by text message and email and posted a notice and an apology on both websites.

> Bottom line: **someone got to the bedroom drawer (member data) without passing the gatekeeper at the front door (login and authentication).** What HRD Korea confirmed goes only as far as "access without going through the normal authentication procedure" (its notice says "external abnormal access"); which vulnerability let the party skip authentication, and who was behind it, had not been disclosed as of 2026-12-21 (unconfirmed).

## At a glance

| Item | Details |
| --- | --- |
| Published | 2026-12-20 (HRD Korea website notice and press reports). Yonhap 21:13 · News1 21:36 · Donga Ilbo (12-21 04:30) · YTN (12-21 00:16) · Kuki News (12-21 05:15) · JIBS (12-21), cross-checked |
| Access detected | **Around 09:42 KST, Friday 2026-12-18** — HRD Korea notice: "signs of an attempt to access personal data of NCS and Job Competency Bank users through external abnormal access" |
| Leak confirmed, notice | **2026-12-20** — individual text and email notices to every affected user; notice and apology posted on both websites |
| Affected | **80,839 users** (figure confirmed so far) |
| Exposed fields | **User ID, name, gender, date of birth, email, address, telephone number, mobile phone number, job title — 9 fields**, **3 to 9 per user** |
| Not exposed | **Sensitive information (under the Personal Information Protection Act) and unique identifiers such as resident registration numbers.** Password was not among the 9 exposed fields |
| Services | NCS — national standards for job competencies and training material. Job Competency Bank — lookup of qualifications, education, training and work history, and issuance of a Job Competency Certificate |
| Response | Attacker IP and abnormal access path blocked immediately · investigation with relevant authorities · individual notices to all affected users · **emergency response headquarters** set up · additional damage being checked with the Ministry of Employment and Labor and others |
| Previous day | **On 2026-12-17 at around 19:50 KST**, KHNP (Korea Hydro & Nuclear Power) also had data of 16,993 current and former employees viewed through an authentication flaw on its internet-facing e-procurement site (JIBS, [post 89 material](../89_khnp_extranet_auth_breach_dec2026/README_en.md)) |
| Background | In June–July 2023, Worknet run by the Korea Employment Information Service under the Ministry of Employment and Labor exposed about 236,000 users' data and was fined 8.4 million won in January the next year (Newsis). From January to October 2026, the Personal Information Protection Commission received 1,019 breach reports (2.3 times the full-year 2025 figure of 447), 271 from the public sector and 748 from the private sector (JIBS) |
| Unconfirmed | Vulnerability type and bypass technique, attacker identity and motive, how long the exposure continued, whether the data is circulating or causes secondary harm, additional damage, the timing of the report to and investigation or sanctions by the Personal Information Protection Commission |
| Check script | Read-only `check_auth_boundary.sh` (`--self-test` **23/23**, `--json`, exit 0/1/2) |

## 1. What happened

- At **around 09:42 KST on Friday 2026-12-18**, HRD Korea identified signs of external abnormal access attempting to reach customer personal data on the NCS and Job Competency Bank websites, and **immediately blocked the internet address (IP) and the abnormal path** (HRD Korea notice, Yonhap).
- Citing HRD Korea's announcement on 12-20, the press reported that an outside party **tried to access customer personal data without going through the normal authentication procedure** (Yonhap, News1, YTN, Kuki News, Donga Ilbo, JIBS). The official notice's wording is "external abnormal access". YTN gave the time as "around 9 a.m. on the 18th"; Yonhap, News1 and Kuki News gave "09:42".
- After investigating the circumstances and scope with relevant authorities, HRD Korea confirmed that some users' personal data had leaked. On **2026-12-20**, in line with the Personal Information Protection Act, it **notified every affected user individually by text message and email**, and posted on both websites a notice (how the leak happened, which fields, how to prevent harm, where to report damage and ask questions) and an apology.
- The agency set up an **emergency response headquarters** and said it is checking the detailed circumstances and any additional damage with the Ministry of Employment and Labor and other authorities, and will analyze the cause, review its personal data protection and information security management systems across the board, and draw up measures to prevent recurrence.
- President Lee Byung-hoon said, "I sincerely apologize for failing to protect our customers' valuable personal information", and that the agency will do its utmost to minimise customer harm and strengthen its personal data protection and information security management systems so that a similar incident does not happen again (Yonhap). The apology on the website is signed **December 20, 2026 — Lee Byung-hoon, President of HRD Korea, and all staff**.

### Timeline

| Time (KST) | Event | Source |
| --- | --- | --- |
| 2026-12-17 19:50 | **KHNP** confirms that an authentication flaw on its internet-facing Qualified Supplier Management System (e-procurement) let data of 16,993 current and former employees be viewed (separate incident) | JIBS (12-21), post 89 material |
| 2026-12-18 09:42 | **HRD Korea** identifies external abnormal access (access without normal authentication) to the NCS and Job Competency Bank websites → blocks attacker IP and abnormal path | HRD Korea notice, Yonhap |
| 2026-12-20 | Leak confirmed (80,839 users, 9 fields), individual text and email notices to all affected users, notice and apology posted, emergency response headquarters set up | HRD Korea notice, News1 |
| Ongoing | Checking circumstances and additional damage with the Ministry of Employment and Labor and others; cause analysis and prevention measures | Yonhap, News1 |

- **Relation to the KHNP incident**: JIBS reported that "the day before, on 12-18, HRD Korea's NCS and Job Competency Bank websites were attacked" and that about **98,000** people's data leaked across the two agencies. Whether the same attacker was behind both incidents has not been disclosed (unconfirmed).

## 2. What "access without authentication" means — the gate and the bedroom drawer

- Think of it this way: **the bedroom drawer (member data) was opened from outside without passing the gatekeeper at the front door (login and authentication).** Having a front door did not matter if the path around the front door was left open.
- But **we should not read more into it than HRD Korea said.** Its notice says only "signs of an attempt to access … through external abnormal access". The specific type of vulnerability (an authentication bypass, a missing object-reference check, a missing session check, etc.), the bypass technique and the attacker's identity have not been disclosed (unconfirmed).
- The Job Competency Bank is the service where individuals look up qualifications, education, training history and work history in one place and get a **Job Competency Certificate** proving them (Newsis, Hankook Ilbo); the NCS site shows the competencies required for each job and related training material (Newsis). Both are used for job seeking, so concerns were raised about secondary harm to job seekers and others.
- HRD Korea said "the total number of affected users confirmed so far is 80,839", and has not published per-service figures or the list of individuals.

### Confirmed and unconfirmed

| Category | Details |
| --- | --- |
| Confirmed | External abnormal access detected 12-18 09:42 → leak confirmed 12-20, 80,839 users, 9 fields (3 to 9 per user), sensitive information and unique identifiers not exposed, attacker IP and abnormal path blocked, individual notices to all affected users, emergency response headquarters, president's apology |
| Unconfirmed | Vulnerability type and bypass technique, attacker identity and motive, when the exposure began and how long it lasted, whether the data is circulating or causes secondary harm, additional damage, timing of the report to and investigation or sanctions by the Personal Information Protection Commission, police investigation or complaint |

## 3. Scope — what was exposed and what was not

| Category | Details |
| --- | --- |
| Exposed | **80,839 users** — **user ID, name, gender, date of birth, email, address, telephone number, mobile phone number, job title (9 fields)**, **3 to 9 per user** |
| Not exposed | **Sensitive information** (under the Personal Information Protection Act: beliefs, membership of a trade union or political party, political views, health, sexual life, etc.) · **unique identifiers such as resident registration numbers** |
| Password | **Password is not among the 9 exposed fields.** HRD Korea nevertheless advised users who use the same ID and password on other websites to change that password as a precaution |

### What HRD Korea's notice asked users to do

1. If you use the same ID and password on other websites, change the password as a precaution.
2. Do not respond to phone calls, texts or emails that impersonate HRD Korea or ask for personal data.
3. Do not visit URLs from unknown sources or provide personal data through them.

- Concerns were raised that a combination of name, date of birth, address and mobile number can be used for calls impersonating public agencies or certificate issuers (reports cited by 포쓰저널, etc.).

## 4. HRD Korea's response in brief

- Blocked the **internet address (IP) and abnormal path** immediately after detecting the signs (HRD Korea notice).
- Investigated circumstances and scope with relevant authorities and set up an **emergency response headquarters** (Yonhap, News1).
- On 2026-12-20, **notified every affected user individually by text message and email under the Personal Information Protection Act** and posted a **notice and apology** on both websites (Yonhap).
- Checking the detailed circumstances and additional damage; plans to analyze the cause, review personal data protection and information security management systems, and draw up prevention measures (News1, Yonhap).
- **Unconfirmed**: timing of the report to and investigation or sanctions by the Personal Information Protection Commission; police investigation or complaint.

## 5. Practitioner view — trigger conditions and a 3-minute check

- The **trigger condition** in the words released so far is whether a **path to member data without login and authentication** (or a request forged to look authenticated) was open. Because the vulnerability type is undisclosed, the checks below are a **first-pass pattern review based on public facts, not a reproduction of the incident**.
- Three things to look at first:
  1. **Lookup paths open without authentication** — does a profile or member-info page or API respond without login? For nginx, start with `auth_basic off`, `satisfy any`, `auth_request off`, and `location /member/` or `/mypage/` blocks without an auth guard.
  2. **Can a changed request value return someone else's data?** — APIs that take a member number or ID (`user_no`, `member_id`, `seq`, etc.) and query without matching the session user (object-level authorization).
  3. **Does the response return personal data fields all at once?** — name, date of birth, address, phone, email in one screen or response. Return only what is needed, and separate sensitive information and unique identifiers.
- Steps any organisation can take from HRD Korea's case now: tell users to change passwords reused on other services, and warn them about calls, texts and emails impersonating the agency.

## 6. Read-only check script — `check_auth_boundary.sh`

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/91_hrdk_ncs_auth_breach_dec2026/check_auth_boundary.sh
bash check_auth_boundary.sh --self-test                 # 23 self-test cases
bash check_auth_boundary.sh --dir /etc/nginx --dir ./app --webroot /var/www
bash check_auth_boundary.sh --dir ./app --json          # machine-readable JSON
```

- **Read-only**: it changes no file and sends nothing anywhere. It reads text files up to 512 KB and prints matched lines up to 120 characters.
- **Checks**
  - `auth.nginx_basic_off` · `auth.satisfy_any` · `web.autoindex_on` — nginx auth settings and directory listing
  - `auth.nginx_location_no_auth` — member, mypage or account `location` block without `auth_request`, `auth_basic`, `internal` or `deny`
  - `auth.route_no_guard` — member route with a path parameter and no auth guard within 25 lines
  - `auth.idor_request_id` — request value (`user_no`, `member_id`, `seq`, etc.) used directly as a lookup key
  - `data.bulk_person_fields` — name, date of birth, address, phone and similar fields returned together on one line
  - `data.select_star_member` · `data.select_person_columns` — `SELECT * FROM member/user`, SELECT listing personal data columns
  - `web.debug_enabled` — debug mode
  - `web.dot_git_exposed` · `web.webroot_dump` — `.git`/`.svn`/`.hg`, `.sql`, `.bak`, `.zip`, `.env` under `--webroot`
- **Exit codes**: 0 = no WARN/FAIL, 1 = WARN/FAIL found, 2 = usage or execution error.
- **Limits**: the vulnerability of the incident is undisclosed, so the script is a first-pass look at general traces around the authentication boundary; it performs no dynamic testing or penetration testing.

## 7. Sources

| Date (KST) | Outlet | Title / link |
| --- | --- | --- |
| 2026-12-20 | NCS National Competency Standards notice board | [Notice] Personal data breach notice — https://www.ncs.go.kr/th07/bbs_ntc_view.do?ntcSeq=20261220210559661 · [Notice] Apology over the personal data breach from cyber intrusion · list https://www.ncs.go.kr/th07/bbs_ntc_list.do |
| 2026-12-20 21:13 | Yonhap | 산업인력공단서 8만839명 개인정보 유출…주소·전화번호 등 — https://www.yna.co.kr/view/AKR20261220054800530 |
| 2026-12-20 21:36 | News1 | 산업인력공단, NCS·직무능력은행 누리집 8만839명 개인정보 유출 — https://www.news1.kr/economy/employment-labor/6392972 |
| 2026-12-20 21:31 | Newsis | 산업인력공단 8만여명 정보유출…이름·생년월일·주소 등 9개 항목 — https://www.newsis.com/view/NISX20261220_0003916608 |
| 2026-12-21 04:30 | Donga Ilbo | 한수원 해킹… 직원 1만7000명 정보 유출 (subhead "산업인력공단도 8만명 정보 털려") — https://www.donga.com/news/article/all/20261220/135235253/1 |
| 2026-12-21 00:16 | YTN | 산업인력공단에서 8만 명 개인정보 유출...주소·핸드폰번호 등 — https://www.ytn.co.kr/_ln/0103_202612210016380217 |
| 2026-12-21 05:15 | Kuki News | 한국산업인력공단서 8만839명 개인정보 유출…이름·전화번호 등 9개 항목 — https://www.kukinews.com/article/view/kuk202612210007 |
| 2026-12-21 | JIBS | 한수원 이어 산업인력공단도 뚫렸다...공공기관 보안 '구멍 숭숭' — https://www.jibs.co.kr/news/articles/articlesDetail/68917 |

- The article screens and HRD Korea notice screens were captured in a browser on 2026-12-21 between 09:10 and 09:30 KST (`shots/`).
- Newsis and Kuki News for the 2023 Worknet case (about 236,000 users, 8.4 million won fine the following January), and JIBS for the Personal Information Protection Commission statistics (1,019 reports Jan–Oct, 2.3 times the 447 of the previous full year; 271 public, 748 private), are per each article's body.

## 8. Confirmed / unconfirmed summary

- **Confirmed**: external abnormal access detected around 2026-12-18 09:42 → leak confirmed and individual notices on 12-20 · **80,839 users** · **9 fields (3 to 9 per user)** · sensitive information and unique identifiers not exposed · attacker IP and abnormal path blocked · emergency response headquarters · president's apology · KHNP incident the day before (16,993 employees).
- **Unconfirmed**: vulnerability type and bypass technique, attacker identity and motive, exposure period, whether the data is circulating or causes secondary harm, additional damage, timing of the report to and investigation or sanctions by the Personal Information Protection Commission, police investigation or complaint.

## 9. Files in this folder

| File | Description |
| --- | --- |
| `README.md` / `README_en.md` | Korean and English write-ups |
| `check_auth_boundary.sh` | Read-only auth-boundary check (`--self-test` 23/23 · `--json`) |
| `slides/` | 7 carousel slides (1080×1350, slides 1 and 4 are MP4) + `threads_cover.png` |
| `caption.txt` | Instagram caption (470 characters, 5 hashtags) |
| `threads.txt` | Threads copy, 3 parts |
