# Kia Shop (900k customers) and the NHN Cloud chain — a breach that came through a vendor SaaS and the cloud operator's management plane

On 2026-12-11, Kia's official online store **Kia Shop (shop.kia.com)** notified customers that personal data of roughly **900,000** people had been leaked. Kia's own network was not the entry point. The intrusion came through the **server operation infrastructure of the cloud provider** used by **NHN Commerce**, the vendor that runs the Kia Shop platform.

- Verified at **2026-12-12 12:00 KST** from the Kia Shop notice and the NHN Cloud notice, cross-checked with press reports.
- Written for teams that run a brand store on a commerce SaaS and cloud they do not own end to end.

## At a glance

| Item | Detail |
| --- | --- |
| Target | Kia Shop, Kia's official online mall (car accessories, home goods, appliances) |
| Scale | about **900,000** customers (press figures; NHN Commerce did not publish a count) |
| Operation | Kia brand; system operation outsourced to **NHN Commerce**, which supplied its **Shopby Premium** commerce platform at the 2025-02 relaunch |
| Entry | Kia Shop notice: "unauthorized external access through the cloud provider's **server operation infrastructure**" |
| Intrusion window | **12-04 18:54 – 12-05 19:36** |
| DB extraction | **12-04 19:16–19:17 (one minute)** |
| Exfiltration | **12-04 23:29 – 12-05 07:31** |
| Notification | **12-06 22:09**, cloud provider to NHN Commerce |
| Reports | **12-07** KISA incident report, **12-09** corrected report, **12-10** PIPC |
| Confirmed leak | **12-09 09:15** to Kia; customer notice on **12-11** |
| Related victims | NHN Payco: about 5.7M individual and 360k merchant accounts (Yonhap, 12-08); SK Telecom's T deal (Incross) |

## Timeline (times as printed in the notices)

| Time | Event | Source |
| --- | --- | --- |
| 11-29 05:25 | First intrusion attempt in NHN Cloud's Gwangju region (GPU driver flaw, container compromise) | NHN Cloud notice 10363 |
| 12-04 18:54 | Kia Shop server compromise begins, through the cloud provider's server operation infrastructure | Kia Shop notice 1161969 |
| 12-04 19:16–19:17 | Personal data extracted from the Kia Shop DB in **one minute** | Kia Shop notice |
| 12-04 23:29 – 12-05 07:31 | Data leaves the network | Kia Shop notice |
| 12-05 14:00–18:00 | NHN Payco data exfiltrated (noticed 12-06 16:00) | Yonhap 12-08 |
| 12-06 22:09 | Cloud provider tells NHN Commerce about the intrusion | Kia Shop notice |
| 12-07 | NHN Commerce files with KISA | Kia Shop notice |
| 12-09 09:15 | Leak confirmed, Kia informed, KISA report corrected | Kia Shop notice |
| 12-10 | Reported to the Personal Information Protection Commission | Kia Shop notice |
| 12-11 | Customers notified by text and site notice | Kia Shop notice |

From extraction (12-04 19:16) to confirmation (12-09 09:15) is about **110 hours**.

## What leaked, and what the company says did not

Three groups appear in the notice, with a caveat that the actual items differ per member.

| Group | Items |
| --- | --- |
| Member | member ID, login ID, name, CI (Korean linking identifier), member management number, customer number, Shopby member number, member type, nickname and its change history |
| Vehicle | VIN (chassis number), plate number, vehicle name, model code, contract number, delivery date |
| Other | business registration number (for those members), employee verification email, employee/partner/supporter classification |

**Items described as not included**: login password, resident registration number, bank account, card number, mobile number, address.

> Wording caution: that exclusion list is **not in the Kia Shop notice itself**. It comes from what NHN Commerce told press (Newsis, IT Chosun, Money Today, 12-11). The notice lists leaked items only and notes that they vary per member.

## Why this structure failed — three layers

1. **Kia · Kia Shop** — the brand and storefront. The layer the customer sees and the layer Kia checks.
2. **NHN Commerce · Shopby Premium** — the commerce SaaS operator that runs the Kia Shop system. The database lives in this layer.
3. **NHN Cloud · Gwangju region** — the cloud the operator rents. The intrusion started here.

The Kia Shop notice points to the NHN Cloud notice for details. NHN Cloud's own wording:

- Cause: "container compromise in the Gwangju region through **some GPU driver vulnerabilities**"
- Impact: "traces of external communication from some customer instances on the compromised **hypervisor**"
- Response: "**stopped the API of the compromised operation management tool**", "deleted privileges believed to have leaked", "powered off and isolated the node used as the attack path"

A storefront checklist has nothing about layers 2 and 3. When the contracted boundary and the boundary where the DB actually sits differ, an incident on the vendor or cloud side arrives at your customer database.

## Confirmed vs not confirmed

**Confirmed**
- Intrusion window, extraction and exfiltration times, notification and report dates (Kia Shop notice)
- NHN Cloud's cause wording, response items, and the two IPs it asks customers to check: `84.32.70.155`, `66.165.226.43`
- NHN Commerce operates the Kia Shop system and supplied Shopby Premium at the 2025-02 relaunch
- The leaked item groups

**Not confirmed**
- The **CVE and driver version**. NHN Cloud named a category, not a number.
- The exact container-to-host path, and what the malware did
- **Official leak count** from NHN Commerce. The 900,000 figure is press reporting.
- Whether NHN Cloud's notice text matches the actual leak: as of the notice, section 2 still said "no personal data leak confirmed", while customer companies confirmed leaks.
- An SBS report (12-09) that a patch was available on 11-25 and not applied for four days — NVIDIA's bulletin list has no GPU driver bulletin at that date, so this is unverified.
- Any direct link to other NHN affiliate incidents (NHN Dooray, NHN KCP, and others reported in the press).

## What to do in your own organization

### 1) Three questions for the vendor

1. **How many paths reach our database?** Operation accounts, jump hosts, management APIs, plus 90 days of access records. Shared accounts should be split into named ones with usage history.
2. **When do we hear about an incident?** Time and owner at each hop: cloud provider → vendor → us. Here, intrusion start (12-04 18:54) to notification (12-06 22:09) was about 51 hours; extraction to confirmation about 110 hours.
3. **Which credentials were rotated?** Scope of revocation, reissue list, evidence.

### 2) Check on your side

- For instances on NHN Cloud, look for `84.32.70.155` and `66.165.226.43` in outbound logs after 11-29. The notice offers analysis support if such traffic exists.
- Check whether the cloud **operation management API** is reachable from the internet, and who holds that permission.
- Put rotation cycles for SaaS integration keys, webhook signing keys, and database accounts into the contract.

### 3) Tell your users

- VIN, CI, and delivery date leaked alongside names — a useful combination for impersonation calls.
- Passwords are not in the leaked items. A text asking to **"reset your password" is a phish**.
- Remedy desk: NHN Commerce `commerce_privacy@nhn-commerce.com` / **1688-7662**

## Check script

`check_ecommerce_saas_hygiene.sh` — read-only. It reads files and prints a verdict; it changes nothing.

```bash
bash check_ecommerce_saas_hygiene.sh --self-test

bash check_ecommerce_saas_hygiene.sh --log /var/log/egress.log          # IoC IPs from the NHN Cloud notice
bash check_ecommerce_saas_hygiene.sh --accounts accounts.csv            # id,role,last_used,type
bash check_ecommerce_saas_hygiene.sh --config ./config                  # plaintext credentials, management endpoints
```

- Flags: shared or vendor-style account names and roles, last use older than 90 days, missing usage dates, credential strings in config, local daemon port traces
- Exit codes: `0` clean, `1` findings, `2` usage/input error
- `--self-test`: 11 cases passing (2026-12-12, bash 5.2)

## Sources

- Kia Shop notice — <https://shop.kia.com/etc/cs/notice/1161969> (2026-12-11)
- NHN Cloud notice 10363 — <https://www.nhncloud.com/kr/support/notice/10363> (posted 2026-12-06 22:30)
- Yonhap, NHN Payco breach (2026-12-08) — <https://www.yna.co.kr/view/AKR20261208112051017>
- Newsis, Kia Shop 900k (2026-12-11) — <https://www.newsis.com/view/NISX20261211_0003906068>
- IT Chosun (2026-12-11) — <https://it.chosun.com/news/articleView.html?idxno=3000000003219>
- Edaily via NewsPick partner link — <https://im.newspic.kr/UJVwuQG>
- Yonhap via NewsPick partner link — <https://im.newspic.kr/SvXfYJ8>

> [Notice] As a NewsPick Partners participant, we may receive a small commission when you click these links.

## Verification date

- 2026-12-12 12:00 KST. Notices and reporting may change.
- Where notices and press differ, both are shown.
- Patch, contract, and operational decisions belong to your organization's security policy and legal review.
