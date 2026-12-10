# Google Chrome `CVE-2026-134401` — improper input validation in Variations, code execution outside the sandbox (2026-12-10)

[한국어](README.md)

On 2026-11-23 Google shipped a Chrome Stable update that contained **exactly one security fix**: `158.0.8127.88/.89`. The flaw is improper input validation (`CWE-20`) in `Variations`, and the CVE record says a crafted HTML page can lead to arbitrary code execution **outside the sandbox**. The CVSS v3.1 base score filled in by CISA-ADP is **9.6 (CRITICAL)**. Facts checked **2026-12-10 10:30 KST**.

> **No exploitation has been observed.** CISA SSVC lists `Exploitation: none`, and the CVE is absent from the CISA KEV catalog (queried 2026-12-10, 1,821 entries). What is public is a **lab that reproduces the transport fallback**; that lab does not demonstrate code execution either. Google keeps the vulnerable code location and trigger details restricted (Chromium issue 554051967).

## At a glance

| Item | Detail |
| --- | --- |
| CVE | `CVE-2026-134401` (CNA: Chrome) |
| Type | Improper input validation in Variations → arbitrary code execution outside the sandbox |
| CWE | `CWE-20` |
| Severity | Chromium `Critical` · CISA-ADP **CVSS v3.1 9.6** |
| Vector | `CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:C/C:H/I:H/A:H` |
| Attack condition | No privileges, one user interaction (open a crafted page) |
| Reported | Google, internally, 2026-08-28 |
| Fixed | 2026-11-23 Stable `158.0.8127.88/.89` (Win/Mac), `158.0.8127.88` (Linux) |
| Exploited | **Not observed** (SSVC `none`, not in KEV) |
| Public PoC | **No code-execution PoC**. A transport-fallback lab was published 2026-11-24 |

## 1) What happened

- Chrome's Stable channel moved to `158.0.8127.88/.89` (Windows, macOS) and `158.0.8127.88` (Linux) on **2026-11-23**, with one security fix.
- Extended Stable went to `156.0.8078.114` and Android to `158.0.8127.92` the same day.
- The CVE record: *"Improper input validation in Variations in Google Chrome prior to 158.0.8127.88 allowed a remote attacker to potentially execute arbitrary code outside the sandbox via a crafted HTML page."*
- Google found the bug itself and reported it on **2026-08-28**; there is no reward entry.
- Google notes that bug details and links may stay restricted until most users are updated. Chromium issue `554051967` is indeed restricted.

### What Variations is

Chrome does not turn new features on for everyone at once. It enables them for a subset of users, adjusts settings, and rolls out gradually — a field trial. **Variations decides which features and settings apply to which group**, so Chrome can flip behaviour remotely without shipping a new build. The configuration file it fetches is the **seed**, normally retrieved over HTTPS.

## 2) What the public lab found — a plaintext HTTP fallback

On 2026-11-24 an unaffiliated account, **abraxas**, published a differential lab: two pinned Chrome for Testing builds (`158.0.8127.36` vulnerable, `158.0.8127.88` fixed) driven against local endpoints, with the browser's own stored state as the oracle.

- In the vulnerable build, `VariationsService::MaybeRetryOverHTTP()` **retried the seed fetch over plaintext HTTP** after the HTTPS fetch failed, and fed the response into the seed store. That processing happens in the **browser process — outside the renderer sandbox**.
- The fix moves the retry behind a new flag, `kVariationsHttpFallback`, **off by default**. In the lab the fixed build made zero plaintext seed requests in a 270-second window.
- What the lab proves is that **the fallback is real, attacker-triggerable, and the response is accepted as a seed by the browser process**. It does not forge a signature (it uses Chrome's own test switch `--accept-empty-variations-seed-signature`), ships no exploit payload, and shows **no code execution**. The README itself says the crafted-HTML stage is out of scope.

| Item | Status |
| --- | --- |
| Plaintext HTTP fallback | **Reproduced publicly**, removed by the patch |
| Signature forgery | Not demonstrated |
| Code execution / sandbox escape | **No public PoC** — this is Google's rating and the CVE description |
| Exploitation in the wild | **Not observed** (not in KEV) |

## 3) Conditions — both must line up

1. **Open a crafted HTML page in Chrome.** No authentication, no prior privileges, one click (`UI:R`). This is what the CVE describes.
2. **The HTTPS seed fetch must fail first.** This is the lab's finding; an attacker positioned to break or drop the HTTPS request to the seed host (hostile Wi-Fi, proxy, firewall) can force it.

Without both, this is not a drive-by remote compromise. It is also not a reason to wait: builds older than the patch leave a 1-day window open, since the patch and a public reproduction lab are already out.

## 4) Versions and action

| Channel | Platform | Vulnerable | Fixed |
| --- | --- | --- | --- |
| Stable | Windows / macOS | below `158.0.8127.88` | `158.0.8127.88` / `.89` |
| Stable | Linux | below `158.0.8127.88` | `158.0.8127.88` |
| Extended Stable | Windows / macOS | below `156.0.8078.114` | `156.0.8078.114` |
| Android | Chrome | below `158.0.8127.92` | `158.0.8127.92` |

- **Relaunch is the part people skip.** Chrome downloads the update and applies it on restart. Users who never close the browser keep running the vulnerable build with an "update available" marker.
- **iOS is not part of this fix.** The iOS `158.0.8127.86` note from the same day lists no security fixes.
- **Chromium-based browsers are separate.** Edge, Naver Whale, Brave, Opera, Vivaldi and Electron apps ship their own updates; Chrome's advisory does not tell you their status.
- **Distro packages** follow the distribution's fixed revision (Debian, for example, is on the `156.0.8078.114` security revision).

### Managed fleets

- Inventory every Chrome below `158.0.8127.88` first.
- Enforce relaunch with policy:
  - `RelaunchNotification`: `1` = recommended, `2` = required (forced once the notification period passes)
  - `RelaunchNotificationPeriod`: notification period in ms; default **7 days (604,800,000)**, minimum 3,600,000
  - `RelaunchWindow`: the window in which the relaunch happens (e.g. 23:30 for 240 minutes)
- Working example: [`relaunch_notification_policy.json`](relaunch_notification_policy.json) (24-hour notice, relaunch between 23:30 and 03:30)
- Verify on `chrome://policy` (Reload policies → status `OK`).

## 5) Read-only check script

`check_chrome_version.sh` reads installed Chrome, Chromium, Edge, Whale and Brave versions and compares them with the fixed builds. It does not launch a browser page or change settings.

```bash
bash check_chrome_version.sh --self-test          # 12/12
bash check_chrome_version.sh
bash check_chrome_version.sh --browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
bash check_chrome_version.sh --version-string "158.0.8127.86"
bash check_chrome_version.sh --csv
```

- Exit codes: `0` all patched, `1` attention needed (vulnerable, or channel unknown), `2` usage error / cannot judge
- Versions are compared down to the last component: `158.0.8127.86` is vulnerable, `158.0.8127.88` is patched.
- Versions below 158 are also judged against the Extended Stable floor (`156.0.8078.114`) and reported as "Extended Stable floor met — update if this is the Stable channel", because the channel cannot be derived from a version string.
- If no binary is found, pass the value from `chrome://settings/help` to `--version-string`.

## 6) Three things to look at internally

1. **Browser inventory with channel** — Stable, Extended Stable and beta have different floors; store the channel next to the version so the next emergency patch is a filter, not a survey.
2. **Whether the relaunch happened** — "update deployed" is not "patched". Check `RelaunchNotification` on `chrome://policy` together with the running version.
3. **Chromium embedded in apps** — Electron apps, headless automation browsers and screenshot/PDF rendering workers do not move with the Chrome update. Pin and check them separately, especially where they render untrusted pages.

## References

- Chrome Releases, "Stable Channel Update for Desktop" (2026-11-23) — https://chromereleases.googleblog.com/2026/11/stable-channel-update-for-desktop_01734282054.html
- Chrome Releases, "Extended Stable Update for Desktop" (2026-11-23) — https://chromereleases.googleblog.com/2026/11/extended-stable-update-for-desktop_01590513949.html
- CVE-2026-134401 CNA record — https://www.cve.org/CVERecord?id=CVE-2026-134401
- Chromium issue 554051967 (restricted) — https://issues.chromium.org/issues/554051967
- ESTsecurity ESRC advisory (Korean, 2026-11-25) — https://www.estsecurity.com/public/security-info/column/view/1209056
- CISA KEV catalog — https://www.cisa.gov/known-exploited-vulnerabilities-catalog
- Public reproduction lab, abraxas (2026-11-24) — https://github.com/abraxas/cve-2026-134401-chrome-variations-http-seed
- ThreatWire, "Chrome CVE-2026-134401: HTTP seed fallback PoC, not a sandbox escape" (2026-11-26) — https://www.threatwire.tech/news/chrome-cve-2026-134401-public-poc-shows-http-seed-fallback-not-sandbox-escape
- Chrome Enterprise, RelaunchNotification — https://chromeenterprise.google/policies/relaunch-notification/
- Chrome Enterprise, RelaunchNotificationPeriod — https://chromeenterprise.google/policies/relaunch-notification-period/
- Chrome Enterprise Help, "Notify users to restart to apply pending updates" — https://support.google.com/chrome/a/answer/7679871

### Confirmed vs. unconfirmed

| | Items |
| --- | --- |
| Confirmed | Fixed builds (Stable Win/Mac·Linux, Extended Stable, Android), CVSS 9.6 and vector, CWE-20, report date 08-28, SSVC `none`, not in KEV (queried 12-10), the plaintext HTTP fallback lab |
| **Unconfirmed** | Exploitation in the wild, a public PoC reaching code execution, the vulnerable code location and exact trigger, any victim organization |
