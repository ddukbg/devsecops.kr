# 2026-12-15 — Four Korean breaches, five European airlines, Changi's 1.7 million, and NemesIIS

Checked as of **2026-12-15 21:00 KST**

A single pass over the intrusions and exposures disclosed or reported in the second and third weeks of December: four in Korea, five European airlines, Changi Airport Group in Singapore, and a campaign in which an AI agent put web shells on 81 U.S. government servers in under 13 hours. Confirmed facts and open questions are kept apart.

DM keyword **`GLOBAL`**

---

## 1. At a glance

| Incident | When | Scale | Path | Status |
| --- | --- | --- | --- | --- |
| ARTBOX POOM | Leak 12-09 ~01:00, notice 12-11 | ~**46,000** members | **WAF filter bypass** | Confirmed leak |
| Jeju City Gas | 12-10 ~22:00, notice 12-11 | **Not disclosed** | Unauthorised access via ransomware | Possible leak |
| LG CNS uCloud | Detected 12-06, revised notice 12-14 | Unknown | Unauthorised access in cloud PC (VDI) | Possible leak |
| Snow Peak (Korea) | 10-29~11-09, aware 11-13, notice 12-14 | All Korean members in scope | **7,313 abnormal member-search API calls** on HQ GMP | Possible leak |
| Ryanair, Jet2, Virgin Atlantic | Breach ~12-03, notices 12-11 | ~**575,000** (three carriers) | Payment provider **APEXX Global** | Confirmed (not their own systems) |
| Wizz Air | Detected 12-10 | Not disclosed | Unauthorised account access | Confirmed (emails, password hashes) |
| LOT Polish Airlines | 12-12~13 | Not disclosed | **Stolen credentials of a claims vendor** | Partial data download confirmed |
| Changi Airport Group | Detected 12-06, disclosed 12-10, updated 12-15 | ~**1.7 million** | Unauthorised access to a cloud-based support environment | Confirmed (passport data included) |
| NemesIIS (CVE-2026-142748) | Patch 12-08, intrusion 12-09~10 | **81 servers / 65 entities**, 31 as SYSTEM | Unauthenticated IIS ASP.NET RCE plus an **AI agent (ARTEX)** | Intrusion (researcher records) |

---

## 2. Korea: four notices

### 2.1 ARTBOX POOM — 46,000 members behind a bypassed WAF

From POOM's notice of 2026-12-11, signed by the ARTBOX CEO:

- Leak occurred around **01:00 on 2026-12-09**
- Method: an external attacker **bypassed the web application firewall's security filter** and reached member data
- Scale: **about 46,000 members** confirmed so far
- Fields: name, login ID, mobile number, email address, **hashed password (one-way)**
- Response: blocked the intrusion path, tightened authentication, reported to the Personal Information Protection Commission and KISA

**Open**: which WAF rule was bypassed and with what request, the exact window, any further exfiltration, and any real secondary harm. Every report cites the same notice; no independent technical analysis has been published.

Practically: the passwords were one-way hashed, but name, ID, mobile and email left together. That combination feeds account-takeover attempts against ID-recovery and password-reset flows, and smishing. A WAF should be read as "did anything get through, and does the log say so", not "was it blocked".

### 2.2 Jeju City Gas — a ransomware case with no per-customer scoping

- **2026-12-10 around 22:00**: unauthorised access to company systems via ransomware
- Found by the **outsourced server operator**, who told the company; the company confirmed abnormal access on 12-11
- Notice published 12-11, plus SMS to customers
- Possible fields: name (business name), date of birth, gender, contact, address, email, customer number, business/corporate registration number
- For direct-debit customers: bank name, **account number**, account holder, holder's date of birth and contact
- Operational data possibly included: usage, billed amount, payment records
- Company statement: **technical limits make it impossible to say which customer's data or which fields** were taken, so every possible field was disclosed
- Response: attacker IPs blocked, infected systems isolated, PIPC and KISA notified, police report filed
- 12-15 correction: the password-change advice applies only to services that use passwords (the gas app signs users up with identity verification), and the police report has been filed

**Open**: number of customers, ransomware group and any demand, initial entry point, the vendor's name, and the fields actually taken.

Practically: account numbers plus billing records invite calls and visits impersonating unpaid bills, refunds or safety inspections. That the outsourced operator found it first is worth recording too.

### 2.3 LG CNS uCloud — eight days from "no leak" to "possible leak"

- 12-06: signs of compromise in the **cloud PC (VDI, uCloud)** environment of some LG affiliates; systems isolated, access suspended for those affiliates' staff, KISA and other authorities notified. At the time the company said it had **found no evidence of personal or customer data leaks**
- Around 12-09: the investigation found **unauthorised external access** to systems that manage personal data
- 12-12: staff told to change passwords and authentication details for all internal systems and accounts
- 12-14: notice published — affected are **current and former employees and partner-company staff**; fields are **employee number, name and VM-related information**
- Reporting (Digital Daily): those affected are LG CNS employees only, not affiliate staff; VM information is the **VM name and IP address**; that alone does not grant access to internal systems, which require separate authentication and authorisation

**Open**: whether data actually left, the scope, the intrusion path.

Practically: the first "no leak" statement was a **preliminary conclusion during response**, not a finding. And VDI estates turn VM names, IPs and session keys into an attacker's map.

### 2.4 Snow Peak — 7,313 abnormal API calls against HQ's GMP

- Occurred **2026-10-29 to 11-09** in the **Global Membership Program (GMP)** run by the Japanese headquarters: **7,313 abnormal member-search API calls**, with signs that some data was returned
- Aware **2026-11-13**; Korean notice and emails **2026-12-14**
- Snow Peak Korea's own mall and systems were not breached; the exposure is in the Korean member data area of the HQ system
- Fields: member number, tier information (current, next, tier protection, points to next tier), points (cumulative LV/SP, held, used, earned, last earned date, guest accrual), transaction data (order number, order and cancellation time, amount, store code)
- Company statement: name, mobile number, email, password and card number **are not stored** in that system
- Because **search conditions were not logged**, individual records cannot be identified, so every Korean member in the query scope was notified
- Response: abnormal path blocked, access rights tightened, emergency vulnerability review, PIPC notified

**Open**: how many members were actually exposed. The 7,313 figure is a count of **abnormal requests**, not of people.

Reporting raised the notice delay: 31 days from awareness to notification, and the Japanese site carries notices for four of its own services (24,948 reuse-buyback customers, 5,923 event reservations, 21,553 community-app members, up to 445 online-store cases) but **no separate notice about GMP or the 7,313 calls** (NBNTV).

Practically: a **search API that does not log its conditions** makes breach scoping impossible after the fact. Log who queried, with what conditions, and how many records came back.

---

## 3. Five European airlines

### 3.1 APEXX Global — one payment provider, three carriers

- **Ryanair**: names, contact details and booking references of about **500,000** passengers; **no payment data**. Not a breach of Ryanair's own IT. APEXX payment processing suspended; online changes restricted for affected bookings
- **Jet2**: "limited personal data" of about **75,000** customers; **23** had payment details accessed, all contacted
- **Virgin Atlantic**: about **100** customers, no payment data; APEXX handles **under 1%** of its transactions
- APEXX (London-based payment orchestration): confirmed a security incident affecting Ryanair and Jet2 customers, said it was contained quickly. **Entry path and extent not disclosed**

### 3.2 Wizz Air — separate incident

- Detected **Thursday 12-10**: unauthorised access to some customer accounts, exposing **email addresses and cryptographic password hashes**; not passwords or card details
- System secured, customers and Hungarian authorities notified, password change advised. **Scale not disclosed**

### 3.3 LOT Polish Airlines — credentials stolen from a vendor

- Parent PGL: an **external claims-handling vendor** was attacked and the perpetrators used **login credentials compromised at the provider** to reach part of the airline's data
- Internal security detected and blocked the access, but **some data was downloaded first**
- **Scale and fields not disclosed**; unrelated to APEXX, and unrelated to Wizz Air

The combined ~575,000 is the sum of three carriers' own figures; a passenger who booked with two carriers can appear twice.

---

## 4. Changi Airport Group (Singapore)

- **12-06**: unauthorised access detected in one of its **cloud-based computing environments**, which hosts support systems
- **12-10**: disclosed. No critical airport systems affected, no impact on flight operations or safety
- Data: flight-booking personal data including **passport information of about 1.7 million passengers**; **no credit card or banking details**
- **12-15 update**: the stolen data relates to flights **completed before 2026-08-01**; flights completed on or after that date are unaffected; **no image files** were taken
- Response: affected systems isolated, police report filed, working with CSA, PDPC and CAAS, notifying passengers with airlines

**Open**: entry path, share of affected passengers by nationality, exact flight list. The BBC reported the incident is not connected to the Japan case and did not involve Amadeus systems at Changi.

---

## 5. NemesIIS (CVE-2026-142748) — the day after the patch, 81 servers in 13 hours

### The vulnerability

- **CVE-2026-142748**, CVSS **9.8**: unauthenticated remote code execution on Microsoft IIS with classic ASP.NET enabled, via one crafted HTTP request
- Fixed by Microsoft's .NET Framework update on **2026-12-08**; CISA added it to the KEV list on **12-09**
- Infrawatch counted about **510,000** internet-facing IIS servers with classic ASP.NET on 12-11 (110,000 in the U.S.). Version alone does not prove vulnerability — check on the machine

### The campaign (per researcher records)

| Item | Value |
| --- | --- |
| First exploit attempt | 2026-12-09 **07:28 UTC** |
| First recorded web shell | 12-09 13:24 UTC |
| Last record | 12-10 02:09 UTC (**12h 45m**) |
| Targets | **65 entities, 81 servers** (10 federal entities/11 servers, 10 states/16 servers, 45 local bodies/54 servers) |
| Full system control | **31 servers** (EfsPotato, PrintSpoofer) |
| Agent task counter | **928 tasks** in 13 hours (more than one a minute) |
| Failures | 1,386 U.S. military servers attempted, none succeeded |

- The operator left its own records exposed: from 12-10 09:46 UTC its staging folder was publicly readable, exposing the web-shell register, access keys, deployment scripts and command history. The numbers above come from **reading the attacker's log**, not from a government tally. SOCRadar counted the same logs differently: 83 hosts at 65 organisations with SYSTEM on 25, then 150 shells on 92 hosts at 78 organisations with SYSTEM on 38 (files through 12-11).
- **AI agent indicators**: the task counter rose by 928 in 13 hours, scripts ran from ARTEX's container-image task directory, and an LLM appears to have produced 23 WAF/load-balancer-evasion variants. Infrawatch assesses "almost certainly ARTEX or a fork" by a Chinese-speaking actor low-confidence on tooling. Microsoft said it observed ARTEX in many of the ASP.NET attacks it reviewed.
- **What the web shells did**: list, read and write files, run commands, and extract the **ASP.NET session-encryption keys (machineKey)** — so a patched host stays compromised until shells are removed and keys rotated. On one county land-records server, database secrets were taken.
- **Self-spreading worm**: ESET analysed **NemesIIS Autohunt**, which pulls per-country IP ranges from Ipdeny, picks a random **/16** and scans ports 80 and 443 with **512 concurrent threads**, fingerprints hosts, delivers a loader and reports to a C2. It prioritises 34 countries out of 74. AhnLab's Minseok Cha found a **variant in Korea on 12-14** using a different payload URL.

**Open**: government-confirmed counts, whether data left each victim, attribution (researcher assessment), and the worm's final payload.

Practically: **patching and eviction are different incidents**. After 12-08, check web roots for `.aspx`/`.q7x` shells, rotate machineKey and session keys, and reduce application-pool privileges.

---

## 6. Three checks for today

1. **Third-party accounts and API keys** — list every external system that can query your customer data (payment provider, cloud, HQ membership) and its credentials, and know what stops when you cut it. Three of the cases in this note ran through this path (APEXX, uCloud, GMP); among the four Korean ones it was Jeju City Gas (outsourced server operator) and Snow Peak (Japanese headquarters).
2. **Edge-filter bypass traces** — look in WAF, proxy and API-gateway logs for abnormal bulk queries and for **requests that were not blocked**. If search conditions are not logged, scoping after an incident is impossible (Snow Peak).
3. **Access that survives the patch** — on IIS, handle shell files, **machineKey and session-key rotation**, and application-pool least privilege together. With ASP.NET flaws, existing shells and stolen keys keep working after the patch.

---

## 7. Read-only hygiene script

`check_thirdparty_waf_hygiene.sh` reads a repository or server configuration directory and reports traces along the three axes above. It changes no files and sends no network requests.

```bash
bash check_thirdparty_waf_hygiene.sh --self-test          # fixed inputs, no file access
bash check_thirdparty_waf_hygiene.sh                      # current directory
bash check_thirdparty_waf_hygiene.sh --dir /srv/app
bash check_thirdparty_waf_hygiene.sh --dir /srv/app --json
```

- Checks: (1) IIS/ASP.NET exposure — static `machineKey` in `web.config`, `debug="true"`, `.aspx`/`.ashx`/`.q7x`/`.asmx` in web roots; (2) edge-filter configuration — `limit_req`, `limit_conn`, `SecRuleEngine`, `modsecurity`, presence of nginx/apache/traefik configuration; (3) plaintext third-party credentials — `API_KEY=`/`SECRET=` style assignments in tracked files
- Exit codes: `0` nothing flagged / `1` review needed / `2` usage error
- This is an inventory tool, not a verdict: FAIL means "look here yourself", and PASS means nothing.

---

## 8. Sources

| Item | Link |
| --- | --- |
| POOM notice (12-11) | https://www.poom.co.kr/counsel/initCstNotiMgmt.action |
| ARTBOX reporting | Yonhap https://www.yna.co.kr/view/MYH20261215010500038 · ETNews https://www.etnews.com/20261215000191 · Bridge Economy https://www.viva100.com/article/20261215500823 |
| Jeju City Gas notice | https://www.jejucitygas.com/ (popup; posted 12-11, corrected 12-15) |
| Jeju City Gas reporting | Newsis https://www.newsis.com/view/NISX20261215_0003908995 · Jeju MBC https://jejumbc.com/NewsArticle/878803 |
| LG CNS notice (12-14) | https://www.lgcns.com/kr/notice/privacy-leak-notice |
| LG CNS reporting | The Elec https://www.thelec.net/news/articleView.html?idxno=16412 · Newspim https://www.newspim.com/news/view/20261214000059 · Digital Daily https://www.ddaily.co.kr/page/view/2026121410153702266 |
| Snow Peak notice (12-14) | https://www.snowpeak.co.kr/notice/detail?id=268 |
| Snow Peak reporting | Hankyung https://www.hankyung.com/article/202612150081i · NBNTV https://www.nbntv.co.kr/en/news/articleView.html?idxno=4029004 · fmnews https://fmnews.org/article.html?id=9273 |
| APEXX and the three carriers | SecurityWeek https://www.securityweek.com/five-european-airlines-disclose-customer-data-breaches/ · BBC https://www.bbc.com/news/articles/cwgkl47djn35o · AP https://apnews.com/article/ryanair-jet2-wizz-air-data-breach-f55b74dd4ef656c81f7b755b0c1205fd |
| LOT and Wizz Air | The Record https://therecord.media/poland-airline-cyberattack-europe · PAP https://www.pap.pl/aktualnosci/polish-flag-carrier-lot-hit-third-party-cyberattack |
| Changi | CNA https://www.channelnewsasia.com/singapore/changi-airport-cybersecurity-data-passport-6688226 · Straits Times https://www.straitstimes.com/singapore/changi-airport-group-data-breach-stolen-data-tied-to-flights-completed-before-aug-1-2026 · BBC https://www.bbc.com/news/articles/cmde1j27l2r8o |
| NemesIIS campaign | Infrawatch https://infrawatch.com/blog/artex-us-government-servers-nemesiis · SecurityWeek https://www.securityweek.com/us-government-servers-hacked-via-nemesiis-flaw-in-ai-driven-attacks/ · Microsoft https://www.microsoft.com/en-us/security/blog/2026/12/11/beyond-patching-protecting-your-business-against-ai-enabled-attacks-like-artex/ |
| Autohunt worm | BleepingComputer https://www.bleepingcomputer.com/news/security/hackers-automate-nemesiis-exploitation-with-self-spreading-malware/ |
| Vulnerability summary, count differences | https://hol.org/blog/cve-2026-142748-nemesiis-iis-rce |

## NewsPick Partners

As of 2026-12-15, searches on NewsPick Partners for `아트박스`, `제주도시가스`, `스노우피크`, `LG CNS`, `항공사 해킹` and `랜섬웨어` returned **no article covering the incidents in this reel**, so no affiliate link is included. (A `개인정보 유출` search returned only other cases: Hanmi Pharmaceutical, K-ETA, the Press Arbitration Commission and others.)
