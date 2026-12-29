# Korean healthcare breached all at once — KMA, Misomall, MediStaff, GC Biopharma (Dec 28–29, 2026)

[한국어](README.md) | [English](README_en.md)

> Published 2026-12-29 (11:07 KST) · Instagram [@devsecops.kr](https://www.instagram.com/p/Dhg-Syuo0gR/) · Threads `@devsecops.kr` 3/3 · DM keyword `KMA14`

Between Dec 23 and 24, 2026, three Korean healthcare platforms were hit in the same window — and on Dec 28, GC Biopharma (GC녹십자) said internal documents had leaked. The **Korean Medical Association (KMA)** website was breached on the afternoon of **Dec 24**: an attacker created a new admin account and downloaded member data. KMA only found out **three days later, on Dec 27, when its website vendor called**. **Misomall (미소몰닷컴)**, a medical-supply shopping mall run by GC Mediation (GC메디아이, a GC Biopharma group company), was breached on Dec 23–24 and only emailed members on Dec 27. **MediStaff (메디스태프)**, a closed community for doctors and med students, knew on the morning of Dec 23 and was already responding — but a **second vulnerability** on Dec 24 caused another leak, and the company took its app servers down.

> One line: **All three were hit around Dec 23–24 (the same attacker is not confirmed), and Korean law sets no deadline for a vendor to tell its client. Until the law changes, your contract is the only deadline you have.**

## At a glance

| Item | Detail |
| --- | --- |
| KMA | Dec 24 afternoon: unauthorized admin account created, member data downloaded → **Dec 27: vendor call, KMA learns (3 days)**, reports to KISA and PIPC → Dec 28: SMS/email notice and apology to members |
| Misomall (GC Mediation) | **Dec 23–24** unauthorized intrusion → malware installed, member/order DB queried → **Dec 27 email notice to members**. ~30,000 member clinics/hospitals/animal hospitals (as of August) |
| MediStaff | **Dec 23 02:44 – Dec 24 07:43** member data queried via a system vulnerability. Noticed on the morning of Dec 23; **a second vulnerability on Dec 24** caused more leakage → app servers suspended, SMS notice Dec 24. ~65,000 members (45,000 doctors + 19,000 med students); ~80% of Korean doctors in their 20s–40s are members (company) |
| GC Biopharma | Dec 28: confirmed a leak of some internal business documents from an external attack, investigating with a security agency. INC Ransom claims **2,391,157 files / 1.72 TB** incl. CTD, manufacturing/quality and clinical docs, ~2-week negotiation deadline. Company: general business documents; no signs of personal data, core tech, or co-development secrets; **claimed volume is not verified** |
| Overlap | KMA, Misomall and MediStaff were all hit **Dec 23–24**. **Same attacker and exact volumes are unconfirmed** |
| Law / pattern | Twosome Place (LG CNS): 6 days (Dec 19 19:14 → Dec 25 09:16). KMA: 3 days (Dec 24 afternoon → Dec 27). **No statutory deadline** for a vendor to notify the client (PIPC answer to the National Assembly). The client must notify victims **within 72 hours of becoming aware** |
| Check today | ① Put a numeric notification deadline in the contract ② Night/weekend/holiday contact chain ③ Inventory of what you outsourced ④ Would you see a new admin account or bulk download the same day? |
| Unverified | KMA affected count, intrusion method, vendor name, when the vendor first knew / Misomall discovery date and intrusion path / MediStaff vulnerability type and leaked volume / GC Biopharma discovery date, leaked document content / whether the three attacks share an attacker |
| DM keyword | `KMA14` |

## What happened (4 incidents)

1. **KMA — breached on the 24th, told on the 27th when the vendor called.** An attacker entered the KMA website, created a new admin account and downloaded member data. KMA learned on Dec 27 via its website-building vendor, reported to KISA and PIPC the same day, and notified members by SMS/email with an apology on Dec 28. Leaked fields went beyond names and phone numbers: licence number, licence issue date, specialty, medical school, workplace, affiliated medical society, disciplinary status and dues. **Passwords were not leaked; the affected headcount is undisclosed (total membership ~140,000).** KMA said it will not send URLs or ask for bank/financial details. When the vendor first knew, the vendor's name and the intrusion route are not disclosed.
2. **Misomall — the shopping mall hospitals use: breached Dec 23–24, notified Dec 27.** Run by GC Mediation (a GC Biopharma group company), it sells drugs, devices and consumables to clinics, hospitals and animal hospitals; ~30,000 member organisations as of August. An attacker broke in on Dec 23–24, installed malware and queried the member/order database; members were emailed on Dec 27. Leaked: member name, ID, hashed password, email, mobile number; business member hospital name, representative, e-tax invoice, business registration number, provider number, licence number; orders/deliveries, encrypted refund account, board inquiries and **EMR system information**. GC Mediation is Korea's No.1 clinic EMR vendor ('Uisarang' for clinics, 'Yuparm' for pharmacies) — but the article only says **'EMR system information' was among the leaked items; it does not say the EMR software itself or patient records were breached.** Do not over-read it.
3. **MediStaff — blocked one hole, hit through another the next day.** A closed community for doctors and med students (~65,000 members this month; ~80% of doctors in their 20s–40s). From 02:44 on Dec 23 to 07:43 on Dec 24, member data was queried via a vulnerability. The company knew on the morning of Dec 23 and responded, but a **different vulnerability** on Dec 24 caused more leakage, so it suspended its app servers and texted members on Dec 24. Leaked: **encrypted** name, mobile number and doctor's licence number + **unencrypted** member number, date of birth, gender and member authentication information. The company says post/comment author data and chat content were not leaked.
4. **GC Biopharma — documents leaked, numbers disputed.** On Dec 28 GC Biopharma confirmed some internal business documents leaked from an external cyberattack and said it was investigating with a security agency and had patched vulnerable points. Ransomware group **INC Ransom** claims it stole 2,391,157 files / 1.72 TB including CTD, manufacturing, quality and clinical documents, and gave ~2 weeks to negotiate. The company says the confirmed material is **general business documents**, that no personal data, core R&D/manufacturing technology or co-development secrets were found leaked, and that **the claimed volume is not an objectively verified figure.** Keep the two statements apart.

## Timeline (2026, KST)

| Time | Event |
| --- | --- |
| Dec 19 19:14 | (Ref.) LG CNS confirmed unauthorized access to G-CSS (HR support service); Twosome Place's notice email arrived Dec 25 09:16 (about 6 days) |
| **Dec 23 02:44 – Dec 24 07:43** | **MediStaff** member data queried via a vulnerability |
| **Dec 23 morning** | **MediStaff** notices the attack and starts responding |
| **Dec 23–24** | **Misomall** intrusion → malware installed → member/order DB queried |
| **Dec 24 morning** | **MediStaff** second vulnerability → more leakage → app servers suspended, SMS notice to members |
| **Dec 24 afternoon** | **KMA** website intruded → unauthorized admin account created → member data downloaded |
| **Dec 27** | **KMA** learns via vendor call (3 days), reports to KISA and PIPC. **Misomall** emails members |
| Dec 28 | **KMA** SMS/email notice and apology; blocks attacker account, restricts admin creation and member downloads. **GC Biopharma** confirms and announces the internal document leak |
| Dec 28 | National Assembly forum on outsourced personal-data oversight — PIPC: notification duties/standards should go into model contracts and guidance; Rep. Kim Hyung-yeon to propose amendments by Q1 2027 |
| Dec 29 09:37 | Hankyung exclusive: KMA followed by MediStaff and Misomall chain hack — same attacker unconfirmed, leaked volumes still being assessed |

## Vendor notification deadline — Twosome 6 days, KMA 3 days, and the gap in the law

| Case | Breach / detection | Vendor told the client | Gap |
| --- | --- | --- | --- |
| Twosome Place (LG CNS HR system) | Dec 19 19:14 unauthorized access confirmed | Dec 25 09:16 notice email | ~6 days (~134 hours) |
| KMA (website vendor) | Dec 24 afternoon intrusion | Dec 27 vendor call | 3 days |
| (Ref.) Woori Bank (digital wallet vendor) | Around Sep 2025 exposure | Jun 30, 2026 | ~9 months |

- **Vendor → client**: Korean law **sets no deadline** for a vendor to report a leak to its client (PIPC answer to the National Assembly, via ChekRisk No. 23 / The News). EU GDPR Art. 33 says "without undue delay".
- **Client → victim**: must notify **within 72 hours of becoming aware**, and report to authorities when thresholds are met. A late vendor call delays that clock too.
- In the NHN Commerce case (Jan 2026), PIPC found the vendor in violation when victim notification missed the deadline even though the vendor had told its client. That means **who notifies victims should also be written into the contract**.
- A Dec 28 National Assembly forum discussed outsourcing oversight; Rep. Kim Hyung-yeon said he would propose amendments by Q1 2027. **Until then, the contract is the standard.**

## Open your contracts today — checklist

### ① Notification deadline — a number, not "without undue delay"

- Does your outsourcing/SaaS contract state the breach notification deadline **in hours**? ("Without undue delay" alone lets you argue over a day versus a week.)
- Does the clock start when **suspicion arises**, not when the investigation finishes?
- Does it flow down to **sub-processors**?
- Keep it shorter than 72 hours (the victim-notice baseline). If it is missing, don't wait for renewal — add a side agreement.
- Agree that the first notice need not be complete: split confirmed facts from unknowns, then update on a fixed cadence.

### ② Night/weekend contact chain — "who gets the call at 3 a.m.?"

- Is there a named person (and backup) on both sides for nights, weekends and holidays?
- Before a long holiday, actually test-call the main vendors' emergency numbers. These breaches landed around the Christmas holiday.
- Pre-agree the first-notice template: time noticed, affected systems, suspected data/people, containment, next update time.

### ③ Outsourced-data inventory — "who gave what to whom"

- For each vendor: data fields, record count, retention, deletion confirmation date. Flag resident registration numbers, licence numbers, business registration numbers, refund accounts and payroll data separately — as Misomall showed, business and EMR data can sit in one database.
- Decide who sends victim notices and authority reports; if the vendor sends on your behalf, verify delivery and gaps.

### ④ Admin accounts & privileges — "would a new account show up the same day?"

The point of the KMA breach is that **a new admin account appeared and nobody saw it for three days.** And as MediStaff shows, blocking one hole does not stop a second one.

- **Admin-account alerts/approval** — notify by mail/messenger the moment an admin account is created; two-person approval where possible.
- **Least privilege + MFA** — admin rights for the people and period needed only. Separate vendor accounts by purpose/vendor, with IP limits and expiry.
- **Host hygiene** — only root has UID 0; no empty password, `NOPASSWD` sudo or `PermitRootLogin yes`.
- **Audit trail** — auditd rules on `/etc/passwd`, `/etc/shadow`, sudoers; login records. A login account whose password changed in the last 30 days should be visible same-day.
- **Bulk-download detection** — alert/block when member data is queried or downloaded en masse in a short window.
- **Re-scan after patching** — don't stop at one hole; sweep the same class (auth bypass, privilege escalation, IDOR).

### Read-only check script — `check_admin_account_audit.sh`

Reads only `/etc` files on the host and the document folder you pass. No network calls, installs, file/account/permission changes or restarts. `--self-test` passes 22/22.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/124_kma_gc_breach_dec2026/check_admin_account_audit.sh
less check_admin_account_audit.sh

bash check_admin_account_audit.sh --self-test      # self-test 22/22
bash check_admin_account_audit.sh                  # read-only check of this host
bash check_admin_account_audit.sh --root / --docs-dir ./contracts --json
bash check_admin_account_audit.sh --quiet          # exit code only
```

| ID | Severity | What it looks for |
| --- | --- | --- |
| `ADM-UID0` | HIGH | non-root UID 0 account in `/etc/passwd` |
| `ADM-EMPTYPASS` | HIGH | empty password field in `/etc/shadow` |
| `ADM-NOPASSWD` | HIGH | `NOPASSWD` in sudoers / sudoers.d |
| `ADM-ROOTSSH` | HIGH | last `PermitRootLogin` in sshd_config is `yes` |
| `ADM-RECENT-USER` | WARN | UID 0 / UID≥1000 login account whose password changed within `--days` (default 30) |
| `ADM-NOAUDIT` | WARN | no audit rules on `/etc/passwd`, `shadow`, `sudoers` |
| `ADM-NOAUTHLOG` | INFO | no `auth.log`/`secure` login audit file |
| `SLA-NOCLAUSE` | WARN | no outsourcing/breach-notice clause in `--docs-dir` documents |
| `SLA-NONUMBER` | WARN | notice clause exists but no `N hour/day` numeric deadline |
| `SLA-OVER72` | WARN | notice deadline is longer than 72 hours |

Exit codes: `0` no HIGH/WARN · `1` HIGH/WARN found · `2` bad option / missing path.

## Confirmed vs unknown (as of 2026-12-29 10:05–10:40 KST)

- Confirmed: KMA timeline (Dec 24 afternoon → Dec 27 vendor call → Dec 27 KISA/PIPC report → Dec 28 SMS/email notice), leaked fields, passwords not leaked, affected count undisclosed, total membership ~140,000.
- Confirmed: Misomall (GC Mediation) Dec 23–24 intrusion, malware + DB query, Dec 27 email notice, leaked fields incl. EMR system information, ~30,000 member organisations.
- Confirmed: MediStaff Dec 23 02:44–Dec 24 07:43 query, notice Dec 23 morning → second vulnerability Dec 24 → app servers down + SMS notice Dec 24, ~65,000 members, ~80% of doctors in their 20s–40s.
- Confirmed: GC Biopharma Dec 28 statement, INC Ransom claim (2,391,157 files / 1.72 TB / CTD, clinical, manufacturing / 2-week deadline), company rebuttal ("general business documents; no signs of personal data or core tech; not verified").
- Confirmed: the three incidents fall on Dec 23–24, same attacker unconfirmed, volumes still being assessed, KISA reports and containment underway.
- Confirmed: Twosome 6 days (Dec 19 19:14 → Dec 25 09:16), PIPC's "no statutory deadline" answer, 72-hour victim notice, GDPR Art. 33.
- Unknown: KMA vendor name / when the vendor knew / intrusion route / affected count and volume / investigation request status; Misomall discovery date and intrusion path; MediStaff vulnerability type and volume; GC Biopharma discovery date, leaked document content, encryption status; whether one attacker did all three.

## Sources

- Hankyung (2026-12-29 09:37, updated 09:45) https://www.hankyung.com/article/202612286992i
- Hankyung TV (2026-12-29 09:37) https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=202612286992i
- Newming (2026-12-28 18:56, updated 12-29 09:39) https://newming.io/news-block/3012e3b3cf285c3fae195daa684b41d8
- Hangil Times (2026-12-29 01:28) https://www.hangiltimes.com/news/view.php?idx=152853
- Hankook Ilbo (2026-12-28 21:17) https://www.hankookilbo.com/news/article/A2026122821080000623
- JoongAng Ilbo (2026-12-28 18:55) https://www.joongang.co.kr/article/25491388
- Newsis (2026-12-28 19:47) https://www.newsis.com/view/NISX20261228_0003926595
- Newspim (2026-12-28 20:17) https://www.newspim.com/news/view/20261228001140
- MK (2026-12-28 19:57) https://www.mk.co.kr/news/society/12244527
- MediGate News (2026-12-28 21:02) https://www.medigatenews.com/news/742018175
- Korea JoongAng Daily (2026-12-28) https://www.koreajoongangdaily.com/korea/korean-medical-association-hack-exposes-doctors-personal-and-licensing-data/13043860
- Yonhap (2026-12-28 14:50) https://www.yna.co.kr/view/AKR20261228105700017
- Shinailbo (2026-12-28 17:21) https://www.shinailbo.co.kr/news/articleView.html?idxno=5100142
- EBN (2026-12-28 17:07, updated 18:36) https://www.ebn.co.kr/news/articleView.html?idxno=1735325
- Newspim (2026-12-28 18:45) https://www.newspim.com/news/view/20261228001114
- ChekRisk Daily Briefing No. 23 (2026-12-29) https://chekrisk.stibee.com/p/25
- MK (2026-12-28, Twosome/LG CNS 6 days) https://www.mk.co.kr/news/business/12243792

## Files in this folder

| File | What |
| --- | --- |
| `README.md` | Korean write-up (this file's counterpart) |
| `README_en.md` | English summary + checklist |
| `check_admin_account_audit.sh` | Read-only check script (`--self-test` 22/22, `--root`, `--docs-dir`, `--json`, `--quiet`) |
| `slides/` | 8-slide carousel (on publish: `slide_01·03·05.mp4` 5s silent, `slide_02·04·06·07·08.png`, PNG backups included) |
| `caption.txt` · `threads.txt` · `sources.md` | Instagram caption · Threads 3/3 draft · sourcing & fact-check notes |
