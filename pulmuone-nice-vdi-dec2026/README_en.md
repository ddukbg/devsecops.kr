# Pulmuone 570K · NICE Information & Communications MoneyPlus · Samsung F&M / LG cloud PC (VDI) — 2026-12-12

[한국어](README.md) | [English](README_en.md)

Three Korean breaches covered in Reel 24 (2026-12-12). All three hit **the management layer where customer data and work accounts come together**, and none is closed yet. Facts and unknowns are separated below.

- Verified as of 2026-12-12 (KST)
- Sources: Yonhap, Chosun Ilbo, Channel A, ETNews, ZDNet Korea, News1, Newsis, the shop.pulmuone notice, and the Ministry of Science and ICT (MSIT) press release
- DM keyword: `DOOR`

---

## 1. Shop Pulmuone — 570,000 customers, 5,800 shared-entrance door passwords

**Confirmed**
- Intrusion time: 2026-12-09 20:32, described by the company as "unauthorized lookup of customer personal data through illegal external access to the system"
- Notice: 2026-12-12 on the Shop Pulmuone website plus individual text messages, signed by CEO Woo-Bong Lee
- Affected: **about 570,000** — 162,000 members, 14,000 gift recipients, and **393,000 dormant members**
- Fields possibly exposed (9): ID, encrypted password, name, phone, email, date of birth, gender, address, and **shared-entrance door password**
- Customers with a door password exposed: **about 5,800**
- Company actions: blocked the intrusion path, preserved evidence, rebuilt servers, reported to authorities, reviewing access rights and controls
- Company guidance: change the Shop Pulmuone password, **change the same password on any other site**, change the door password registered for deliveries, and watch for smishing/voice phishing impersonating Pulmuone (do not click links or enter data)

**Unknown**
- The intrusion path has not been published.
- Because the notice lists every field that *could* have been exposed, **the actual set differs per customer**.
- Why and how long dormant-member data was retained is still to be established.

**Practitioner notes**
- A delivery door password is not contact data: it opens a **home entrance**. Store it only as long as the purpose needs, restrict who can look it up, and keep an access log.
- "Encrypted password" means the account itself is not directly compromised, but **users who reused that password elsewhere still are**.

---

## 2. NICE Information & Communications MoneyPlus — merchant data, second leak suspected

**Confirmed (single-source ETNews exclusive, 2026-12-12 14:17 KST)**
- 2026-12-10: merchant information leaked after a hacking attack against the **MoneyPlus** service
- 2026-12-11: while defending a follow-up attack, the company found **signs of a second leak** and is analyzing access logs
- Reported to the Financial Services Commission and the Financial Supervisory Service
- External access temporarily blocked for **MoneyPlus, the MoneyPlus API, terminal shipment management, and hospital purchase settlement**
- Weekend emergency response: IT staff on site, full security review of all services

**Unknown**
- Victim count, leaked fields, and whether more data left are **all undisclosed**. No company notice has been found, so this is reported as single-source.
- Attacker, intrusion path, and whether the two waves are the same campaign are unknown.

**Context — last month's PG chain**
| Company | Confirmed detail |
| --- | --- |
| NHN KCP | Abnormal access to a customer lookup page; **160** sales slips viewed |
| Welcome Payments | Via merchant admin page: personal data, payment history and **billing keys** for **1,326** users |
| KIS Information & Communications | VAN support system compromised; up to **862** customers and staff |
| E9PAY | Cross-border remittance provider; up to **KRW 2.5 bn** stolen |

ETNews reported that attacks concentrate on merchant login pages and externally reachable APIs, with automated attempts rotating IPs around the clock. The FSC had summoned major PG companies to check vulnerabilities last month; this incident came less than three weeks later.

---

## 3. Samsung Fire & Marine · LG cloud PC (VDI) — abnormal access to the management layer

### Samsung Fire & Marine
**Confirmed**
- 2026-12-08: internal monitoring spotted external, abnormal access through the employee **VDI** system
- Immediate blocking and response; **reported to financial authorities on 12-09**
- After a forensic review of the access path and any outbound data, the company says **no personal data was leaked**
- Separate incident: a vendor breach on 2026-12-02 exposed data of **18 customers**

**Unknown**: who accessed it, when the first intrusion happened, and which account was used.

### LG affiliates (LG CNS · LG Energy Solution · LG Electronics)
**Confirmed**
- 12-06: LG CNS found signs of compromise in the **cloud PC (VDI) management server** it runs for affiliates — system blocked, employee access cut, reported to KISA. LG Energy Solution reported the same day (suspected ransomware, production halted preemptively at home and abroad)
- 12-08: LG Electronics reported; moved work from cloud PCs to individual PCs
- 12-09 22:00: LG Energy Solution restarted all **15** production sites after **87 hours**
- 12-10: the MSIT incident review committee judged it a **"serious incident"**
- 12-11: a **public-private joint investigation team** started (led by MSIT's information protection policy officer, with MSIT, MOTIE, KISA and outside forensics, malware and cloud experts)
- LG CNS says no customer or personal data exposure had been confirmed as of 12-07

**Unknown**: the concrete link between the three companies' incidents, the starting point, the damage scale, and which affiliates use LG CNS's VDI.

**The sticking point**: a security expert told Newsis that "one VDI account can lead to admin rights and from there to the whole environment." VDI centralizes virtual PCs on a management server, which makes **that server and its admin accounts a single point of failure.**

---

## Three checks to run today

### ① Door passwords and reused passwords
- [ ] Change the **shared-entrance door password** registered for deliveries and confirm the address and phone on file are current
- [ ] Find and change every account that **reused the Shop Pulmuone password** (run a duplicate-password check in your password manager)
- [ ] Do not click links in texts or calls impersonating Pulmuone or NICE; tell family and building residents
- [ ] In-house: confirm the batch job that **deletes delivery addresses and door passwords once the purpose ends**

### ② PG and settlement APIs
- [ ] Re-check merchant admin accounts and permissions; revoke ex-employee and vendor accounts
- [ ] Review issuance history and recent use of **API keys, webhook secrets and billing keys**; rotate if suspicious
- [ ] Apply **rate limits and response-field minimization** to payment and settlement lookup APIs
- [ ] Alert on abnormal merchant-login access (foreign IPs, repeated failures, automation patterns)

### ③ VDI management network
- [ ] Check **MFA** on the VDI management server and console, and whether it is reachable from the internet
- [ ] Confirm **session logs and access records** for admin accounts are kept, and for how long
- [ ] Enable anomaly rules: nights and holidays, foreign IPs, failure-then-success
- [ ] Confirm **tenant and affiliate separation** so one VDI account cannot reach other affiliates' resources (including the IT/OT boundary)

---

## Still unconfirmed
- NICE Information & Communications' damage scale, leaked fields and official statement (single-source reporting)
- Pulmuone's intrusion path and per-field exposure numbers
- The link between the three LG incidents and the joint team's findings
- Who accessed Samsung Fire & Marine's VDI

When official findings land, this document and the video description will be updated. Treat figures and paths as **company and regulator statements** until then.
