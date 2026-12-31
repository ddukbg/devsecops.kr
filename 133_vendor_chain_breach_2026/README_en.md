# Korea's 2026 Data-Breach Reports Up 3.4× — and the Vendor/Cloud Chain of Damage (`VENDOR26`)

[한국어](README.md) | [English](README_en.md)

> **Published in the 14:00 KST slot on 2026-12-31** — Instagram: <https://www.instagram.com/p/DhmdcUnowO2/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/Dhmd3Whn9Yb) → [2/3](https://www.threads.com/@devsecops.kr/post/Dhmd-rSnxo0) → [3/3](https://www.threads.com/@devsecops.kr/post/DhmeEr0H9VF) · GitHub: `133_vendor_chain_breach_2026` · DM keyword `VENDOR26`

> **1,508** personal-data breach reports in Jan–Nov 2026 — **3.4×** the 447 reports of all 2025 (Personal Information Protection Commission, Dec 30).
> Over the same year NHN Cloud, LG CNS, NAVER Cloud, Kakao Cloud and Korea Credit Card Payment were breached in turn, confirming a pattern where **one breach at a vendor or cloud provider spills over to every customer company**.
> Slot: 2026-12-31 14:00 KST · Instagram/Threads `@devsecops.kr` · DM keyword `VENDOR26`

## At a glance

| Item | Figure | Source / basis |
|---|---|---|
| Jan–Nov 2026 breach reports | **1,508** (3.4× the 447 of 2025) | PIPC, Dec 30 (Kuki News, Dec 31) |
| NHN Cloud → NHN Payco | ~5.7M individual members · ~360K merchant members | Kuki News, Dec 31 |
| LG CNS → Tous Les Jours and others | Current/former employees' resident numbers, payroll, attendance, etc. (headcount undisclosed) | Financial News / News1, Dec 30 |
| NAVER Cloud public-sector (Dec 22) | Admin accounts of **200+** customer companies affected | Kuki News, Dec 31 |
| Kakao Cloud (Dec 27) | Signs of admin-account takeover · unauthorized access to internal systems | Kuki News, Dec 31 |
| Korea Credit Card Payment (SmartRPA, Dec 12) → Shinhan Card, K bank | Card numbers exposed · advised to suspend cards and reissue free | Financial News, Dec 30 |
| Neowiz Pmang | 56,926 members' CI/DI; notice on Dec 29, **18 days** after access keys were cut (Dec 11) | ET News, Dec 30 |
| TVING | KRW 11.25M fine for failing CI safety duties (50% surcharge) | KCC, ET News, Dec 30 |
| Ministry of Justice immigration site | 398,000 records exposed (Dec 13–19) → KRW 32B unified platform for 2027–2029 | Yonhap, Dec 30 |
| Government response | Security-specialised AI interim version Jan 2027 (6 months earlier) · 33 institutions · open weights / privacy staff 430 → 832 | Blue House briefing Dec 29, Kuki News Dec 31 |

## The chain of damage (1 → N)

| Breached vendor / cloud | Customer company / result |
|---|---|
| NHN Cloud (private system inside the Gwangju National AI Data Center) | NHN Payco: ~5.7M individual members · ~360K merchant members |
| LG CNS (HR system NextHR, customer inquiry response G-CSS) | Employees of Tous Les Jours and multiple other customers — resident registration numbers, payroll/bonus records, attendance, etc. |
| NAVER Cloud (public sector, Dec 22) | Admin accounts of 200+ customer companies |
| Kakao Cloud (Dec 27) | Signs of admin-account takeover, unauthorized access to internal systems |
| Korea Credit Card Payment (VAN, SmartRPA admin account taken over Dec 12) | Shinhan Card and K bank customer card numbers exposed, reissue advised |

## The cost afterwards

- **Pmang (Neowiz)**: cut all cloud access keys on Dec 11 → website notice on Dec 29 (18 days). 56,926 members' member number, CI and DI. Name, date of birth, mobile, email, password, payment data and resident number were not exposed.
- **TVING**: the Korea Communications Commission imposed a KRW 11.25M fine and a correction order on Dec 30. Related to the 13.235M CI records leak this year; the fine was raised 50% for leaving safety duties unimplemented for over a year.
- **Ministry of Justice**: 398,000 records exposed on the immigration/emigration website Dec 13–19. KRW 32B (KRW 14.4B in 2027) over 2027–2029 to merge the Visa Portal, HiKorea and the Social Integration Information Network into one platform.

## Government response (Blue House briefing, Dec 29)

- Security-specialised AI model: originally targeted for July 2027 → **interim version deployed January 2027** (6 months earlier).
- **33 institutions** including NAVER Cloud take part; **open weights** to let the private sector use it. Applied first to major information and communications infrastructure.
- Public-sector privacy staff **430 → 832** (average 0.7 per institution → about 2×).
- Expert view: AI attacks keep advancing, so corporate security investment and continuous monitoring must go alongside.

## Three things to check now

1. **Vendor / VAN / cloud integration keys** — audit every admin account and API key, require MFA. The common thread in these incidents was stolen admin accounts and access keys.
2. **Minimise CI/DI handlers** — limit who can handle CI/DI, run regular training and checks, and document a notice procedure within 72 hours of a leak.
3. **Detect anomalous external access** — run FDS, keep access logs for 90 days or more, alert on admin-console access.

> The periods in items 2–3 (72 hours, 90 days) are practical recommendations, not quotes from statutes.

## Sources

- Kuki News, 2026-12-31 06:00 — https://www.kukinews.com/article/view/kuk202612300222 (Nate: https://news.nate.com/view/20261231n02307)
- Financial News (News1), 2026-12-30 — https://www.fnnews.com/news/202612300923008822
- Financial News, 2026-12-30 — https://www.fnnews.com/news/202612301621026399
- ET News, 2026-12-30 — https://www.etnews.com/20261230000148
- ET News, 2026-12-30 — https://www.etnews.com/20261230000451
- Yonhap, 2026-12-30 — https://www.yna.co.kr/view/AKR20261230169800004

## Unconfirmed / caveats

- NHN Payco figures are "**about** 5.7M" and "**about** 360K" in the original.
- Headcounts for LG CNS, K bank and Shinhan Card are undisclosed. Kakao Cloud's original wording is also at the "signs of takeover" stage.
- The additional Dec 19 G-CSS abnormal access at LG CNS is under a joint public-private investigation — intrusion path and scale unconfirmed.
- The 1,508 figure covers Jan–Nov; December incidents (Korea Customs Service etc.) are not included.
- "3.4×" is 1,508 ÷ 447 = 3.374 rounded (the original's own wording). "About 2×" is 832 ÷ 430 = 1.93.
- TVING's "13.23M" is rounded from the original 13,235,452.
- No press photos, company logos or article-body captures are used. Backgrounds are three AI-generated text-free, logo-free mood images (server-rack corridor, data nodes, operations room); the evidence strips are crops of the **headline title text only** from the six article pages above (no photos, thumbnails or reporter profiles); charts, diagrams and glows are rendered in-house.

## Folder contents

| File | Contents |
| --- | --- |
| `README.md` | Korean document |
| `README_en.md` | This English summary |
| `sources.md` | Sources, fact-check table, per-slide evidence, unconfirmed items |
| `caption.txt` / `threads.txt` / `bgm.txt` | Instagram caption, Threads 3-part thread, BGM suggestions |
| `slides/` | 8 slides (1080×1350) — `slide_01`/`slide_02`/`slide_03` silent 5.0 s MP4, slides 4–8 PNG (11 files including still PNGs) |

---

*@devsecops.kr — DevSecOps news from Korea and abroad, 06:00 · 10:00 · 14:00 · 19:30 KST*
