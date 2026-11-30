# Three Korean breaches, two different endings — Hantu Savings Bank, Korea Post, Shinhan Vietnam

[한국어](README.md) | [English](README_en.md)

In the last week of November 2026, two data breaches and one preemptive defense landed in the same week at Korean financial and public institutions. What separated them was **not response speed but what they actually closed**. This document keeps only what is confirmed by press reports and official notices, and ends with a check any service with a guest-facing lookup API can run today. Facts checked 2026-12-01 (KST).

## Bottom line

| Question | Answer |
| --- | --- |
| Why was Hantu Savings Bank breached twice? | After the first leak it blocked **only the attacker's IP and access path**. The mobile page that served the records stayed up, and 178 more records left the same page on 25 November in 19 minutes. |
| Why 730,000 for Korea Post? | A **guest-accessible lookup** returned the recipient's name, address and phone number from a tracking number. It was queried repeatedly for eight days; a one-day figure of 113,855 grew to about 730,000. |
| Why zero for Shinhan Vietnam? | It detected anomalous access and **suspended internet banking 3 hours 10 minutes later**. It resumed after 45 hours once no data or fund loss was confirmed. |
| What to check first | **Object-level authorization (BOLA/IDOR)** on guest lookup APIs, rate limits and enumeration detection, a **replay test after blocking**, and a pre-agreed isolation runbook. |

## The three incidents

| Incident | Scale | Data | Outcome |
| --- | --- | --- | --- |
| Hantu Savings Bank (한국투자저축은행) | 86,611 (86,433 + 178) | Name, date of birth, gender, mobile number, CI | No financial transaction data; FSS on-site inspection |
| Korea Post internet post office | ~730,000 | Sender/recipient name, address, phone | No financial data; reported to PIPC, police investigation |
| Shinhan Bank Vietnam | 0 | None | Internet banking suspended ~45 hours |

## Timeline (KST)

**Hantu Savings Bank — 4h53m, then 19 minutes**

| Time | Event |
| --- | --- |
| 11-22 22:42 – 11-23 03:35 | Abnormal access to the mobile page; 86,433 records leaked |
| 11-23 | First leak found during a system check |
| 11-24 | Notice and apology posted; attacker IP and path blocked, service stopped, new security policy applied |
| 11-25 09:43 – 10:02 | **178 more records leaked from the same mobile page** |
| 11-25 | Total corrected to 86,611 — the largest in the savings-bank sector |
| 11-26 | Financial Supervisory Service begins on-site inspection |

The bank published both leak windows and counts but **has not explained why data kept leaving after the first response**. Six savings banks have confirmed leaks since late September; Hantu (86,611) and Yegaram (43,246) alone account for 129,857.

**Korea Post — eight days**

| Time | Event |
| --- | --- |
| 11-17 – 11-24 | Overseas IPs queried the recipient delivery-location change service for registered mail |
| 11-23 | Abnormal traffic observed |
| 11-25 10:30 | Leak suspected; reported to PIPC and police |
| 11-28 | One-day analysis published: 113,855 people (including corporates) |
| 11-30 | Full eight-day figure: **about 730,000**, ~6.4x the one-day number |

Korea Post suspended the delivery-location change service and the guest login, and blocked overseas IPs to the mobile site entirely. No financial data was exposed, but name, real address and phone number travelling together enables precise court/tax/bank impersonation scams.

**Shinhan Vietnam — 45 hours**

| Time | Event |
| --- | --- |
| 11-26 22:50 | Suspicious external access to the internet banking server detected in daily monitoring |
| 11-27 02:00 | Internet banking suspended preemptively |
| 11-28 21:00 (local) | Log review found no data or fund loss; service resumed |
| 11-28 – 11-29 | Post-resume traffic spike, weekend special branches |

The Vietnam subsidiary runs a separate system from the Korean head office and other overseas branches. Shinhan's head office itself suffered an AI-agent-assisted breach in late September that exposed 25,729 records.

## Why it repeated — the mechanics

1. **Blocking an IP treats the symptom.** If the feature that returns the data is still there, the attacker comes back on another path. Hantu's second leak happened on the same mobile page as the first.
2. **Identifiers are not secrets.** Tracking, order and member numbers are guessable. "Enter a number, see the record" is a query, not authentication. Someone else's number should return 404 or an authorization error.
3. **Without rate limits one mistake becomes 730,000 rows.** The same request pattern repeated for eight days. Block overseas IPs by default, limit per account/device/IP, and alert on sequential misses.
4. **Without the authority and the threshold to stop, response drifts.** Shinhan Vietnam stopped the service 3h10m after detection. Where nobody is empowered to pull the switch, the response becomes "block and watch".

## Four checks for today

1. **Inventory guest lookup APIs** — every endpoint that returns personal data from an external identifier alone. Return only the fields the screen needs.
2. **Object-level authorization + rate limits** — verify ownership server-side, limit calls per account/device/IP, and detect sequential enumeration.
3. **Replay test after blocking** — after blocking an IP or path, send the same request again. Without authorization, only the path changes.
4. **Isolation runbook** — define severity, who can order a stop, the customer notice template, and resume criteria in advance.

## The script

`check_unauth_api.sh` sends **GET only**, unauthenticated, to your own lookup endpoint and reports status, size, latency, rate-limit headers and PII-like patterns in the body. It never sends POST/PUT/DELETE and caps requests at 3 per endpoint with a 1-second gap.

```bash
chmod +x check_unauth_api.sh
./check_unauth_api.sh --url "https://my.example.com/api/delivery/change?regno=602133184472"
./check_unauth_api.sh --url "https://my.example.com/api/delivery/change" \
  --param regno --values "602133184472,602133190041,602133207735"
```

A `PII` flag with `RL: none` means personal data is served without authentication and without any call limit. Run it only against domains you own or operate.

`unauth-api-checklist.md` — the same four checks as a pre-release checklist (Korean).

## Sources

- Fnnews / News1 (2026-11-25) — Hantu Savings Bank 86,611, both leak windows
- Hankyung (2026-11-25), Newsworker (2026-11-26) — 24 November apology, 25 November re-leak
- Fnnews / News1 (2026-11-26) — FSS on-site inspection
- Yonhap, ETNews, Seoul Shinmun, YTN (2026-11-30) — Korea Post ~730,000; 113,855 one-day figure
- Asia Economy (2026-11-30) — guest login and delivery service suspended; overseas IPs blocked
- Yonhap (2026-11-30, 2026-12-01), KBS, Newdaily (2026-11-30) — Shinhan Vietnam timeline
- OWASP API Security Top 10 (API1 BOLA, API4 Unrestricted Resource Consumption)
