# Frappe Cloud Security Incident — Customer Data Left Alone, AI Agents Swept Up the API Keys (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> Published 2026-12-30 10:38 KST · Instagram [@devsecops.kr](https://www.instagram.com/p/DhjfPu3o0EK/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/Dhjgd9Ek654) → [2/3](https://www.threads.com/@devsecops.kr/post/DhjguRok9kp) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhjg8CwExYb) · DM keyword `FRAPPE`

On **23 December 2026**, Frappe Cloud suffered a large, automated attack. The attacker exploited vulnerabilities in Frappe's software to reach internal systems, Frappe Cloud servers and customer sites, then scanned customer site databases across multiple regions and collected the credentials stored there. The target was **API keys for LLM providers such as OpenAI and Anthropic**. Frappe says the attack was highly automated and "largely driven by AI agents". The incident document was last updated on **30 December 2026**.

> In one line: **The ledger inside the vault was left alone; only the AI cards (OpenAI/Anthropic API keys) and GitHub keys kept in the shop were swept up by an automated thief. Deleting a key from your Frappe site does not kill it — you must revoke it at the provider.**

## At a glance

| Item | Detail |
| --- | --- |
| Target | Frappe Cloud (ERP/SaaS hosting) — **thousands of customer sites** across multiple regions |
| Incident window | **23 Dec 2026, 19:00–23:07 IST = 22:30–02:37 KST (about 4 hours)** of automated credential collection |
| Attack path | Flaws in Frappe software → internal Frappe site (17:19 IST) → Frappe Cloud server (18:13 IST) → scan of customer site DBs across regions. Blog: "at least three parallel chains of attack" |
| Attacker | **Unknown.** AI agents did most of the work, using "ARTEX or a modified version" (blog) / "a tool similar to ARTEX" (docs). Source IPs `8.211.171.15` (Japan, Alibaba AS45102) and, on 24 Dec, `8.211.134.28` |
| Potentially exposed | `site_config.json` / bench environment credentials, passwords, API keys, API secrets and tokens stored in customer sites, site `encryption_key`, GitHub tokens associated with Frappe Cloud, third-party integration credentials (AI providers, payment gateways, email, cloud storage) |
| Additional activity | Unauthorised logins on thousands of customer sites; on a smaller number, new API keys created and Server Scripts added (Frappe contacts those owners directly). Separately, password guessing against ~50 sites on 24 Dec, one confirmed compromise |
| Separate incident | 27 Dec 04:46 IST: unauthorised access to N. Virginia server `f4-virginia` → active sites back online on a new server 28 Dec 01:30 IST (DB passwords changed) |
| Frappe's response | 24 Dec 00:36–02:25 IST: SSH off, sessions revoked, attacker scripts disabled; Administrator credentials reset / 27 Dec: reset-all-user-passwords action / **29 Dec 21:00 IST: user API keys reset on potentially exposed sites** |
| Do now | ① Revoke & regenerate keys at each provider (AI first) ② Review usage and billing since 23 Dec ③ Dashboard **Change encryption key** ④ Reset all user passwords + 2FA ⑤ Check Activity Log. **Do NOT change `db_password` — it can break your site** |
| DM keyword | `FRAPPE` |

## What happened

### 1) The evening of 23 December — four hours of automated collection

| Time (IST) | Time (KST) | Event |
| --- | --- | --- |
| 23 Dec ~15:30 | 23 Dec ~19:00 | First suspicious requests |
| 23 Dec 17:19 | 23 Dec 20:49 | Attacker gains unauthorised access to an internal Frappe site |
| 23 Dec 18:13 | 23 Dec 21:43 | Attacker gains access to a Frappe Cloud server |
| 23 Dec 19:00–23:07 | 23 Dec 22:30–24 Dec 02:37 | **Automated credential collection across servers (about 4 hours)** |
| 23 Dec 23:30 | 24 Dec 03:00 | Primary attacker account disabled (~23:50 IST dashboard read-only) |
| 24 Dec 00:36–02:25 | 24 Dec 04:06–05:55 | SSH disabled, sessions revoked, attacker scripts disabled |
| 24 Dec ~14:41–14:58 | 24 Dec ~18:11–18:28 | Password guessing on ~50 sites, one confirmed success |
| 24 Dec 15:31–22:27 | 24 Dec ~19:01–25 Dec 01:57 | Further attempts on internal sites (no successful login) |
| 27 Dec 04:46 | 27 Dec 08:16 | N. Virginia server `f4-virginia` turned off |
| 28 Dec 01:30 | 28 Dec 05:00 | Active sites from that server back online on a new server; DB passwords changed |
| 29 Dec 21:00 | 30 Dec 00:30 | **User API keys reset** on potentially exposed sites |

- Times in the source are IST (UTC+05:30). KST in this table is IST + 3h30m.

### 2) What was exposed

From the Frappe incident doc ("What information may have been exposed?") and the blog:

- Credentials stored in `site_config.json` and bench environment variables
- Passwords, API keys, API secrets and tokens stored in customer sites
- Site `encryption_key` (encrypts saved integration secrets; **user login passwords are hashed and not protected by this key**)
- GitHub tokens associated with Frappe Cloud (thousands of teams)
- Third-party integration credentials — AI providers (OpenAI, Anthropic, Google Gemini, etc.), payment gateways (Stripe, PayPal, Razorpay, etc.), email services, cloud storage

The blog says the attacker downloaded saved credentials or settings from **thousands of customer sites**, GitHub tokens of **thousands of Frappe Cloud teams**, and encryption keys of **thousands of sites**, and "logged in to thousands of customer sites" (most were login tests; on a smaller number they created API keys or added Server Scripts).

### 3) Why AI API keys

- Blog: "We believe the attacker wanted credentials, mainly API keys for AI providers like OpenAI and Anthropic. Their scripts searched for these keys and **sorted them by provider**."
- Docs: "the primary objective of the attack appears to have been to discover, extract and exploit API keys, particularly those belonging to large language model (LLM) providers such as OpenAI and Anthropic."
- No ransomware and no deleted databases were found; "nothing we have seen suggests that business data was the main target, but we can't yet rule out that some of it was read."

### 4) Deleting a key inside Frappe does not kill it

Frappe docs, verbatim: **"Simply removing an API key from your Frappe site does not invalidate it. You must revoke it directly with the service provider."**
Deleting removes only your copy on screen. The key already copied by the attacker and the key registered on the provider's server become invalid only when you **revoke it in the provider's dashboard**.
Changing the encryption key also **does not invalidate credentials that may have been copied before the change**.

## Frappe Cloud customer checklist (docs "What you need to do", in order)

1. **Revoke and regenerate third-party credentials immediately** — AI providers first (OpenAI, Anthropic, Google Gemini), then payment gateways (Stripe, PayPal, Razorpay), email services, cloud storage, source code repositories (GitHub) and other integrations. Include credentials stored in encrypted fields and Flow Providers. Revoke at the provider and issue a new one.
   - ⚠️ **Do not change `db_password`, as this can break your site.** (Frappe docs "Important")
2. **Review third-party usage and billing** from 23 December onwards — especially AI provider accounts (unexpected token consumption, unusual charges, unrecognised transactions). Contact the provider and Frappe support if something looks wrong.
3. **Rotate your site encryption key** — use the dashboard **Change encryption key** action (it re-encrypts saved credentials safely).
4. **Update credentials stored on your site** — after rotation, put newly generated values into Site Config, bench environment variables, Email Accounts, payment and integration settings, Flow Providers and password fields in standard and custom apps.
5. **Change all user login passwords** — Administrator, System Manager, elevated-permission and sensitive-data users first. Use the dashboard **Actions → Security Actions → Reset all user passwords** (tell users beforehand; Frappe does not email them). **Changing the encryption key does not change user login passwords.** Enable 2FA.
6. **Review your site for unauthorised changes** — check Activity Log from 23 December for unrecognised accounts, role/permission changes, new API keys and Server Scripts you did not authorise. The 24 Dec password guessing (~50 sites, one success) is independent of the software flaws, so reset passwords separately.

### Extra checks

- **29 Dec 21:00 IST user API key reset**: Frappe reset user API keys on potentially exposed sites. If an integration stopped working, log in as Administrator → the user it uses → API Access → Generate Keys, then update the integration. "Even if you replaced a key before 29 December, please check that it still works."
- **Sites on Virginia `f4-virginia`**: verify data, especially changes after 26 December, and **redo** user password resets, encryption key change and third-party key replacement even if you did it before 27 Dec 04:46 IST.
- For access logs, raise a support ticket at support.frappe.io (site name, bench ID, date range, time zone); allow a few days.
- If you have regulatory reporting duties (e.g. GDPR), consult legal/DPO now rather than waiting for the final report or logs.

## General DevSecOps lesson — treat LLM API keys like a spending card

This is not a Frappe-only problem. Once any managed SaaS/ERP/hosting platform stores LLM API keys, whoever breaches that platform holds **keys that can spend your money**.

- **One key per app/environment** — never share one key across apps or environments, so a leak means revoking one key.
- **Hard monthly spend caps** — set low project/workspace usage limits in each provider's console and add alerts. Cap the blast radius before a leak happens.
- **IP / network restrictions** — where supported, restrict keys by IP/referrer and make servers egress from fixed IPs.
- **Short-lived and rotated** — prefer short-lived tokens; rotate at ≤90 days; revoke keys of leavers immediately.
- **Usage monitoring** — alert on daily token/cost spikes, not weekly; after an incident check billing since the incident date first.
- **Don't keep plaintext keys in config files** — inject from a secret manager/vault where possible, with least privilege and audit logging.
- **Inventory the keys you placed in someone else's platform** — keep a list of which SaaS holds which key, and pre-define the "revoke at provider first" step.

A step-by-step checklist is in [`check_llm_api_key_hygiene.md`](check_llm_api_key_hygiene.md).

## Unconfirmed / caveats (facts vs. inference)

- **The exact CVE / software flaw has not been disclosed.** Frappe says only "vulnerabilities in our software"; the detailed forensic report is "underway".
- **Tool attribution differs**: docs say "a tool similar to ARTEX", the blog says "ARTEX, or a modified version of it". The attacker's identity is "unknown" in both.
- **Exact number of affected sites undisclosed** — only "thousands".
- **Whether customer business data was read** — no ransomware, no deleted databases, but cannot yet be ruled out.
- The docs do not state whether the 27 Dec Virginia server incident is by the same attacker.
- The list of sites whose user API keys were reset on 29 Dec is not public.

## Sources

- Frappe incident doc (updated 2026-12-30): https://docs.frappe.io/cloud/security-incident-2026-12-23
- Frappe Blog, "An update on the recent security incidents" (2026-12-28, Ankush): https://frappe.io/blog/frappe-cloud/security-incident-23-12-2026
- iSec News (2026-12-29): https://www.isec.news/2026/12/29/frappe-cloud-attack-exposed-customer-credentials/
- HOL Blog (2026-12-28): https://hol.org/blog/frappe-cloud-security-incident-2026-12-23
- ARTEX.sh (2026-12-29): https://www.artex.sh/incidents/frappe-cloud-attack
- Frappe guides: https://docs.frappe.io/cloud/how-to-rotate-your-site-encryption-key · https://docs.frappe.io/cloud/how-to-reset-all-user-passwords

## Files

- `slides/` — 8 slides (1080×1350). Slides 1, 3, 5 are 5.0s silent MP4s; 2, 4, 6, 7, 8 are PNGs
- `caption.txt` / `threads.txt` — Instagram caption, Threads 3-post thread
- `sources.md` — sources, captures, timeline, unconfirmed notes
- `check_llm_api_key_hygiene.md` — LLM API key hygiene checklist
