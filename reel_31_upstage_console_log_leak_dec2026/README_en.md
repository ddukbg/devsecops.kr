# Upstage — customer data exposed via an internal operations site and internal business logs (2026-12-21)

[한국어](README.md) | [English](README_en.md)

On 2026-12-21, South Korean AI company **Upstage** confirmed that a external hacking incident exposed personal data of about **1% of the users of its own API platform, the Upstage Console**. The company found on **December 15** that an unidentified hacker had reached internal systems through an internal operations site; an investigation determined that customer data stored in **internal business logs** had been viewed without authorization starting **December 11**. Upstage cut off the intrusion path and the attacker's access rights, reported the incident to **KISA** (Korea Internet & Security Agency) and the **Personal Information Protection Commission (PIPC)**, and notified affected customers the previous week. [^1] [^2]

> The entry point was not the customer-facing API console: the attacker came through an internal operations site and reached sign-up and payment records that had been written to internal business logs.

## At a glance

| Item | Detail |
| --- | --- |
| Incident | Upstage customer data leak following an external hack |
| Public disclosure | **2026-12-21** (MTN exclusive 18:57 KST; ZDNet Korea 20:45, updated 22:42) |
| Intrusion date | **2026-12-11** (as determined by Upstage) |
| Detection / containment | **2026-12-15** (access via internal operations site found; intrusion path and attacker access rights blocked) |
| Affected group | **about 1% of Upstage Console users** (absolute count not disclosed) |
| Exposed data | Email address, payment history, last 4 digits of the card, card expiry date. For some customers, affiliation and member ID |
| Not exposed (company statement) | Resident registration number, password, card CVC, full card number |
| Path | Accessed internal systems via an **internal operations site**; viewed Console sign-up and payment records stored in **internal business logs** |
| Response | Blocked intrusion path and access rights; reported to KISA and PIPC; notified customers last week; pledged to strengthen security and authentication |
| Verification date | 2026-12-22 08:00 KST (no further follow-up or correction reported) |

## Timeline

- **2026-12-11** — An unidentified hacker intruded into internal systems and viewed customer data recorded during sign-up and payment on the Upstage Console developer portal. [^1] [^2]
- **2026-12-15** — Upstage found that an unidentified hacker reached internal systems through an internal operations site, and blocked the intrusion path and the attacker's access rights. [^1] [^2]
- **The previous week (third week of December)** — Upstage notified affected customers and reported the incident to KISA and the PIPC. (Timing per press reports.) [^2] [^6]
- **2026-12-21 18:57 KST** — MTN Money Today Broadcasting ran an exclusive report. [^1]
- **2026-12-21 20:45 (updated 22:42)** — ZDNet Korea followed up with Upstage's confirmation. [^2]
- **2026-12-22 morning** — No further follow-up or correction was found. No separate notice page was found on Upstage's website or Console docs.

## What was exposed, and how it differed by customer

| Category | Fields |
| --- | --- |
| Confirmed viewed | Email address, payment history, last 4 digits of the card, card expiry date |
| Some customers | Affiliation, member ID |
| Not exposed (company statement) | Resident registration number, password, card CVC, full card number |

- The scope varied by each customer's usage history. **Some customers had only their email address viewed**, and **last 4 digits were exposed only for some customers with a payment history**. [^2]
- Upstage said **the last 4 digits alone cannot be used to make a payment**. [^2]
- The exact number of affected people and the count per field have not been disclosed. [^1] [^2] [^4]

## Why it happened

1. **The entry point was an internal operations site** — Upstage said the hacker reached internal systems through an internal operations site. How the attacker found or entered that site, and how they moved inside, has not been disclosed. [^2]
2. **Sign-up and payment records were stored in business logs** — Some of the account information and payment records created when users signed up for the Console or paid for services had been stored in **internal business logs**, and those were exposed by the intrusion. [^2]
3. **What is in the logs is the blast radius** — The viewed data was email, payment history, last four card digits, expiry, affiliation and member ID. Unless log design and retention are reduced as well, one exposed operations or admin page takes the customer data with it.

> **Inference**: The suggestion that the internal operations site was reachable from outside with weak authentication is an inference by some summary outlets, not Upstage's official explanation. [^3] [^5] The company said it is still thoroughly checking the cause. [^2]

Context: According to KISA data submitted to the office of Rep. Hwang Jung-ah, **68 breach reports from large companies were filed between December 1 and 15, 2026**, **9.7 times** the 7 in the same period last year; 63 were system hacks. [^7] A December 22 ChekRisk briefing also noted: "The internal operations site that customers never see was the doorway. Check whether operations and admin sites are reachable from the internet and whether access requires an additional authentication step." [^7]

## Three practical checks

1. **Access control and MFA for internal operations and admin pages** — Inventory any operations site reachable from outside, then check VPN or IP allow-lists, SSO+MFA, and expiry of temporary or former-employee accounts. In nginx look for `auth_basic`, `auth_request`, `allow/deny`; in Apache look for `Require`/`AuthType` inside `<Location>`.
2. **Mask email and card data in logs** — Keep sign-up and payment data out of application logs, access logs and monitoring pipelines using masking, field removal and shorter retention. Do not put `$request_body`, `$http_authorization` or `$arg_*` into log formats.
3. **Watch for phishing aimed at API Console users** — Do not click links in messages or emails that claim to be about payment, refunds or identity checks; go to the official site directly. Console users who received the Upstage notice last week should watch for phishing mail and check their card statements.

## What Console users and customers should do

- Check the individual notice Upstage sent last week to see whether your data was involved.
- Since email, payment history, last 4 digits and expiry were in scope, **check your card statement for suspicious charges** and contact your card issuer if needed.
- Never give your password, full card number, CVC or one-time code to a message, call or email that claims to be from Upstage or about a payment.
- If you used the same password on the Upstage Console as on other sites, change it and enable two-factor authentication where available.

## Check script

`check_log_pii_exposure.sh` in this folder is **read-only**: it reads text files in the paths you give it and looks for email addresses, card numbers (Luhn-checked), card last-4 and expiry patterns in logs and config files, plus internal operations paths exposed without access controls.

```bash
chmod +x check_log_pii_exposure.sh
./check_log_pii_exposure.sh                    # current directory
./check_log_pii_exposure.sh /srv/app /var/log/myapp
./check_log_pii_exposure.sh --json
./check_log_pii_exposure.sh --self-test        # rule self-test (15/15)
```

Exit codes: `0` none found · `1` risk or warning found · `2` unreadable file · `3` usage error.

Rules: `LOG-EMAIL` (email addresses in log and CSV/TSV/SQL/dump files) · `LOG-CARD` (13–19 digit card number passing the Luhn check) · `CARD-LAST4` (card last-4 keys and Korean "끝 4자리/마지막 4자리") · `CARD-EXPIRY` (`MM/YY` or `MM/YYYY` near expiry keys) · `REQUEST-BODY-LOG` (`$request_body`, `$http_authorization`, `$arg_`, `$cookie_` in a log format) · `OPS-PATH-PUBLIC` (nginx `location` or Apache `<Location>` with admin/ops/internal/manage/backoffice/staff path lacking `auth_basic`, `auth_request`, `allow/deny`, `Require` or `return 403/404/444`) · `DEBUG-ON` (`DEBUG=true`, `DEBUG=True`, `NODE_ENV=development`).

> This script is a helper check. Follow your organization's security policy and applicable regulations for actual actions and reporting duties.

## What is confirmed and what is not

**Confirmed** — intrusion on 12-11; detection and containment on 12-15; internal systems reached through an internal operations site; Console sign-up and payment records in internal business logs were exposed; about 1% of Console users; exposed and non-exposed fields (company statement); last-4 alone cannot be used for payment; report to KISA and PIPC; customer notice last week; Upstage's pledge to strengthen security and authentication; company background (founded 2020, own LLM "Solar", one of the three elite teams in the government's sovereign AI foundation model project).

**Unconfirmed** — exact number of affected people and per-field counts; how the attacker found and entered the internal operations site and moved internally; attacker identity; whether the data has been sold or misused; investigation or sanctions. The Newspic Partners portal was blocked by a login DKAPTCHA, so related partner articles and an official short link could not be checked or attached (no link included).

## References

- MTN Money Today Broadcasting (2026-12-21 18:57 KST, exclusive): <https://news.mtn.co.kr/article/2026122118533632423>
- ZDNet Korea (2026-12-21 20:45, updated 22:42): <https://zdnet.co.kr/view/?no=20261221204251>
- Upstage Console documentation: <https://console.upstage.ai/ko/docs/getting-started>
- ChekRisk Daily Briefing No. 16 (2026-12-22): <https://chekrisk.stibee.com/p/18/>
- BreachHistory — Upstage Console 2026: <https://breachhistory.com/upstage/upstage-console2026>
- Lainyzine (2026-12-21): <https://www.lainyzine.com/ko/@lznews/upstage-customer-data-breach-email-payment-card-last-four/>
- Alryujo summary (2026-12-21): <https://www.alryujo.com/998?category=1194397>
- Skylance Security Data Breach Tracker: <https://skylancesecurity.com/briefings/data-breach>

[^1]: MTN Money Today Broadcasting, 2026-12-21 18:57 KST. <https://news.mtn.co.kr/article/2026122118533632423>
[^2]: ZDNet Korea, 2026-12-21 20:45 / updated 22:42. <https://zdnet.co.kr/view/?no=20261221204251>
[^3]: Alryujo summary, 2026-12-21. <https://www.alryujo.com/998?category=1194397>
[^4]: BreachHistory, "2026 Upstage: intrusion exposes emails and card digits for about 1% of Console users". <https://breachhistory.com/upstage/upstage-console2026>
[^5]: Lainyzine, 2026-12-21. <https://www.lainyzine.com/ko/@lznews/upstage-customer-data-breach-email-payment-card-last-four/>
[^6]: Skylance Security Data Breach Tracker (12-21 entry). <https://skylancesecurity.com/briefings/data-breach>
[^7]: ChekRisk Daily Briefing No. 16, 2026-12-22 (citing KISA / Rep. Hwang Jung-ah's office). <https://chekrisk.stibee.com/p/18/>
