# React2Keys — 50,000+ credentials stolen through React2Shell (CVE-2025-55182)

[한국어](README.md) | [English](README_en.md)

Notes on **React2Keys**, the campaign CloudSEK TRIAD published on 2026-11-30. An automated operation harvested credentials from servers that still ran the year-old React Server Components RCE (**React2Shell, CVE-2025-55182, CVSS 10.0**). The practical takeaway: **patching is not the end of the incident.**

- Verified: **2026-12-01 08:30 KST**
- Primary sources: CloudSEK TRIAD report (2026-11-30) · CloudSEK exposure monitor · react.dev advisory (2025-12-03, updated 2026-01-26) · BleepingComputer (2026-11-30)
- Versions and dates below are taken from those sources; anything not confirmed is marked `[unconfirmed]`.

---

## 1. In one paragraph

More than **50,000 credentials** were taken from **19,000+ hosts** at **400+ organizations**: AWS/Azure/GCP keys and identities, AI provider keys, Claude Code OAuth tokens, GitHub/Slack/Telegram tokens, PostgreSQL/Redis/MongoDB passwords, secrets-vault items. The operator validated and ranked the keys automatically, then used them to run AI inference at victims' expense and to rent more scanning infrastructure.

## 2. Timeline

| Time (UTC) | Event |
| --- | --- |
| 2025-11-29 | Lachlan Davidson reports the flaw (Meta bug bounty) |
| 2025-12-03 | React discloses; `react-server-dom-*` 19.0.1 / 19.1.2 / 19.2.1 |
| 2025-12-05 | Added to CISA KEV |
| 2026-01-26 | React advisory updated with follow-up issues (CVE-2025-55183 source exposure 5.3; CVE-2025-55184/67779 DoS 7.5; CVE-2026-23864 DoS 7.5) |
| 2026-11-09 18:21 | Campaign starts (scan queue) |
| 2026-11-09 to 11-18 | Mass exploitation; 782,643 scan-output files in this window |
| 2026-11-19 06:39 | Last write observed |
| 2026-11-30 | CloudSEK report and exposure monitor |

Period: CloudSEK's timeline figure gives the timestamps above; BleepingComputer reports a ten-day run, 9–19 November.

## 3. How it worked (per the report)

1. **Discovery** — polls six public Certificate Transparency logs every **3 minutes**; dedupes by registrable domain, fingerprints Next.js from an already-compromised server's network; only about **3%** pass. A module infers an undocumented Cloudflare range to reach origin servers when the edge blocks the payload.
2. **Initial access** — one unauthenticated POST to any Server-Action-reachable route with a crafted multipart body. Prototype pollution runs attacker JavaScript inside the live Node.js process; output returns in the `digest` field of a thrown Error, so Next.js's own production error handling is the exfiltration channel. The body is re-sent at each redirect hop so apps behind auth redirects are not mistaken for patched.
3. **Harvesting** — fingerprints the runtime (Kubernetes pod, Lambda, ECS Fargate, PM2, container), matches every environment variable against credential patterns, reads `.env*`, cloud credential files, SSH keys and the Kubernetes service-account token, and sweeps non-standard `.env.*` files.
4. **Pivot**
   - AWS: container metadata endpoint; exchanges EKS Pod Identity/IRSA tokens for temporary credentials **even with no static key**
   - Azure: managed-identity tokens from IMDS · GCP: mints OAuth tokens from service-account keys, inventories Firebase apps and keys
   - Databases: installs PostgreSQL/Redis/MongoDB drivers at runtime and connects to the victim's own databases
   - Source code: full git archives including IaC history; GitHub code search across the org with a stolen token
   - Secrets vault: a gateway credential in the environment pulled every secret from a third-party secrets manager (Infisical)
5. **Persistence** — appends the actor's SSH public key to `authorized_keys`, so patching does not remove access.
6. **Reinvestment** — stolen cloud tokens rent Hetzner workers and deploy Lambda workers. Of 9 live Telegram bot tokens, 8 traced back to victims.

### Credential triage
Secrets are scored by estimated monetary value and live-validated, then bucketed as `live / no-credit / quota-capped / organization-disabled / workspace-scoped / dead / rate-limited`. Keys that work but have no credit are tracked, not discarded. AI keys are tested against roughly ten LLM providers, and the AWS Bedrock use-case form is submitted with stolen credentials to unlock gated models.

## 4. Indicators

The strongest published indicator is the SSH key planted in `authorized_keys`:

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINiNfAw552VRo+E3mBu/MHaVsRDc0BMGuVCjgIyHbb3   # key blob
bluelocale-foothold                                                              # comment
```

```bash
sudo grep -rIl "bluelocale-foothold" /root/.ssh /home/*/.ssh 2>/dev/null
sudo grep -rIl "AAAAINiNfAw552VRo" /root/.ssh /home/*/.ssh 2>/dev/null
```

A comment is trivial to change, so also review every other key plus cron jobs and SSH login history.

## 5. Scope and fixed versions

**Vulnerable packages** (versions 19.0 / 19.1.0 / 19.1.1 / 19.2.0)

- `react-server-dom-webpack`
- `react-server-dom-parcel`
- `react-server-dom-turbopack`

**Fixed**: `19.0.1` · `19.1.2` · `19.2.1`

**Affected frameworks**: Next.js with the App Router, React Router (unstable RSC APIs), Waku, `@parcel/rsc`, `@vitejs/plugin-rsc`, rwsdk. The React team notes an app is vulnerable if it supports React Server Components even when it defines no Server Function of its own. Pure client-side apps with no server are not affected.

**Next.js patched releases**

| Release line | Fixed version |
| --- | --- |
| 13.3.x – 14.x | 14.2.35 |
| 15.0.x | 15.0.8 |
| 15.1.x | 15.1.12 |
| 15.2.x | 15.2.9 |
| 15.3.x | 15.3.9 |
| 15.4.x | 15.4.11 (the advisory's plain list says 15.4.10; install command says 15.4.11) |
| 15.5.x | 15.5.10 |
| 16.0.x | 16.0.11 |
| 16.1.x | 16.1.5 |
| canary | 15.6.0-canary.60, 16.1.0-canary.19 |

Apps on 14.3.0-canary.77 or later should downgrade to the latest stable 14.x (14.2.35) or 14.3.0-canary.76, then move to a fixed release.

> The first-round fixes from 2025-12-03 (15.0.5 · 15.1.9 · 15.2.6 · 15.3.6 · 15.4.8 · 15.5.7 · 16.0.7) are not enough after the follow-up advisories. Use the versions from the **2026-01-26 update**.

## 6. Response

### 1) Patch
Move `react-server-dom-*` to 19.0.1 / 19.1.2 / 19.2.1 or later and Next.js to the fixed release for your line. Check the **app image, lockfile and deploy tag**, not just the source tree.

### 2) Rotate everything on the host
If the vulnerable version was ever reachable from the internet, assume everything readable from that host is compromised:

- Cloud: AWS static keys and STS sessions, Azure managed identities/service principals, GCP service-account keys
- AI: Anthropic, OpenAI, Gemini, OpenRouter, Azure AI Foundry, OpenCode Zen, **Claude Code OAuth tokens**
- Dev/collab: GitHub PATs and App tokens, Slack, Telegram bots, SMTP
- Data: PostgreSQL/Redis/MongoDB credentials, secrets-manager gateway credentials (Infisical and similar)
- Payment and domain registrar accounts

Revoke first, then deploy the new value, then check logs for use of the old one.

### 3) Remove persistence and audit
- Remove the `bluelocale-foothold` key, review cron and SSH logins
- CloudTrail/audit logs: new IAM users or roles, Bedrock model-access changes, unexpected instances or Lambda functions
- Kubernetes service accounts, EKS Pod Identity/IRSA and Azure managed-identity **usage history** (no static keys needed)
- AI provider spend and usage spikes (inference billed to victims)

### 4) Reduce blast radius
Run apps as non-root, isolate per-app secrets, avoid sharing hosts across applications, and scope IAM roles tightly.

## 7. Check script

`check_react2keys.sh` — **read-only**; it changes nothing.

```bash
bash check_react2keys.sh --path /srv/app1 --path /srv/app2
bash check_react2keys.sh --path /srv --csv > react2keys_report.csv
sudo bash check_react2keys.sh --ssh-dir /root/.ssh
```

What it checks

1. `react-server-dom-*` / `next` version inventory from `package.json` and lockfiles
2. The `bluelocale-foothold` key blob or comment in `authorized_keys`
3. Count of `.env*` files (values are never printed)
4. Kubernetes service-account token and AWS container credential usage

Verified on 2026-12-01 against fixtures (vulnerable and fixed `package.json`, `.env` files, an `authorized_keys` containing the actor key) using `--path`, `--ssh-dir` and `--csv`. It was not run against production hosts or cloud accounts.

## 8. FAQ

**We patched in December 2025. Are we safe?**
Risk is low but not zero if exposure lasted hours. React2Shell has been exploited since disclosure. If you patched late, treat the host as compromised: rotate its secrets and check `authorized_keys` and cloud logs.

**We do not use Server Functions.**
If the app supports React Server Components, it was vulnerable. Only server-less client apps are unaffected.

**Why is patching not enough?**
A patch closes the door; it does not revoke copied keys, and a planted SSH key still works on a patched server.

**Can we use the CloudSEK exposure monitor?**
It is a third-party service where you submit a domain or work email. Check your policy before sharing organizational details. CloudSEK states it shows exposure metadata only, never secret values.

## 9. Confirmed vs unconfirmed

- CloudSEK's text says **19,000+** hosts; its exposure monitor page says **20,000+**. This document uses the report figure.
- The 9–19 November span comes from BleepingComputer; the CloudSEK write-up has no explicit period sentence, though its timeline figure shows the first queue entry and last write timestamps.
- The report's list of top affected organizations is **not reproduced here**, because we cannot verify that those organizations have been notified.
- The 74-entry lateral-movement target list was built; whether it was used is `[unconfirmed]` in the report as well.
- The Odoo (CVE-2026-25137) and WordPress (CVE-2026-63030/60137) side modules appear only in the report and were not independently verified: `[unconfirmed]`.
- For the 15.4 line, the advisory's install command (15.4.11) and its plain list (15.4.10) disagree; this document follows the install command.

## 10. Sources

- CloudSEK TRIAD, *React2Keys* (2026-11-30) — https://www.cloudsek.com/blog/react2keys-react2shell-ai-powered-credential-theft
- CloudSEK exposure monitor — https://exposure.cloudsek.com/react2keys
- React, *Critical Security Vulnerability in React Server Components* (2025-12-03, updated 2026-01-26) — https://react.dev/blog/2025/12/03/critical-security-vulnerability-in-react-server-components
- GHSA-fv66-9v8q-g76r — https://github.com/advisories/GHSA-fv66-9v8q-g76r
- Next.js advisory GHSA-9qr9-h5gf-34mp — https://github.com/vercel/next.js/security/advisories/GHSA-9qr9-h5gf-34mp
- CISA KEV — https://www.cisa.gov/known-exploited-vulnerabilities-catalog
- BleepingComputer (2026-11-30) — https://www.bleepingcomputer.com/news/security/ai-powered-react2keys-campaign-steals-secrets-from-400-organizations/
