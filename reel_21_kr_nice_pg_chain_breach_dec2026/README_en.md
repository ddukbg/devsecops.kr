# NICE Information & Telecommunication ('MoneyPlus') Breach & South Korea PG 4-Company Chain Incidents (Dec 2026)

[한국어](README.md) | [English](README_en.md)

## Overview
Following November 2026 breaches at **Welcome Payments**, **NHN KCP**, and **KIS Information & Communication**, major South Korean payment gateway (PG) provider **NICE Information & Telecommunication** suffered a hacking incident targeting its merchant support platform **MoneyPlus** on **December 10, 2026**, with a **secondary exfiltration indicator** detected while defending against follow-up attacks on **December 11, 2026**.

NICE temporarily blocked external access to MoneyPlus, MoneyPlus API, terminal shipment management, and hospital settlement services, reported the incident to South Korea's FSC and FSS, and launched an emergency full-service audit.

## Cross-Verified Timeline (Nov–Dec 2026)
- **Welcome Payments (Nov 4–6, detected Nov 17)**: Unauthorized access to merchant admin portal; **1,326 users** affected (names, phone, email, order/payment/cancellation details, auto-pay **billing keys**; card numbers/PINs/CVCs were not leaked).
- **NHN KCP (Nov 17)**: Unauthorized access to customer receipt lookup page; **160 sales slips** exposed (partially masked names and cash-receipt IDs).
- **KIS Information & Communication (Nov 18, disclosed Nov 21)**: Unauthorized external access to VAN support web service (UBMS) and settlement board; **862 records** leaked (208 customers, 654 employees).
- **NICE Information & Telecommunication (Dec 10–12)**: Merchant data leak on **MoneyPlus** (Dec 10) + secondary leak indicator during follow-up defense (Dec 11). Exact leaked fields, affected merchant count, and root vulnerability details remain **unconfirmed** pending regulatory investigation.

## DevSecOps Audit Script (Read-Only)
Use [`check_pg_portal_api_hygiene.sh`](check_pg_portal_api_hygiene.sh) to audit hardcoded PG secrets, portal security headers, and IP-rotating credential/scraping patterns in web logs without modifying any system state:

```bash
chmod +x check_pg_portal_api_hygiene.sh
./check_pg_portal_api_hygiene.sh --read-only --url https://merchant-portal.example.com --log /var/log/nginx/access.log
```

## Sources
- ETNews (2026-12-12): `https://www.etnews.com/20261212000034`
- NewsTomato (2026-12-12): `https://www.newstomato.com/ReadNews.aspx?no=1323929`
- BoanNews (2026-11-24): `https://www.boannews.com/news/articleView.html?idxno=147490`
- ZDNet Korea (2026-11-24): `https://zdnet.co.kr/view/?no=20261124110519`
