# Korean finance: no-ransom guideline draft · 11st 7,485 records · Woongjin Thinkbig 212

[English](README_en.md) | [한국어](README.md)

A summary of the **'Guideline for Responding to Major Electronic Financial Incidents' (draft)** that Korean financial authorities sent to financial companies (reported 2026-12-06), plus two personal-data breach notices published the same week. The guideline's requirements are turned into practical checks, and what was reported is kept separate from what has not been disclosed.

- Verification date: 2026-12-06 (KST)
- Guideline reporting: [News1, 2026-12-06 06:05](https://www.news1.kr/finance/general-finance/6376743) · [Financial News (News1), 06:00](https://www.fnnews.com/news/202612060600313638) · [News1 full text, 06:05](https://www.fnnews.com/news/202612060605257767)
- Breach notices: [Newsis, 11st, 2026-12-05](https://www.newsis.com/view/NISX20261205_0003897169) · [Yonhap, Woongjin Thinkbig, 2026-12-05](https://www.yna.co.kr/view/AKR20261205049800030)

## At a glance

| Item | Detail |
| --- | --- |
| Document | Draft guideline, distributed to all financial companies for comment |
| Scope | Every financial company and electronic-financial-business operator under the Electronic Financial Transactions Act. Not legally binding; to be applied next year after comments are reflected |
| Ransom | Payment decisions must weigh legal and sanctions risk, money laundering, and the absence of any recovery guarantee. **KISA's recommendation not to pay decryption costs** is written in |
| Evidence | Block the network on infection or suspicion, **no unnecessary re-imaging, re-installation or log deletion**, preserve memory, disk and logs first |
| Organisation | A major-incident response committee chaired by the CEO (or a designated executive). Authority to isolate systems, halt deployment and switch to DR is granted in advance |
| Accountability | For major control failures and repeat incidents, an independent body such as internal audit verifies remediation. The team that caused the incident cannot close it alone |
| Recovery test | A restart or a reachable screen is not recovery. Service function, transaction integrity and security must be verified together |
| Third parties | Cloud, data-centre, telecom, shared-network and VAN incidents are judged by the same materiality standard |

## 1. What the draft requires

**① No-ransom principle**

- Payment decisions must consider applicable laws and sanctions, money laundering, and the absence of any guarantee that paying will restore data.
- KISA is to recommend that financial companies not pay attackers for decryption after a ransomware infection. Reporting described this as a de facto no-payment principle.
- Post-incident review includes the appropriateness of management decisions, and prevention measures are reported to management and, where needed, the board.

**② Forensic preservation first**

- On infection or suspicious signs, disconnect the affected systems and network quickly.
- Do not wipe, re-install or delete logs needed for analysis; apply forensic preservation procedures first.
- Cooperate with regulators' evidence-preservation and data-submission requests, and prevent arbitrary log deletion, system changes or evidence destruction.
- Post-incident review reconstructs initial access, privilege escalation, lateral movement, data exfiltration and reinfection from logs and forensic material, not just the first infected host.

**③ CEO control tower**

- A **major electronic financial incident response committee**, chaired by the CEO or a designated executive, is mandatory.
- Members include IT and security but also the affected business unit, risk, compliance, legal, consumer protection, communications and third-party management.
- Decisions, rationale, owning departments and follow-ups from each phase meeting are recorded.
- Field responders get pre-approved authority to isolate systems, stop deployments and switch to the DR centre without waiting for committee deliberation.
- Recovery prioritises important financial services by consumer and market impact, not by how easy a system is to fix.
- The committee decides when the emergency response ends, based on recovery level, consumer remediation and residual risk.

**④ No self-exoneration**

- For major control failures, repeat incidents or incidents affecting core services, an independent body such as internal audit verifies root-cause analysis and remediation completion.
- A team that may have caused the incident cannot close its own remediation; verification or closure approval is separated.
- Remediation items carry an owner, deadline, interim mitigation and verification method; delays are re-reviewed and re-reported.

**⑤ Recovery criteria and third parties**

- A restart or a reachable screen is not recovery. Service function and performance, transaction and data integrity, and security must all be confirmed.
- Cloud, data-centre, telecom, shared-network and VAN incidents that affect important financial services are judged as the company's own incident, with fallback channels run in parallel.
- Third-party contracts must include incident notification, recovery-forecast sharing and participation in drills.

**⑥ Reporting and customer notices**

- The first report covers detection time, affected services, customer and transaction impact, data volume, current actions, third-party involvement and a provisional recovery outlook.
- Cyber incidents are reported to both the Financial Supervisory Service and the Financial Services Commission; IT outages to the FSS alone.
- Interest, fees, late charges and unprocessed or erroneous transactions are identified by the company, not only when customers complain.
- When recovery time is uncertain, the company gives the current status and the next update time instead of an arbitrary estimate.

## 2. 11st — 7,485 records

| Item | Detail |
| --- | --- |
| Timeline | 2026-12-03 abnormal external access detected and path blocked → 12-04 reported to the Personal Information Protection Commission and KISA → 12-05 individual notices by SMS and email |
| Volume | **7,485** sellers and customers; about 80% sellers |
| Seller data | Name, mobile number and email address already visible on product pages |
| Customer data | Mostly mobile numbers; **61 cases** where name and mobile number leaked together |
| Not leaked | Customer ID, password, purchase history, card payment data |
| Not disclosed | Intrusion path, vulnerability type, initial access time, exfiltration period |

## 3. Woongjin Thinkbig — 212 records

| Item | Detail |
| --- | --- |
| Timeline | Early 2026-12-03 external attack, detected the same afternoon → reported to the Personal Information Protection Commission and KISA with emergency measures → notice and individual messages on 12-04~05 |
| Volume | Employees 37, customers 90, teachers 85, **212** in total |
| Employee data | Name, ID, password |
| Customer data | Guardian name and ID, **child's name, birth date, assessment history, internal member code** |
| Teacher data | Name, teacher number, centre name, team name |
| Not disclosed | Specific intrusion path and vulnerability type; no confirmed link to the 11st incident |

Customers without contact details were directed to a look-up page to check whether their data was included.

## 4. Practical checklist

- [ ] Can field responders isolate systems, halt deployment and switch to DR without waiting for a committee?
- [ ] Is journald persistent, so logs survive a reboot?
- [ ] Is auditd set to `max_log_file_action=keep_logs`, with rule files present?
- [ ] Are logs shipped off-host (rsyslog, vector or fluent-bit)?
- [ ] Is the backup repository read-only, object-locked or replicated offline?
- [ ] Is recovery defined by function, transaction integrity and security checks, not by uptime?
- [ ] Can the team that caused the incident close its own remediation items?
- [ ] Do cloud, DC and VAN contracts require incident notification, recovery forecasts and drills?
- [ ] Do public pages and API responses stay free of internal fields?
- [ ] Do child name, birth date and assessment history have a defined purpose and retention period?

## 5. Check script

Read-only. It reads configuration files and prints findings; it does not restart services or change settings.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/50_kr_finance_ransom_guideline/check_ir_forensic_readiness.sh
bash check_ir_forensic_readiness.sh
```

Options

```bash
bash check_ir_forensic_readiness.sh --self-test            # parser self-test (8 cases)
bash check_ir_forensic_readiness.sh --backup-path /backup  # read-only / immutable backup check
bash check_ir_forensic_readiness.sh --root /mnt/image      # inspect a mounted image or container root
```

What it checks

1. **journal retention**: `Storage` (persistent/volatile/none), `/var/log/journal`, `MaxRetentionSec`
2. **audit log**: `max_log_file_action`, `space_left_action`, rule file count
3. **logrotate**: entries whose `rotate` is 3 or lower
4. **log copies**: rsyslog remote forwarding (`@@`/`@`), vector/fluent-bit/filebeat configs
5. **time sync**: `NTPSynchronized`, needed to align timelines across hosts
6. **backup and DR**: read-only mount of `--backup-path`, restic/borg/veeam, kdump or `/var/crash`

`--self-test` runs the parsers against a temporary fixture tree and passed `self-test OK (8/8)` in this repository.

## 6. Sources

- News1, "[Exclusive] Don't pay hackers", 2026-12-06 06:05 — https://www.news1.kr/finance/general-finance/6376743
- Financial News (News1), same article, 2026-12-06 06:05 — https://www.fnnews.com/news/202612060605257767
- Financial News (News1), "[Exclusive] The CEO must lead the response", 2026-12-06 06:00 — https://www.fnnews.com/news/202612060600313638
- Newsis, "11st: 7,485 sellers and customers affected", 2026-12-05 20:19 — https://www.newsis.com/view/NISX20261205_0003897169
- Yonhap, "Woongjin Thinkbig: 212 records including children's names", 2026-12-05 19:29 — https://www.yna.co.kr/view/AKR20261205049800030
- Hankyung, "11st: 7,485 records, mostly sellers", 2026-12-05 — https://www.hankyung.com/article/2026120513947

> The guideline is a draft and its full text has not been published. This document summarises the clauses quoted in reporting; the final version may differ in wording and timing. Breach figures come from company notices and may change as investigations proceed.
