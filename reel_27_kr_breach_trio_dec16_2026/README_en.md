# 2026-12-16 — Three Korean breach disclosures: Ontongdaejeon card data, Smilegate, and Bon Group / Incheon Airport subsidiaries

Checked as of **17:00 KST, 2026-12-16**

DM keyword **`KR1216`**

Three Korean intrusions and exposures disclosed or briefed on 16 December: card data held by NICE Information Service, the payment VAN and regional gift-certificate operator behind Ontongdaejeon; an unauthorised internal-system access at game company Smilegate; and ransomware at Bon Group (Bonjuk, Bondosirak) and two Incheon Airport Corporation subsidiaries. Confirmed facts and open questions are kept apart.

---

## 1. At a glance

| Incident | When | Scale | Path | Status |
| --- | --- | --- | --- | --- |
| NICE Information Service regional gift certificates (Ontongdaejeon, Gimje, etc.) | Unusual access ~22:00 on 12-12 · joint briefing 12-16 | **13,516** records across 7 local governments, of which Ontongdaejeon **12,259** and Gimje 18 | **Unusual access suspected to be an AI-assisted attack** | Card-data **archive left on an internal server**; no external transfer or financial harm confirmed |
| Smilegate | Unauthorised internal access 12-13 · disclosed 12-16 | Emails and member numbers, **6,953** records | External party accessed an internal system without authorisation | Confirmed leak (no payment data or resident registration numbers) |
| Bon Group (Bonjuk, Bondosirak) | Ransomware 23:01 on 12-12 · notice 12-15 | Not disclosed | Ransomware | **Possible** leak (forensic review under way) |
| Incheon Airport Security | Infection 22:00 on 12-10 · staff notice 12-12 | Not disclosed | Ransomware on a **Duzon BizOn hosted ERP application server** | ERP database not infected, no actual leak found · pre-emptive possible-leak notice |
| Incheon Airport Facilities Management | Backup-server breach 11-20 | Not disclosed | Duzon BizOn **backup server** | Some encrypted data found exported; actual leak not confirmed |

---

## 2. ① NICE Information Service — 12,259 card records left in an archive on the server

Based on the 16 December joint briefing by Daejeon City, NICE Information Service, Hana Bank and Hana Card, and reports by Yonhap and Newsis.

- **When and how**: Around 22:00 on 12 December, the regional gift-certificate system operated by NICE saw **unusual access suspected to be an AI-assisted attack**. The company blocked the account and access path as soon as it detected it.
- **What forensics found**: A **compressed archive containing card data was left on an internal server.** No evidence of external transfer was found, and no card fraud or other financial harm had been confirmed as of the morning of 16 December. The company said it "cannot completely rule out the possibility of card-data leakage."
- **Scale**: Of **13,516** card records in scope across **seven local governments**, **12,259** relate to Ontongdaejeon: 11,931 contained only the card number, 286 contained card number and expiry, and 42 also contained the card security code (CVC). For Gimje Love Gift Certificate, 18 records (card number, expiry and CVC included) had the cards suspended.
- **What users were told**:
  - The **328 people** whose number and expiry (and CVC) were recorded — the higher-risk group — were contacted by text and phone on 15 December and **advised to replace their cards**.
  - From **10:00 on 16 December**, users can check in the Ontongdaejeon app and on the NICE website whether their card is in the scope of the review.
  - Affected users who want it receive the full one-year premium for a **phishing and hacking financial-fraud compensation insurance policy**.
  - NICE checked 60 regional gift-certificate servers and the wider system, urgently patched weaknesses and tightened abnormal-access monitoring.
- **Background**: NICE Information Service runs card approval and relay (VAN) and card acquiring (PG) businesses, and on 10–11 December there were separate reports of a merchant-data leak and a second leak signal at its MoneyPlus service. This incident came from a different system — its outsourced operation of the regional gift-certificate service.

**Open**: whether card data actually left the server (no transfer trace found), who attacked, the exact way the archive was created, and any card-fraud harm. The explanation that card data remained in an archive while masked transaction logs were being discarded comes from company remarks and press summaries, not from a first-party notice we could read directly.

**Practical point**: when an account with normal operational privileges is taken over at a vendor server, everything that account can see is in scope. Separate vendor and payment accounts with **least privilege and MFA**, and detect the moment card or member data is **bundled into an archive** (archive creation or download right after bulk queries).

---

## 3. ② Smilegate — 6,953 email addresses and member numbers

Based on Yonhap, Newsis and ZDNet Korea reports of 16 December and Smilegate's statement.

- **When and how**: Smilegate confirmed on 13 December that an outside party had **accessed an internal system without authorisation** and viewed some users' personal data. It disclosed the incident on 16 December.
- **Scale and fields**: **6,953** records — email addresses and member numbers. Most were email addresses of **partner-shop operators, member accounts and customer-centre users**, with some member numbers included.
- **Excluded**: Payment information and resident registration numbers were not in the leaked fields. No reports of harm from the leak had been received as of the announcement.
- **Response**: Smilegate immediately **blocked the attacker's IP address** and cut external access to the system. Further security checks and hardening are under way, and the company reported the leak to KISA within 72 hours of becoming aware.
- **User advice**: Be careful of phishing, smishing and impersonation calls. The company advised blocking overseas logins and changing passwords, and is taking reports of secondary harm through its customer centre and email.

**Open**: the intrusion path and vulnerability type, and the exact time the data was viewed. One report cited 6,935 records and "inquiry details", while Yonhap, Newsis and ZDNet, citing the company, give **6,953 email addresses and member numbers**.

**Practical point**: an email address paired with a member number is exactly what account-takeover flows (password reset, find-ID) and impersonation mail use. Start with **who can query which fields** in internal lookup systems and with detection of unauthorised access.

---

## 4. ③ Bon Group and two Incheon Airport Corporation subsidiaries — three ransomware cases

### 4.1 Bon Group (Bonjuk, Bondosirak) — attacker cut off 24 minutes after infection

- **Timing**: Ransomware hit a server at **23:01 on 12 December**. **At 23:25 — 24 minutes later** — a server monitoring vendor notified the company; it cut the attacker's connection, changed server passwords and reported to KISA.
- **Possible leak fields** (website notice of 15 December): customers' **name, date of birth, ID, mobile number, email and address**, and employees' **encrypted resident registration numbers**. The company said forensic work is still under way, so only some of these fields or people may be affected.
- **Impact**: Orders on its own **Bon Order** service did not go through normally, and some franchise stores had trouble with **kiosks and POS** terminals. The group operates about 2,200 stores across its Korean-food brands.
- **Advice**: Beware of messages and emails impersonating the company, and do not open suspicious links or attachments.

**Open**: the entry path, ransomware group and ransom demand, actual leak scale, and recovery timeline.

### 4.2 Two Incheon Airport Corporation subsidiaries — Duzon BizOn hosted ERP and backup server

- **Incheon Airport Security (12-10)**: At about 22:00, **one ERP application (AP) server** operated for the company at Duzon BizOn's D-Cloud centre was infected with ransomware. The **database server holding personal data was not infected**, but because the AP server is logically linked to it, the company judged a leak possible and notified employees, including retirees, on 12 December.
  - Fields at possible risk: name, employee number, resident registration number, address, contact number, email, join/leave dates, position, personnel orders, attendance, payroll, allowances, severance, year-end tax settlement, dependants, education, career, military service and health information.
  - On 16 December the company said: "The ERP database server was not infected with ransomware, and **no actual leakage of data has been confirmed**." The AP server was isolated and all outbound traffic blocked.
- **Incheon Airport Facilities Management (11-20)**: After a breach of Duzon BizOn's **backup server**, an unauthorised party accessed it and **encrypted data was found being sent outside**. Actual leakage of personal data is not confirmed, but current and former employees' and business partners' HR data may have been exposed.
- **Common**: Both subsidiaries use Duzon BizOn services, but **no link between the two incidents has been established.** The airport corporation said the incidents occurred in "internally used systems leased by the subsidiaries on external cloud infrastructure" and that there is **no impact on passenger data or airport operations.** Incheon Airport Security said its systems are unrelated to airport operations, flight operations or passenger data.

**Open**: actual leak scale and fields at the two subsidiaries, intrusion path, any link between the incidents, recovery timeline.

**Practical point**: hosted ERP means your data sits in **another company's cloud account**. If the application server is infected, you end up saying "the DB is fine, but it is linked, so we cannot rule it out." Check the scope of vendor accounts, incident-notification and audit clauses in vendor contracts, and separate, immutable database backups.

---

## 5. Three practical defences

1. **Separate vendor, hosted-ERP and payment networks; detect bulk queries and archiving**
   - Inventory accounts and API keys that let vendors or outsourcers reach customer data, and split permissions by function.
   - Detect bulk queries and **archive creation or download** (zip, tar, csv bundles) just before data leaves the server.
2. **Close unauthorised internal access paths — least privilege and MFA**
   - Clean up ex-employee and vendor accounts; put MFA and IP restrictions on admin and internal lookup systems.
   - Confirm no admin ports are open to `0.0.0.0/0` in firewalls or security groups, and that SSH password and root login are disabled.
3. **An incident runbook — isolate, stop cards, open a user lookup channel**
   - Isolating the infected server and blocking outbound traffic comes first.
   - For card-data incidents, agree with the card issuer in advance on the criteria and targets for **card replacement advice and card suspension**.
   - Prepare a **self-service lookup channel** (app or website), support lines and compensation criteria that can go live the same day.

---

## 6. Read-only check script

`check_thirdparty_erp_hygiene.sh` — writes nothing, sends no network requests. It walks a directory and lists risky settings and file names as `FAIL` / `WARN` / `INFO`.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_27_kr_breach_trio_dec16_2026/check_thirdparty_erp_hygiene.sh
bash check_thirdparty_erp_hygiene.sh --self-test          # built-in fixed-input tests, 18/18
bash check_thirdparty_erp_hygiene.sh --dir /srv/app       # scan a directory (--json, --quiet)
```

| Code | Severity | What it looks for |
| --- | --- | --- |
| `PII-ARCHIVE-NAME` | FAIL | Card, member, payment-related archives, CSV, SQL files left on disk (`card`, `member`, `cvc`, `resident`, Korean equivalents) |
| `ENV-ADMIN-PASSWORD` | FAIL | Admin or ERP password stored in plaintext |
| `SSH-ROOT-LOGIN` | FAIL | SSH root login permitted |
| `NET-ADMIN-OPEN` | FAIL | `0.0.0.0/0` on admin or database ports in security-group or firewall config |
| `ENV-PLAINTEXT-SECRET` | WARN | Plaintext API key or DB password in config (placeholders and variable references excluded) |
| `CORS-WILDCARD` | WARN | `Access-Control-Allow-Origin: *` |
| `EDGE-NO-RATELIMIT` | WARN | No `limit_req` on nginx admin, API or settlement paths |
| `EDGE-ACCESSLOG-OFF` | WARN | `access_log off` — bulk queries and transfers leave no trace |
| `IAM-ACTION-STAR` | WARN | IAM Allow with `Action: "*"` |
| `SSH-PASSWORD-AUTH` | WARN | SSH password authentication enabled |
| `DB-AUDIT-OFF` | WARN | Database audit or statement logging turned off |
| `NET-WILDCARD` / `EDGE-NO-BODY-LIMIT` | INFO | A `0.0.0.0/0` rule exists / `client_max_body_size` not set |

Exit codes: `0` no FAIL · `1` FAIL found · `2` usage error. This is a heuristic scan — check every file it flags.

---

## 7. Sources

- NICE / Ontongdaejeon: Yonhap [AKR20261216081100063](https://www.yna.co.kr/view/AKR20261216081100063) (12-16 11:01), Newsis [NISX20261216_0003911729](https://www.newsis.com/view/NISX20261216_0003911729), YTN [0115_202612161251417446](https://www.ytn.co.kr/_ln/0115_202612161251417446), Financial News [202612161017011788](https://www.fnnews.com/news/202612161017011788), Edaily [03168486645679176](https://www.edaily.co.kr/News/Read?newsId=03168486645679176), Gimje: Newsis [NISX20261216_0003911805](https://www.newsis.com/view/NISX20261216_0003911805)
- Smilegate: Yonhap [AKR20261216097451017](https://www.yna.co.kr/view/AKR20261216097451017) (12-16 14:29), Newsis [NISX20261216_0003911856](https://www.newsis.com/view/NISX20261216_0003911856), ZDNet Korea [20261216153754](https://zdnet.co.kr/view/?no=20261216153754), Digital Times [12100997](https://www.dt.co.kr/article/12100997)
- Bon Group: Yonhap [AKR20261216043000030](https://www.yna.co.kr/view/AKR20261216043000030) (12-16 10:22), Yonhap [AKR20261214076300030](https://www.yna.co.kr/view/AKR20261214076300030) (12-14), Newsis [NISX20261214_0003907401](https://www.newsis.com/view/NISX20261214_0003907401), ET News [20261214000411](https://www.etnews.com/20261214000411), BlackEdge [10504](https://blackedge.news/news/10504)
- Incheon Airport subsidiaries: Yonhap [AKR20261216084600065](https://www.yna.co.kr/view/AKR20261216084600065) (12-16 11:02), Newsis [NISX20261216_0003911324](https://www.newsis.com/view/NISX20261216_0003911324) and [NISX20261216_0003911071](https://www.newsis.com/view/NISX20261216_0003911071), Boan News [148035](https://www.boannews.com/news/articleView.html?idxno=148035), Kyunghyang Shinmun [202612161359001](https://www.khan.co.kr/article/202612161359001), Seoul Shinmun [20261216500034](https://www.seoul.co.kr/news/society/2026/12/16/20261216500034)

**Newspic Partners**: As of the 16 December search, no affiliate article directly covered these incidents, so no affiliate link was added.
