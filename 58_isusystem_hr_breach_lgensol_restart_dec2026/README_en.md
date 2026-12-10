# Four Korean breaches in two weeks — Lotte ON 7.14M · Coway 78K · LG three affiliates probe · ISU System 3,000 files (2026-12-10)

[한국어](README.md)

Four incidents confirmed between 2026-11-27 and 2026-12-10, collected in one document. **Lotte ON** exposed data on 7.14 million members, **Coway** 78,000 customers, **ISU System** leaked the file names of about 3,000 EcoPro job applications it hosted, and the Korean government opened a **public-private joint investigation on 12-11** into the related breaches at **LG CNS, LG Energy Solution and LG Electronics**. Facts checked **2026-12-11 05:00 KST**.

> Figures and times follow each company's notice and first-hand reporting. **The ISU System timeline follows Seoul Economic Daily (12-10 17:31, company notice)**; an earlier CEOSCOREDAILY exclusive (12-10 07:00, attack 11-27 05:51 / detection 12-01 17:20) gives different times. Intrusion paths and attackers are unpublished for all four.

## At a glance

| | Lotte ON | Coway | LG affiliates | ISU System |
| --- | --- | --- | --- | --- |
| Type | Account takeover via abnormal system calls | Auth flaw in reseller ordering app | Breach at three affiliates | Hosted recruiting solution breach |
| Started | 12-05 10:00 | 12-08 02:13 – 12-09 00:44 | reported 12-06 / 12-08 | 11-27 00:46 |
| Detected | 12-07 | 12-09 00:14 | same day as report | 11-27 07:00 |
| Scale | 7.14M members | 78,000 customers | three companies | ~3,000 files |
| Status | KISA/PIPC notified, police requested | blocked, credentials rotated, notices sent | joint probe from 12-11 | hiring services suspended |

## 1) Lotte ON — 7.14 million members

- Around 10:00 on 12-05 an **illegal login through abnormal external system calls** exposed member data. Lotte ON detected the incident on **12-07**, blocked the attacking IP and access path, reported to KISA and the Personal Information Protection Commission, and asked police to investigate.
- About **7.14 million** members are affected: **3.36 million** had only their CI (connecting information) exposed, and **3.78 million** had other member data exposed as well.
- Potentially exposed fields include member number, name, mobile number, email, ID, date of birth, gender, **refund account**, delivery address and contact, **shared-entrance door password**, and order history. The company could not determine per-customer exposure and therefore notified all potentially affected fields.
- Lotte ON advised customers to change passwords and avoid links of unknown origin, and said it is auditing vulnerabilities and strengthening real-time monitoring.

## 2) Coway — 78,000 customers

- An external attacker abused an **authentication flaw in the reseller (cody) mobile ordering system** to take data on about **78,000** customers, **disguising the requests as normal reseller lookups**.
- The exposure window ran from **02:13 on 12-08 to 00:44 on 12-09** (about 26 hours). Coway detected the abnormal access at 00:14 on 12-09 and blocked the path.
- Exposed fields: name, mobile number, partial address, order information and the responsible reseller's name. About **900** customers also had date of birth, gender, full address, **card issuer, bank name and card expiry** exposed; card and account numbers appeared only as encrypted prefixes. **Resident registration numbers were not exposed.**
- Coway rotated credentials and signing keys, applied a new authentication scheme, and reported to KISA and the PIPC. Customers with a known contact were notified individually; **5,164** without one were notified through a website notice.
- Beware of calls impersonating Coway or its resellers asking to **change the rental payment account**. Victims can call 02-2163-4308.

## 3) LG affiliates — joint investigation starts 12-11

- Korea's Ministry of Science and ICT will form a **public-private joint investigation team on 12-11** for the breaches at **LG CNS, LG Energy Solution and LG Electronics**. The ministry sees the three incidents as **related** and its review committee judged them a **"serious incident."**
- LG CNS and LG Energy Solution reported on **12-06**; LG Electronics on **12-08**. The ministry and KISA ordered each company to preserve data the same day and have been investigating causes and scope.
- The team is led by the ministry's information protection network policy officer and includes officials from the ministry, the Ministry of Trade, Industry and Energy, KISA, and private experts in **forensics, malware and cloud**. Results will be published.
- **LG Energy Solution** confirmed an external cyberattack (suspected ransomware) early on 12-06, pre-emptively shut down systems and halted 15 plants in six countries. It **restarted all of them by 22:00 on 12-09, 87 hours after the shutdown**, finishing with Nanjing plant 2. Its own review found no theft of technology or information and no loss of control.

## 4) ISU System — 3,000 application file names

- ISU System, the SI affiliate of ISU Group, was attacked and about **3,000 file names of EcoPro job applications** it hosted were leaked. The file names contained **applicants' names and phone numbers**.
- The first leak was at **00:46 on 11-27**. ISU System detected unusual activity at **07:00** the same day and filed an initial report to KISA at **19:11**. From 11-28 to 11-30 it analysed the attack with a security firm and confirmed the leak.
- No leakage of **resident registration numbers or other sensitive data** has been confirmed. The 3,000 figure is a **file count**; the exact number of applicants is not public.
- Customers including HMM and Hyundai Corporation suspended their hiring applications. The attack method, intrusion path and impact on other customers are unpublished.

## Three things to check internally

1. **How far read access reaches** — if a reseller or outsourced operations account can read every customer, one compromised account exposes everything it can see. Scope read access per customer and per site, and remove shared admin accounts.
2. **Whether bulk reads are counted** — Coway's exposure ran 26 hours and Lotte ON's about two days. Set thresholds so that one account or IP reading thousands of records in minutes raises an alert.
3. **Whether personal data sits in file names** — attachments in recruiting and board systems make the file name itself a carrier of personal data. Normalise names at upload (`{applicationID}_{doctype}.{ext}`) and store the original name encrypted.

### Read-only check script

`check_vendor_upload_hygiene.sh` checks file-name personal-data patterns, executable extensions inside upload directories (.php, .jsp, .sh, etc.), world-writable directories and upload paths inside the web root. It never creates or deletes files.

```bash
bash check_vendor_upload_hygiene.sh --self-test          # 9/9
bash check_vendor_upload_hygiene.sh --dir /srv/uploads --webroot /var/www
bash check_vendor_upload_hygiene.sh --dir /srv/uploads,/data/attach --csv
```

- Exit codes: `0` nothing found, `1` findings, `2` usage error or missing path
- Patterns cover RRN, mobile numbers and 8-digit birth dates only. Names alone are too noisy for automatic judgement; review `--csv` output by hand.

## Confirmed / unconfirmed

| | Items |
| --- | --- |
| Confirmed | Lotte ON 7.14M (3.36M CI only, 3.78M full), 12-05 10:00 start, 12-07 detection, KISA/PIPC notified |
| Confirmed | Coway 78,000, 12-08 02:13 – 12-09 00:44, reseller app auth flaw, 900 with card issuer/expiry, no RRN |
| Confirmed | LG affiliates related (ministry), joint probe 12-11, LG Energy Solution 15 plants back in 87 hours |
| Confirmed | ISU System 3,000 EcoPro file names, 11-27 00:46 leak / 07:00 detection / 19:11 report, hiring halted |
| **Unconfirmed** | Intrusion path and attacker for all four; per-victim exact fields at Lotte ON and Coway; exact applicant count and file contents at ISU System; whether EcoPro filed with the PIPC |
| **Discrepancy** | ISU System times differ between Seoul Economic Daily (12-10 17:31) and CEOSCOREDAILY (12-10 07:00) |

## Sources

- Yonhap, "Lotte ON 7.14 million members' data leaked" (2026-12-10 15:24) — https://www.yna.co.kr/view/AKR20261210140051030
- Yonhap, "Coway 78,000 customers' data leaked" (2026-12-10 15:12) — https://www.yna.co.kr/view/AKR20261210140400030
- Maeil Business, "Coway 78,000 customers" (2026-12-10) — https://www.mk.co.kr/news/it/12231039
- Yonhap, "Government begins investigation into LG affiliates" (2026-12-10 18:50) — https://www.yna.co.kr/view/AKR20261210188800017
- MSIT press release (2026-12-10) — https://www.msit.go.kr/bbs/view.do?bbsSeqNo=94&nttSeqNo=3188086&sCode=user
- Seoul Economic Daily, "ISU System breach leaks client data" (2026-12-10 17:31) — https://www.sedaily.com/article/20125307
- CEOSCOREDAILY exclusive (2026-12-10 07:00) — https://ceoscoredaily.com/page/view/2026120909050915633
- Yonhap, "LG Energy Solution restarts all 15 plants in 87 hours" (2026-12-09 22:17) — https://www.yna.co.kr/view/AKR20261209061551003
