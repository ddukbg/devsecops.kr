# Sangsangin Plus Savings Bank — four-digit passbook PIN exposed (2026-12-18)

[한국어](README.md) | [English](README_en.md)

On 2026-12-18, **Sangsangin Plus Savings Bank** told customers individually (text and email) that it had confirmed their **name, user ID, account number and four-digit passbook PIN** were leaked or may have been leaked to an outside party. On 2026-11-30 the bank had disclosed a compromise of its groupware mobile electronic approval system and said the banking systems were separate, so "account passwords, certificates and OTPs were not leaked." That statement was overturned when **an additional leak was confirmed on 2026-12-16** during verification with the Financial Security Institute (금융보안원).

The central issue is that a four-digit numeric passbook PIN was among the leaked items at all. **Article 34-3 (User Password Management), paragraph 1 of the Electronic Financial Supervision Regulation** requires financial companies to encrypt user passwords and make them **unreadable** (one-way encryption).

## At a glance

| Item | Detail |
| --- | --- |
| Incident | Sangsangin Plus Savings Bank — additional customer personal (credit) information leak confirmed |
| Notice date | **2026-12-18** (individual text and email; website popup and lookup page posted the same day) |
| Additional leak confirmed | **2026-12-16** (during verification with the Financial Security Institute) |
| Prior notice | **2026-11-30** — groupware mobile electronic approval system compromised; "financial transaction credentials were not leaked" |
| Exposed (or possibly exposed) items | **name, user ID, account number, four-digit passbook PIN** |
| Scope / number of people | **Not disclosed** (bank investigating) |
| Initial intrusion path | **Not disclosed** — press reports differ (see table below) |
| Bank's position | The leaked data alone cannot be used to withdraw funds — transfers require an **additional factor: ARS verification, a simple password, or a private certificate**. No damage cases confirmed so far. Intrusion path blocked, server access credentials rotated, full system review under way |
| Regulation | Electronic Financial Supervision Regulation **Article 34-3, paragraph 1** — encrypt passwords, no retrieval |
| Sector context | **7th** savings bank hacked (after Hana, Yegaram, OK, Welcome, DB, Korea Investment) |
| As of | 2026-12-18 |

## Timeline

- **2026-11-30** — The bank disclosed that the groupware mobile electronic approval system had been attacked. Items leaked then were name, resident registration number, mobile phone number and date of birth, mostly approval files for long-overdue loan customers. The bank said the approval system was internal staff software separate from banking systems and that "account passwords, certificates and OTPs were not leaked."
- **2026-12-16** — While verifying the 11-30 incident with the Financial Security Institute, the bank additionally confirmed that **name, user ID, account number and the four-digit passbook PIN** were leaked or may have been leaked.
- **2026-12-18** — The bank notified affected customers individually by text and email and advised them to change their account password. The official website posted a **'개인(신용)정보 유출여부 조회'** (personal information leak lookup) menu and a **'크크크 앱 일시 중단 안내'** (Kkkeukkeuk app temporary suspension notice) popup.

## Where press reports differ

| Outlet | Reported attack target |
| --- | --- |
| Yonhap, SBS, MBC | The bank's own mobile banking app **'크크크' (Kkkeukkeuk)** |
| ZDNet, Newsis, Newspim, JoongAng | Found while verifying the **November 30 internal electronic approval system** breach with the Financial Security Institute (or targeted at the internal approval system) |

The bank says the leak path, scope and number of affected customers are not yet determined. An online community post claimed "even closed past account data was included," which the bank has not confirmed (unverified).

## Why a four-digit passbook PIN matters

**Article 34-3 (User Password Management), paragraph 1 of the Electronic Financial Supervision Regulation** requires financial companies and electronic financial businesses to **encrypt** user passwords kept in information systems and electronic records and to make them **impossible to retrieve**. Under one-way encryption, the original password is hard to recover even if the data is stolen.

Two possibilities are being discussed for how a four-digit passbook PIN ended up in the leaked set. Both are **inference from press reports**; the bank has not explained how it stores PINs.

1. **Stored in plaintext or in a reversible form** — credentials flowing into internal management systems, approval documents or logs.
2. **The limits of a four-digit number (0000–9999)** — only 10,000 possibilities, so salt and other strength may not have been sufficient.

In practice, a salted one-way hash is not enough for a four-digit PIN. If the hash and salt leak together, all 10,000 candidates can be computed in seconds. Add a **pepper kept outside the application and database (server code, KMS or HSM)** and enforce attempt limits and account lockout on online verification.

The Financial Supervisory Service and the Personal Information Protection Commission are expected to focus on how passwords are stored and whether encryption is adequate. JoongAng reported this is the **first time an account password has leaked** in the wave of financial-sector breaches that began in late September.

## What customers should do now

1. **Change the passbook PIN** — in the bank's '크크크' app (account screen, top right `?` → `계좌 비밀번호 변경`) or the savings bank central association's **SB톡톡** app.
   - As of 2026-12-18 the **크크크 app shows a temporary suspension notice**. The official popup says changing the password in the **SB톡톡+** app automatically changes the bank's passbook PIN to the same value, and that SB톡톡+ ID and password are the same as in the 크크크 app.
2. **Check whether you were affected** — bank website, `고객센터 > 개인(신용)정보 유출 조회` (requires mobile phone identity verification).
3. **Watch for phishing** — do not tap links in texts or emails about a password change; open the official app or website directly.
4. **Official popup notice** — call center open as usual on Saturday 2026-12-19, 09:00–18:00. Balance inquiries, transfers and certificate requests are available in SB톡톡+ (or in person at a branch).

## Three engineering controls

1. **One-way hash + unique salt + pepper (HSM/KMS) even for four-digit PINs** — the PIN space is only 10,000 values, so salt alone is not enough. Keep the pepper outside the app and database (server code, KMS, HSM) and add attempt limits and account lockout.
2. **Stop plaintext leftovers in approval systems, logs and migrated databases** — prevent credentials from reaching groupware, approval documents, debug logs, batch integrations and dumps; add CI/CD checks, log masking and DB/storage scanning.
3. **Finish forensics before the first notice** — do not declare "network separation makes it safe" until linked batch jobs, approval attachments and closed-account tables have all been checked. Here the 11-30 "no credential leak" notice was overturned on 12-16.

## Check script

`check_pin_storage_hygiene.sh` in this folder is **read-only**. It reads text files under the given paths and looks for plaintext four-digit PINs, simple hashes, plaintext log lines, and account + PIN patterns in approval/migration files.

```bash
chmod +x check_pin_storage_hygiene.sh
./check_pin_storage_hygiene.sh                 # current directory
./check_pin_storage_hygiene.sh /srv/app /var/log/myapp
./check_pin_storage_hygiene.sh --self-test     # rule self-test (14/14)
```

Exit codes: `0` nothing found · `1` risk or warning found · `2` unreadable files · `3` usage error.

Rules: `PIN-KV` (plaintext four-digit PIN in config/code/JSON) · `PIN-CSV` (four-digit value in a CSV/TSV PIN column) · `PIN-LOG` (PIN/password + four digits in logs) · `PIN-SQL` (four-digit PIN literal in an INSERT) · `SIMPLE-HASH` (unsalted md5/sha1/sha256 over a PIN) · `UNSALTED-SCHEMA` (`pin_hash` table with no salt/pepper column) · `MIGRATION-PIN` (account number + four digits in approval/export/dump files) · `UNSALTED-HASH-VALUE` (unsalted 32/40/64-hex value next to `pin_hash`).

> This script is a helper check. Actual remediation, reporting duties and internal standards follow your organization's security policy and applicable financial regulations.

## Confirmed vs. unconfirmed

**Confirmed** — individual notice on 12-18; additional confirmation on 12-16; the four exposed (or possibly exposed) items (name, user ID, account number, four-digit passbook PIN); the 11-30 notice; the additional authentication step for transfers; no damage cases so far; intrusion path blocked, server credentials rotated, full review; 크크크 app suspended with SB톡톡 guidance; Electronic Financial Supervision Regulation Article 34-3 paragraph 1.

**Unconfirmed** — exact scope, number of people and initial intrusion path (bank investigating); how passbook PINs were actually stored (plaintext/salt are inference); the "closed past accounts included" community claim; regulators' investigation results.

## Links

- JoongAng (2026-12-18 19:07): <https://www.joongang.co.kr/article/25488886>
- ZDNet (2026-12-18 16:02): <https://zdnet.co.kr/view/?no=20261218135216>
- Yonhap (2026-12-18 15:15): <https://www.yna.co.kr/view/AKR20261218119000002>
- News1 (2026-12-18 13:55): <https://www.news1.kr/finance/general-finance/6391572>
- Newspim (2026-12-18 15:10): <https://ir.newspim.com/news/view/20261218000896>
- Financial News (2026-12-18 13:37): <https://www.fnnews.com/news/202612181305288928>
- Sangsangin Plus Savings Bank: <https://www.sangsanginplussb.com/>
- NewsPick Partners article (Yonhap): <https://im.newspic.kr/i07anAp>

> [안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.
