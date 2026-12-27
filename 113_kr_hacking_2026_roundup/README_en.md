# Korea's 2026 hacking year in numbers — timeline, sector breakdown, and a 2027 checklist

[한국어](README.md) | [English](README_en.md)

A roundup of the hacking and data-breach incidents confirmed in Korea in 2026, using **the figures exactly as the announcing body stated them**. Counts of incidents that may overlap were not added together, and each figure is labelled confirmed, aggregate, estimated, under investigation, or suspected. This is the detailed companion to Instagram post 113, "2026 대한민국, 얼마나 뚫렸나".

> In one line: **January–November personal-data breach reports reached 1,508 (3.37× the prior year's 447), at least 86 financial companies and related institutions were breached from late September with more than 7.6 million records exposed, and in December the three major cloud providers fell within about 20 days.** Most causes were not new vulnerabilities but unauthenticated lookup endpoints, outsourced/cloud admin keys, and reused passwords or one-time codes.

- Verified as of **2026-12-27 09:00 KST**
- Instagram post: [@devsecops.kr post 113](https://www.instagram.com/devsecops.kr/) · DM keyword **`KR2026`**
- Full per-figure source table (URLs, status, wording differences): [`sources.md`](sources.md) (Korean)

## At a glance

| Item | Figure | Status | Announced by |
| --- | --- | --- | --- |
| Jan–Nov personal-data breach reports | **1,508** (private 1,153 · public 355, duplicates included) — **3.37×** the prior year's 447, with 487 in November alone | Confirmed | Government briefing (2026-12-18) |
| Financial companies & related institutions breached since late September | **at least 86** | Aggregate | IT Chosun (2026-12-27) |
| Financial-sector data exposed | **7.6 million+ records** | Aggregate | IT Chosun (2026-12-27) |
| Unauthorised transfer of company funds | **about KRW 6 billion** — 8 of 47 intrusions at 35 electronic-finance and 5 online-investment firms (admin accounts stolen) | Confirmed | FSC (2026-12-10) |
| December cloud big three | NHN Cloud (12-06) → KT Cloud (12-18) → NAVER Cloud NKS (12-23) | Confirmed | Company notices |
| Universities & education | Ministry of Education advised about **380 universities** nationwide to restrict overseas IP access (12-25) | Confirmed | Ministry of Education |
| TVING (May) | **39.54 million accounts** (duplicates included) | Confirmed | MSIT joint investigation team |

### Status labels

- **Confirmed** — official announcement by a government body or company
- **Aggregate** — the outlet's own tally (e.g. IT Chosun's 86 institutions and 7.6 million+, Korea Economic Daily's 118,000 securities-sector records)
- **Estimated** — explicitly marked as an estimate by the announcing body (Customs 860,000; K-ETA 12,000; Geukdong University row counts)
- **Under investigation** — cause or scope not settled (KT Cloud; part of NAVER Cloud NKS)
- **Suspected** — only signs of exposure seen (Busan Metro app)

## 1. 2026 Korea hacking & breach timeline

| Date | Incident | Scale / figure | Status |
| --- | --- | --- | --- |
| May 30–31 (disclosed Sep 3) | **TVING** account exposure | **39.54 million accounts** (duplicates included — 22.06M active, 17.37M inactive, 110K test) | Confirmed |
| Late September | Financial-sector intrusions begin | Seven savings banks combined; Yegaram Savings Bank 43,246 | Confirmed / aggregate |
| October 6 | **National Office of Investigation task force (28 people)** | Four cyber-terrorism teams, 28 officers. Seven financial firms (Shinhan, KB Kookmin, Hana, BNK Busan, Yegaram, Welcom Savings Bank, Hyundai Capital) booked under the Information Communications Network Act | Confirmed (police) |
| October 17 (disclosed Oct 28) | **Daishin Securities** | 38,490 records. Admin API key stolen after malware on a DMZ server | Confirmed |
| November 17–24 | **Korea Post internet post office** | About 730,000 people. Eight days of the "change delivery address" service; sender/recipient names, addresses and phone numbers (no financial data) | Confirmed |
| November 22 | **KEPCO** | 1.52 million = KEPCO ON 650,487 + e-procurement 869,761 (simple sum). Resident registration numbers, bank and card numbers included | Confirmed |
| December 5 | **NHN Payco · Kia Shop** | NHN Payco 6.06 million (5.7M individuals + 360K merchants), Kia Shop 900,000. Via the NHN Cloud Gwangju region | Confirmed |
| December 6 | **NHN Cloud** | GPU driver flaw in the Gwangju region → hypervisor compromise. First intrusion attempt 11-29 05:25; confirmed 12-05, disclosed 12-06 | Confirmed |
| December 10 | **Lotte ON** | About 7.14 million (3.36M CI only, 3.78M with member data). Abnormal system calls and illegal logins from 10:00 on 12-05 | Confirmed |
| December 11 | **Kyung Hee University** | About seven hours of unauthorised access to portal, academic and admin systems. Students' and graduates' resident numbers, mobile numbers and emails | Confirmed |
| December 12 | **KHNP** | 16,993 past and current employees. Name, employee number, department; leaked 12-12 08:43 | Confirmed |
| December 13 | **Ministry of Justice K-ETA** | About 12,000 foreign applicants' data estimated exposed. Attack at 15:50 on 12-13 | Estimated |
| December 18 | **KT Cloud BizOffice** | SQL injection. Query and outbound-transfer attempts for about 77,000 email records and 300 phone records. Company says its security system blocked the transfer and no files left. About 2,000 customer companies and 80,000 users estimated | Confirmed (company position) |
| December 20 | **GIST OpenHPC** | 329 people including withdrawn members. Database copied 17:45–18:15 on 12-20 | Confirmed |
| December 20 | **Korea Industrial Human Resources Corporation** | NCS/job-skills bank 80,839 people, nine fields | Confirmed |
| December 22 | **Korea Customs Service declaration site** | About 860,000 (**estimate**), first three digits of passport numbers. Abnormal access judged to be AI-assisted hacking | Estimated |
| December 23 | **NAVER Cloud public-sector NKS** | Some admin account emails and phone numbers. External access blocked, admin authentication factors destroyed; scope and path under investigation | Confirmed (company notice) |
| December 23 | **ZIKIDA** | Unauthorised access at 02:15, noticed 16:00. Name, email, mobile number; system shut down and reported. **Scale undisclosed** | Confirmed · scale undisclosed |
| December 23 | **Busan Metro app** | External illegal access. **Signs** that seven fields (name, birth date, ID, contact, email, CI, password) leaked; scale unsettled | Suspected · under investigation |
| December 24 | **Yonsei University** | Abnormal access to the main site and threatening emails. Two earlier hacks in October exposed about 15,000 people | Confirmed · under investigation |
| December 24 | **Geukdong University** | Admissions system 91,529 rows for 2015–2027 applicants + dormitory roster 25,603 records. **Row counts estimated, not a confirmed headcount** | Estimated |
| December 25 | **Ministry of Education advisory** | Advised about 380 universities and the university association nationwide to restrict overseas IP access (around 21:00 on 12-25) | Confirmed |

> The band at the bottom of the timeline, `86 financial institutions · 7.6M+ records · KRW 6B transferred`, repeats the IT Chosun and FSC figures.

## 2. Sector breakdown

### 2-1. Finance, fintech and securities

| Target | Scale / figure | Status |
| --- | --- | --- |
| Six securities firms | About **118,000 records** — Mirae Asset ~39,000, Daishin 38,490, Hyundai Motor Securities 19,225, Samsung 13,895, NH Investment 7,961, Hanyang 31 (since October, staff included) | Aggregate (Korea Economic Daily) |
| NHN Payco | **6.06 million** (5.7M individuals + 360K merchants) | Confirmed |
| Hyundai Card | About **800,000 merchant records**. Exposed via the unauthenticated "rewards rate by merchant" lookup page and browser dev tools | Confirmed |
| Korea Federation of Banks | About **59,000 loan agents**, resident numbers included. Noticed in the early hours of 12-22 | Confirmed |
| Four major banks | Shinhan about 25,000, KB Kookmin 119, Hana 89, Woori 14,175 (as announced at the time) | Confirmed / aggregate |
| Seven savings banks | Korea Investment Savings Bank 86,611, Yegaram 43,246, Welcom 2,299, and others | Confirmed / aggregate |
| N.O.I. 28-person task force | Set up October 6. Seven financial firms booked under the Information Communications Network Act | Confirmed (police) |

- **Electronic finance and online investment**: from late September to December 10, 47 intrusions at 35 electronic-finance and 5 online-investment firms; in 8 of them stolen admin accounts moved **about KRW 6 billion** of company money (FSC).
- **Follow-up by regulators**: FSS full inspection of about 580 companies; the Financial Security Institute will put AI agents into next year's integrated security monitoring (IT Chosun).
- Samsung Securities grew from 8,241 (11-23) → 12,168 (12-01) → 13,895 (12-25) as counting continued.
- KB Kookmin Bank had a later report adding to its count (2,210), so the slide keeps a "as announced at the time" note.

### 2-2. Public sector, infrastructure and everyday services

| Target | Scale / figure | Status |
| --- | --- | --- |
| Korea Customs Service declaration site | **About 860,000 (estimate)**. First three digits of passport numbers, name, date of birth, some declaration details, number of accompanying family members, crew status. Abnormal access on 12-22, judged AI-assisted | Estimated |
| KEPCO | **1.52 million** = KEPCO ON 650,487 + e-procurement 869,761 (simple sum). Resident numbers, bank and card details included | Confirmed |
| Korea Post internet post office | About **730,000**. Eight days (11-17–24) of the "change delivery address" service; sender/recipient names, addresses and phone numbers (no financial data) | Confirmed |
| Busan Metro app | External illegal access on 12-23. Seven fields **suspected** exposed; scale unsettled | Suspected · under investigation |
| K-ETA | About **12,000** foreign applicants' data estimated exposed. Attack at 15:50 on 12-13 | Estimated (MOJ) |
| KHNP | **16,993** past and current employees. Name, employee number, department; leaked 12-12 08:43 | Confirmed |
| Korea Industrial Human Resources Corporation | NCS/job-skills bank **80,839** people, nine fields | Confirmed |

### 2-3. The cloud big three (December, within about 20 days)

| Date | Incident | Details | Status |
| --- | --- | --- | --- |
| 12.06 | **NHN Cloud** | GPU driver flaw in the Gwangju region → hypervisor compromise. First attempt 11-29 05:25; confirmed 12-05, disclosed 12-06 | Confirmed |
| 12.05 | NHN Payco 6.06M · Kia Shop 900K | Payco leaked 14:00–18:00 on 12-05; Kia Shop (run by NHN Commerce) accessed 12-04 18:54 – 12-05 19:36 | Confirmed |
| 12.18 | **KT Cloud** | SQL injection in BizOffice. Attempts to query and send out about 77,000 email and 300 phone records. Company says its security system blocked file transfer. About 2,000 customer companies and 80,000 users estimated | Confirmed (company position) |
| 12.23 | **NAVER Cloud** | Public-sector NKS. Noticed 12-23, reported 12-24. Some admin account emails and phone numbers. External access blocked; admin authentication factors destroyed | Confirmed (scope and path under investigation) |
| After | **NKS measures** | New API access keys restricted for all customers; STS temporary keys fully disabled and reissued; sub-account creation, edits and password resets temporarily restricted | Confirmed |

"Within about 20 days" runs from NHN Cloud's 12-06 notice to NAVER Cloud NKS being noticed on 12-23 (Alpha Economy, 12-26).

### 2-4. Universities, education and smaller clouds

| Target | Scale / figure | Status |
| --- | --- | --- |
| About 380 universities nationwide | Ministry of Education advised restricting overseas IP access around 21:00 on 12-25 (number of universities advised, not number breached) | Confirmed |
| Kyung Hee University (12.11) | About seven hours of unauthorised access to portal, academic and admin systems. Students' and graduates' resident numbers, mobile numbers and emails | Confirmed |
| Yonsei University (12.24) | Abnormal access to main site and threatening emails. Two October hacks exposed about 15,000 people | Confirmed · under investigation |
| Geukdong University (12.24) | Admissions system 91,529 rows (2015–2027 applicants, row count) + dormitory roster 25,603 records — **estimated data volume** | Estimated |
| GIST OpenHPC (12.20) | Database copied 17:45–18:15 on 12-20. 329 people including withdrawn members. Name, ID, transformed password, mobile, email, affiliation | Confirmed |
| ZIKIDA (12.23) | Unauthorised access 02:15, noticed 16:00. Name, email, mobile number. System shut down and reported; **scale undisclosed** | Confirmed · scale undisclosed |

## 3. Three things the incidents share

1. **AI knocks first** — Korea Customs "abnormal access judged to be AI-assisted hacking"; the Financial Security Institute saw traces of the Chinese AI hacking tool ARTEX; Woori Bank said "the October second-factor defence was beaten by an AI attack this time".
2. **Data leaks through outsourced companies and clouds** — NHN Cloud → Payco and Kia Shop; KT Cloud BizOffice; Douzone Bizon → two Incheon Airport subsidiaries; ISU System → HMM and Hyundai Corp recruitment sites.
3. **The targets are admin accounts and keys** — Daishin Securities' DMZ admin API key; KRW 6 billion moved in 8 electronic-finance cases through stolen admin accounts; NAVER Cloud NKS admin authentication factors destroyed.

> Note: Yonhap and Newsis reported on 10-06 that police were investigating signs of "mass automated attacks using AI tools", but the slide quotes only confirmed statements.

## 4. The 2027 checklist (three items)

| Check | Incidents behind it | What to do now |
| --- | --- | --- |
| **① Close lookup endpoints open without login** | Hyundai Card unauthenticated merchant lookup (~800K), Korea Customs declaration site (860K est.), Busan Metro app (suspected), Korea Post delivery-address change (~730K) | Inventory guest lookup/change screens; add object-level authorisation (IDOR/BOLA), call-rate limits and minimal response fields |
| **② Reclaim outsourcing and cloud admin keys and permissions** | NAVER Cloud NKS (auth factors destroyed, STS keys disabled), KT Cloud BizOffice, NHN Cloud, Daishin Securities admin API key | When contracts end, systems move or owners change, reclaim API keys, temporary credentials and sub-account permissions; enforce rotation and least privilege |
| **③ Stop reusing passwords and one-time codes** | Lotte ON (7.14M), Watcha (random OTP entry), TVING (39.54M accounts) | Block password reuse (breached-password checks); rate-limit and expire OTPs and verification codes |

## 5. How to read the numbers

- **IT Chosun summary vs body** — the 12-27 article's three-line summary says "at least 85 institutions, 7.5 million+", while the body says "at least 86 institutions, over 7.6 million estimated". This document and the slides use the **body figures (86 institutions, 7.6M+)**.
- **No arbitrary addition** — KEPCO's 1.52 million is a simple sum of two systems KEPCO announced (KEPCO ON 650,487 + e-procurement 869,761); the de-duplicated count has not been published. The 380 universities are **universities that received the advisory**, not universities breached. TVING's 39.54 million are accounts (duplicates included), not people.
- **Figures that grew with time** — Samsung Securities 8,241 (11-23) → 12,168 (12-01) → 13,895 (12-25). This document follows Korea Economic Daily (12-25) and IT Chosun (12-27).
- **Reported differently** — Yonsei University's October exposure is "about 10,000" in Yonhap and "about 15,000" in Newspim and MBN. We write "about 15,000" and keep the difference.
- **The October 6 `28-person task force`** — the team the National Office of Investigation assigned on October 6 to seven financial firms. A 12-27 report by InfoHandle and others is a re-report of that October case.
- **Left out of this roundup** — Malgunsoft's 2.37 million (single blog source), KT Cloud "internal data viewed without permission" (early exclusive report, exposure unconfirmed), and various attacker-claimed figures. Too thin or too unclear to put on a slide.

## 6. Sources

Per-figure URLs, status and wording differences are in [`sources.md`](sources.md) (Korean). Main sources:

- Korea Policy Briefing, 2026-12-18 — https://www.korea.kr/briefing/policyBriefingView.do?newsId=156794483
- News1, 2026-12-18 — https://www.news1.kr/it-science/cc-newmedia/6391466 · JoongAng Ilbo, 2026-12-18 — https://www.joongang.co.kr/article/25488795
- IT Chosun, 2026-12-27 — https://it.chosun.com/news/articleView.html?idxno=3000000003094
- Chosun Ilbo, 2026-12-10 — https://www.chosun.com/economy/economy_general/2026/12/10/RO63SGO3ZVEPZD3ORKV6RH4FQ4/ · IT Chosun, 2026-12-21 — https://it.chosun.com/news/articleView.html?idxno=3000000003723
- Korea Economic Daily, 2026-12-25 — https://www.hankyung.com/article/2026122524191
- Yonhap, 2026-10-06 — https://www.yna.co.kr/view/AKR20261006022200004 · Newsis, 10-06 — https://www.newsis.com/view/NISX20261006_0003814791
- Yonhap, 2026-11-22 (KEPCO) — https://www.yna.co.kr/view/AKR20261122042851003 · PIPC, 11-23 — https://pipc.go.kr/np/cop/bbs/selectBoardArticle.do?bbsId=BS074&nttId=12664
- Yonhap, 2026-11-30 (Korea Post) — https://www.yna.co.kr/view/AKR20261130168401017 · Hankyoreh, 11-30 — https://www.hani.co.kr/arti/economy/it/1289848.html
- Newsis, 2026-12-08 (NHN Payco · Kia Shop) — https://www.newsis.com/view/NISX20261208_0003900974
- Yonhap, 2026-12-10 (Lotte ON) — https://www.yna.co.kr/view/AKR20261210140051030 · Boannews, 12-10 — https://www.boannews.com/news/articleView.html?idxno=147917
- Yonhap, 2026-12-25 (Customs) — https://www.yna.co.kr/view/AKR20261225038052002 · KBS, 12-26 — https://news.kbs.co.kr/news/pc/view/view.do?ncd=8748728
- ETNews, 2026-12-23 (KT Cloud) — https://www.etnews.com/20261223000374 · ZDNet, 12-25 (NAVER Cloud NKS) — https://zdnet.co.kr/view/?no=20261225205751
- Yonhap, 2026-12-26 (380 universities) — https://www.yna.co.kr/view/AKR20261226041000530 · Newspim, 12-26 — https://www.newspim.com/news/view/20261226000087
- Geukdong University notice, 12-24 — https://www.kdu.ac.kr/home/sub.do?mncd=177&mode=view&no=54537972&page=1 · GIST notice, 12-24 — https://www.gist.ac.kr/kr/html/sub06/060101.html?GotoPage=1&mode=V&no=225198
- Ministry of Justice, 2026-12-14 (K-ETA) — https://moj.go.kr/bbs/moj/183/613244/artclView.do · Yonhap, 12-14 — https://www.yna.co.kr/view/AKR20261214170600004
- Yonhap, 2026-12-20 (KHNP · HRDK) — https://www.yna.co.kr/view/AKR20261220043751003 · https://www.yna.co.kr/view/AKR20261220054800530

---

**DM keyword `KR2026`** — comment `KR2026` on Instagram post 113 and this roundup link plus the 2027 checklist arrive by DM.
