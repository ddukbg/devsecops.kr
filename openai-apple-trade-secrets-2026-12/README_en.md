# OpenAI vs Apple — counterclaims over AI device trade secrets (Dec 2026)

[한국어](README.md) | [English](README_en.md)

Compiled on 1 December 2026. It collects the complaint and counterclaims, a case timeline, and a read-only check for offboarding and personal-account exposure. **Everything below is an allegation by one side; no court has made a factual finding.**

## The case

| Item | Value |
| --- | --- |
| Case | Apple Inc. v. Liu et al. |
| Docket | 5:26-cv-07078-EJD (N.D. Cal., San Jose) |
| Judge | Edward J. Davila (discovery: Nathanael M. Cousins) |
| Filed | 2026-07-10 (Dkt. 1) |
| Counterclaims | 2026-11-27 (Dkt. 217, 81 pages, 12 causes of action) |
| Fact discovery cutoff | 2027-03-12 |
| Jury trial | 2027-07-19 09:00 |

## Timeline

| Date | Event | Document |
| --- | --- | --- |
| 2024-02-02 | Tan's last day at Apple | Proposed amended complaint, Dkt. 218 ¶3 |
| 2025 | OpenAI acquires io for $6.5bn | BBC, 2026-11-28 |
| 2026-07-10 | Apple sues for trade secret misappropriation and breach of contract | Dkt. 1 |
| 2026-08-03 | Apple serves its first identification of 104 trade secrets | Dkt. 218 ¶40 |
| 2026-10-16 | Stipulated order: no use or disclosure of Apple information, forensic images of devices; preliminary injunction motion deemed moot | Dkt. 188 |
| 2026-10-28 | Case management order sets trial and discovery cutoff | Dkt. 198 |
| 2026-11-27 | Defendants withdraw their motion to dismiss (Dkt. 216) and file answer and counterclaims | Dkt. 217 |
| 2026-11-30 | Apple moves for leave to amend, expanding to 481 trade secrets (not yet granted) | Dkt. 218 |

## What Apple alleges

- **Chang Liu**, eight years at Apple as a senior system electrical engineer, left in January 2026. An Apple-issued work laptop he did not return had been authenticated to Apple's network; while at OpenAI he used a former colleague's Apple-issued work computer, and exploited a rare, previously unknown authentication bug to reach Apple's shared network folders and download dozens of confidential files. Apple says it fixed the bug quickly and that server logs show the few other affected users did not access its information.
- **Tang Yew Tan**, 24 years at Apple and VP of product design for iPhone and Apple Watch, now OpenAI's chief hardware officer. Apple alleges he used Migration Assistant to clone his work MacBook shortly before his last day on 2 February 2024 and moved the material to a personal MacBook Air, and that forensics identified several hundred Apple confidential files.
- **Recruiting.** Apple alleges candidates were told to bring CAD files and prototypes to interviews, and that an internal "Need to Know" document describing departure security procedures was shared with employees before they gave notice.
- **Scope.** Apple identified 104 trade secrets on 3 August and moved on 30 November to expand that to 481. Leave to amend has not been granted.

## What OpenAI alleges

- **"Employee X"** joined OpenAI on 2 December 2025 and left on 2 June 2026, returning to Apple. His scope moved from camera and optics quality to enclosures, finishing, inspection and manufacturing quality. OpenAI alleges he sent inspection and manufacturing documents to personal email and personal phone numbers, including Chinese and Singapore numbers, and sent six archives the day before his last day, then briefed Apple's Asia Pacific operations leadership in July 2026.
- **Personal-account practice.** OpenAI alleges Apple encouraged employees to keep work files in personal iCloud accounts and conduct business over personal iMessage, leaving work and private material inextricably mixed. On that account, departing employees cannot separate the two, deleting risks a spoliation claim, and iCloud sync can restore what was deleted. OpenAI also alleges Apple applied none of the controls normally attached to personal-device use — MDM, MAM, strong passwords, access through secured cloud services.
- **Suppliers.** OpenAI alleges Apple asked shared suppliers to identify OpenAI projects and staff, moved OpenAI anodizing work to a night shift after objecting to shared timing, and reallocated purchasing away from suppliers serving OpenAI.
- **Twelve causes of action** — DTSA (OpenAI and io), interference with contract, two unfair-competition claims (IP agreements; personal-account practices), declaratory relief under §16600 (Liu), invasion of privacy (Liu), §17200 (Liu), CFAA (Liu), California Penal Code §502 (Liu), declaratory relief under §16600 (Tan), §17200 (Tan), and §16600.5 (Tan).

## Apple's response

- "This case is about OpenAI employees deliberately stealing, accessing, and using Apple's secret and confidential information … not about inadvertent retention of Apple information."
- OpenAI "has already been ordered to stop using Apple's confidential information" — a reference to the stipulated order the court entered on 16 October (Dkt. 188), which the parties proposed and which makes no finding of theft.
- Apple says employees are trained on confidentiality, told to keep personal and professional files separate, and reminded to return proprietary material when they leave.

## What to check in your own organisation

The practical question this case keeps returning to is whether accounts, devices and sessions were actually closed at the point of departure.

1. **On the day notice is given** — disable the account, revoke OAuth tokens and API keys, end SSO sessions, confirm device return. Confirm return from authentication records or MDM check-in, not the asset list.
2. **Device-level trust** — sessions and client certificates left on shared or colleagues' machines; revoke them per person.
3. **Personal cloud** — managed Apple IDs, iCloud Drive sync blocked, no work over personal iMessage. DLP and CASB do not see inside a personal iCloud account.
4. **Egress** — personal mail attachments, archive creation, USB and external storage; record them as event logs rather than reconstructing after the fact.
5. **Access logs** — shared folders and anomalous paths. In this case server logs are how Apple narrowed the blast radius of the authentication bug.
6. **Supplier contracts** — no staff-allocation or information demands, separation of shared lines, audit rights.

## Check script

Read-only, on a macOS host. It changes nothing and only reads what the current user can see without administrator rights.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/openai-apple-trade-secrets-2026-12/check_offboarding_gaps.sh
bash check_offboarding_gaps.sh
bash check_offboarding_gaps.sh --csv   # table output
```

Checks: MDM enrolment, signed-in iCloud accounts, iCloud Drive sync folders, local users and admin group, FileVault status, recent logins.

## Sources

- Complaint: `Apple Inc. v. Liu`, Dkt. 1 (2026-07-10) — https://www.courthousenews.com/wp-content/uploads/2026/07/apple-OpenAI-complaint.pdf
- Answer and counterclaims: Dkt. 217 (2026-11-27) — https://storage.courtlistener.com/recap/gov.uscourts.cand.474095/gov.uscourts.cand.474095.217.0.pdf
- Proposed amended complaint: Dkt. 218 (2026-11-30, Exhibit A) — https://9to5mac.com/wp-content/uploads/sites/6/2026/11/Apple_Inc_v_Liu_et_al__candce-26-07078__0218.1.pdf
- BBC (2026-11-28) — https://www.bbc.com/news/articles/cm15ekqvlezeo
- The Verge (2026-11-30) — https://www.theverge.com/ai-artificial-intelligence/1046922/openai-apple-trade-secrets-countersuit
- Reuters (2026-11-27) · MacRumors (2026-11-30) · 9to5Mac (2026-11-27) · Washington Examiner (2026-11-27) · Business Insider (2026-12-01, 481 trade secrets)

## Not verified

- Damages figures behind each of the twelve claims are not public.
- The number of employees whose devices were imaged under the 16 October order is not stated in the order; the figure of 14 reported in the press is not sourced to the order.
- Whether leave to amend is granted, and whether Apple has answered the counterclaims, were unconfirmed as of 2026-12-01.
- Technical details of the authentication bug (CVE, affected scope) have not been published.
