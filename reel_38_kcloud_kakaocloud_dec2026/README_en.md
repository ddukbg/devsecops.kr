# Reel 38 — Three Korean cloud providers hit in a row: KakaoCloud admin account breach (2026-12-28)

[한국어](README.md) | [English](README_en.md)

> Companion write-up for `@devsecops.kr` Reel 38 · published 2026-12-28 (`reel_38_kcloud_kakaocloud_dec2026/`)
> Comment `KCLOUD` and we will DM you this write-up and the audit script.

## TL;DR

After NHN Cloud (Nov 29) and Naver Cloud (Dec 22), **KakaoCloud (Kakao Enterprise)** reported on Dec 24 that an external intruder appears to have taken over an administrator account, accessed internal systems, and that email addresses, usernames and passwords — plus **AccessKey / SecretKey credentials** — show signs of exposure. Some passwords stored with one-way hashing appear to have been cracked.

## What the articles say

| Item | Detail | Source |
|---|---|---|
| Timing | Around 20:16 KST on 2026-12-24, abnormal external access → signs an **admin account was taken over**; further analysis confirmed **unauthorized access to internal systems** | Newsis · Edaily |
| Notice | Kakao Enterprise posted a breach and personal-data notice on its website on Dec 27 | Newsis · Edaily |
| Leaked personal data | Email address (ID), username, password | Newsis · Edaily |
| Passwords | Stored one-way hashed, but **signs some were cracked** → all affected passwords reset | Newsis · Edaily |
| Credentials | **AccessKey / SecretKey** and other credentials show signs of exposure | Newsis · Edaily |
| Response | Blocked attacker IPs, changed the involved account's password, **revoking/rotating affected credentials**, **reported to KISA** | Newsis · Edaily |
| Still under investigation | Affected customers and number of users, how the admin account was taken over, whether any second-stage damage occurred | Edaily |

### The three-provider chain (Nov–Dec 2026)

| Provider | When | Summary |
|---|---|---|
| **NHN Cloud** | from Nov 29 | Gwangju data center cloud infrastructure breach (some credentials leaked, malware executed) → affiliate **NHN Payco: ~5.7M individual members and ~360K merchants** affected |
| **Naver Cloud** | Dec 22 | Abnormal access to public-sector managed Kubernetes (**NKS**) → admin accounts of **~200 customer organizations** potentially affected; some admin emails/phone numbers leaked. On Dec 25 API key creation, sub-account changes and password resets were temporarily restricted for public, private and financial cloud; temporary keys deactivated |
| **KakaoCloud** | Dec 24 | Signs of admin account takeover, some passwords cracked, AccessKey/SecretKey exposure |

> Also in the same window: **LG CNS** (Dec 6, suspected intrusion on a cloud-PC management server), **Samsung Electronics** (1,625 employee records leaked via a cloud MSP subcontractor), and **DK Techin** (Dec 21, Smart Civil Service / Smart Village Broadcasting admin data).

## Why it matters — one-line analogy

- **Admin account = master key to the server room.** A cloud provider manages many customers' servers, storage and networks at once. If the master key leaks, every tenant's boundary is in question.
- **AccessKey / SecretKey = the badge that opens the server.** Programs use it to prove their rights to control cloud resources. With a leaked badge, an attacker can look like a legitimate program.
- Changing passwords alone is not enough. The decisive question is **whether previously issued keys have actually been revoked**.

## What to do now (per Kakao Enterprise's customer guidance)

1. **Change passwords** — including any other service where you used the same password as KakaoCloud
2. **Revoke and rotate credentials** — revoke existing AccessKey/SecretKey and issue new ones
3. **Check for anomalies** — unusual personal-data lookups/downloads, unknown user accounts or cloud resources created, access logs from before Dec 24
4. **Watch for phishing** — never give passwords or OTPs to emails or texts using the company's name
5. **Fix your rotation cadence** — reduce long-lived keys; move to a secrets manager, temporary credentials, IAM roles

## Audit script — `check_kcloud_keys.sh`

Read-only helper that lists where long-lived cloud keys are lying around on your machines and repos. It changes nothing and never prints a full secret (only the last 2 characters, masked).

```bash
# 1) Download
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_38_kcloud_kakaocloud_dec2026/check_kcloud_keys.sh

# 2) Rule self-test (expects 9/9)
bash check_kcloud_keys.sh --self-test

# 3) Scan this machine / current directory
bash check_kcloud_keys.sh

# 4) Specific paths / skip env vars / JSON / change staleness threshold
bash check_kcloud_keys.sh ~/work ~/ops --no-env
bash check_kcloud_keys.sh --json
bash check_kcloud_keys.sh --max-age 30
```

- Exit codes: `0` no findings · `1` findings · `2` usage error
- Default scope: current directory (`.`) + environment variables
- Candidate files: `.env*`, `*.yaml/yml/json/ini/conf/cfg/toml/properties/tf/tfvars/sh/py/js/ts/go`, `credentials`, `config`, `kubeconfig`, `*.pem`, `*.key` (skips `.git`, `node_modules`, `vendor`, `dist`)

### Detection rules

| Rule ID | What it flags |
|---|---|
| `ENV-KEY` | Environment variable named like `*ACCESS_KEY*`, `*SECRET_KEY*`, `*API_KEY*`, `*CREDENTIAL*` with a value of 12+ chars |
| `FILE-KEY` | Literal key assignment in a file (`=` or `:` form; placeholders like `${...}`, `<...>`, `example` are ignored) |
| `KNOWN-KEY-FORMAT` | Literal tokens `AKIA/ASIA…` (AWS), `ghp_/github_pat_…` (GitHub), `AIza…` (Google), `xox*…` (Slack), `sk-…` |
| `CRED-PERM` | Credential-like files (`.env*`, `credentials`, `id_rsa`, `*.pem`, `*.key`, `kubeconfig`) readable beyond 600 |
| `GIT-TRACKED` | `.env`/key files tracked by git (they stay in history) |
| `STALE-KEY` | Files holding a key assignment untouched longer than `--max-age` (default 90 days) → rotation candidate |
| `KUBECONFIG-TOKEN` | Plaintext `token:` or `client-key-data:` in a kubeconfig |

> This script only helps find keys **on your side**. Check the KakaoCloud console for key inventory, issuance history and recent access logs, and perform revocation/re-issuance there.

## Unknown / under investigation

- Number of affected KakaoCloud customers/users, how the admin account was taken over, whether any second-stage damage occurred (articles: "under investigation")
- How many passwords were cracked and whose
- Kakao Enterprise's official notice page was not found in its notice list as of 19:20 KST on 2026-12-28; this summary is based on press reports quoting the notice.

## Sources (2026-12-28)

- Newsis 17:41 (updated 18:08) — https://www.newsis.com/view/NISX20261228_0003926480
- Edaily 17:58 — https://www.edaily.co.kr/News/Read?mediaCodeNo=257&newsId=03998326645683112
- Financial News (via Newsis) 15:12 — https://www.fnnews.com/news/202612281513145094
- Daehan Economic 14:06 — https://www.cnews.co.kr/uhtml/view.jsp?idxno=202612281403212490014
- ZDNet Korea 18:18 — https://zdnet.co.kr/view/?no=20261228181612 (cross-check)
- Yonhap Dec 27 13:05 — https://www.yna.co.kr/view/AKR20261227029200017 (cross-check)

## Disclaimer

- Read-only audit script; it modifies nothing and masks all secret values.
- This document summarizes public press reports and is not an official Kakao Enterprise notice.
