# KHNP extranet procurement site auth vulnerability — personal data of 16,993 current and former employees exposed (2026-12-20)

[한국어](README.md) | [English](README_en.md)

Korea Hydro & Nuclear Power (KHNP) said on 2026-12-20, in an employee notice and press reports, that an outside attacker abused an **authentication vulnerability on a web page of the Qualified Supplier Management System (electronic procurement) on its internet network** to view personal data of **16,993 current and former employees** (about 17,000). The exposure happened on **2026-12-12 at around 08:43 KST**, and KHNP confirmed it on **2026-12-17 at around 19:50 KST, during an emergency security inspection requested by the government** — five days later. The nuclear plant control networks are air-gapped from the internet and internal business networks, so plant operations and safety were unaffected and a secondary intrusion was ruled out, according to KHNP.

> Bottom line: **The control networks were protected by physical separation, but one authentication vulnerability on the internet-facing procurement site exposed the names, employee numbers, departments and old extension numbers of 16,993 employees.** The specific type of authentication flaw and the identity of the attacker had not been disclosed as of 2026-12-20 (unconfirmed).

## At a glance

| Item | Details |
| --- | --- |
| Published | 2026-12-20. Yonhap 17:20 / 19:41 (combined) · Newsis 17:56 · ETNews 19:05 · Nocut News 19:46, cross-checked |
| Incident | **2026-12-12 around 08:43 KST** — an outside attacker viewed staff data through a page on the internet-facing Qualified Supplier Management System (e-procurement) that had an authentication vulnerability |
| Detection | **2026-12-17 around 19:50 KST**, during a government-requested emergency security inspection — **5 days 11 hours (about 131 hours)** after the exposure |
| Notice | 2026-12-20 employee notice and press reports |
| Exposed | **16,993 current and former employees** — name, employee number, department, old extension number, etc. |
| Not exposed | Partner company data, resident registration numbers, addresses, key nuclear plant technical information |
| Network | Internet network, internal business network and plant control network are **physically separated**. The affected system was on the internet network; the control network is closed (air-gapped) |
| Response | Blocked attacking IP (range), suspended the related service, reported to authorities, filed the personal data breach report and notified affected employees individually **within the legal 72-hour deadline**, review of all external services, AI-based security checks under way |
| System | Qualified Supplier Management System — the internet-based system where vendors seeking to supply goods or bid for services register their supplier qualification (Nocut News) |
| Background | In December 2014 a KHNP hack also leaked personal data of 10,799 employees and published nuclear plant documents. On 2015-03-17 the government joint investigation team concluded North Korea was behind it (Nocut News, Yonhap) |
| Check script | Read-only `check_extranet_auth_boundary.sh` (`--self-test` **22/22**, `--json`, exit 0/1/2) |

## 1. What happened

- On 2026-12-20 KHNP posted a notice to employees about the personal data exposure (Newsis) and the case was reported in the media the same day.
- **The exposure occurred on 2026-12-12 around 08:43 KST** (Yonhap, Newsis, ETNews). Nocut News said "around 08:40 on the 12th", a three-minute difference in wording; all reports agree it happened on the morning of the same day.
- The attacker **viewed staff information through a page with an authentication vulnerability on the internet-facing Qualified Supplier Management System (e-procurement)**. KHNP said "the outside intruder is understood to have used the authentication vulnerability in the system to view staff information" (Newsis).
- **KHNP confirmed it on 2026-12-17 around 19:50 KST.** Yonhap's combined report said "during a government-requested emergency security inspection, it was confirmed that a hacker had viewed staff information through the part of the e-procurement web page system with an authentication vulnerability." Reports highlighted both that this was **found in a government-requested emergency inspection, not by internal detection**, and that **five days (5 days 11 hours, about 131 hours)** passed between the incident and detection.
- The exposed data covers **16,993 current and former employees**: **name, employee number, department, old extension number**, etc. ETNews and Newsis give 16,993; Yonhap and Nocut News say "about 17,000".
- The Qualified Supplier Management System is the **internet-based system where vendors seeking to supply goods or bid for services register their supplier qualification** (Nocut News). It is an external-facing procurement window that also held current and former employee data.

### Timeline

| Time (KST) | Event | Source |
| --- | --- | --- |
| 2026-12-12 08:43 | Outside attacker views staff data via the authentication-vulnerable page of the internet-facing e-procurement site | Yonhap, Newsis, ETNews |
| 2026-12-17 19:50 | Exposure confirmed during a government-requested emergency security inspection | Yonhap (combined), Newsis, ETNews |
| 2026-12-20 | Employee notice and press reports. Attacking IP blocked, service suspended, authorities notified, report and individual notices filed within 72 hours | ETNews, Newsis |
| Ongoing | Additional damage and system vulnerability review, full review of external internet services, AI-based security checks | Newsis, ETNews |

## 2. Why physical separation did not stop it — what it blocked and what it did not

- KHNP runs its **internet network, internal business network and plant control network physically separated**. In particular the control network that manages the operation and safety of nuclear plants nationwide is a **closed network** with no outside connection.
- KHNP told Yonhap: "The affected system is on the internet network, and the control network related to nuclear plant safety is operated as a closed system on a completely and physically separated network, so it cannot be hacked", adding that "the possibility of a secondary intrusion has also been fundamentally blocked." ETNews likewise reported that the affected system sits on the internet network and did not affect the internal business network or plant control network, and that a secondary intrusion was ruled out at source.
- In other words, the separation stopped the damage from **spreading into the internal business network and control network**, but it did not protect **the authentication vulnerability on the e-procurement site inside the internet network**.
- **Unconfirmed**: the exact type of authentication flaw (e.g. an authentication bypass, an object-reference check problem) and the bypass technique were not disclosed by KHNP or the press. This document and the check script are a first-pass review of the "authentication boundary" based only on public facts — they do not reproduce the vulnerability of the incident.

## 3. What was exposed and what was not

| Category | Details |
| --- | --- |
| Exposed | **16,993** current and former employees — **name, employee number, department, old extension number**, etc. |
| Not exposed | **Partner company data, resident registration numbers, addresses, key nuclear plant technical information** |
| Plant impact | Internet network ↔ internal business network ↔ **plant control network (closed)** physically separated. No impact on plant operation or safety; secondary intrusion ruled out |

- After receiving threat information, KHNP **blocked the IP (range) used in the attack** and **suspended the related service**, reported the incident to authorities, and **filed the personal data breach report and individually notified affected employees within the legal 72-hour deadline**.
- KHNP says it is **investigating whether there is additional damage** and checking system vulnerabilities, and is pushing ahead with a **full review of all external internet services** and **AI-based security checking**.

## 4. Confirmed / unconfirmed

| Category | Details |
| --- | --- |
| Confirmed | Occurred 2026-12-12 08:43 · confirmed 2026-12-17 19:50 during a government-requested emergency inspection · notice 2026-12-20 · 16,993 current and former employees' name, employee number, department, old extension exposed · partner data, resident registration numbers, addresses and key nuclear technical information not exposed · internet/internal/control networks physically separated · attacking IP blocked, service suspended, report and individual notice within 72 hours · full review of external services and AI-based checks under way |
| Unconfirmed | Exact type of authentication vulnerability and bypass technique · attacker identity · whether exposed data has been misused · scale of additional damage (under investigation) · disclosure/patch status of the vulnerability |

- **2014 case (context)**: In December 2014 a KHNP hack also leaked personal data of 10,799 employees and published nuclear plant-related documents. On 2015-03-17 the Personal Information Crime Government Joint Investigation Team concluded North Korea was behind the 2014 KHNP hack (Nocut News 2026-12-20, Yonhap 2015-03-17). **The identity of the attacker in the 2026 incident has not been established, and there is no evidence it was the same actor as in 2014.**

## 5. Practical checks — the authentication boundary of vendor/procurement web

Because the type of authentication flaw is not public, no CVE-specific check is possible. Instead, these are the **three things to look at first on vendor, procurement, partner and admin web (internet network)** regardless of type.

```bash
# 1) Check auth settings on sensitive location blocks (auth_request, auth_basic, internal, allow/deny)
grep -RnE 'location .*(admin|procure|vendor|supplier|emp)' /etc/nginx

# 2) Find code that looks up records straight from request values (possible IDOR)
grep -RnE '(emp_no|empNo|vendor_id|biz_no)' app/ | grep -E 'request|req\.|@RequestParam'

# 3) Check that a runbook exists for the 72-hour breach report and notification
grep -RilE '72.?h|72 hours|breach.?notif' docs/ runbook/
```

- **① Auth on vendor/procurement/admin web**: check whether externally reachable lookup pages and APIs enforce authentication first (`auth_request`, `auth_basic`, JWT verification, internal IP restriction). nginx `auth_basic off;`, `satisfy any;` and `autoindex on;` are findings on their own.
- **② IDOR and object-level authorization**: APIs that look up records directly from request values such as an employee number or vendor ID must verify them against the session user. Responses should return minimal fields — do not return name, employee number, department and extension together.
- **③ 72-hour reporting and notification**: record the time of detection and decide in advance who files the report and notifies users within the legal deadline (72 hours), with templates and log retention.

### Read-only check script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/89_khnp_extranet_auth_breach_dec2026/check_extranet_auth_boundary.sh
bash check_extranet_auth_boundary.sh --self-test        # 22 self-tests
bash check_extranet_auth_boundary.sh --dir /etc/nginx --dir ./app --webroot /var/www --json
```

- What it does: reads text config and code under the given directories (read-only) and flags as WARN: ① nginx `auth_basic off`, `satisfy any`, `autoindex on` ② sensitive `location` blocks with no auth guard (`auth_request`, `auth_basic`, `internal`, `deny`) ③ sensitive routes with path parameters and no auth guard within 25 lines ④ request values used directly as lookup keys (possible IDOR) ⑤ lines returning employee number, department and extension together ⑥ `SELECT * FROM employee` and debug mode ⑦ `.git`, `.sql`, `.bak`, `.zip`, `.env` exposure under `--webroot`.
- It modifies nothing, sends nothing anywhere, and prints at most 120 characters of any line. Exit codes: 0 (no WARN), 1 (WARN/FAIL), 2 (usage error).
- Limits: because the real flaw type is not public, this is a **pattern-based first pass**. Proving an auth bypass, reviewing session/token logic and the authorization model needs separate penetration testing and code review.
- What it does not do: attempt authentication bypass, reproduce the vulnerability or scan services. See "What a human should check next" below.

### What a human should check next

1. **External exposure inventory**: list internet-reachable procurement, partner, vendor and admin pages, and see whether they can move behind VPN or internal IP restrictions
2. **Auth boundary code review**: per-API comparison of session user against request values, minimal response fields, detection of bulk lookups and rate limits
3. **Incident response record**: access log retention (covering the 5 days from exposure to detection), 72-hour report and individual notification owner/template, attacking IP block and service suspension procedure

## 6. Sources

- Yonhap 2026-12-20 17:20, Kim Dong-ho, "한수원, 직원 정보 일부 유출…'원전 제어망은 해킹 불가'" — https://www.yna.co.kr/view/AKR20261220043700003
- Yonhap 2026-12-20 19:41 (combined), Kim Dong-ho — https://www.yna.co.kr/view/AKR20261220043751003
- Newsis 2026-12-20 17:56, Son Cha-min, "한수원 임직원·퇴직자 1.7만명 개인정보 유출…'원전 제어망은 이상無'" — https://www.newsis.com/view/NISX20261220_0003916546
- ETNews 2026-12-20 19:05, "한수원, 해킹에 임직원 1만6993명 개인정보 유출…'원전 제어망 영향 없어'" — https://www.etnews.com/20261220000106
- Nocut News 2026-12-20 19:46, Pohang CBS Moon Seok-jun, "'한수원 해킹에 또 뚫렸다'…임직원 1만 7천 명 정보 유출" — https://www.nocutnews.co.kr/news/6624540
- Yonhap 2015-03-17, "원전도면 유출 북한 해커조직 소행…'사회혼란 목적'" (result of the 2014 case investigation) — https://www.yna.co.kr/view/AKR20150317098100004

### Related article (Newspic Partners)

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

- 한수원, 임직원 1만7000명 개인정보 유출…원전 제어망은 피해 없어 (Aju Economy, 2026-12-20 19:57) — https://im.newspic.co.kr/JoYAfjU

## Sources and reference time

- Based on article screenshots retrieved directly at 20:40–20:50 KST on 2026-12-20 (Yonhap combined, Newsis, ETNews, Nocut News), search results (Yonhap 17:20, Edaily, Maeil Shinmun, Segye Ilbo, MBN, etc.) and the 2015-03-17 Yonhap article.
- Figures follow reports quoting KHNP's announcement. The authentication flaw type, attacker identity and scale of additional damage, which KHNP did not disclose, are marked unconfirmed.
- Card news #89 assets: `downloads/post_89_khnp_auth_breach_20261221/` (7 slides at 1080×1350; slide 1 cover and slide 4 boundary are MP4).
