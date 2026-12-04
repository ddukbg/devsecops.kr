# 2026-12-04 Korea: finance and MSP breach chain — Saltware AWS keys, NH Investment, Welcome Payments, Coupang ISMS-P, KDB

[한국어](README.md)

Five separate breaches surfaced in Korea on 2026-12-04. What they share is the entry point: not the payment or account ledger, but the **query and admin screens exposed to the outside**. Access handed to partners and third-party operators became the path in.

## 1. Saltware (FitCloud) — MSP admin account hijacked, customer AWS keys judged leaked

| Item | Detail |
| --- | --- |
| Occurred | 2026-12-02 (customer check baseline 18:00 same day) |
| Notified | Customer notice sent 2026-12-03 |
| Path | External attacker hijacked a FitCloud account, entered internal systems, stole Saltware's administrator credentials, and accessed some customers' AWS accounts without authorisation |
| Judged leaked | Customers' **access keys** provided for AWS cost queries |
| Not disclosed | Number of affected customers, what was viewed per account, how the first account was hijacked, whether KISA was notified |
| Company scale | ~500 managed cloud customers per the FY2025 annual report (company size, not breach size) |

What Saltware asked customers to do:

1. Deactivate and delete AWS access keys — reissue IAM keys, delete root keys without reissuing
2. Change FitCloud passwords and register MFA
3. Check for resources you did not create and unusual spend since 2026-12-02 18:00
4. Review CloudTrail for unexplained activity by the `SaltwareCrossAccount` role and the keys you provided

> **Practice note**: when the party you handed a key to is breached, your account opens. Do not stop at rotation — establish from CloudTrail what that key read or changed. Events older than the default 90-day event history are unrecoverable.

## 2. NH Investment & Securities — 2,859 more customers, 7,901 confirmed in total

| Group | People | Data |
| --- | --- | --- |
| 12-01 first notice | 5,042 employees and partner staff | Name, employee number, department |
| 12-01 first notice | ~60 customers | Partial data |
| 12-04 additional | 2,859 customers | Name, account number, account type |
| Total | **7,901** | Withdrawal and trading data not exposed |

- Anomalous activity detected by internal monitoring on 12-02; the IP was blocked and the regulator received a corrected filing.
- The company says this was not a second intrusion — it came from re-examining the first leak.
- Website services were paused and an apology posted in the MTS app.

## 3. Welcome Payments — fourth notice, 35 of 1,327 people with masked card numbers

- Merchant admin page accessed abnormally 2026-11-04 11:00 to 11-06 08:00; leak confirmed 11-17 19:52.
- Headcount revisions: 1,388 (11-20) → 1,326 (11-24) → 1,327 (11-26).
- The fourth notice on 12-03 added **partially masked card numbers for 35 people**.
- Leaked fields: name, mobile, email, merchant name, order number, TID, **billing key**, amount, product, transaction time, status, payment method, cancellation reason.
- Card password, expiry and CVC are not stored, so the company says they were not exposed.
- Not disclosed: how many had both billing key and card number exposed, merchant count, whether billing keys were revoked and reissued.

> **Practice note**: a billing key stands in for a card number for recurring charges. Even with "no unauthorised payment possible", reconcile the merchant's recurring charges and confirm revocation status first.

## 4. Coupang — ISMS-P revocation hearing on 12-09

- KISA sent a prior notice of the revocation hearing; the hearing is set for 2026-12-09 (provisional).
- The certification committee decides after the hearing. A revocation would be the **first since the ISMS-P integrated scheme began in 2018**.
- Background: the breach reported in November 2025 covered about 33.22 million members plus at least 4.33 million non-members, roughly **37.55 million people**, with a KRW 624.6 billion fine in June 2026.
- A joint public-private investigation found separation of duties and encryption key management below certification requirements.
- Revocation removes the right to display or promote the mark and the fine reduction that certification standing supports.

## 5. Korea Development Bank — possible pension subscriber data leak, under investigation

- On 2026-12-03 the bank detected abnormal external access to its retirement pension and banking systems and blocked the IPs.
- Further analysis found signs that some information could have been accessed abnormally. The bank is investigating the **possibility** that some customers' pension subscription data and personal credit information leaked. This is not a confirmed leak.
- Reported to financial authorities on 2026-12-04; on-site inspection scheduled for 2026-12-05.
- Pension assets under management: KRW 7.9892 trillion (end of Q3 2026), 7th among 12 disclosed banks.
- Banks with confirmed leaks since 2026-09-30 now number **eight**: Shinhan (09-30), KB Kookmin, Hana, BNK Busan (early Oct), Sh Suhyup, Jeonbuk, Jeju (late Nov), and KDB.
- The FSC held an emergency response meeting on 2026-10-02 and asked institutions to inventory externally exposed systems, tighten authentication and access control, and share 25 attacker IPs.

## Checks — credentials handed to third parties

Run the read-only script first.

```bash
bash check_aws_iam_keys.sh --profile prod
bash check_aws_iam_keys.sh --profile prod --max-key-age 90
bash check_aws_iam_keys.sh --self-test   # verify parsing without AWS
```

What it checks:

1. **Key age** — active keys older than `--max-key-age` (default 90 days) and root account keys, from the IAM credential report
2. **MFA** — console users without MFA and a root account without MFA
3. **Cross-account trust** — roles whose trust policy names an AWS principal outside your account
4. **Recent AssumeRole** — cross-account AssumeRole events in CloudTrail over the last two days

It uses only IAM and CloudTrail read calls — no key deactivation, deletion or policy change. Exit code 1 on warnings, 2 when tools or credentials are missing.

### Manual minimum

```bash
# 1) live keys and last rotation
aws iam get-credential-report --output text | base64 -d | cut -d, -f1,4,8,9,10,11,12

# 2) trust relationships with external accounts
aws iam list-roles --query 'Roles[].[RoleName,AssumeRolePolicyDocument]' --output json

# 3) recent cross-account AssumeRole
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=EventName,AttributeValue=AssumeRole \
  --start-time "$(date -u -d '-2 days' +%Y-%m-%dT%H:%M:%SZ)"
```

### Changing the structure

- Replace long-lived access keys for partner integrations with **cross-account roles and STS temporary credentials**, with an ExternalId and a permissions boundary.
- If only billing data is needed, issue a role limited to read-only cost APIs (`ce:Get*`, `cur:*`).
- Turn on an organisation CloudTrail trail with an S3 archive. The default 90-day event history does not survive an investigation.
- Keep an issuance ledger (which account, which role, who received it). That ledger is the recall list when something breaks.
- For billing keys, check whether recurring charges can be stopped, then revoke, reissue and reconcile.

## Sources

- BoanNews, "One account breached at Saltware: customer AWS keys may have leaked", 2026-12-03 (citing the customer notice)
- Saltware FitCloud service pages and FY2025 annual report (~500 managed customers)
- Yonhap, "NH Securities confirms additional leak of account data for ~2,800 customers", 2026-12-04 16:42
- Aju Economy, Chosun Biz, Seoul Shinmun, Hankyung, NewsPim, 2026-12-04 (same announcement)
- NewDaily, "Welcome Payments breached: 1,326 customers' personal and payment data", 2026-11-24
- DailySecu and Insight coverage of the fourth Welcome Payments notice, 2026-12-03
- iNews24, "Coupang enters ISMS-P revocation procedure", 2026-12-02
- ZDNet korea, Business Post, Newsian coverage of the Coupang hearing, 2026-12-02~03
- MoneyToday, "KDB hit as well: pension subscriber data leaked", 2026-12-04 17:27
- Yonhap, "KDB confirms signs of hacking in pension and banking systems", 2026-12-04 17:48
- Maeil Business, follow-up on the 12-05 on-site inspection, 2026-12-04 17:57
- FSC press release, emergency response meeting, 2026-10-02
- AWS documentation: IAM credential report, CloudTrail LookupEvents, STS cross-account roles

## Left unconfirmed

- Saltware: number of affected customers and what was viewed in each account
- KDB: whether a leak is confirmed, its size and fields
- Intrusion paths and exploited flaws across the five cases (except the Welcome Payments merchant admin page)
- Welcome Payments: whether billing keys were revoked and reissued
