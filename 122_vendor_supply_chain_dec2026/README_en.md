# Twosome Place was hacked and didn't know for 6 days — four Korean vendor/supply-chain breaches in a row (2026-12-27–28)

[한국어](README.md) | [English](README_en.md)

Over the Christmas holidays, a run of breaches in Korea started not at the companies themselves but at the vendors and partners who hold their data. The most striking is **Twosome Place**: its outsourced HR system operator **LG CNS**'s support service (G-CSS) was illegally accessed and current and former employees' resident registration numbers and payroll records leaked. LG CNS confirmed the access on **December 19 at 7:14 p.m.**, but the notification email reached Twosome Place on **December 25 at 9:16 a.m.** — **about six days (about 134 hours)** later. In the same period, Toss (an outside DLP vendor, Nightfall, had an access key stolen; 4,507 people), Samsung Electronics DS (a certificate stolen from a partner's source-code repository; 1,625 records) and Orion (a partner portal; 2,440 records) also had incidents that started at a party they had entrusted.

> One-line summary: **You can lock your own door, but if the payroll, HR or security provider you trusted leaves theirs open, your data walks out too. All four started at a trusted third party, and the three things to check today are the notification SLA in your contracts, separation of external API keys/certificates, and an up-to-date incident contact list.**

## At a glance

| Item | Detail |
| --- | --- |
| What | Four Korean breaches reported 2026-12-27–28 via vendors/partners: **Twosome Place · LG CNS**, **Toss · Nightfall**, **Samsung Electronics DS · partner repository**, **Orion · partner portal** |
| Biggest gap | LG CNS confirmed illegal access to G-CSS on **12/19 19:14** (reported to KISA) → notification email to Twosome Place **12/25 09:16** (Maeil Business Newspaper; Yonhap/Newsis 09:01) = **about six days (about 134 hours)** |
| Twosome data | Resident registration number, salary and bonus payment records, name, birth date, family birth dates, nationality, gender, address, phone, email, employee ID, job title, employment history, attendance records, etc. (varies by person). **Number affected not disclosed**; other clients' employees were also affected |
| The other three | Toss **4,507 people** (access 12/24 04:47–09:30, noticed 17:02; no sign the Toss app or financial services were hit) · Samsung DS **1,625 records** (12/6–8, about 53 hours; noticed evening of 12/9) · Orion **2,440 records** (12/23–24, two days) |
| Common thread | None started at the company's own door — all four started at a **trusted third party** (outsourced HR system, outside DLP, partner repository, partner portal) |
| Check today | ① **notification SLA** in vendor/SaaS contracts ② **API key/certificate separation + IP restrictions** for outside vendors ③ up-to-date **vendor incident contact list** |
| Unconfirmed | Total number affected and breach path at Twosome, link to LG CNS's 12/6 and 12/14 internal incidents, whether LG CNS's 6-service notice is the same incident as G-CSS, when Orion noticed |
| DM keyword | `VENDOR6` |

## In four plain steps

1. **Our door was locked, but the door we entrusted was open** — Twosome Place did not run payroll and HR itself; it used **LG CNS's HR system (NextHR) and support service (G-CSS)**. It was that support service that was illegally accessed. The company itself was not breached — the party that handles the work on its behalf was.
2. **There were six days between the breach and the notice** — LG CNS confirmed the illegal access at 7:14 p.m. on December 19 and reported it to the Korea Internet & Security Agency. Twosome Place received the notification email at 9:16 a.m. on the 25th. For those six days, Twosome Place had no notice.
3. **It was not just email addresses** — Resident registration numbers, salary and bonus payment records, family birth dates and attendance records left. Which items leaked varies by person. This kind of data is ideal for impersonation calls and texts, so Twosome Place warned employees to watch for contacts that impersonate the company or mention work history or pay, and said it never asks for passwords or bank account details.
4. **Three more in the same period** — At Toss, an outside DLP vendor (Nightfall) was breached and an access key Toss had issued was stolen (4,507 people). At Samsung Electronics DS, a certificate was stolen from a partner's source-code repository and cloud files were downloaded (1,625 records). Orion's partner collaboration portal was attacked (2,440 records). All four started at a trusted third party.

## Timeline across the four (2026, KST)

| When | What |
| --- | --- |
| 12/6 – 12/8 | **Samsung DS** — attacker stole a Samsung system access certificate from a partner's source-code repository and downloaded cloud files. About 53 hours |
| 12/6 | (Context) LG CNS found signs of intrusion at a cloud PC used by some LG affiliates |
| 12/9 evening | Samsung detects the leak (reports to the PIPC and other authorities on 12/11) |
| 12/14 | (Context) LG CNS says names and employee IDs of some current/former employees and partner staff may have leaked |
| **12/19 19:14** | **LG CNS** confirms illegal external access to the HR support service (G-CSS) → reports to KISA |
| 12/23 – 12/24 | **Orion** — partner/internal collaboration portal and part of internal systems attacked for two days; 2,440 records |
| 12/24 04:47–09:30 | **Toss** — attacker used the stolen access key to reach internal work tools and viewed data on 4,507 affiliate and partner employees |
| 12/24 17:02 | Toss learns of the incident from the security vendor's notice (about 12 hours 15 minutes after first access) |
| **12/25 09:16** | **Twosome Place** receives LG CNS's notification email (Newsis 09:01) — **six days (about 134 hours) after the access was confirmed** |
| 12/27 | Twosome Place posts a homepage notice; Maeil Business runs the exclusive; Toss publishes its notice; Orion and Samsung DS reports. Twosome Place reports to the PIPC and KISA and asks LG CNS for an explanation and blocking |
| 12/28 | Follow-up reports (Dong-A/Newsis, Edaily, Chosun Biz, Insight, etc.) confirm the notification time, leaked items and multiple clients affected |

## Four incidents compared — all started at a trusted third party

| Incident | Who held the door (path) | Confirmed impact | Time to notice |
| --- | --- | --- | --- |
| **Twosome Place** | Outsourced HR operator **LG CNS**, support service (G-CSS) illegally accessed | Resident registration numbers, salary/bonus, family birth dates, attendance records, etc.; **count not disclosed**; multiple clients affected | Confirmed 12/19 19:14 → notice 12/25 09:16, **6-day (about 134-hour) gap** |
| **Toss** | Outside DLP vendor **Nightfall** breached → access key Toss issued stolen | **4,507** affiliate and partner employees (name, company, company email, profile photo, internal management no./account ID). No sign of app or financial service compromise | First access 04:47 → noticed 17:02, **about 12 hours** |
| **Samsung Electronics DS** | Partner **source-code repository** hacked → Samsung access certificate stolen | **1,625** employee contact records (975 mobile, 642 office, 145 with names). Not customer data | Exfiltration 12/6–8, about 53 hours → noticed evening of 12/9 |
| **Orion** | Partner/internal **collaboration portal** and part of internal systems attacked | **2,440 records** (name, birth date, mobile, email, address, resident registration number, etc.) | Attack 12/23–24; notice time not in reports |

- **Toss 4,507** comes from press reports (ZDNet Korea, ET News, Financial News, Boannews), not from Toss's notice (the notice gives no count and does not name Nightfall).
- **Samsung Electronics DS** has its own folder, 119 (`SAMSUNGKEY`); it is only one comparison line here.
- **Toss** was also covered on its own in 114 (`TOSSKEY`).

## Twosome · LG CNS six-day gap — what is confirmed and what is not

- **Twosome notice (12/27)**: "Employee personal information was leaked due to illegal external access to the support service (G-CSS) of LG CNS, the outsourced operator of our HR system."
- **Time confirmed**: LG CNS confirmed illegal access to G-CSS on 12/19 19:14 (reported to KISA). Twosome Place received the notification email at 12/25 09:16 (Maeil Business, Edaily, Insight, Chosun Biz) or 09:01 (Newsis/Dong-A). Either way the gap is about six days (about 134 hours).
- **Leaked items**: resident registration number, salary and bonus payment records, name, birth date, family birth dates, nationality, gender, address, phone, email, employee ID, job title, employment history, attendance records, etc. Actual items vary by person; the number affected was not disclosed.
- **LG CNS official notice**: unauthorised access around 12/19 to the technical-support inquiry system of six services — FACTOVA, DevOn, LifeCare, EAP, DAP-MLDL and ChatGPT Enterprise (employee ID, name, etc.). The notice **does not mention NextHR or Twosome Place**, and whether it is the same incident as the G-CSS incident Twosome named is unconfirmed.
- **Unconfirmed**: whether the 12/6 cloud PC intrusion signs and the 12/14 notice (names and employee IDs of current/former employees and partner staff) are **connected to this G-CSS incident** (Maeil Business says the link is not confirmed). Breach path, total number affected and other client names are undisclosed.

## What to check at your company today — vendor notification SLA and API-key separation checklist

### ① Vendor/SaaS notification SLA — "how many hours after an incident do they tell us?"

| Check | Detail |
| --- | --- |
| [ ] Is there a notification clause in the contract/SLA? | Does it say "notify in writing within **N hours** of becoming aware of an incident"? A phrase like "without delay" with no number gives you nothing to hold them to |
| [ ] Is the content of the notice defined? | Time, path, scope, leaked items and scale, remediation plan and update cadence spelled out as required fields |
| [ ] Is there liability for late notice? | Damages, termination or audit rights for delayed or missing notice (LG CNS: confirmed 12/19 19:14 → notice 12/25 09:16, six days) |
| [ ] Do they know our reporting deadline? | Korea's Personal Information Protection Act requires notifying data subjects without delay once a leak is known, and reporting to the authorities above a certain scale. The company that outsourced the work also has a duty to supervise — a late vendor notice makes our own report late |
| [ ] Do we receive the sub-processor list? | The list of sub-contractors the vendor uses and how changes are notified. An incident in a vendor's "support service", as here, is out of scope if you don't have that list |

### ② External API keys and certificates — "if one is stolen, do the others still stay shut?"

| Check | Detail |
| --- | --- |
| [ ] One key per vendor and per purpose | Separate keys for each outside vendor/SaaS and for read vs write. Never reuse one shared key across integrations (at Toss, a single access key held by the outside DLP vendor was stolen) |
| [ ] Least privilege | Only the resources and read scope that integration needs. No admin or full-view rights handed to an outside vendor |
| [ ] IP restrictions in place | Allow-list the vendor's fixed IPs/ranges, or restrict outbound to the vendor only. Even a leaked key then can't be used from elsewhere |
| [ ] Expiry and rotation | A register of issue date, owner, purpose and expiry; rotation before expiry; the ability to revoke everything at once in an incident (Toss disconnected the integration, revoked the key and blocked suspicious IPs) |
| [ ] No keys in code or documents | Keep them only in a secrets manager/vault. Run secret scanning for plaintext keys in repositories, wikis, tickets and chat |
| [ ] Are usage logs watched? | Issuance and usage are logged and unusual hours, bulk lookups or new IPs raise an alert |

### ③ Vendor incident contact list — "who do we call at 3 a.m.?"

| Check | Detail |
| --- | --- |
| [ ] Is the vendor's security contact and 24-hour number current? | Contract and security contacts (name, direct/mobile number, email) verified quarterly and kept in a register |
| [ ] Is there only one notification path? | A single email can get buried on a holiday or in a filter. Define a second path such as phone or messenger |
| [ ] Is there an owner on our side? | Who receives and forwards the notice, and a runbook for the first hour (request blocking → assess legal notification duty → report to KISA and the PIPC) |
| [ ] Do we also watch for it ourselves? | Vendor authentication/approval logs, abnormal-access alerts on our systems and the issuance/usage history of external vendor keys |

## Confirmed · unconfirmed (checked 2026-12-28 08:11–08:20 KST)

**Confirmed (primary sources and cross-reports)**
- Twosome Place homepage notice (12/27): employee data leaked via illegal external access to LG CNS's support service (G-CSS), the outsourced operator of its HR system.
- LG CNS confirmed the 12/19 19:14 G-CSS access and reported to KISA → Twosome notification email 12/25 09:16 (Maeil Business, Edaily, Insight, Chosun Biz) / 09:01 (Newsis, Dong-A) → about six days (about 134 hours).
- Fourteen leaked item types, varying by person; count not disclosed; multiple clients affected; Twosome reported to the PIPC and KISA.
- Toss: 12/24 04:47–09:30 stolen access key and internal tool access, noticed 17:02, no sign of app or financial service compromise (Toss notice). 4,507 and Nightfall (DLP) from ZDNet Korea, ET News, Financial News, Boannews.
- Samsung DS: 12/6–8 about 53 hours, 1,625 records (975 mobile, 145 with names, 642 office), noticed evening of 12/9, reported 12/11 (Hankyoreh exclusive).
- Orion: 12/23–24 two days of attacks on the partner collaboration portal and part of internal systems, 2,440 records (Yonhap TV, Maeil Business, Hankyoreh).

**Unconfirmed / undisclosed**
- Twosome's breach path, total number affected and other client names.
- Whether LG CNS's 12/6 cloud PC intrusion signs and 12/14 notice are connected to the G-CSS incident.
- Whether the six-service incident in LG CNS's official notice is the same incident as the G-CSS incident Twosome named (the notice has no NextHR).
- Exact breakdown of Toss's 4,507 (the notice gives no count) and when Orion noticed.

## Sources

- **Maeil Business Newspaper (2026-12-27 19:29, exclusive)** — https://www.mk.co.kr/news/business/12243792
- **Dong-A Ilbo / Newsis (2026-12-28 00:19)** — https://www.donga.com/news/Society/article/all/20261228/135273581/1
- Cross-reports: Edaily https://www.edaily.co.kr/News/Read?newsId=01902406645682784 · Insight https://www.insight.co.kr/news/587628 · Chosun Biz https://biz.chosun.com/distribution/food/2026/12/28/7IT7RKMW3FHLLHC4GG4YXV2TRM/ · Money Today https://www.mt.co.kr/living/2026/12/27/2026122721320255027 · CyberSIXT https://cybersixt.com/originals/lg-cns-twosome-place-data-breach
- **LG CNS notice** https://www.lgcns.com/kr/notice/privacy-notice
- **Toss notice (2026-12-27)** https://toss.im/notices/26426 · Yonhap https://www.yna.co.kr/view/AKR20261227055700017 · ZDNet Korea https://zdnet.co.kr/view/?no=20261227204816 · ET News https://www.etnews.com/20261227000138 · Financial News https://www.fnnews.com/news/202612271527444324 · Boannews https://www.boannews.com/news/articleView.html?idxno=148253
- **Hankyoreh (2026-12-27 15:38, exclusive)** https://www.hani.co.kr/arti/economy/economy_general/1293821.html
- **Yonhap TV (2026-12-27 19:40)** https://www.yna.co.kr/view/MYH20261227014600038
- Slide-by-slide fact-check, original quotes and capture list in [sources.md](sources.md)

## Files in this folder

- `README.md` · `README_en.md` — four-company timeline, confirmed/unconfirmed split, vendor notification SLA and API-key separation checklist (this document)
- `sources.md` — quotes, cross-report table, slide fact-check, capture list
- `caption.txt` — Instagram caption (498 characters, `VENDOR6` CTA)
- `threads.txt` — Threads three-post script (`Cybersecurity` topic tag) with live URLs
- `slides/` — seven cards: `slide_01.mp4` (breaking-news cover video, 5.0s silent) · `slide_02.png` · `slide_03.mp4` · `slide_04.png` · `slide_05.mp4` · `slide_06.png` · `slide_07.png` + still PNGs (`slide_01.png`, `slide_03.png`, `slide_05.png`)
