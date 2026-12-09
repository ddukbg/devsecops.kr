# Three Korean data leaks in one week — KG Mobile 36,000 · SOOP Store 668 · LG CNS VDI (Dec 2026)

[한국어](README.md)

Three incidents confirmed between 2026-12-08 and 12-10. In all three the entry point was a **lookup or admin screen used after login**; the attack techniques differed. This document separates confirmed facts from what is still unverified and lists checks you can run on systems with the same shape. Facts checked **2026-12-10 07:00 KST**.

## At a glance

| | KG Mobile | SOOP Store | LG CNS |
| --- | --- | --- | --- |
| Type | Data leak | Data leak | Suspected intrusion (ransom note) |
| Scale | **36,000** inquiry posts | **668 users** | Group cloud PC (VDI) blocked |
| Entry point | 1:1 inquiry board "check my inquiry" | Partner admin feature (SQL injection) | Internal network / VDI management server |
| Occurred | Nov 3 | Dec 6 08:00 | Dec 6 early morning |
| Detected | Dec 4 during a site check | Dec 6 15:00 internal monitoring | Dec 6 |
| Reported | KISA Dec 5, PIPC Dec 7 | KISA Dec 7 00:24 | KISA Dec 6 |

## 1) KG Mobile — 36,000 posts, noticed 31 days later

- The 1:1 inquiry board is private: only the writer and the company can read a post, and a customer retrieves it with **name or phone number plus the password set when posting**.
- The company says the attack was a **brute-force** run against that input field — no attempt limit.
- Leaked fields: **name, phone number, email address, inquiry text**. Signup and payment data sit on a separate server and were not exposed, per the company.
- The inquiry body is the significant part: customers may have written dates of birth, SIM delivery addresses, SIM serials or refund account numbers there.
- Leak Nov 3 → detected Dec 4 (31 days) → KISA Dec 5, PIPC Dec 7, blocking of the path and IP.
- Third leak in the same group in two months: Hollys 2.76M (Oct), KG Eduone (Nov), KG Mobile (Dec).

## 2) SOOP Store — 668 users, tokens included

- Dec 6 **08:00**: an attacker reached the database through a **SQL injection in the partner admin feature** of the online store. SOOP confirmed the leak at **15:00** the same day.
- KISA report Dec 7 **00:24**; notice and individual emails Dec 9.
- **668 users** after deduplication. Leaked: user ID, nickname, member number, point/credit/gem history for some users, global→domestic transfer records, order number and payment amount, and **OAuth access/refresh tokens for linked external services**.
- Tokens were already expired or invalidated the same day, and partner app secrets were rotated. Real name, resident number, bank account, card, address, phone, email and password were **not** in the leaked set. No secondary damage reported as of Dec 9.
- Practical point: **token revocation timing**. A linked token is a key into partner apps; long lifetimes or a missing revoke path turn the gap between leak and revocation into the exposure window.

## 3) LG CNS — a Korean "Read me" note, cloud PC blocked for days

- Early Dec 6 a **'Read me' notepad file** appeared on the LG CNS internal network: three lines in English plus the same text in Korean — **"기술 작업이 진행 중"** ("technical work is in progress"), claiming some systems were unavailable.
- The note also said the procedure had been sent to each company's executives by letter — the pattern of a **ransom note**.
- The suspected intrusion was in the **cloud PC (VDI)** environment used by employees of some LG affiliates. LG CNS said it blocked the system and suspended cloud PC access, and that no personal or customer data exposure had been confirmed.
- Access was still blocked on the third day. As of Dec 9 20:00, 14 of 15 LG Energy Solution plants had restarted (Nanjing, China still down). Some outlets reported a full restart the same night — figures differ by outlet.
- A public-private joint investigation team held its first meeting on Dec 9; the National Office of Investigation opened a formal probe into the LG Energy Solution attack.

### Confirmed vs unverified

- Confirmed: VDI access suspended; 'Read me' note; 14/15 plants restarted (Dec 9 20:00); joint team meeting; formal police probe.
- **Unverified**: whether data was encrypted or exfiltrated; the actual attack method; the initial access path; the scope of compromise; any direct link between the LG Energy Solution attack and the LG CNS incident; any personal data exposure so far.

## What the three share

| Case | Screen targeted | What was missing |
| --- | --- | --- |
| KG Mobile | Inquiry lookup by name + password | Attempt limits, anomaly detection |
| SOOP | Partner admin feature | Input validation (parameter binding), admin logging |
| LG CNS | Shared VDI management server | Isolation and least privilege on a central control plane |

## Checklist

1. **Lookup APIs** — rate limits per IP/account on endpoints that answer guessable inputs; lockout after repeated failures; alerting on one IP enumerating thousands of parameters; response fields limited to what the caller should see.
2. **SQL injection** — search for query strings built by concatenation (`+`, f-strings, `%`), replace with parameter binding; treat partner and admin screens as external attack surface (same WAF, same logging); least privilege on the DB account; MFA and IP allowlists for admin functions.
3. **Tokens and VDI** — document and test token lifetime and immediate revocation; rotate partner app secrets; separate VDI/cloud PC management servers from affiliate networks; restrict outbound traffic from management servers.

## Script

`check_board_api_hygiene.sh` — read-only, no network requests.

```bash
./check_board_api_hygiene.sh --log access.log
./check_board_api_hygiene.sh --src ./app
./check_board_api_hygiene.sh --nginx nginx.conf
./check_board_api_hygiene.sh --self-test   # 8/8 fixtures
```

## Sources

Chosun Biz 2026-12-10 06:00 (exclusive, KG Mobile) · Yonhap 2026-12-09 15:49 (SOOP) · SBS 2026-12-08 19:59 (exclusive, LG CNS 'Read me') · MBC 2026-12-09 20:16 (plant restart, cloud access block) · Hankyoreh 2026-12-09 · Chosun Ilbo 2026-12-09 15:25 (police probe).

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

- SOOP leak (Edaily) — https://im.newspic.kr/b9aqDbB
- LG CNS 'Read me' note (WikiTree) — https://im.newspic.kr/921YI5S

## Limits

Figures for KG Mobile and SOOP were cross-checked between company notices and multiple outlets. The LG CNS incident is **still under investigation**; encryption, exfiltration, initial access and any link to the LG Energy Solution attack remain unconfirmed.
