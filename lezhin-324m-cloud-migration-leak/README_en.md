# Lezhin Entertainment: 3.24 million records leaked — what stayed behind after the cloud migration

[한국어](README.md) | [English](README_en.md)

On 3 December 2026 Lezhin Entertainment, the company behind Lezhin Comics, reported a personal data breach to Korea's Personal Information Protection Commission. Its account of the cause is a **migration of existing server data into a cloud environment**, and the leaked data is described as **data that remained in an old storage location**. This document keeps to what the official notice and press reports establish, then ends with checks a service with the same shape can run today. Verified as of 2026-12-03 (KST).

## In short

| Question | Answer |
| --- | --- |
| How much | About **3.24 million records** where date of birth and email appear together, plus about **49,000 customer support tickets**. The figure comes from press reports; the official notice does not state a number |
| Who is affected | Customers who signed up **before June 2024**. Anyone who joined from July 2024 on is not affected (official notice) |
| What was exposed | ID and date of birth / name, phone number, address and refund bank account **stored in encrypted form** / customer support history (official notice) |
| Passwords | The company says passwords were not leaked |
| When it was found | Indicators found on 2026-11-30, reported to the commission on 2026-12-03 |
| Cause | Per the company: data was moved from existing servers to a cloud environment, and the leaked data came from an old repository, unrelated to the systems in production |
| Not established | The intruder, the first point of leakage, the attack path, and when or how the remaining copies were disposed of |

## What is confirmed, and by whom

**Official notice (Lezhin Comics support notice, 2026-12-03)**

- Indicators of leakage of IDs and other data from before June 2024 were confirmed on 30 November 2026, with emergency measures taken and the incident reported to the authorities.
- Items confirmed as leaked or possibly leaked: (1) ID and date of birth, (2) name, phone number, address and refund bank account stored in encrypted form, (3) customer support history.
- Customers who joined from July 2024 onward are not affected.
- Passwords were not leaked.
- Affected customers are being notified individually by the email on file, with an incident desk at `help_incident@lezhin.com` (CR team).
- Customer guidance: watch for phishing calls, texts and emails; the company does not ask for passwords, payment details or verification codes by phone or text; **be especially careful with contacts that mention the content of a past support ticket**; change your password or identity-verification answer if it is your date of birth.

**From press reports (quoting the company)**

- The 3.24 million figure and the ~49,000 support tickets (Hankyung 09:42, Money Today 10:03).
- That the cause was a migration from existing servers into a cloud environment.
- No secondary-harm reports received so far.
- A full audit of data migration and retention history, plus a broader rebuild of information security.

The numbers differ between notice and press because the notice does not yet state a scale; 3.24 million counts records where date of birth and email appear together.

## What is not established

- The intruder and the first point of leakage. Press reports say the exact timing has not been disclosed.
- The path (external compromise versus a misconfiguration during migration) and the vulnerability class.
- When and by what standard the old copies were deleted or isolated.
- Whether only ciphertext left for the encrypted fields, or keys and decryption rights with it.

## Why this is a migration problem

A migration project tends to end with "is the data in the new system?" Incidents usually come from **the copies that stay behind after the move**.

| Left after migration | Common state | What to check |
| --- | --- | --- |
| Old server volumes and disks | Stopped but never reclaimed | Actual deletion including snapshots and AMIs, and where the encryption keys live |
| Backup archives | Years of offsite or tape copies | Retention period, who can restore, tape destruction records |
| Migration staging buckets and DBs | Left in place after the move | Public access block, bucket policy, IAM, lifecycle rules |
| Dev and QA copies | Straight copies of production | Masking, accessor list, expiry date |

The support history deserves particular attention. ID, date of birth and phone number sit in structured columns that masking tools cover; support tickets mix attachments, free text and agent notes, so they often escape the same standard. The notice's warning about contacts that mention ticket content follows from that: once support history is out, a caller can cite it to build trust.

Encrypted fields also need a second look. "Stored encrypted" describes the moment of storage. If the leaked copy carries the key, or a path remains that can decrypt with the same account or KMS key, ciphertext stops being a defence.

## Three checks to run today

1. **Inventory and retire the remaining copies**
   Put old volumes, snapshots, AMIs, backup archives, staging buckets, staging DBs and dev copies on an asset list. Keep public access blocked and IAM at least privilege until deletion is verified. A "migration complete" tick means the data is in the new place, not that it left the old one.

2. **Set retention for unstructured data, then destroy it**
   Decide the retention period for support tickets, attachments and log-like data first, then actually destroy what has expired. If selection depends on someone remembering, it slips every quarter. Pair lifecycle rules with a deletion job.

3. **Follow the key path of encrypted fields**
   List which key encrypts each field and where decryption happens, then check KMS and key access logs. See whether the account and service role used for the migration still exist, and whether that role can still reach the leftover copies.

## Check script

`check_migration_storage.sh` is **read-only**. It queries leftover storage and public exposure through the AWS CLI and only lists local backup paths. It contains no delete or modify calls.

```bash
# Whole account, all regions, keep the output
./check_migration_storage.sh --all-regions --days 365 | tee migration-audit-$(date +%F).txt

# A single region and profile
./check_migration_storage.sh --region ap-northeast-2 --profile prod-readonly

# List local backup directories (permissions, size, stale files)
./check_migration_storage.sh --local /backup --local /var/lib/migrated
```

What the script looks at is tabulated in `migration-residue-checklist.md`.

## Sources

- Lezhin Comics support notice, "2026-12-03 개인정보 유출에 따른 사과 및 안내문" — https://www.lezhin.com/ko/help/notice?item=1796255464060115
- Hankyung, 2026-12-03 09:42 — https://www.hankyung.com/article/202612036488i
- Money Today, 2026-12-03 10:03 — https://www.mt.co.kr/culture/2026/12/03/2026120309417878871
- NBN Economy TV, 2026-12-03 10:36 — https://www.nbntv.co.kr/news/articleView.html?idxno=4028361

Patch, isolation and notification decisions belong to your organization's privacy policy and legal review. This document exists to organize confirmed facts and provide check items.
