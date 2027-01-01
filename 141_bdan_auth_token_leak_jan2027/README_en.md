# Post 141 BDAN — Bdan (비단) suspected intrusion: login authentication tokens among potentially exposed data

[한국어](README.md) | [English](README_en.md)

> **Published for the 2027-01-01 19:30 KST slot** (Instagram 19:53 KST · Threads 20:07–20:10) — Instagram: <https://www.instagram.com/p/DhpolPqIzvE/> (8-slide carousel, MP4 on 1·3·5) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhppBLVH-Pw) → [2/3](https://www.threads.com/@devsecops.kr/post/DhppNR6H28X) → [3/3](https://www.threads.com/@devsecops.kr/post/DhppVQyn03r) (`Cybersecurity` tag on all three) · GitHub commit `6c8772e`
>
> Bdan Gold official notice 2026-12-31 (`b-dan.kr/notice/863`) · Password notice 2027-01-01 (`/notice/865`) · DailySecu exclusive 2027-01-01 13:07 KST · LainyZine 2027-01-01 14:40 KST · TMC Insight 2027-01-01 · CyberSIXT 2027-01-01
> Curated by @devsecops.kr · Post 141 · Sources checked 2027-01-01 KST
> The card news (Orb Minimal · Zigzag Story) is 8 slides (1080×1350) in `slides/` plus three 5-second silent motion MP4s (slides 1, 3, 5). Quotes below are taken verbatim from browser print-to-PDF captures of the primary notices.

## At a glance

- **Bdan Gold disclosed the incident on 2026-12-31.** An external unauthorised access to part of its systems may have exposed some customers' personal information ("we are reporting to the authorities and investigating the exact circumstances and scope").
- **The intrusion is believed to have occurred on 28 December 2026, and the company says it became aware the same day.** It has found **no indications so far of direct access to the production database** that stores customer information; whether data left the company is still being checked.
- **Eight categories may have been exposed**: login ID, name (account display name), date of birth, gender, account details (some encrypted or masked), trading and asset information, CI (connection information, encrypted), and **authentication tokens (information used to keep the user logged in)**. Which items apply differs by customer.
- **The token is the key point.** An analogy: changing the house key (password) does not help if a copy of the access badge (login token) is still valid. OWASP's session management guidance says applications should **invalidate sessions on the server** on logout or expiry; deleting the token from a device alone does not stop other copies while the service keeps accepting them.
- **Not yet confirmed**: whether data actually left the company, number of affected customers and scale (not disclosed), whether Bdan invalidated existing login tokens on the server, fraudulent trades or financial loss, and whether wallet credentials were affected. **1.24 million cumulative members and ₩2 trillion cumulative trading value are platform-wide figures as of 2026-09-30, not the number of victims or the loss amount.**
- **Avoid overstating it**: the Bdan app uses a **separate wallet password** for purchases, sales, deposits and withdrawals, and supports fingerprint authentication (TMC Insight, citing Bdan's customer-support documentation). A valid login token does not automatically mean someone could withdraw assets.
- **Do these four things now**: ① change the login and wallet passwords, and make them different ② log out and log back in ③ check trade history and holdings ④ watch for impersonation calls and texts.
- **For developers / DevSecOps**: revoke existing sessions and refresh tokens when a password changes; keep access tokens short-lived and rotate refresh tokens; require re-authentication and a separate wallet password for trades and withdrawals.
- Read-only check script: [`check_session_token_hygiene.sh`](check_session_token_hygiene.sh) (built-in `--self-test` 8/8, no network, no file changes).

## 1. Official notices — what and when

Bdan Gold notice "개인정보 유출 관련 안내" (Personal Information Exposure Notice), 2026-12-31:

| Item | Notice text (summary) |
| --- | --- |
| Potentially exposed items | login ID, name (account display name), date of birth, gender, account details, trading/asset information, CI (encrypted), authentication token (information used to keep the logged-in state) |
| Timing | believed to have occurred on 28 December 2026; the company became aware the same day |
| Cause | suspected external unauthorised access to part of its systems; details under investigation |
| Database | no indications so far of direct access to the production database; whether data was transferred externally is still being checked |
| Company actions | blocked the suspected access route, strengthened access controls and authentication, reported the intrusion and data exposure to KISA, requested an investigation by the Seoul Metropolitan Police Agency cybercrime unit, checking accounts and trades for anomalies |
| Customer guidance | change the service password (and on other services where the same password was used), log out and log back in, check trade history and holdings and report unknown trades, beware impersonation calls/texts/emails |
| Impersonation warning | Bdan does not ask for passwords or verification codes, nor request money transfers or app installation, by phone or text in connection with this incident |
| Contact | 02-1670-8456 / help@b-dan.com (Mon–Fri 9am–5pm KST) |
| Remedies | damages under Personal Information Protection Act Art. 39 / statutory damages Art. 39-2; Personal Information Dispute Mediation Committee (1833-6972), KISA (118) |

- Notice 863: <https://b-dan.kr/notice/863> (2026-12-31, Bdan Gold Co., Ltd., CEO Kim Sang-min)
- Password notice 865 (2027-01-01): <https://b-dan.kr/notice/865>
  - If you forgot it: login password `login screen bottom > [Find ID/Password] > verify > reset` / wallet password `More > Wallet settings > Report lost wallet password > reset after report`
  - If you know it: login password `Settings > My info > Security & authentication > Change login password` / wallet password `More > Wallet settings > Change wallet password`
  - Rules: login password **8–20 chars** mixing upper/lower case, digits and special characters; do not reuse passwords from other sites; **set a different password for the wallet**.

> Notice text: "유출 가능성이 있는 항목: 로그인 ID, 이름(계좌 표시 이름), 생년월일, 성별, 계좌정보, 거래·자산 정보, 연계정보(CI, 암호화된 상태), 인증 토큰(로그인 상태를 유지하기 위한 정보)" / "고객 정보가 저장된 운영 데이터베이스에 직접 접근한 정황은 현재까지 확인되지 않았습니다." / "로그아웃한 뒤 다시 로그인하여 주시기 바랍니다."

## 2. Why authentication tokens matter — key and badge

- **A password is the house key.** It verifies who you are when you log in.
- **A login authentication token is the access badge.** After you log in, the app carries it and lets you through as "already signed in" without asking for the password again (session persistence / access authorisation).
- **Logging out throws away only the badge on your phone.** If the server does not revoke (invalidate) that token, a copy elsewhere can keep working.
  - OWASP Session Management Cheat Sheet: applications should **invalidate sessions on the server** when users log out or sessions expire; simply removing a token from a customer's device may leave other copies usable if the service continues to accept them.
  - NIST SP 800-63B: session expiration and re-authentication limit how long compromised session information remains useful.
- **That is why the notice also asks users to "log out and log back in."** However, whether Bdan invalidated all existing tokens on the server is **not stated** in the notice (unconfirmed).
- **Do not overstate it**: both DailySecu and TMC note that actual theft or misuse of tokens or customer asset losses have not been confirmed. TMC, citing Bdan's customer-support documentation, says the app uses a **separate wallet password** for trades (buy, sell, deposit, withdraw), supports fingerprint authentication, and signs users out after a period of inactivity. Possession of a login token alone does not establish that assets could be transferred.

## 3. What is still unconfirmed (avoid exaggeration)

| Item | Status | Source |
| --- | --- | --- |
| Direct access to production DB | No indication found | Notice 863 |
| Data actually transferred outside | Under investigation / unconfirmed | Notice 863 · DailySecu |
| Number of affected customers / scale | Not disclosed ("1.24 million" is cumulative members) | DailySecu · LainyZine · TMC |
| Server-side revocation / reissue of existing tokens | Not stated in the notice | CyberSIXT |
| Actual token theft/misuse, fraudulent trades, financial loss | Not confirmed | DailySecu · TMC |
| Impact on wallet password / biometrics | Unconfirmed | Notice does not say |
| Attacker / intrusion route | Not disclosed | DailySecu |

- **Platform figures (as of 2026-09-30, published by Bdan)**: 1.24 million cumulative members · ₩2 trillion cumulative trading value · ₩130 billion total value in circulation — platform-wide scale, not the size of this incident.
- Bdan lets customers trade digital certificates redeemable for physical commodities including gold, silver, platinum, palladium, copper and nickel (DailySecu).

## 4. For Bdan users — four steps right now

1. **Change both passwords separately** — login password (8–20 chars, upper/lower/digit/special) and wallet password, **different from each other**. Also change the password on any other service where you reused it.
2. **Log out, then log back in** — clears the logged-in state on your device.
3. **Check trade history and holdings** — report any trade you did not make to **02-1670-8456** / **help@b-dan.com**.
4. **Watch for impersonation calls, texts, emails** — Bdan does not ask for passwords or verification codes, nor request transfers or app installation, by phone or text in connection with this incident.

- Remedies: damages under Personal Information Protection Act Art. 39 / statutory damages Art. 39-2, Personal Information Dispute Mediation Committee (1833-6972), KISA (118).

## 5. For developers / DevSecOps — what the server must do in a token incident

1. **On password change, revoke existing sessions and refresh tokens in bulk** — revoke in the session store and bump a token version (e.g. `session_version`) to invalidate old tokens at once. Hook this to password change, reset and 2FA change events.
2. **Short-lived access tokens, rotating refresh tokens** — when a refresh token is reused, revoke the whole token family. Avoid long-lived expiry settings such as `expiresIn: '30d'` or `'365d'`.
3. **Separate re-authentication / wallet password for trades and withdrawals** — separate the login session from asset-transfer authority, and require step-up authentication (password re-entry, biometrics, OTP) for unusual trades and withdrawals.

- Cookie session example:
  ```
  Set-Cookie: sid=<token>; HttpOnly; Secure; SameSite=Lax; Max-Age=86400; Path=/
  ```
- A client-side logout that only deletes the token leaves the server copy alive. **Revocation has to happen on the server.**
- References: OWASP Session Management Cheat Sheet · NIST SP 800-63B.

## 6. Check script — `check_session_token_hygiene.sh`

Read-only (no file edits or deletions) · no network · uses only `bash`/`find`/`grep`/`sed` · pattern checks are heuristics.

```bash
bash check_session_token_hygiene.sh --root ./my-app   # scan
bash check_session_token_hygiene.sh --root ./my-app --json
bash check_session_token_hygiene.sh --self-test       # fixture self-test
bash check_session_token_hygiene.sh --help
```

| Check | Level | What it looks for |
| --- | --- | --- |
| `hardcoded-token` | HIGH | Hard-coded JWT (`eyJ….….…`) or Bearer token literals in source/config (masked in output) |
| `storage-token` | WARN | Token stored via `localStorage.setItem`·`sessionStorage.setItem` with token/jwt/auth/session/credential keys, or `localStorage.token = …` (XSS exposure) |
| `long-expiry` | WARN | `expiresIn: '30d'`·`'365d'` etc. over 7 days; `maxAge`/`Max-Age` over 7 days (distinguishes Express `res.cookie` ms from `Set-Cookie` seconds) |
| `cookie-flags` | WARN | `Set-Cookie`·`res.cookie(`·`cookies.set(`·`document.cookie =` setter missing `HttpOnly` or `Secure` |

- Exit codes: `0` no HIGH, `1` HIGH found, `2` usage error.
- `bash -n` passes · **`--self-test` 8/8**: clean repo (exit 0, four PASS) / JWT literal HIGH / Bearer literal HIGH / localStorage token WARN / `expiresIn '30d'` + long maxAge WARN ×3 / cookie flags missing WARN / template literal `Bearer ${token}` and docs no false HIGH / `--json` summary and exit code.
- Results are heuristic; open the file and confirm each `[HIGH]`/`[WARN]` in context. The script never modifies files.

## 7. Links

- Bdan Gold notice 863 (2026-12-31): <https://b-dan.kr/notice/863>
- Bdan Gold notice 865 (2027-01-01): <https://b-dan.kr/notice/865>
- DailySecu exclusive (2027-01-01 13:07 KST): <https://www.dailysecu.com/news/articleView.html?idxno=210653>
- LainyZine (2027-01-01 14:40 KST): <https://www.lainyzine.com/ko/@lznews/bdan-personal-data-breach-notice/>
- TMC Insight (2027-01-01): <https://insight.tmcnet.com/insight/gold-trading-platform-bdan-warns-of-possible-account-data-leak-341fef>
- CyberSIXT (2027-01-01 04:28 UTC): <https://cybersixt.com/originals/bdan-gold-app-data-breach>
- leakedtoday summary: <https://leakedtoday.com/breach/bdangold-bdan-2026-12/>
- OWASP Session Management Cheat Sheet: <https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html>
- NIST SP 800-63B: <https://pages.nist.gov/800-63-4/sp800-63b.html>

## Facts marked as unconfirmed

Whether data actually left the company · number of affected customers and scale (not disclosed) · direct production DB access (none found) · server-side revocation/reissue of existing tokens · actual token theft/misuse, fraudulent trades or financial loss · impact on wallet password/biometrics · attacker and intrusion route · which operations an existing session could authorise without further verification.
