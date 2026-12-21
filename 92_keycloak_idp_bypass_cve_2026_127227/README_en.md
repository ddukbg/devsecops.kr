# Keycloak external IdP (identity brokering) authentication bypass CVE-2026-127227 — account takeover up to realm admins (CVSS 9.6, disclosed 2026-12-15)

[한국어](README.md) | [English](README_en.md)

A critical authentication bypass was disclosed in **Keycloak** deployments that use **external identity brokering** (Google, GitHub, Microsoft Entra ID, etc.). An attacker who has **their own valid account at the brokered IdP** can **change the active user in the same authentication session** and finish the login as another local user — **including a realm administrator** — without the victim's password, MFA, or any interaction. **Only the victim's username is needed.** The flaw is tracked as **CVE-2026-127227** (CVSS 3.1 **9.6 Critical**, CWE-841).

Fixes shipped on **2026-12-15**: upstream **Keycloak 26.8.3**, Red Hat build of Keycloak **26.4.19 / 26.6.10**, and Red Hat Single Sign-On (RHSSO) **7.6.15**. Public PoC code exists, and on 2026-12-21 KST BleepingComputer reported that **incident responders are investigating attacks where the flaw is suspected to have provided initial access**. However, **no in-the-wild exploitation has been confirmed** by vendors or governments (CCB Belgium 12-20; not in CISA KEV).

> One-liner: **the external login stamped "authentication complete" but never bound the stamp to who completed it.** A session opened with my own Google account could be attached to someone else's admin account.

## At a glance

| Item | Detail |
| --- | --- |
| Vulnerability | **CVE-2026-127227** · CVSS 3.1 **9.6 Critical** (`AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:N`) · **CWE-841** Improper Enforcement of Behavioral Workflow · GHSA-rhfc-r2wr-85hh |
| Reported / disclosed | Reported to Red Hat **2026-11-12** (Bugzilla 2572646) → disclosed with fixes **2026-12-15** |
| Root cause | On completing the identity-broker **post-broker login flow**, Keycloak **records only that the flow finished** in the authentication session and **does not bind it to the user who completed it**. The active user can change afterwards; `/realms/{realm}/broker/after-post-broker-login` checks only the flag and finishes login as **whichever user is selected now**. The `first-broker-login` path has the same pattern |
| Preconditions | ① external IdP **identity brokering configured** ② attacker holds a **valid account at that IdP** (easy where public IdPs or self-service registration are allowed) ③ **victim's local username**. No victim password, MFA or interaction |
| PoC path constraints | Lab reproduction used `reset credentials` ("Forgot password") enabled plus a browser flow with a **username-only step (`Username Form`)** (dinosn PoC README). A Bugzilla comment (12-19) says it reproduced only with `Username Form` + `Password Form` and that **2FA, if configured, is not bypassed** — **community observation, not vendor-confirmed** |
| Impact | Account takeover (including realm admins). Because Keycloak is **central SSO**, one account exposes connected apps/services with the victim's privileges. A realm admin takeover allows changing auth settings, managing users and permissions. C/I High, A None |
| Exploitation (12-21) | **No confirmed in-the-wild exploitation** — CCB "No exploitation in the wild has been confirmed." (12-20) · not in CISA KEV (catalog 2026.12.18) · CISA ADP SSVC `exploitation: none` (12-18) · EPSS ~1%. A 12-17 Hacker News claim of active exploitation had no evidence and its title was edited. BleepingComputer (12-20 22:53 ET / 12-21 KST): **incident responders are investigating suspected initial-access attacks**, and **Keycloak's logging limits make it hard to confirm** |
| Affected | upstream **Keycloak 26.8.2** (full affected range not established in release notes) · **Red Hat build of Keycloak 26.4 · 26.6** · **RHSSO 7.6** |
| Fixed | **Keycloak 26.8.3** (2026-12-15) · **RH build 26.4.19 / 26.6.10** · **RHSSO 7.6.15** (fix commit `af9472e`, PR #56300; also fixes CVE-2026-114461) |
| Check script | Read-only `check_keycloak_idp_bypass.sh` (`--self-test` **23/23**, `--json`, exit codes 0/1/2) |
| Unconfirmed | Real-world exploitation status, full upstream affected range, generality of the PoC reproduction conditions, **when 26.6.10 artifacts will be published** (GitHub comment 12-21), attacker identity |

## 1. What happened

- **CVE-2026-127227** is an authentication bypass in Keycloak's **identity brokering** path. Red Hat, CERT-EU, CCB Belgium and the GitHub advisory share the same description: *"When completing an identity provider broker login flow, Keycloak records that the flow was finished in the authentication session without tracking which user completed it. A remote attacker with a valid brokered account can manipulate the active user in the session to bypass authentication, allowing them to log in as any local user—including realm administrators—without requiring the victim's password or multi-factor authentication (MFA)."*
- Red Hat rates it Critical for Keycloak/RHSSO: *"a remote attacker can completely compromise arbitrary realm accounts, including administrative users, without requiring victim credentials or interaction"* (Red Hat CVE statement).
- **Timeline**: reported 2026-11-12 → disclosed 2026-12-15 with Keycloak 26.8.3 and, the same day, Red Hat errata for build 26.4.19 / 26.6.10 and RHSSO 7.6.15 (RHSA-2026:115616 etc.).

### Timeline

| When | Event | Source |
| --- | --- | --- |
| 2026-11-12 | Reported to Red Hat (Bugzilla 2572646) | Bugzilla · BleepingComputer |
| 2026-12-15 | **Keycloak 26.8.3** released — Security fixes **#56244 [CVE-2026-127227]** / RH build **26.4.19 · 26.6.10** / RHSSO **7.6.15** | keycloak.org · access.redhat.com |
| 2026-12-17 | **CERT-EU Security Advisory 2026-029** · Hacker News claim of active exploitation (no evidence; title edited) | CERT-EU · BleepingComputer |
| 2026-12-18 | NCSC-NL **NCSC-2026-0593** · GitHub Advisory GHSA-rhfc-r2wr-85hh · CISA ADP SSVC `exploitation: none` | NCSC-NL · GHSA · Rescana |
| 2026-12-19 | Bugzilla comment: reproduced only with `Username Form`+`Password Form`; **2FA not bypassed** (community) | Bugzilla 2572646 |
| 2026-12-20 | **CCB Belgium** warning, "Patch Immediately!" — "No exploitation in the wild has been confirmed." | CCB Belgium |
| 2026-12-21 (KST) | **BleepingComputer**: incident responders investigating suspected initial access; **logging limits** block confirmation | BleepingComputer |
| 2026-12-21 | GitHub issue comment asking when 26.6.10 artifacts (Docker image, Maven Central) will be published | keycloak/keycloak #56244 |

## 2. Root cause

- **Analogy**: the external login stamped "authentication complete" but never filled in who completed it. A session opened with my own Google account could be attached to someone else's admin account.
- **Bugzilla 2572646 (verbatim)**: *"When a user completes the post-broker login flow of an identity provider, Keycloak records in the authentication session that the flow was finished, but does not record which user completed it. The user selected in that session can change afterwards (for example through the reset credentials flow followed by a username-first login page), and the completion record remains. The /realms/{realm}/broker/after-post-broker-login endpoint checks only that the flag is set and then completes the login for whichever user is currently selected in the session. An attacker who can complete the post-broker flow with their own brokered account can therefore finish the login as any other local user, including a realm administrator, without the victim's password or second factor and without any victim interaction. The attacker only needs the victim's username. The first-broker-login path has the same pattern."*
- **Fix** (Beazley Labs analysis · PR #56300 "Immutable user identity through the authentication flow"): Keycloak 26.8.3 binds the completion flag to the completing user and **rejects a change of the selected user unless the authentication session is reset**; a reset clears all authentication progress including the completion note.
- The same fix commit (`af9472e700d3d63fef7aa6cbebf183c7a19e2890`) also fixes **CVE-2026-114461** (Keycloak WebAuthn Passwordless Authenticator account takeover).

## 3. Public PoC attack chain (dinosn/CVE-2026-127227 README — conceptual diagram)

Steps follow the public PoC README and the Bugzilla description. Conditions vary by deployment (auth flows, IdP, account linking, custom settings).

1. **Attacker → external IdP**: the attacker signs in at the external IdP with **their own account**. Keycloak selects the linked local user, runs the post-broker login flow, records the completion note (`PBL_AUTH_STATE.<idp> = true`) and redirects to `/realms/{realm}/broker/after-post-broker-login`. The PoC captures that redirect without following it.
2. **Swap the active user in the same auth session**: the PoC opens the `reset credentials` flow on the same session and submits an unknown username; on affected builds this clears the selected user (**`context.clearUser()` → `setAuthenticatedUser(null)`**) while the completion flag and flow progress survive. The browser flow then renders its username-only step (`Username Form`), where the **victim's username is submitted without a password**.
3. **Replay the captured completion URL → victim session/tokens**: replaying the captured `after-post-broker-login` URL with a fresh session code makes the endpoint check only the flag and finish login as the currently selected user (the victim), issuing an authorization code that the PoC exchanges for tokens.

- **dinosn lab results** (two identically configured Keycloak containers, TLS, OIDC brokering): **takeover on 26.8.2** (token subject = victim) · **refused on 26.8.3** (subject stays the attacker). The first public recipe was a manual guide without a script, `Snizi/CVE-2026-127227-Exploitation-Guide`; dinosn's PoC is an independent implementation.
- **Not covered by the PoC** (per its README): the `first-broker-login` path for an unlinked attacker identity (the vendor says the same pattern applies and the same fix covers it) and the WebAuthn-passwordless variant (tracked as CVE-2026-114461).
- **Automation difficulty**: BleepingComputer notes a separate exploitation guide says differences in auth workflows, IdPs, account linking and custom auth settings make reliable automated exploitation across deployments harder.

## 4. Conditions · impact · logging limits

### Conditions

| # | Condition | Note |
| --- | --- | --- |
| 01 | Realm with external IdP **identity brokering** | Google, GitHub, Microsoft Entra ID, etc. linked to Keycloak |
| 02 | One attacker-owned account + **victim's username** | Attacker accounts are easy to obtain where public IdPs or self-service registration are allowed (BleepingComputer) |
| 03 | Victim password, MFA, interaction **not needed** | With the username, login as any local user including realm administrator |

### Exceptions · constraints

- **PoC path**: `reset credentials` (Forgot password) enabled + a browser flow with a `Username Form` step (dinosn PoC README, lab measurement).
- **Community observation** (Bugzilla comment 3, 2026-12-19): reproduced only with a browser flow of `Username Form` + `Password Form`, and **2FA is not bypassed if configured**. **Not vendor-confirmed.**
- **Deployment differences**: auth workflows, IdP, account linking and custom settings change exploitability/automation (BleepingComputer).

### Impact

- **Central SSO blast radius**: one hijacked Keycloak account exposes multiple connected apps/services with the victim's privileges.
- **Realm admin takeover**: change auth settings, manage users and permissions — "complete compromise of realm confidentiality and integrity" (Red Hat).
- CVSS impact: Confidentiality High · Integrity High · Availability None (`S:C` Scope Changed).

### Exploitation · logging limits

- **No confirmed in-the-wild exploitation**: CCB "No exploitation in the wild has been confirmed." (2026-12-20) · not in CISA KEV (catalog 2026.12.18) · CISA ADP SSVC `exploitation: none` (recorded 2026-12-18) · EPSS ~1% (0.01479, 75th percentile).
- **Suspected attacks under investigation**: BleepingComputer (2026-12-20 22:53 ET / 2026-12-21 KST) reports *"incident responders are investigating cyberattacks where the Keycloak vulnerability is suspected to have provided initial access"* and that **limitations in Keycloak's logging make it hard for investigators to conclusively determine** whether the flaw was used. Keep this distinct from confirmed exploitation.
- A 2026-12-17 Hacker News post claimed active exploitation without evidence; the title was later edited (BleepingComputer).
- CCB notes patching **does not remediate historic compromise** and urges stronger monitoring/detection.

## 5. Affected and fixed versions

| Item | Detail |
| --- | --- |
| Affected (upstream) | **Keycloak 26.8.2** — full affected range not established in the release notes (CERT-EU · CCB) |
| Affected (Red Hat) | **Red Hat build of Keycloak 26.4 · 26.6** · **RHSSO 7.6** |
| Fixed (upstream) | **Keycloak 26.8.3** (2026-12-15) |
| Fixed (Red Hat) | **RH build 26.4.19** · **RH build 26.6.10** · **RHSSO 7.6.15** (errata RHSA-2026:115616·115617·115627·115628·115635–115641 etc.) |
| Fix commit | `af9472e700d3d63fef7aa6cbebf183c7a19e2890` (PR #56300) — also fixes CVE-2026-114461 |
| Issue | keycloak/keycloak **#56244** — labels `severity/critical`, `release/26.8.3`, `release/26.4.19`, `release/26.6.10` |
| Caveat | A 2026-12-21 GitHub comment asks when **26.6.10 artifacts (Docker image, Maven Central)** will be published. Check the actual registry before rolling out. |
| Note | The PoC README lists "26.8.2 and earlier · RH build 26.4.18 and earlier · RHSSO 7.6.14 and earlier", while the official advisory leaves the full upstream range unestablished. |

## 6. 3-minute check and fixes

1. **Check version → apply the 12-15 patch now**
   - `Keycloak 26.8.3` · `RH build 26.4.19 / 26.6.10` · `RHSSO 7.6.15` or later.
   - `docker ps --format '{{.Image}}' | grep -iE 'keycloak|sso'`; for Helm/Operator, check image tags and chart version.
2. **Check external IdP brokering and Forgot password** (Admin console → Realm settings → Login / Identity providers, or `SELECT name, enabled FROM identity_provider;`)
   - An interim mitigation proposed in a Bugzilla comment (12-16): **disable external IdPs / identity brokering in affected realms and invalidate existing authentication sessions**. This is a **community proposal, not an official Red Hat mitigation** — Red Hat states that no mitigation meeting its criteria is available.
   - Another GitHub comment (12-21) suggests disabling **"Forgot password" (reset credentials)**. Also a community proposal.
3. **After patching, look for past compromise indicators**
   - Access logs: replays of `/realms/{realm}/broker/after-post-broker-login`, calls to `/login-actions/reset-credentials`.
   - Event logs: `RESET_PASSWORD` events (especially random/unknown usernames), broker login events.
   - **Logging limits**: as BleepingComputer notes, Keycloak logs alone may not settle whether compromise occurred. Follow CCB's advice to step up out-of-band monitoring, and treat patching as not undoing past compromise.

## 7. Read-only check script — `check_keycloak_idp_bypass.sh`

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/92_keycloak_idp_bypass_cve_2026_127227/check_keycloak_idp_bypass.sh
bash check_keycloak_idp_bypass.sh --self-test                 # 23 self-test checks
bash check_keycloak_idp_bypass.sh --dir ./deploy --dir ./keycloak-config
bash check_keycloak_idp_bypass.sh --dir . --log ./logs/access.log --json
```

- **Read-only**: modifies nothing and sends nothing anywhere. Reads text files up to 512KB and prints matching lines up to 120 characters.
- **Checks**
  - `kc.version_vulnerable` — Keycloak/RHBK/RHSSO image or chart version below the fixed versions (26.8.3 · RH 26.4.19/26.6.10 · RHSSO 7.6.15)
  - `kc.version_unpinned` — floating tags such as `:latest`
  - `kc.version_fixed` / `kc.version_unrecognized` — fixed or later (INFO) / unknown (INFO)
  - `kc.idp_provider_configured` · `kc.idp_brokering_list` — external IdP (`providerId`, `identityProviders`) brokering config = precondition
  - `kc.reset_password_enabled` — `resetPasswordAllowed: true` = PoC path clue
  - `kc.events_disabled` — `eventsEnabled: false` = harder post-incident tracing
  - `kc.log_post_broker_endpoint` · `kc.log_reset_password_event` · `kc.log_reset_credentials` — replay/reset indicators in the `--log` file
- **Exit codes**: 0 = no WARN/FAIL, 1 = WARN/FAIL found, 2 = usage/runtime error.
- **Limits**: static pattern scan only. No exploit reproduction, dynamic testing or penetration verification; it does not query event storage (DB) even when `eventsEnabled: false`.

## 8. Sources

| Date | Source | Title / link |
| --- | --- | --- |
| 2026-12-15 | Red Hat Customer Portal | CVE-2026-127227 — https://access.redhat.com/security/cve/cve-2026-127227 |
| 2026-11-12 (reported) | Red Hat Bugzilla | 2572646 — Account takeover via reusable post-broker login completion state in identity brokering — https://bugzilla.redhat.com/show_bug.cgi?id=2572646 |
| 2026-12-15 | Keycloak | Keycloak 26.8.3 released — https://www.keycloak.org/2026/12/keycloak-2683-released · release https://github.com/keycloak/keycloak/releases/tag/26.8.3 |
| 2026-12-15 | keycloak/keycloak GitHub | Issue #56244 — https://github.com/keycloak/keycloak/issues/56244 · PR #56300 · commit https://github.com/keycloak/keycloak/commit/af9472e700d3d63fef7aa6cbebf183c7a19e2890 |
| 2026-12-15 | GitHub Advisory | GHSA-rhfc-r2wr-85hh — https://github.com/advisories/GHSA-rhfc-r2wr-85hh · CVE record https://www.cve.org/CVERecord?id=CVE-2026-127227 · NVD https://nvd.nist.gov/vuln/detail/CVE-2026-127227 |
| 2026-12-17 | CERT-EU | Security Advisory 2026-029 — Critical Vulnerability in Keycloak — https://www.cert.europa.eu/publications/security-advisories/2026-029/ |
| 2026-12-18 | NCSC-NL | NCSC-2026-0593 — https://advisories.ncsc.nl/2026/ncsc-2026-0593.html |
| 2026-12-18 | Beazley Labs | BSL-A1272 — Critical Authentication Bypass Vulnerability in Keycloak (CVE-2026-127227) — https://labs.beazley.security/advisories/BSL-A1272 |
| 2026-12-20 | CCB Belgium | Warning: Critical Keycloak Authentication Bypass Leading to Account Takeover (CVE-2026-127227, CVSS 9.6), Patch Immediately! — https://ccb.belgium.be/advisories/warning-critical-keycloak-authentication-bypass-leading-account-takeover-cve-2026-127227 |
| 2026-12-20 22:53 ET (12-21 KST) | BleepingComputer | Critical Keycloak flaw reportedly exploited to hijack accounts — https://www.bleepingcomputer.com/news/security/critical-keycloak-flaw-reportedly-exploited-to-hijack-accounts/ |
| — | dinosn/CVE-2026-127227 | PoC and lab validation README — https://github.com/dinosn/CVE-2026-127227 · first manual guide https://github.com/Snizi/CVE-2026-127227-Exploitation-Guide |
| 2026-12-21 | Rescana | Update summary (CISA KEV · ADP SSVC · EPSS checks) — https://www.rescana.com/post/keycloak-cve-2026-127227-identity-brokering-account-takeover-upgrade-now |
| 2026-12-15 | Rapid7 DB | CVE-2026-127227 — https://www.rapid7.com/db/vulnerabilities/cve-2026-127227/ |

- Official and press screenshots were collected on 2026-12-21 KST and stored in `shots/` (via an external screenshot service; the shared browser was not opened).
- **Newspic Partners**: skipped for this post (shared browser not used; a purely overseas open-source item with likely no Korean Newspic article). No affiliate link or notice was added.

## 9. Confirmed / unconfirmed summary

- **Confirmed**: CVE-2026-127227 · CVSS 3.1 9.6 Critical · CWE-841 · reported to Red Hat 11-12 · disclosed and fixed 12-15 (26.8.3 · RH build 26.4.19/26.6.10 · RHSSO 7.6.15) · public PoC and manual exploitation guide (dinosn · Snizi) · login as any local user including realm admin with an attacker-owned brokered account + victim username · no victim password/MFA/interaction · completion flag not bound to the completing user (CWE-841) · blast radius across connected apps/services · CCB "no confirmed in-the-wild exploitation" · not in CISA KEV · CISA ADP SSVC `exploitation: none` · incident responders investigating suspected initial access; logging limits block confirmation.
- **Unconfirmed**: actual wild exploitation status/scale/attacker identity · full upstream affected version range (only 26.8.2 named) · generality of the PoC path (`Username Form` step, `reset credentials`, no 2FA bypass — community observation) · when 26.6.10 artifacts are published · PoC validation of the `first-broker-login` path.

## 10. Files in this folder

| File | Description |
| --- | --- |
| `README.md` / `README_en.md` | Korean / English summary |
| `check_keycloak_idp_bypass.sh` | Read-only check script (`--self-test` 23/23 · `--json`) |
| `slides/` | 7 card-news slides (1080×1350; slides 1 and 3 are MP4) + `threads_cover.png` |
| `caption.txt` | Instagram caption (498 chars, 5 hashtags) |
| `threads.txt` | 3-post Threads copy |
