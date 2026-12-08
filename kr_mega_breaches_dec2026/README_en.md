# 2026-12-08 Korean breaches: NHN Payco · Hyundai Card · NightSpire

English summary of the three incidents disclosed in Korea on 2026-12-08. Figures follow each company's and the police's statements on that date; items still under investigation are marked as unconfirmed.

## 1. NHN Payco — about 6.06 million users

- Scope: about 5.7M individual members + 360K merchant members.
- Entry: 2026-11-29 05:25, attacker abused an NVIDIA GPU driver vulnerability in NHN Cloud's Gwangju AI data center, gained admin rights and installed malware.
- Exfiltration: 2026-12-05, 14:00–18:00, from servers used by Payco in the Pangyo data center.
- Leaked: name, address, mobile number, account number (encrypted); date of birth, gender, nationality, CI (plaintext); some encrypted resident registration numbers and ID card images.
- Not leaked: Payco login ID/password, payment PIN, card data, encryption keys.
- Response: blocked attacker infrastructure, isolated hosts, removed malware, rotated credentials, patched, reported to FSS and PIPC. FSS on-site inspection 12-08 to 12-14; Seoul Metropolitan Police cyber unit investigating.

## 2. Hyundai Card — about 800,000 merchants

- Scope: about 800K merchant records (deduplicated by merchant owner).
- Detection: 2026-12-06 around 12:00, mass lookups on the unauthenticated "merchant point-earning rate lookup" page.
- Suspected leaked: merchant name, address, phone, earning rate plus owner name, mobile/home phone, home address, email, encrypted account number.
- Not leaked: resident registration numbers, card transaction data.
- Response: blocked source and proxy IPs, tightened monitoring, notified merchants, reported to FSS and PIPC; Gyeonggi Bukbu Police investigating.

## 3. 136 clinics and hospitals — NightSpire ransomware

- Scope: 136 small and mid-sized Korean medical institutions (including systems where the attacker had staged access), plus hundreds of organizations worldwide.
- Entry: compromised IT maintenance vendors' internal networks → remote-control tools → customer hospital access → ransomware deployment (EMR, PACS, OCS).
- Tactic: double extortion — data stolen first, then encrypted; demand of 10% of annual revenue in Bitcoin, with discount offers observed.
- Impact: some hospitals could not access patient records and suspended outpatient care; police recovered about 6.27 million encrypted files at five hospitals.
- Guidance (KNCB, KISA, KHISSA, 2026-12-08): network separation for medical systems, controlled and MFA-protected remote access, least-privilege accounts, offline/segmented backups, current patching; do not contact the attacker, report to 112 / ECRM / KISA for decryption support.

## Links

- Payco (Yonhap, 12-08): https://im.newspic.kr/juHA1Sz
- Hyundai Card (Yonhap, 12-08): https://im.newspic.kr/WtB9RqU
- NightSpire (Edaily, 12-08): https://im.newspic.kr/fRdaNTb
- Korean National Police Agency press release: https://www.korea.kr/briefing/pressReleaseView.do?newsId=156792746

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

## Check script

`scripts/check_public_api_fields.sh` — read-only check for an unauthenticated lookup endpoint: whether the JSON response carries personal-data fields and whether rate-limit headers are present.

    bash scripts/check_public_api_fields.sh "https://your-service.example.com/api/merchants?q=test"

Run it only against endpoints you own or are authorised to test. Run once per endpoint rather than repeatedly.
