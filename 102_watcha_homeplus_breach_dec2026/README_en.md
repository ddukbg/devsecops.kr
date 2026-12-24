# Watcha data breach (695 members) and Homeplus internal system hack (8,700–8,800 employees) — as of 2026-12-24

[한국어](README.md) | [English](README_en.md)

**Watcha** suffered a breach on 2026-12-21 affecting **695 members**, and **Homeplus** had an external attacker illegally access its **internal information system (intranet)** around 16:30 on 2026-12-20, affecting **8,700–8,800 employees** (figures differ by outlet). Watcha's incidents were (1) **millions of random TV-login verification codes** tried until one member's account was accessed, and (2) a **vulnerability in the individual-purchase gift lookup**, through which 1,289 gift records of 694 members were viewed. Homeplus lost **names, dates of birth, mobile phone numbers, hashed user identifiers (UID) and encrypted passwords**; **no customer personal data exposure has been confirmed so far**.

> In one line: **a short verification code falls after millions of tries if attempts are not rate-limited, and an object-lookup API keyed by an identifier hands over other people's records unless ownership is checked.** For Homeplus, internal accounts and access control are the crux. Both cases were reported to KISA on 12-22 and 12-23, and disclosed via Watcha's notice (12-23) and Homeplus's employee text message (12-23).

## At a glance

| Item | Watcha | Homeplus |
| --- | --- | --- |
| **When** | 2026-12-21 (external attack) | 2026-12-20 ~16:30 (illegal access to internal information system) |
| **Official notice** | Notice 2026-12-23 "일부 회원의 개인정보 유출 사실과 조치 내용을 알려드립니다" | Employee text message 2026-12-23 |
| **Vector 1** | Individual-purchase gift lookup vulnerability — 12-21 01:00–03:00, confirmed ~14:00 | Illegal access to internal information system (intranet) |
| **Vector 2** | Random TV-login verification codes — 02:00–10:00, millions of attempts, confirmed ~10:00 | — |
| **Scale** | **695 members** = gift data of 694 members (1,289 records) + account data of 1 member | **8,700** (Newsis, TV Chosun, KBS) / **8,800** (Yonhap) employees |
| **Data exposed** | Gifts: sender nickname, member code, gift card message (avg. ~11 chars), content code, payment method type, amount, gift status, sent/received/expiry timestamps / Account: nickname, email, member code, join date, adult-verification flag, login credential value, subscription status, last payment time/amount/method, per-profile nicknames, main-profile continue-watching list | Name, date of birth, mobile phone number, hashed UID, encrypted password |
| **Customer data** | — | No customer personal data exposure confirmed to date |
| **Response** | By ~19:00 12-21: blocked attacker account, hardened TV-login abnormal-attempt blocking, fixed vulnerability · KISA report 12-22 · individual email notice | Tightened access control · blocked overseas IPs · forced password change · overseas-IP restriction notice 12-21 · KISA report · investigating |
| **Confirmed no-impact** | No account changes or extra payments; no need to change password or payment method | — |
| **Unconfirmed** | Technical details (e.g. IDOR) · attacker identity · secondary harm · KISA/PIPC findings | Initial intrusion path · attacker identity · encryption algorithm/salt/decryptability · leaked-file circulation · investigation outcomes |
| **Check script** | Read-only `check_auth_ratelimit_and_idor.sh` (`--self-test` **30/30**, `--json`, `--dir`, exit 0/1/2) | same script · GitHub folder `102_watcha_homeplus_breach_dec2026` |
| **DM keyword** | `WATCHAHP` | `WATCHAHP` |

## 1. Watcha — what happened and what leaked

Per Watcha's notice (2026-12-23):

- **Individual-purchase gift lookup vulnerability**: between **01:00 and 03:00 on 12-21**, an external attacker used a vulnerability in the individual-purchase gift lookup to view gift records. Watcha confirmed it around **14:00** the same day. **694 members**, **1,289 records**.
  - Fields: sender nickname, randomly assigned member code, gift card message (avg. ~11 chars), content code, payment method type (card, easy pay, etc.), payment amount, gift status, sent/received/expiry timestamps
- **Random TV-login verification codes**: between **02:00 and 10:00** the same day, the attacker accessed **one member's account** by entering TV-login verification codes **randomly millions of times**. Watcha confirmed it around **10:00**.
  - Fields: nickname, email address, member code, join date, adult-verification flag, login credential value, subscription status, last payment time/amount/method, per-profile nicknames, main-profile continue-watching list
- By **~19:00 on 12-21**, Watcha blocked the attacker's account, hardened detection of abnormal TV-login attempts, and fixed the gift-lookup vulnerability. It reported to **KISA on 12-22** and emailed affected members individually.
- Watcha stated there were **no account changes or additional payments**, and that **members do not need to change passwords or payment methods**.
- If a gift message contained someone's name or phone number, members are asked to **tell that person about the leak**. Watcha says it never asks for passwords or verification codes by phone, text or email. Support: help.watcha.com, cs@watcha.com, 02-515-9985 (weekdays 10:00–18:00).

> **Note on wording**: some overseas translations mislabelled the incident as "credential stuffing". Watcha's notice and Seoul Economic TV / LainyZine describe **random entry of TV-login verification codes millions of times**. LainyZine attributes both Watcha incidents to the same attacker.

### Timeline (12-21 → 12-23)

| Time | Event |
| --- | --- |
| 12-21 01:00–03:00 | Gift lookup vulnerability exploited → 1,289 gift records of 694 members viewed |
| 12-21 02:00–10:00 | Millions of random TV-login verification codes → 1 member account accessed |
| 12-21 ~14:00 / ~10:00 | Watcha confirmed gift exposure (~14:00) and account access (~10:00) |
| 12-21 ~19:00 | Attacker account blocked · TV-login abnormal-attempt blocking hardened · vulnerability fixed |
| 12-22 | KISA report · individual email notices |
| 12-23 | Notice published (watcha.com/ko/notices/2166) |

## 2. Homeplus — internal information system (intranet) hack

Per Yonhap (12-24 12:01), Newsis (12-23 19:18), TV Chosun (12-24 10:31) and KBS (12-24 14:25):

- **Around 16:30 on 2026-12-20**, an external attacker illegally accessed Homeplus's **internal information system (intranet)** and employee personal data leaked. Homeplus is in corporate rehabilitation proceedings.
- The scale is **effectively the entire current workforce**: **~8,700** (Newsis, TV Chosun, KBS) or **~8,800** (Yonhap).
- Fields: **name, date of birth, mobile phone number, hashed user identifier (UID), encrypted password**.
- **No customer personal data exposure has been confirmed so far** (Newsis).
- After detecting the incident, Homeplus tightened access control, blocked **overseas IP access**, forced password changes and reported to KISA. On **12-21** it posted a notice restricting overseas IP access to its online app, mobile web and PC; on **12-23** it texted employees.
- Employees were told to change **both their internal password and any external service that reuses it**, and to watch for **impersonation texts, calls and emails**. Reports go through the information security team.

### Timeline (12-20 → 12-24)

| Date | Event |
| --- | --- |
| 12-20 16:30 | External attacker accessed the internal information system → employee data leaked |
| 12-21 | Overseas-IP access restriction notice on the official site (app, mobile web, PC) |
| 12-23 | Employee text message · KISA report · access control and password-change measures |
| 12-24 | Coverage: Yonhap 12:01 (8,800) · TV Chosun 10:31 (8,700) · KBS 14:25 (~8,700) |

## 3. Why it broke — verification codes and the intranet

- **OTP brute force**: TV-login verification codes are short numeric codes. Without attempt limits, lockout and rate limiting, automation can try **millions** of them. Watcha says it hardened blocking of abnormal TV-login attempts.
- **Lookup vulnerability**: if the individual-purchase gift lookup returned other people's gift records for a bare identifier, the key question is whether the server **checks requester against owner**. Watcha did not disclose the exact vulnerability class (e.g. IDOR).
- **Intranet access control**: Homeplus's measures are overseas IP blocking, tighter access control and password changes. **The initial intrusion path is still under investigation**, and because encrypted passwords leaked too, **hashing/encryption scheme and key management** are the next things to check.

## 4. 3-minute check — verification-code limits · lookup authorization · intranet

| Step | What to do | Where to look |
| --- | --- | --- |
| ① Verification-code limits | Per-code attempt cap, account lockout, rate limit per IP/device/account, burst alerts for TV/mobile login codes | Login handler, gateway config |
| ② Lookup API ownership | APIs like `/gifts/{id}` must verify requester = owner first and return 404/403 otherwise | Route code, authorization middleware |
| ③ Minimal response | Return only the fields needed (allowlist), not gift messages or payment details by default | Response DTO, serializer config |
| ④ Intranet access control | VPN, MFA, IP allowlist, least privilege, session timeout, access-log (SIEM) alerts | Firewall, SSO, VPN config |
| ⑤ Password hashing & keys | Slow hash (argon2id/bcrypt) with unique salt; separate encryption keys and minimize decrypt permissions | Credential storage code, KMS |
| ⑥ Incident response | Tell users to change reused passwords on other services, warn about impersonation, report/notify within 72 hours | Notice templates, reporting process |

```bash
# Read-only pattern check over local code and config
bash check_auth_ratelimit_and_idor.sh --dir . --json
```

## 5. Check script — `check_auth_ratelimit_and_idor.sh`

It **only reads** local **JS/TS · Python · Java/Kotlin · Go · Ruby · PHP · C# code and nginx/config files (YAML·INI·ENV·TOML·properties)** to look for missing verification-code attempt limits, missing object-lookup ownership checks (IDOR), geo/IP-only access control, and weak password hashing. It executes, modifies and sends nothing and makes no network or external API calls.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/102_watcha_homeplus_breach_dec2026/check_auth_ratelimit_and_idor.sh
bash check_auth_ratelimit_and_idor.sh --self-test        # 30 self-test assertions
bash check_auth_ratelimit_and_idor.sh --dir . --json     # recursive scan (skips node_modules·.git·dist·build·vendor·.venv)
```

| Check | Meaning |
| --- | --- |
| `otp_no_rate_limit` | OTP/login-code handler exists but no rate-limit keyword in the file |
| `otp_no_lockout` | OTP/login-code handler exists but no attempt-limit or lockout keyword |
| `idor_object_lookup` | Object fetched by `:id`/`req.params.id` with no owner/requester check keyword |
| `geo_only_access_control` | nginx `allow`/`deny all` only, with no `auth_request`/oauth2/jwt/mTLS |
| `weak_password_hash` | Password processed with a fast single hash (md5/sha1/sha256) |
| `intranet_no_mfa` | Intranet/VPN/admin login config with no MFA/OTP keyword |
| INFO (healthy) | `otp_rate_limit_present` · `otp_lockout_present` · `owner_check_present` · `geo_with_auth` · `password_hash_ok` · `mfa_present` · `scan.files` |

- Output: `[WARN]`/`[INFO]` text or `--json` · `--quiet` hides INFO · exit code **0** (no WARN) / **1** (WARN) / **2** (usage/path error).
- Limitation: static pattern matching. Confirm real behaviour (limits actually enabled, authorization on every route) with tests and code review. Dynamic responses, custom frameworks and custom field names may be missed.

## 6. Confirmed / unconfirmed

- **Confirmed (directly fetched 2026-12-24 KST)**: Watcha notice 2026-12-23 (watcha.com/ko/notices/2166) · Seoul Economic TV 12-24 15:24 · LainyZine 12-24 13:35 · Yonhap 12-24 12:01 · Newsis 12-23 19:18 · TV Chosun 12-24 10:31 · KBS 12-24 14:25.
- **Confirmed facts**: Watcha 695 members (694 gift + 1 account, 1,289 records) · millions of random TV-login code attempts · measures complete by ~19:00 12-21 · KISA report 12-22 · no account changes or extra payments · no password/payment change needed / Homeplus 12-20 16:30 intranet access · 8,700–8,800 employees · 5 exposed fields · no customer data exposure confirmed · overseas-IP notice 12-21 · employee notice and KISA report 12-23.
- **Unconfirmed**: Watcha vulnerability details (e.g. IDOR) · attacker identity · secondary harm · KISA/PIPC findings / Homeplus initial intrusion path · attacker identity · encryption algorithm/salt/decryptability · circulation of leaked files · investigation outcomes.
- Compiled from public reports and official notices. Follow your organisation's security policy for remediation decisions.

## 7. Sources

- Watcha notice, "일부 회원의 개인정보 유출 사실과 조치 내용을 알려드립니다" (2026-12-23) — https://watcha.com/ko/notices/2166
- Seoul Economic TV, "왓챠, 외부 공격에 개인정보 유출…회원 695명 피해" (2026-12-24 15:24) — https://www.sentv.co.kr/article/view/sentv202612240165
- LainyZine, "왓챠 개인정보 유출, 694명 선물 정보와 1명 계정 정보 노출" (2026-12-24 13:35) — https://www.lainyzine.com/ko/@lznews/watcha-personal-information-leak/
- Yonhap, "홈플러스, 사내 시스템 뚫려…임직원 8천800명 정보 유출" (2026-12-24 12:01) — https://www.yna.co.kr/view/AKR20261224079100030
- Newsis, "홈플러스 임직원 개인정보 유출…8700명 달해" (2026-12-23 19:18) — https://www.newsis.com/view/NISX20261223_0003921959
- TV Chosun, "홈플러스, 해킹에 임직원 8700명 개인정보 유출" (2026-12-24 10:31) — https://news.tvchosun.com/site/data/html_dir/2026/12/24/2026122490087.html
- KBS News, "홈플러스 내부망 해킹…임직원 8천여 명 정보 유출" (2026-12-24 14:25) — https://news.kbs.co.kr/news/pc/view/view.do?ncd=8747510
