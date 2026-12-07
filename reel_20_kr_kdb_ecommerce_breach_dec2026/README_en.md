# South Korea Banking & E-Commerce Breach Wave: KDB (216), LF Mall (153K), and 11st (7.4K) (2026-12-07)

[한국어](README.md) | [English](README_en.md)

Cross-verified incident brief and read-only Web/API audit checklist covering the December 7, 2026 confirmed customer data disclosures across Korea Development Bank (KDB), LF Mall, and 11st.

- **DM Keyword**: `KRBREACH`
- **Verified Date**: 2026-12-07 (KST)

## 1. Confirmed Scope Summary

| Organization | Timeline | Confirmed Scope | Exposed Fields | Response |
| --- | --- | --- | --- | --- |
| **Korea Development Bank (KDB)** | Dec 3 (~13:00 KST) / Confirmed Dec 7 | **216 customers** | 13 sensitive fields including Resident Registration Number, bank account number, pension contract ID, phone, address, email | Blocked attacker IPs/paths, notified affected customers, FSS on-site inspection underway |
| **LF Mall (LF)** | Detected Dec 4 / Notified Dec 7 | **153,376 users** | User ID, encrypted password, name, DOB, phone, gender, email | Blocked unauthorized IPs, reported to PIPC/KISA/police |
| **11st** | Detected Dec 3 | **7,485 sellers & customers** | Mostly seller storefront contact fields and customer mobile numbers | Blocked access vector, reported to PIPC/KISA |

## 2. Unconfirmed / Under Investigation
- Whether the three incidents share a common threat actor or exploit vector remains unconfirmed.
- Exact initial-access vulnerabilities are under regulatory investigation.
- No direct financial loss has been reported so far in the KDB incident.

## 3. Read-Only Web/API Hygiene Audit

```bash
chmod +x check_web_api_breach_hygiene.sh
./check_web_api_breach_hygiene.sh /var/log/nginx/access.log https://your-service.example.com
```

Focus immediately on:
1. Enforcing server-side object-level authorization (**BOLA/IDOR**) on account, pension, and order endpoints.
2. Applying per-IP/ASN burst rate limits and bot mitigation against sequential enumeration and credential stuffing.
3. Hunting the past 14 days of `200 OK` high-volume API responses and verifying strong password hashing (Argon2id/bcrypt) and DB PII encryption.
