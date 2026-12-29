# Korean immigration websites hacked — personal data of about 398,000 foreigners possibly exposed (2026-12-29)

[한국어](README.md) | [English](README_en.md)

> Published 2026-12-29 19:33 KST · Instagram [@devsecops.kr](https://www.instagram.com/p/Dhh3w4qI09T/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/Dhh4CZVnyEA) → [2/3](https://www.threads.com/@devsecops.kr/post/Dhh4LdpH-V7) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhh4TZHH2gw) · DM keyword `MOJ398`

Three immigration-related websites run by Korea's Ministry of Justice (MOJ) were hit by external attacks, with personal data of about **398,000 foreigners** estimated to have been leaked: **K-ETA (electronic travel authorisation) about 12,000 records (attacked 12/13), Visa Portal about 352,000 (12/14), and HiKorea about 34,000 (about 9,700 on 12/14 plus about 24,000 on 12/19)**. MOJ said on 12/29 the figure is based on abnormal-access records analysed so far and is **provisional until the Personal Information Protection Commission (PIPC) investigation confirms it**.

> In one line: **HiKorea blocked access and checked for weaknesses after the 12/14 attack, yet was breached again on 12/19 through bulk lookups. Names were not in the HiKorea list, but residence status (visa type) was — and migrant legal advisers warned that this field can expose asylum applicants and crime victims whose cases are in court.**

## At a glance

| Item | Detail |
| --- | --- |
| K-ETA | attacked 12/13 · about **12,000** records — pre-travel entry authorisation for visa-free visitors |
| Visa Portal | attacked 12/14 · about **352,000** records — visa application data |
| HiKorea | 12/14 about **9,700**, 12/19 about **24,000** · about **34,000** total — residence data |
| Total | about **398,000** (provisional; to be confirmed by PIPC investigation) |
| Reportedly exposed fields | name, date of birth, nationality, passport number, contact number, residence status (visa type), permit expiry date — varies by site and individual |
| HiKorea fields | per reports, **names not included**; passport number, nationality, date of birth, residence status, expiry date included |
| MOJ actions | individual notices from 12/22 by email/text where contacts were known, website notices, **lookup service suspended**, weakness remediation, report to PIPC and police referral, official apology |
| How to check | fill in the form attached to the **12/28 HiKorea notice** (Korean/English) → `seoulimmigration@korea.kr` · questions **1345**, from abroad `+82-2-1345` |
| Phishing warning | official replies **never ask you to click a link, open an attachment, or give passwords or bank details** |
| Unknown | which weakness was used, whether the same attacker is behind both attacks, the number of unique people behind the record count |
| DM keyword | `MOJ398` |

## What happened

- **Dec 13** K-ETA was attacked (about 12,000 records estimated).
- **Dec 14** Visa Portal (about 352,000) and HiKorea (about 9,700) were attacked.
- **Dec 19** HiKorea was attacked again (about 24,000 more). Per CyberSIXT citing Kyunghyang Shinmun and MOJ, the Dec 19 attack was a **bulk query at 10:14 UTC (19:14 KST)**; MOJ had blocked access and looked for weaknesses after the first attack but did not prevent the second.
- MOJ announced its analysis on Dec 29; the final figure is to be confirmed by the PIPC investigation.

## Why the visa type matters

- Residence status can reveal **who applied for asylum**, so a home country could learn of it, a group of **legal advisers for migrants warned**.
- **One visa type is given only to victims of serious crimes such as sexual violence while their case is in court** — the visa type could expose that the person is a victim and that a case is ongoing.
- That is why the HiKorea data is sensitive even without names.

## How to check whether you are affected

1. Download and fill in the form attached to the **Dec 28 HiKorea notice** at `hikorea.go.kr` (Korean and English versions).
2. Send it to **`seoulimmigration@korea.kr`** with nationality, name, date of birth, sex and passport number.
3. The answer comes by email **only if the details match** the HiKorea records.
4. Questions: **1345**; from abroad **`+82-2-1345`**.

**Phishing warning**: official replies do not ask you to click links, open attachments, or provide passwords or bank details.

## Still unknown

- Which weakness was exploited.
- Whether the Dec 14 and Dec 19 attacks are by the same attacker (link to the Dec 13–14 K-ETA/Visa Portal attacks also unconfirmed).
- The actual number of affected people — 398,000 is a record count, not a unique-person count.
- Exact intrusion path and scope of each HiKorea attack.

## Practitioner guide: bulk-lookup defence checklist

See [`check_rate_limit_audit.md`](check_rate_limit_audit.md) (Korean) for the full checklist. In short:

1. **Inventory lookup endpoints** that work without login or by number only.
2. **Object-level authorisation** + mask names and numbers in responses.
3. **Rate limits on three axes**: IP, account/session, and target number — plus enumeration detection (many different numbers from one session).
4. **Minimise response fields**; never expose residence status by default.
5. **Detect, block, recheck**: alert on lookup volume/failure spikes, then verify 24–72 h later that the path is still closed and no variant bypass exists.
6. **First 24 hours after an incident**: suspend affected lookups, report to PIPC/KISA, notify data subjects, and state clearly that official replies never ask for link clicks or passwords.

## What the `MOJ398` DM contains

- Plain-language summary of this document
- Steps to check your data (HiKorea Dec 28 form → `seoulimmigration@korea.kr` · 1345)
- [`check_rate_limit_audit.md`](check_rate_limit_audit.md) — bulk-lookup defence checklist

## Sources

- Yonhap, 2026-12-29 18:30 — <https://www.yna.co.kr/view/AKR20261229170300004>
- Newspim, 2026-12-29 18:36 — <https://www.newspim.com/news/view/20261229001154>
- Maeil Business, updated 2026-12-29 18:53 — <https://www.mk.co.kr/news/society/12245382>
- Reuters, 2026-12-29 — <https://www.streetinsider.com/Reuters/South+Korea+says+398%2C000+foreigners+personal+information+leaked+in+website+hacks/27519998.html>
- CyberSIXT, 2026-12-29 (citing Kyunghyang Shinmun and HiKorea notices) — <https://cybersixt.com/originals/hikorea-data-leak>
