# Toss employee data leak — 4,507 staff affected after US DLP vendor Nightfall's integration key was stolen (2026-12-27)

[한국어](README.md) | [English](README_en.md)

Toss (Viva Republica) confirmed on 2026-12-27 that personal data of **4,507 employees of Toss affiliates and partner companies** was leaked. Toss says a breach at **Nightfall**, the US cloud DLP vendor it connects to, let an attacker steal **the access key Toss had granted Nightfall** and use it to reach Toss's internal work tools (Slack, Google accounts).

> In one line: **the security vendor was breached and its customer took the second hit. Toss says it has found no sign that the Toss app or financial services systems were compromised. What is confirmed is internal-tool data (name, work email, profile photo and the like). The attacker, how Nightfall was breached, and whether other Nightfall customers were hit are not confirmed.**

## At a glance

| Item | Detail |
| --- | --- |
| Incident | Nightfall (US cloud DLP vendor) breached → Toss-issued access key stolen → internal work tools accessed |
| Victims | 4,507 affiliate and partner-company employees (Hankyung TV, 2026-12-27 13:36 KST) |
| Suspected access window | 2026-12-24 **04:47–09:30 KST** (Toss notice) |
| Noticed | 2026-12-24 **17:02 KST**, via the security vendor's notice (Toss notice) |
| Disclosure | 2026-12-27, Toss notice "임직원/제휴임직원 개인정보 유출 안내" (toss.im/notices/26426) |
| Leaked fields (notice) | **Toss affiliate staff**: name, company, company email, profile photo, internal management number · **Partner staff**: name, company, company email, account ID, profile photo (varies per person) |
| Only in press reports | Mobile phone number, personal email address, gender (Hankyung TV · Korea Credit News; not in the Toss notice text) |
| Toss app / financial services | **No sign of compromise confirmed** (Toss notice) |
| Toss response | Cut the integration immediately, revoked the key, blocked the suspicious IP, scoped the impact, reported to PIPC and KISA, remediation in progress |
| Nightfall status page | "We are currently undergoing emergency maintenance" since 2026-12-23 13:30 PST (**12-24 06:30 KST**) — still open at 12-27 14:11 KST |
| Check script | Read-only `check_saas_integration_keys.sh` (`--self-test` **32/32**, `--root`, `--dir`, `--json`, `--quiet`, exit 0/1/2, no network) |
| DM keyword | `TOSSKEY` |

## 1. What happened

- Nightfall is a US DLP vendor that detects sensitive data in cloud work tools such as Google Drive, Slack, Gmail and Microsoft 365. To scan them it receives **access keys (OAuth tokens / API keys)** granted by the customer (Hankyung TV).
- Toss says Nightfall was **hacked on 12-24** and **the access key Toss had granted was stolen**; the attacker used it to reach Toss's internal work tools and look up information.
- Toss became aware at **12-24 17:02 KST** through Nightfall's notice.
- Korea Credit News, citing the notice, reports that **the employee directory was viewed in Slack and the employee directory plus some files were accessed in Google**.
- Toss: "**So far no sign has been confirmed that the Toss app or financial services systems were compromised.**"

### Why it matters

Think of giving a security firm the building master key, then the firm gets burgled and the key is copied. A DLP reads internal tools to **find** sensitive data; when that read access lands with an attacker, the security integration becomes the doorway. Third-party integrations that read internal data (DLP, backup, monitoring, HR SaaS) usually hold broad scopes and are attractive supply-chain targets.

## 2. Timeline (KST)

| Time | Event | Source |
| --- | --- | --- |
| 12-23 13:30 PST = **12-24 06:30 KST** | Nightfall status page opens "We are currently undergoing emergency maintenance" (16 components listed) | status.nightfall.ai |
| 12-24 04:47–09:30 | Suspected attacker access to Toss internal work tools (employee data viewed) | Toss notice · Korea Credit News |
| 12-24 07:39 KST | Nightfall status page: `mcp.nightfall.ai is currently unavailable` | status.nightfall.ai |
| 12-24 **17:02** | Toss notices the incident through Nightfall's notice | Toss notice |
| 12-24 17:11 KST | Nightfall status page: all operational except MCP gateway and email DLP (bypass) | status.nightfall.ai |
| 12-24 (same day) | Toss: integration cut, key revoked, suspicious IP blocked, reported to PIPC/KISA. / Toss Payments: a separate incident — an outsider used an API key of the 'PayNow Biz' internal test store at 08:09–09:10 to view payment and settlement records | Toss notice · Korea Credit News |
| 12-25 05:54 KST | Nightfall status page: MCP gateway and Zendesk DLP under emergency maintenance, email DLP in bypass | status.nightfall.ai |
| 12-26 | Toss Payments confirms its breach | Korea Credit News |
| 12-27 13:19 / 13:36 | Korea Credit News / Hankyung TV reports. Toss publishes the notice (12-27) | each |
| 12-27 14:11 | Nightfall status page: the emergency maintenance incident is still open (72h+) | status.nightfall.ai |

## 3. What leaked and the impact

| Group | Leaked fields (Toss notice) |
| --- | --- |
| Toss affiliate employees | name, company, company email address, profile photo, internal management number |
| Partner company employees | name, company, company email address, account ID, profile photo |

Hankyung TV additionally lists gender, personal email and mobile phone number for affiliate staff. Fields may differ by person.

- **No sign of compromise in the Toss app or financial services systems** (Toss notice).
- Korea Credit News notes the notice has no mention of face data from the Toss face-pay service (Face Pay).
- Names and work emails can be used for **colleague-impersonation phishing**; Toss advises caution with messages or emails impersonating the company or a colleague and never giving out passwords or verification codes.

## 4. Confirmed vs unconfirmed (as of 2026-12-27 14:10 KST)

**Confirmed**
- Toss notice: access at 12-24 04:47–09:30, noticed 12-24 17:02, response items, no sign of app/financial system compromise.
- 4,507 people (Hankyung TV); affiliate and partner employees.
- Nightfall status page emergency maintenance start time and affected components.

**Unconfirmed**
- Attacker identity and method; how Nightfall was breached.
- A **public Nightfall breach notice**: the public status page shows only "emergency maintenance"; no advisory describing the breach was found.
- Whether other Nightfall customers were affected.
- Exact scope/count of downloaded files (Korea Credit News: "employee directory and some files in Google").
- Official victim count: 4,507 is a press figure; the Toss notice gives no number.

**Separate incident the same day**
- **Toss Payments**: 12-24 08:09–09:10, an outsider used the **API key** of the 'PayNow Biz' internal test store to view payment and settlement records (name, user ID, masked card number, test payment records). The company suspects the key was exposed in an integration sample file in a public repository. Confirmed 12-26. No full card numbers, expiry, CVC or passwords; no financial damage confirmed. The notices do not state any link between the two incidents (Korea Credit News).

## 5. Three key-driven incidents in the same week

| Incident | Key | Result | Confirmed |
| --- | --- | --- | --- |
| Nightfall → Toss | Access key granted to the US DLP vendor stolen | 4,507 employees' data viewed | 12-24 |
| Toss Payments test store | API key exposed in a public-repo integration sample (suspected) | Payment/settlement records viewed | 12-26 |
| NAVER Cloud public-sector NKS | Admin account / API key | 200+ customers' admin accounts affected; some emails and phone numbers leaked → public NKS API keys deleted or disabled, temporary keys revoked | 12-27 (noticed 12-22) |

No link between the three has been confirmed. NAVER Cloud temporarily restricted API key creation, sub-account changes and password resets for all private, financial and public cloud customers and deactivated existing temporary keys (Yonhap 13:05 · NCP notice 12-25).

## 6. Practical checklist

1. **Inventory third-party OAuth/API keys** — list every app connected to the workspace and every issued key; record who issued it and when it was last used.
2. **Least privilege, split scopes** — check whether the DLP really needs to read the whole drive; drop write scopes if read-only is enough.
3. **Revocation runbook and expiry** — on a vendor notice, cut the integration, revoke keys and block IPs within an hour. Set a rotation cadence and an owner.
4. **Check audit logs** — look for foreign-IP queries and OAuth token activity around 04:47–09:30 on 12-24.
5. **Prepare for impersonation** — leaked names and work emails may be used in phishing; refuse requests for verification codes or passwords and report.

Where to look today: **Google Workspace Admin console** (Security > Access and data control > API controls > App access controls) for app OAuth scopes and user counts; **Slack admin** (workspace name > Tools & settings > Manage apps > Installed Apps) for installed apps and scopes; and **audit logs** (OAuth token activity, Drive audit log).

## 7. Check script — `check_saas_integration_keys.sh`

Read-only. Reads config files under `--root` / `--dir` only; no network calls, no file changes, no tool execution. Token values in output are masked to the first 4 characters.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/114_toss_nightfall_dlp_breach_dec2026/check_saas_integration_keys.sh
bash check_saas_integration_keys.sh --self-test        # 32/32
bash check_saas_integration_keys.sh --root ~
bash check_saas_integration_keys.sh --root . --dir ./deploy --json
```

Rules: `SAAS-GOOGLE-OAUTH-TOKEN`, `SAAS-SLACK-TOKEN`, `SAAS-GOOGLE-SA-KEY`, `SAAS-GITHUB-TOKEN` (HIGH) · `SAAS-PLAINTEXT-SECRET`, `SAAS-SECRET-FILE-PERM`, `SAAS-SECRET-TRACKED`, `SCOPE-DRIVE-FULL`, `SCOPE-GMAIL-READ`, `SCOPE-ADMIN-DIRECTORY`, `SCOPE-WILDCARD` (WARN) · `SCOPE-SLACK-WIDE` (INFO). Exit codes 0/1/2.

## 8. Sources (checked 2026-12-27 14:05–14:15 KST)

- Toss notice 2026-12-27 — https://toss.im/notices/26426
- Hankyung TV 2026-12-27 13:36 — https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=202612273869i
- Korea Credit News 2026-12-27 13:19 — https://www.creditnews.kr/news/articleView.html?idxno=34043
- Nightfall Status incident — https://status.nightfall.ai/incidents/gvjpvl7nwg8l
- Yonhap 2026-12-27 13:05 — https://www.yna.co.kr/view/AKR20261227029200017
- Newspim 2026-12-27 13:37 — https://web3.newspim.com/news/view/20261227000071
- NCP notice 2026-12-25 — https://support.ncloud.com/notice/2369
- Google Workspace Admin Help — https://knowledge.workspace.google.com/admin/apps/control-which-apps-access-google-workspace-data?hl=ko
- Slack help — https://slack.com/intl/ko-kr/help/articles/1500009181142

## 9. Notes and caveats

- The 4,507 figure is from Hankyung TV; the Toss notice gives no headcount.
- Leaked fields differ between the Toss notice and Hankyung TV's report; the notice is used as the baseline and press-only fields are marked separately.
- Nightfall status page times are PST (UTC-8); converted to KST here (12-23 13:30 PST → 12-24 06:30 KST).
- Nightfall has published only "emergency maintenance" on its public status page; no public breach advisory was found. The "Nightfall notice" Toss cites appears to be a customer communication.
- Newspic Partners: `partners.newspic.kr` redirected to `login?ref=NO_LOGIN` — no affiliate link or notice added.
