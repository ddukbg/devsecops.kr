# Gangnam Unni (Healingpaper) — a second breach in July 2026: 1.72 million people, same consultation API

[한국어](README.md)

On 11 December 2026, Healingpaper — the operator of the Korean aesthetic-medical platform **Gangnam Unni** — told customers that **between 2 and 6 July 2026 an external party had abnormal access to the API used to look up consultation-request data, and personal data was leaked**. The notice puts the scale at **about 1.72 million people (about 1.25 million in Korea, about 470,000 overseas)**, roughly 7.8 times the 4 September incident (219,665 people). Both incidents started at the same kind of consultation lookup integration. Facts checked **2026-12-11 13:40 KST**.

> **Source note**: the scale, period and leaked fields come from the company notice published on 12-11 (read from the capture attached to the Asia Today article). The Asia Today **body text** says the notice did not state the scale or the fields, but **the notice capture in the same article does state them**. As of 12-11 13:40 KST we found no other outlet reporting these figures. September figures are cross-checked against Yonhap, JoongAng, Seoul Economic Daily, Newsis, Chosun and Platum.

## At a glance

| | July incident (notice 2026-12-11) | September incident (notice 2026-09-07) |
| --- | --- | --- |
| Occurred | 2026-07-02 ~ 07-06 | 2026-09-04 (same actor retried 09-05 via another path) |
| Entry point | API used to look up consultation-request data | API used to look up consultation records |
| Scale | **about 1.72 million** (1.25M Korea, 470k overseas) | **219,665** (Korea ~160k, Japan 48k, Taiwan 4,218, Thailand 1,591, China 481, other 5,308) |
| Learned | during the PIPC investigation of the September incident (notified 12-11) | detected same day, KISA report 09-06, notice 09-07 |
| Compensation | not stated in the notice | KRW 50,000 app points per Korean user, one year of protection service incl. fraud insurance |

## What the notice says

- **Period**: 2–6 July 2026 — four days.
- **Entry point**: abnormal external access to the API that looks up consultation-request information.
- **Scale**: about 1.72 million people (about 1.25 million in Korea, about 470,000 overseas).
- **Fields**: name, mobile number, email, date of birth and gender, country/region, device information, IP address, service usage and access logs, visit/consultation/surgery status, planned surgery date, reservation time, desired procedure, booked procedure product, payment method and point usage, payer name and contact, visitor name and contact, consultation memo, **photos registered during consultation**, social login ID.
- **Not included**: login password, payment password, card number. **Photo data was excluded for overseas customers** and included for Korean customers. The company added that "payment method information" means the payment channel (credit card, check card, easy pay).
- **Caveat**: the field list follows the names of collection items in the privacy policy; the data actually leaked differs per customer.

## What overlaps with September

- September also began at the **consultation lookup integration API**. The company blocked the path on 09-04 and found the same actor retrying via another path on 09-05.
- Per the company's second statement, September counts were 219,665 for consultation institution, request details, visit/consultation status, surgery status and date and reservation time; 203,516 for desired procedures; 202,681 for booked product, payment method and points; **1,670 for consultation photos and motivation**; 452 payers; 1 visitor.
- So "surgery photos leaked at scale" is accurate for September only in the sense of **the 1,670 whose photo field was confirmed**; in July, Korean customers as a group were told photo data was in scope (actual per-customer leakage varies).

## Not disclosed

- Vulnerability class, intrusion path, attacker, and compensation for July victims.
- Whether July and September share the same attacker or the same flaw — the company only says "the same type".
- The first leak point of the September incident is still undisclosed.

## What to check in your own stack

The company did not publish a root cause. The points below come from the shape this kind of incident repeats in, not from a confirmed cause here.

1. **Object-level authorization (BOLA/IDOR)** — validating the token alone lets anyone swap `consultation_id` and read another person's consultation, photos and payment data. Apply the same owner check to detail, attachment-download and partner/integration APIs.
2. **Bulk-read thresholds** — July lasted four days, September one. Count reads per account, IP and device; alert on first read from a new device, night-time bulk reads and sequential ID enumeration.
3. **Sensitive images** — consultation photos cannot be recalled. Use private buckets, presigned URLs with 5–10 minute expiry, download audit logs, separate origins and thumbnails, and a retention period that actually deletes.
4. **Audit logs** — if nobody counted for five months, the logs must at least let you count afterwards: subject, target ID, time, IP, number of returned fields.
5. **Integration inventory** — without a list of every "consultation lookup integration" and the authorization each uses, closing one leaves the next open.

### Read-only audit script

`check_api_idor_audit.sh` scans source for object lookups, public ACLs, presigned expiry, rate limiting and audit logging, and can optionally GET the same object with two account tokens on staging to see whether a 403/404 comes back. It creates and modifies nothing.

```bash
bash check_api_idor_audit.sh --self-test          # 10/10
bash check_api_idor_audit.sh --src ./app --src ./api
bash check_api_idor_audit.sh --src ./app --live \
  --base https://staging.example.com \
  --id-path '/api/consultations/{id}' --id-b 4821 \
  --token-a "$TOKEN_A" --token-b "$TOKEN_B"
```

- Exit codes: `0` no candidates, `1` candidates found, `2` usage or path error
- Source hits are regex candidates; owner conditions on another line will still match, so review them by hand.
- Run `--live` against staging with read-only objects, never production.

## For users

- Do not answer calls or messages asking for personal or financial data while claiming to be Gangnam Unni or a clinic (company notice).
- Check your leaked fields on the app or website under **"개인정보 유출 확인"** (personal data leak check). Fields differ per customer.
- Card numbers and passwords are not in this scope, but name, contact and procedure history are; judge tailored contact on that combination.
- No compensation plan for July victims had been announced as of 12-11.

## Sources

- Healingpaper customer notice, "개인정보 유출 사고 안내 및 사과문", 2026-12-11 (capture in the Asia Today article)
- Asia Today, 2026-12-11 12:17 — https://www.asiatoday.co.kr/kn/view.php?key=20261211010004679
- Yonhap, 2026-09-07 — https://www.yna.co.kr/view/AKR20260907150000017
- Yonhap, 2026-09-10 (compensation)
- Platum, 2026-09-09 — https://platum.kr/archives/294201
- Seoul Economic Daily, 2026-09-08
- ET News, 2026-09-27 (per-country field reclassification)

[Notice] Newspic Partners affiliate link; clicking may earn a commission.
September compensation article: https://im.newspic.kr/zbgVgF8
