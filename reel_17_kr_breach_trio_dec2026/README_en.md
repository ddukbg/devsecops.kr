# Three Korean data breaches, 2026-12-06 — Gongsocheong welfare site 13,927 · E9PAY 258 · Golfzon County booking data

[English](README_en.md) | [한국어](README.md)

Three Korean personal-data breach reports published on the same day, collected in one document: a public-sector staff welfare booking site (Gongsocheong), a remittance fintech (E9PAY / Inainpay), and a golf-course operator (Golfzon County). The industries differ; separating what is confirmed from what is not tells you what to look at first when the next notice arrives.

- Reference date: 2026-12-06 (KST)
- Press: [Yonhap on Gongsocheong 15:30](https://www.yna.co.kr/view/AKR20261206035500004) · [Newspim 15:43](https://www.newspim.com/news/view/20261206000120) · [Seoul Economic Daily on E9PAY 13:52](https://www.sedaily.com/article/20123217) · [Newsis on Golfzon County 10:02](https://mobile.newsis.com/view/NISX20261206_0003897366)

## At a glance

| | Gongsocheong "Bokji Jinggeumdari" | E9PAY (Inainpay) | Golfzon County |
| --- | --- | --- | --- |
| Sector | Public (staff welfare bookings) | Cross-border remittance | Golf course operator |
| Scale | **13,927** current and former staff | **258 customers, 407 records** | **8 booking fields** possibly exposed |
| Data | Name, department, rank, current/former status | Name, resident registration number, bank, account number, address, email, mobile | Round date, tee time, course, playing partner name, contact, gender, profile image, green fee |
| Timeline | Unauthorized access 12-04 → disclosed 12-06 | Exposed 11-25 → confirmed 12-01 → reported 12-06 | Detected/blocked 12-01 → notice 12-03 → reported 12-06 |
| Fallout | Voice-phishing posing as prosecutors; separated from KICS | 12-09 listing schedule suspended; FSS on-site inspection | Booking-themed smishing risk |
| Intrusion path | Not disclosed | Not disclosed | Not disclosed |

## 1. Gongsocheong — 13,927 current and former staff

- Gongsocheong (공소청), the prosecution service, said on 12-06 that unauthorized external access to its staff-only welfare site "Bokji Jinggeumdari" exposed the personal data of **13,927 current and former employees**.
- Exposed fields: **name, department, rank, current/former status**.
- The site is used by staff to book training facilities and wedding halls.
- The office said the site is **separated from internal systems such as KICS**, so case handling is unaffected.
- External access was blocked immediately, and the incident was reported to the Personal Information Protection Commission and KISA. Notice will go out via the website and individual messages.
- The office warned about **voice phishing impersonating prosecutors and staff**, and pointed to its reporting channel (010-3570-8242, KakaoTalk or SMS).
- How the access happened is still under investigation; no vulnerability type has been published.

## 2. E9PAY — 258 customers, 407 records; listing schedule suspended

- During **follow-up investigation** of a November incident in which about KRW 2.5 billion was stolen, E9PAY confirmed customer data exposure.
- The company reported **258 customers and 407 records**, including **name, resident registration number, bank name, account number, address, email, and mobile number**.
- At the time of the incident the company said the transferred funds were its own operating funds and that no customer data exposure had been identified. The follow-up found data exposed on **11-25 and confirmed on 12-01**.
- The Financial Supervisory Service began an on-site inspection.
- The **IPO schedule, including a 12-09 briefing, has been put on hold**.
- The company says the exact path and scope are still being confirmed.

## 3. Golfzon County — 8 booking fields possibly exposed

- Golfzon County disclosed that unauthorized server access may have exposed some customer booking data.
- It **detected and blocked the access on 12-01**, confirmed the possibility in an emergency review, and **posted a notice on 12-03**.
- Potentially exposed: **round date, tee time, course, playing partner name, contact, gender, profile image, green fee**.
- **Passwords and payment data are encrypted and were not part of the exposed fields**, the company said.
- The company says it blocked the source IP and attack path, completed emergency fixes, is strengthening monitoring and investigating further exposure, and reported to the Personal Information Protection Commission and KISA.
- Name, contact, and round schedule together make **booking-themed phishing messages** plausible. The company advised password changes, caution with unknown links, and identity-theft protection services.
- As of the Newsis report, this is still a "possibility"; whether data actually left the server is under investigation.

## Reading the three together

- The industries and sizes differ, but all three hold **name plus context (affiliation/rank, bank account, booking schedule)**. That combination is more useful for impersonation than a name alone.
- E9PAY and Golfzon County show a **gap between detection and disclosure** (11-25 → 12-01 → 12-06, and 12-01 → 12-03 → 12-06). During that gap customers can be targeted without knowing.
- None of the three has published the **intrusion path or vulnerability type**. "What leaked" is known; "how it was breached" is not. Explanations that name a root cause at this point are unfounded.

## Three checks for practitioners

1. **Separate the external touchpoint from corporate identity, and enforce MFA.** If a welfare or booking service shares a session with corporate SSO, that one screen becomes the key to everything. Check whether the cookie Domain is set to a parent domain and whether it uses the same session store.
2. **Strip internal fields from booking and lookup APIs.** Remove internal codes, contacts, and amounts the screen does not need, add rate limits to lookup endpoints, and avoid sequential IDs.
3. **Block impersonation at the notice stage.** Once names and schedules are out, fake booking or agency messages arrive first. Publish the official reporting channel with the notice and state up front that you never ask for passwords or codes by phone.

## Check script

`check_edge_app_exposure.sh` inspects an external-facing app **read-only**. It does not restart services, change configuration, or send requests out.

```bash
curl -sSI https://welfare.example.go.kr | tee headers.txt
bash check_edge_app_exposure.sh --config /etc/nginx --headers headers.txt
bash check_edge_app_exposure.sh --self-test   # 13 parser assertions
```

It reports:

- `listen` directives lacking `ssl` on 443, and plaintext 80 exposure
- `Set-Cookie` **Domain sharing** and missing Secure / HttpOnly / SameSite counts
- **HSTS max-age** (warns under six months), `Server` and `X-Powered-By` banners
- Whether `/admin`, `/api/`, `/reserve` blocks have **allow/deny or auth_basic**, and whether they have **limit_req / limit_conn**

Apply the actual controls (account separation, MFA, IP allowlists, response field minimisation) according to your organisation's policy.

## Reel 17

- File: `reel_17.mp4` (1080×1920, 30fps, 35.5s, H.264 + AAC)
- Comment keyword: `KR3BREACH`
- Structure: cover (three equal weight) → confirmed vs unknown → Gongsocheong → E9PAY → Golfzon County → three checks → follow-up

## Sources

- Yonhap, 2026-12-06 15:30 — https://www.yna.co.kr/view/AKR20261206035500004
- Newspim, 2026-12-06 15:43 — https://www.newspim.com/news/view/20261206000120
- Seoul Economic Daily, 2026-12-06 13:52 — https://www.sedaily.com/article/20123217
- Newsis, 2026-12-06 10:02 — https://mobile.newsis.com/view/NISX20261206_0003897366
- News1, 2026-12-06 — Golfzon County unauthorized access
- Money Today, 2026-12-06 — Golfzon County customer data exposure
