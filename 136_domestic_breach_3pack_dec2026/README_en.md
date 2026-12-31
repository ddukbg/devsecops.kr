# Three Korean breaches on the last day of December — KFC Korea, Sono International and Yonsei University (`DEC31`)

[한국어](README.md) | [English](README_en.md)

> **Published in the 19:30 KST slot on 2026-12-31** — Instagram: <https://www.instagram.com/p/DhnCmWeo968/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhnC7KJn9WE) → [2/3](https://www.threads.com/@devsecops.kr/post/DhnDB5kn-7K) → [3/3](https://www.threads.com/@devsecops.kr/post/DhnDIP9H3DO) · GitHub: `136_domestic_breach_3pack_dec2026` · DM keyword `DEC31`

> Three Korean personal-data breaches surfaced on the last day of December.
> KFC Korea was **an unauthorized groupware login with account credentials**, Sono International was **not a hack but an internal permission misconfiguration**, and Yonsei University had **the same portal breached again two months later**.
> Slot: 2026-12-31 19:30 KST · Instagram/Threads `@devsecops.kr` · DM keyword `DEC31`

## At a glance

| Incident | Cause | Exposed data | Scale | Source |
|---|---|---|---|---|
| **① KFC Korea** (Dec 26–28) | Outsider used account credentials to access internal groupware and download documents | Employees: name, part of resident number, title/location, hire and leave dates/tenure, personnel orders, salary and severance, tax/deductions, bank and account number / Partners: name, phone, email | **Undisclosed** (documents of unverified content still under review) | Maeil Business 16:31 (exclusive), Edaily 17:03, Financial News 17:05 |
| **② Sono International** (noticed Dec 28) | Not an external hack — an **internal permission misconfiguration** left some customer data queryable from outside for a period | Check-in/out dates, hotel/resort name, part of vehicle number, part of online member number, name | **Undisclosed** (scale, period) | Yonhap 16:40, Newspim 16:55 |
| **③ Yonsei University** (Dec 24 10:51–13:06) | Unauthorized access to the main site and Yonsei Portal for about 2 h 15 min | 11 fields: resident number, student/staff ID, name, birth date, phone, email, address, enrolment/employment details, military service, staff bank account number, etc. (varies by person) | **Undisclosed** | TV Chosun 14:19, Boan News Dec 27, KoreaSSL·DarkEye Dec 30 |

## Incident by incident

### ① KFC Korea — groupware accessed with account credentials
- **Period**: 2026-12-26 to 12-28
- **Method**: an outsider logged in to internal groupware **using account credentials** and downloaded documents
- **Exposed data**
  - Current and former employees: name, part of resident number, title/location, hire and leave dates/tenure, personnel orders, salary and severance records, tax/deduction records, bank and account number
  - Partner contacts: name, phone, email
- **Scale**: not disclosed. Some documents are still unverified, so further exposure is being investigated
- **Response**: blocked the account used, blocked external access to the groupware admin page, reported to KISA, will notify affected people individually
- **Relation to KFC Japan**: KFC Korea was acquired by Carlyle in April 2026; Carlyle-owned KFC Japan also disclosed on Dec 23 that an unauthorized access to a cloud data-analytics service may have exposed up to about **17.45 million** app members — **no link between the two incidents is known**
- **Advice**: ignore calls or messages claiming to be the company or a bank that ask for transfers, verification codes or passwords

### ② Sono International — internal permission misconfiguration
- **Cause**: not an external hack. A **permission misconfiguration** during system operation let some customer data be queried abnormally from outside for a period
- **Exposed data**: check-in/out dates, hotel/resort name, part of vehicle number, part of online member number, name
- **Authentication data**: passwords and other credentials were not exposed (password change advised)
- **Scale and period**: not disclosed
- **Response**: blocked the external path and corrected the configuration as soon as it was noticed on Dec 28, reported to the Personal Information Protection Commission, investigating whether data was actually viewed or leaked, building a per-person exposure lookup
- **Advice**: beware of calls, texts and emails impersonating companies or public bodies

### ③ Yonsei University — Yonsei Portal breached again two months later
- **This breach**: 2026-12-24 10:51–13:06 (about 2 h 15 min), unauthorized access to the main site and Yonsei Portal
- **Notice**: the IT office texted members on Dec 27; from Dec 28 a per-person lookup of exposed fields was offered
- **Exposed fields (11)**: resident number, ID (student/staff number), name (Korean/English), birth date, phone, email, address, enrolment details, employment details, military service, staff bank account number
- **Scale**: not disclosed
- **Previous incident**: two portal hacks on Oct 20–21. Reports differ between about 10,000 (Boan News, KoreaSSL) and 15,000 (TV Chosun); unique identifiers such as resident numbers were not exposed then
- **Apology**: President Dong-sup Yoon issued an official apology to members on Dec 31
- **System shutdown**: **2027-01-01 00:00 to 01-04 08:00** some major systems will be shut down pre-emptively (the university says academic schedules such as grade checks will not be affected)
- **Reports/investigation**: reported to the Ministry of Education, PIPC and KISA; requested an investigation by the Seoul Metropolitan Police cyber unit
- **Obsoft claim**: a foreign ransomware group claims on the dark web to have stolen 420.86 GB / about 3.6 million records (3,609,505 records) from Yonsei and marked it "Data Leaked" on Dec 30 — **any link to this breach and its authenticity are unconfirmed**

## What the three have in common
1. **The scale is not out yet** — none disclosed the number of people or the full scope; figures may rise as investigations continue
2. **The entry point is accounts and permissions** — one credential opened the groupware, one permission setting enabled the lookup, and the portal breached two months ago was the target again
3. **The second wave is impersonation** — texts and calls pretending to be the company, body or school asking for link clicks, transfers or verification codes. All three warned about it

## Three checks to do today
1. **Do not tap links in texts** — type the official website address yourself for exposure lookups and logins. Check the address even if the link looks like it came from your company, body or school
2. **If your resident number was exposed, check for identity misuse** — check via e-Privacy (MyIDProtect / 엠세이퍼), and hang up on any call asking for bank details or verification codes
3. **Owners: start with accounts and permissions** — block external access to groupware and admin pages, remove leaver accounts, enforce MFA on admin accounts, and recheck for permission settings that expose data to the outside

## Timeline (as of 2026-12-31)
| Time | Event |
|---|---|
| Dec 24 10:51–13:06 | Unauthorized access to Yonsei's main site and Yonsei Portal (about 2 h 15 min) |
| Dec 26–28 | KFC Korea groupware accessed and documents downloaded |
| Dec 27 16:01 | Boan News reports the Yonsei breach (IT office notice the previous day) |
| Dec 28 | Sono International notices the incident → blocks external access and fixes configuration |
| Dec 30 | Obsoft marks a dark-web leak page "Data Leaked" (link unconfirmed) |
| Dec 31 14:19 | TV Chosun: President Yoon's apology and the Jan 1–4 shutdown |
| Dec 31 16:31 | Maeil Business exclusive: KFC Korea employee and partner data exposed |
| Dec 31 16:40 | Yonhap: Sono International customer data exposed |
| Dec 31 17:03–17:05 | Edaily and Financial News confirm KFC Korea's notice |
| 2027-01-01 00:00 – 01-04 08:00 | Yonsei pre-emptive shutdown of some major information systems |

## Sources
- Maeil Business 2026-12-31 16:31 (Gong Jun-ho, exclusive) — https://www.mk.co.kr/news/business/12247075
- Edaily 2026-12-31 17:03 (Kim Ji-woo) — https://www.edaily.co.kr/News/Read?mediaCodeNo=257&newsId=03440726645684096
- Financial News 2026-12-31 17:05 (Kim Seo-yeon) — https://www.fnnews.com/news/202612311702164331
- Yonhap 2026-12-31 16:40 (Lee Sang-seo) — https://www.yna.co.kr/view/AKR20261231124451030
- Newspim 2026-12-31 16:55 (Nam Ra-da) — https://newspim.com/news/view/20261231000834
- TV Chosun 2026-12-31 14:19 (Kang Dong-won) — https://news.tvchosun.com/site/data/html_dir/2026/12/31/2026123190161.html
- Boan News 2026-12-27 16:01 (Kim Gi-chan) — https://www.boannews.com/news/articleView.html?idxno=148254
- KoreaSSL 2026-12-31 — https://blog.koreassl.com/yonsei-university-portal-data-leak/
- DarkEye 2026-12-30 (Juanma) — https://darkeye.io/blog/yonsei-university-breach-420-gb-marked-as-leaked

## Unconfirmed and caveats
- KFC Korea: number of people affected and full scale, whether unverified documents add to the exposure — **undisclosed**
- Sono International: number of customers, period, whether anyone actually viewed the data — **undisclosed**
- Yonsei: exact number of people and full scale — **undisclosed**; the Obsoft 420.86 GB / ~3.6 million claim is unverified and unlinked
- Attackers behind all three (the university notice does not name one)
- Any link between the KFC Korea incident and KFC Japan (~17.45 million estimated) is **unknown** beyond both being Carlyle-owned
- Yonsei's October incident scale differs by report — about 10,000 (Boan News, KoreaSSL) vs 15,000 (TV Chosun); this document writes "10,000 to 15,000"
- Sono's exposed fields follow Yonhap, quoting the company notice (Newspim reported the fields and scale as unpublished)
- KFC wording follows the company notice ("unauthorized access and document download using account credentials"), while a Financial News headline says "external hack"
- No press photos, portraits, logos or article-body captures are used. Backgrounds are five AI-generated text-free, logo-free mood images; evidence strips are crops of the **headline title text only** from the article pages above (no photos, thumbnails or reporter profiles); diagrams and typography are rendered in-house
- Full fact-check table: [`sources.md`](sources.md)

## Folder contents

| File | Contents |
| --- | --- |
| `README.md` | Korean document |
| `README_en.md` | This English summary |
| `sources.md` | Sources, fact-check table, unconfirmed items |
| `caption.txt` / `threads.txt` / `bgm.txt` | Instagram caption, Threads 3-part thread, BGM suggestions |
| `slides/` | 8 slides (1080×1350) — `slide_01`, `slide_02`, `slide_05` silent 5.0 s MP4, the rest PNG (11 files including still PNGs) |

---

*@devsecops.kr — DevSecOps news from Korea and abroad, 06:00 · 10:00 · 14:00 · 19:30 KST*
