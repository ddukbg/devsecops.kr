# Post 145 OLDDOOR — Three New Year data-exposure cases in Korea, all left-open doors

[한국어](README.md) | [English](README_en.md)

> Sources: Yonhap News 2027-01-02 15:34 <https://www.yna.co.kr/view/AKR20270102053500061> · Newsis 16:08 <https://www.newsis.com/view/NISX20270102_0003932730> · News1/Financial News 16:28 <https://www.fnnews.com/news/202701021628012563> · DailySecu via InsBee 2027-01-02 <https://www.getinsbee.com/ko/articles/news-6c333c33e80c> <https://www.getinsbee.com/ko/articles/news-36992f412b7f> · Verit Audit <https://veritaudit.com/threat-intelligence/8cdedfce-4237-407f-a952-41dd1b21134d> · Korea Organ Donor Program notice 2027-01-01 <https://www.donor.or.kr/home/board/boardView.asp?bbsIdx=27584&bcfIdx=1&menuId=notice> · TMC Insight 2027-01-01 <https://insight.tmcnet.com/insight/cheoeum-soft-hack-prompts-actoz-soft-and-donor-data-warnings-463763>
> Compiled: @devsecops.kr · Post 145 · sources checked 2027-01-02 KST
> Card news (Orb Minimal · Zigzag Story · deep navy with amber/crimson) is 8 slides (1080×1350) in `slides/`, with three 5-second silent motion MP4s (1·3·5).
> **Published: shared on Instagram at 19:55 KST and on Threads in three posts at 19:58–20:01 KST, 2027-01-02.** Instagram <https://www.instagram.com/p/DhsNgKYo4zn/> · Threads <https://www.threads.com/@devsecops.kr/post/DhsN6Cjk3kF> → <https://www.threads.com/@devsecops.kr/post/DhsODvmE11r> → <https://www.threads.com/@devsecops.kr/post/DhsOLpgE-hJ>

## At a glance

- **What happened**: Three personal-data leak or possible-leak cases in Korea in the first two days of 2027. None was a new attack technique; all three came from **accounts, keys and data that were still left in place**.
  1. **Siheung Industry Promotion Agency** — an outsider accessed some staff mail accounts on a **former groupware** system (Dec 8 and 16, 2026) and downloaded mail and attachments. The agency **noticed only on Dec 30 at 17:38 (a 22-day delay)** and posted an apology on Dec 31.
  2. **SevenElec 'Health&You'** — intrusion Dec 10–20 with a **stolen access key**, member-list lookup Dec 16, exfiltration Dec 19, detected Dec 23; the key was blocked and passwords/signing keys rotated. Scope includes blood pressure/glucose/sleep readings, meal diary, counselling notes, **AI coach conversations**, and **withdrawn members' and guardians' data**.
  3. **Cheoeumsoft 'MyMailer'** — unlawful access to the email-delivery contractor's server (believed before Dec 24, confirmed by the contractor Dec 30). Two customers — the **Korea Organ Donor Program** (name, email address, membership number) and **Actoz Soft / Final Fantasy XIV** (email, account name) — warned of possible exposure. **Neither has confirmed an actual leak; both are investigating.**
- **Why it matters**: Resident registration numbers, bank account numbers, ID/bankbook copies and résumés left in mail and attachments feed impersonation and identity fraud. Health readings, counselling notes and AI coach chats enable targeted phishing posing as hospitals or insurers. A real name, membership number or account name paired with an email address makes phishing far more convincing.
- **Still unknown**: leak size/item breakdown at Siheung (not disclosed); affected headcount and whether photos/attachments leaked at Health&You; whether an actual leak occurred and how many people are affected at the two Cheoeumsoft customers. **The 1.2 million figure is the Donor Program's cumulative registrations since 1991 — not the number of people affected.**
- **Do now**: ① Do not open links or attachments in messages impersonating these organizations (delete messages sent to the agency's address in December asking for passwords or attachment views) ② Change passwords and stop reusing them across services ③ If your resident or bank account number was involved, check for identity fraud and financial damage (112 / your bank; privacy hotline 118).
- **For practitioners**: close retired systems, old mail accounts and external-forwarding features immediately / reconcile issued access keys against approval records and revoke them; review retention basis and destruction procedures for withdrawn members' data / minimize names, membership numbers and account names left with email contractors, and check incident-notification clauses and emergency contacts.
- Read-only check script: [`check_legacy_exposure.sh`](check_legacy_exposure.sh) (built-in `--self-test` **14/14**, no network, no file changes).

## 1. The three cases at a glance

| # | Target | What was left open | When it was noticed and what was done |
| --- | --- | --- | --- |
| 1 | Siheung Industry Promotion Agency | Some staff mail accounts on a **former groupware** system. Suspected outsider access; mail and attachments downloaded | Access Dec 8 09:49–10:55 (estimated) and Dec 16 → **noticed Dec 30 17:38** → external forwarding restricted, reported to authorities → apology Dec 31 |
| 2 | SevenElec 'Health&You' | Server intrusion with a **stolen access key**. Member list viewed, data exfiltrated. **Withdrawn members' and guardians' data** was still stored | Intrusion Dec 10–20 → member list Dec 16 → exfiltration Dec 19 → detected Dec 23 → key blocked, passwords/signing keys rotated, reported to PIPC and KISA |
| 3 | Cheoeumsoft 'MyMailer' | Unlawful access to the **email-delivery contractor's** server; one contractor affected two customers | Believed to start before Dec 24 → contractor confirmed Dec 30 → mail delivery paused. Donor Program notice Jan 1, Actoz Soft notice Dec 31 |

- The three cases are not directly connected. What they share: **a retired system, a stolen key, old data still stored, and a trusted contractor**.
- Siheung was reported by Yonhap, Newsis and News1 on the same day. Health&You is covered by DailySecu (summarized by InsBee) and Verit Audit. Cheoeumsoft is documented by the official donor notice plus DailySecu/InsBee and TMC Insight.

## 2. Siheung Industry Promotion Agency — intrusion Dec 8, noticed Dec 30

| Item | Detail |
| --- | --- |
| Intrusion | 2026-12-08 09:49–10:55 (estimated) and 2026-12-16 (News1, Yonhap, Newsis) |
| Target | Some staff mail accounts on groupware the agency used in the past |
| What was taken | Part of mail exchanged with colleagues and external business contacts, plus attachments |
| Detection | 2026-12-30 17:38. External forwarding restricted, access logs secured, reported to the Personal Information Protection Commission and other authorities |
| Apology | Posted on the agency website 2026-12-31, warning about impersonation messages |
| Potentially exposed | Name, phone number, address, email, resident registration number, bank account number, ID/bankbook copies, résumé, etc. (varies by person) |
| Scale | Exact scope and item breakdown still being determined (not disclosed) |
| Guidance | Delete messages received at the agency's mail address in December that ask for a password or attachment view. Beware of impersonation fraud and identity theft. Report financial damage to 112 and the bank |

- **22 days**: first intrusion (Dec 8) to detection (Dec 30). Counting from the Dec 16 access, 14 days.
- Note: the agency's official wording is that information "may have been leaked"; exact scale and items are still being confirmed.

## 3. SevenElec 'Health&You' — one access key reached blood pressure readings and AI coach chats

| Item | Detail |
| --- | --- |
| Intrusion | 2026-12-10 to 12-20, unauthorized server access using a stolen access key |
| Exfiltration | Member list looked up Dec 16; data exfiltrated Dec 19 |
| Response | Detected Dec 23 → access key blocked, passwords and signing keys rotated, reported to PIPC and KISA |
| Scope | Identity/account data, blood pressure · blood glucose · sleep readings, meal diary, survey answers, counselling notes, **AI coach conversations**, **withdrawn members' and guardians' data** |
| Not disclosed | Number of affected people and total volume; whether photos or attachments leaked (under investigation) |
| Issues raised | Retention basis and destruction procedure for withdrawn members' data; risk of targeted phishing posing as hospitals or insurers; whether public health program systems were affected |
| User action | Change passwords and also check other services that reuse the same password |

- The articles do not say how the access key was stolen (unconfirmed).

## 4. Cheoeumsoft 'MyMailer' — one contractor tripped two customers

| Item | Detail |
| --- | --- |
| Incident | Unlawful external access to the server of email-delivery contractor Cheoeumsoft. Believed to start before 2026-12-24, confirmed by the contractor Dec 30. Cheoeumsoft paused mail delivery |
| Product | Cheoeumsoft's email delivery solution **MyMailer** |
| Korea Organ Donor Program | Notice 2027-01-01. Potentially exposed: **name, email address, membership number**. No leak confirmed so far; investigating. No indication that donation details or medical information leaked. Server isolated, evidence preserved, authorities notified |
| Actoz Soft (Final Fantasy XIV) | Notice on the game site 2026-12-31. Potentially exposed: **email, account name**. Suspected window Dec 25 01:00–01:36; learned Dec 28 16:19. Does not request passwords, verification codes or payment details |
| Actual leak | **Not confirmed for either organization (investigating).** Affected headcount not disclosed |
| The 1.2 million figure | About 1.2 million cumulative registrations since the foundation's 1991 establishment — **not the number of people affected** |
| Unknown | Intrusion path and exploited vulnerability are not known |

- Both customer notices are advance warnings of **possible** exposure. Do not describe them as confirmed leaks.
- Actoz Soft's Dec 25 01:00–01:36 window concerns suspected exposure of its own users' data; it does not mean the whole contractor intrusion lasted 36 minutes (TMC Insight).

## 5. Do now

### Individuals

1. **Do not click impersonation links or attachments** — these organizations do not ask for passwords, money transfers or attachment views. Delete December messages sent to the agency's address asking for password entry or attachment viewing. Call the organization's official number to verify.
2. **Separate and change passwords** — change other services that reuse the same password, log out and back in to clear leftover sessions.
3. **Check identity fraud and financial damage** — if your resident or bank account number was involved, check for identity fraud and unauthorized transfers. Financial damage: 112 and your bank. Privacy counselling: 118 (privacy infringement call center), 1833-6972 (Personal Information Dispute Mediation Committee).

### Practitioners — three doors to close

1. **Close retired systems and old mail now** — block old groupware accounts and external forwarding first; check whether retired systems still hold accounts and data.
2. **Revoke access keys, destroy withdrawn-member data** — reconcile issued keys against approval history and revoke/rotate suspicious ones; rotate passwords and signing keys; review retention basis and destruction procedures for withdrawn members.
3. **Contractor emergency contacts and data minimization** — minimize names, membership numbers and account names left with email contractors; check incident notification clauses, emergency contacts and account separation.

### Check script — `check_legacy_exposure.sh`

Read-only, no network, no file changes. Exit codes: 0 (no FAIL), 1 (FAIL found), 2 (usage/input error).

```bash
bash check_legacy_exposure.sh --path ./my-app
bash check_legacy_exposure.sh --path ./old --path ./new --json
bash check_legacy_exposure.sh --self-test
```

| Code | Severity | What it checks |
| --- | --- | --- |
| LEG-001 | WARN | Abandoned mail/backup/export archives (`.eml` `.mbox` `.pst` `.sql` `.bak` `.csv` `.xlsx`) |
| LEG-002 | FAIL | Plaintext SMTP/mail/API credentials, access keys, Bearer tokens (placeholders skipped) |
| LEG-003 | FAIL | Credential or private-key files readable by group/others (`.env`, `id_rsa`, `*.pem`, `*.key`, etc.) |
| LEG-004 | WARN | Credential/private-key file present |
| LEG-005 | WARN | Long-term retention traces of withdrawn/dormant/temporary data (`withdrawn`, `dormant`, `deleted_at`, etc.) |

- `--self-test` **14/14 passed**. This is a heuristic — **absence of files does not prove safety**, and the script always prints that warning.
- The checks and the three practitioner items are general guidance derived from the causes and investigation issues in these three cases; they are not an official recommendation of any particular organization.

## 6. Confirmed vs unconfirmed

| | Content |
| --- | --- |
| Confirmed | Siheung intrusion/detection times and potentially exposed items (3 outlets) / Health&You intrusion window, scope, Dec 23 response (2 outlets) / Cheoeumsoft access before Dec 24, contractor confirmation Dec 30, potentially exposed items at both customers (official notice + 2 outlets) |
| Unconfirmed | Siheung leak size and item breakdown / Health&You affected headcount, photo/attachment leak, how the access key was stolen / Cheoeumsoft actual leak, headcount, intrusion path, exploited vulnerability / attacker attribution for all three |
| Avoid overstating | The two Cheoeumsoft customers are at the "possible exposure" notice stage. 1.2 million is cumulative registrations, not affected people. Actoz's Dec 25 01:00–01:36 is a suspected window |

## 7. Links

- Yonhap (2027-01-02 15:34): <https://www.yna.co.kr/view/AKR20270102053500061>
- Newsis (2027-01-02 16:08): <https://www.newsis.com/view/NISX20270102_0003932730>
- News1/Financial News (2027-01-02 16:28): <https://www.fnnews.com/news/202701021628012563>
- DailySecu via InsBee — Health&You: <https://www.getinsbee.com/ko/articles/news-6c333c33e80c> · original <https://www.dailysecu.com/news/articleView.html?idxno=210665>
- Verit Audit — Health&You: <https://veritaudit.com/threat-intelligence/8cdedfce-4237-407f-a952-41dd1b21134d>
- DailySecu via InsBee — Cheoeumsoft: <https://www.getinsbee.com/ko/articles/news-36992f412b7f> · original <https://www.dailysecu.com/news/articleView.html?idxno=210664>
- Korea Organ Donor Program notice (2027-01-01): <https://www.donor.or.kr/home/board/boardView.asp?bbsIdx=27584&bcfIdx=1&menuId=notice>
- TMC Insight (page date 2027-01-01): <https://insight.tmcnet.com/insight/cheoeum-soft-hack-prompts-actoz-soft-and-donor-data-warnings-463763>

## 8. Publishing

- 8 slides at 1080×1350 (4:5) — slides 1·3·5 are 5.0s silent motion MP4s, 2·4·6·7·8 are PNG
- Template: Orb Minimal · Zigzag Story (deep navy + warm amber `#FFB054` / crimson `#FF6068`)
- Evidence: browser print PDFs in `evidence/raw/`, text-only crops in `evidence/crops/` (no news photos, logos or portraits)
- Caption, Threads and BGM notes: `caption.txt`, `threads.txt`, `bgm.txt`
- Newspic Partners: `partners.newspic.kr/search/searchWord?word=개인정보유출` redirected to `login?ref=NO_LOGIN` — skipped, no affiliate line or trailing Threads reply
- Detailed fact table: [`sources.md`](sources.md)
