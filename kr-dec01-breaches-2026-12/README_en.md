# Five Korean finance and public-sector breaches disclosed on 1 Dec 2026 — what is confirmed and what is not

A single-table summary of five personal-data incidents at Korean financial and public organizations, all disclosed on 1 December 2026. In every case the company's own wording stops at "unauthorized access"; the vulnerability class and the intrusion path have not been published. This document separates **what is published** from **what is not**, and collects only the checks a team can run today.

Reference date: 2026-12-01 22:00 KST. Figures and schedules may change with later disclosures.

## 1. The five cases

| Organization | Confirmed contact point | Data | Scale | Disclosed |
| --- | --- | --- | --- | --- |
| NH Investment & Securities | Not disclosed (two unauthorized attempts, 28 and 30 Nov) | Employee and contractor name, employee number, department / customer name, internal customer number | 5,102 (5,042 staff + 60 customers) | 1 Dec |
| Hanwha Life | Direct insurance website | Name, date of birth, address, gender | 288 (169 customers + 119 agents) | 1 Dec |
| Samsung Securities | VOC (customer voice) board attachments | Name, account number, address, phone, driver's licence number, 13 fields in total | 12,168 (8,241 on 23 Nov → +3,927 on 27 Nov) | 27 Nov |
| 67 savings banks (KSB integrated system) | Loan consultation result lookup | No leak confirmed | 0 (lookup suspended, overseas IPs blocked) | reported 1 Dec |
| Korea Post internet post office | Recipient delivery-location change service | Sender and recipient name, address, phone (no financial data) | ~730,000 | 30 Nov count |

## 2. Confirmed facts by case

### NH Investment & Securities — 5,102
- Two unauthorized external accesses, 28 and 30 November. External access blocked on detection; reported to the FSC and FSS.
- 5,042 employees and contractor staff: name, employee number, department.
- 60 customers: name, internal customer management number.
- Resident registration number, account number and phone number were not leaked, the company said; no compromise of core systems and no financial or secondary damage identified so far.
- Whether AI tooling was used has not been confirmed. Korean financial media report a wave of attacks suspected to use AI agents.

### Hanwha Life — 288
- Access attempt detected at 11:00 on 30 November on the direct insurance site; data leak confirmed at 17:00.
- Site taken offline from 19:00, source IPs blocked, reported to KISA and the financial authorities.
- 169 customers and 119 insurance agents: name, date of birth, address, gender.
- Site inspection scheduled until 19:00 on 1 December. Root cause and further damage under investigation.
- Second insurance-sector leak after Mirae Asset Life (10,418 people) in October.

### Samsung Securities VOC — 12,168
- On 21 November an outsider reached the VOC intake service and took some customer-uploaded attachments. Intruding IPs blocked, VOC service suspended, reported to FSS and KISA.
- 8,241 affected customers disclosed on 23 November; 13 fields including name, account number, address, phone and driver's licence number, differing per customer.
- A second pass over the leaked files on 27 November found 3,927 more → 12,168 total. Not a new leak, a re-count of the same files.
- A lookup page and a dedicated call centre were opened; Daishin Securities began paying compensation to affected customers.

### 67 savings banks — lookup suspended, overseas IPs blocked
- The 67 banks on the Korea Federation of Savings Banks' shared system (of 79 in total) stopped the loan-consultation result lookup service from 20:00 on 20 November. No restart date set.
- From 10:00 on 27 November, internet banking from overseas IPs was blocked. The SB Talk Talk+ app remains available. No unblock date set.
- Six of the 12 banks running their own systems joined, including Kyobo SBI, NH, Daishin, BNK and OSB; OSB moves to an opt-in exception from 1 December.
- Individual actions: IBK Savings Bank ran a temporary site from 23 October to 30 November to retire a 2016 site on PHP 7.0.13; Shinhan Savings Bank paused services for about two hours on 30 November; DB Savings Bank paused servers for 10 minutes on 26 November; Hana Savings Bank closed its customer board from 23 November.
- Six savings banks have confirmed leaks since late September (Yegaram, Welcome, DB, OK, Hana, Korea Investment), about 130,000 records in total.
- The federation will publish a standard incident-response manual covering ransomware, malware, unauthorized access and DDoS.

### Korea Post internet post office — ~730,000
- Sender and recipient name, address and phone number leaked through the recipient delivery-location change service over eight days, 17–24 November. No financial data.
- A single-day figure of 113,855 was published on 28 November; the final count on 30 November was about 730,000 (roughly 6.4 times).
- Detected at 10:30 on 25 November, reported to the Personal Information Protection Commission, police investigation requested.
- The Ministry of Science and ICT says the vulnerability was fixed in an emergency review and the service will be rebuilt on private cloud, with a contract to be awarded this year; affiliated organizations are also being reviewed.
- All affected people were notified by text, mail senders received tailored notices, a dedicated team at the postal customer centre takes damage reports, and compensation will follow the law if actual damage occurs.
- Users are warned about calls impersonating courts, police, the tax service, banks or the post office, and about links or QR codes promising address changes, extra delivery fees or compensation.

## 3. Not yet confirmed

- None of the five has published a **vulnerability class (CVE/CWE) or intrusion path**. The published wording stops at "unauthorized access".
- NH Investment & Securities could not confirm whether **AI** was used. No attacker tooling has been described for the others.
- Which authorization check the Samsung Securities attachment flow passed, and how far authentication went in the Korea Post service, cannot be established from public material. Nothing reproducible has been published.
- The federation describes the savings-bank measures as voluntary industry action for security hardening, without saying whether an intrusion attempt triggered them.

## 4. What the five have in common

1. **No server compromise is described.** In each case the contact point is an externally reachable web screen (lookup, change, attachment) or is withheld.
2. **The response order is identical.** Block IPs → take the service down → report → notify individuals. That stops the incident; it does not fix the cause. Neither savings-bank measure has a restart date.
3. **Numbers change until the investigation closes.** Samsung Securities moved from 8,241 to 12,168 in four days; Korea Post from 113,855 to about 730,000 in two. Record the disclosure date next to every figure.
4. **People who never signed up are in scope.** The Korea Post service handles recipient details entered by the sender, so a recipient who never registered can still appear in that screen.

## 5. Checks to run now

Detail is in the [web attack-surface checklist](checklist-web-attack-surface_en.md).

- **Inventory of unauthenticated lookup and change screens** — anything that returns a result from a guessable key (name, phone, tracking number, customer number). Write down every field in the response.
- **Object-level authorization** — put someone else's ID into attachments, consultation records and application results; a 403 must come back.
- **Rate limits and enumeration detection** — repeated calls with different keys from one IP or session must be stopped.
- **Attachment handling** — download authorization, link expiry, PII masking inside files, upload limits on public intake forms.
- **Overseas IP policy** — if blocking is on, check that the exception paths (mobile app, manual approval) are not the hole.
- **Reproduce after blocking** — send the same request again and confirm it is actually refused. Without that, the block is a temporary measure.

## 6. Read-only check script

```bash
bash check_public_surface.sh --help
bash check_public_surface.sh --nginx
bash check_public_surface.sh --logs /var/log/nginx/access.log
bash check_public_surface.sh --ports
```

The script does not modify files or restart services. Log analysis is read-only and prints to the screen. `--nginx` falls back to reading configuration files under `/etc/nginx` when `nginx -T` cannot run without privileges.

## 7. Sources

| Date | Outlet | Title |
| --- | --- | --- |
| 1 Dec | Yonhap | [NH Investment & Securities hit, 5,102 customers and staff affected](https://www.yna.co.kr/view/AKR20261201098800008) |
| 1 Dec | Newsis | [NH Investment & Securities breach: 60 customers, 5,042 staff](https://www.newsis.com/view/NISX20261201_0003890933) |
| 1 Dec | Money Today | [Hanwha Life: 288 customers and agents affected](https://www.mt.co.kr/finance/2026/12/01/2026120115243873238) |
| 1 Dec | ET News | [Hanwha Life takes site offline after 288-record leak](https://www.etnews.com/20261201000390) |
| 27 Nov | Yonhap Infomax | [Samsung Securities: 3,927 more, 12,168 total](https://news.einfomax.co.kr/news/articleView.html?idxno=4447005) |
| 27 Nov | Financial News | [Samsung Securities confirms 3,927 additional records](https://www.fnnews.com/news/202611271651101091) |
| 1 Dec | News Tomato | [Savings banks reorganize systems over hacking concerns](https://www.newstomato.com/ReadNews.aspx?no=1322497) |
| 30 Nov | Maeil Business | [Savings banks block overseas IP access](https://www.mk.co.kr/news/economy/12221442) |
| 1 Dec | Yonhap | [Government to fully rebuild the hacked internet post office](https://www.yna.co.kr/view/AKR20261201079851017) |
| 1 Dec | Seoul Economic Daily | [Internet post office to move to private cloud](https://www.sedaily.com/article/20121409) |
| 30 Nov | Yonhap | [730,000 names, addresses and phone numbers exposed](https://www.yna.co.kr/view/AKR20261130168400017) |

[한국어](README.md)
