# Forgejo Actions: non-branch PR base reference runs pull_request_target workflows with repository secrets (CVE-2026-159194 · GHSA-vvr4-4jjm-86rw)

[한국어](README.md) | [English](README_en.md)

Forgejo did not verify that a pull request's **base was a real branch**. By opening a second PR whose base was a Git revision expression such as `main-1-g<commit-hash>`, an attacker could make Forgejo run **a workflow file they supplied under `pull_request_target`, with access to repository secrets**. `pull_request_target` is designed to run the base branch's trusted workflow with secrets; because the base could resolve to a commit rather than a branch, that assumption broke. It was **exploited in the wild on 2026-12-22 against the Forgejo organisation on Codeberg**, and Forgejo released **17.0.5 (stable) and 15.0.15 (LTS)** on 2026-12-23. **The 16.x line reached end of life on 2026-10-29 and gets no patch — move to 17.0.5.**

> TL;DR: **Forgejo below 15.0.15 or 17.0.5 with Forgejo Actions enabled (default `true` since v1.21) is affected. Exploited against the Forgejo organisation on Codeberg on 2026-12-22; fixed in 17.0.5 and 15.0.15 on 2026-12-23; 16.x has no fix. CVSS 3.1 9.9 Critical.**

## At a glance

| Item | Detail |
| --- | --- |
| CVE / GHSA | **CVE-2026-159194** (CNA MITRE, published 2026-12-24) · **GHSA-vvr4-4jjm-86rw** (GitHub Advisory DB 2026-12-24, Unreviewed) |
| Title | Forgejo unintended Git base ref → `pull_request_target` workflow execution with repository secrets |
| Severity | **CVSS 3.1 9.9 Critical** (`CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:L`) · CWE-843 · EPSS 0.917% (62nd percentile, GHSA 12-27) |
| Affected | Forgejo `0` – `< 15.0.15` · `16.0.0` – `< 17.0.5` (all 16.x and 17.0.0–17.0.4) |
| Fixed | **17.0.5** (stable, 2026-12-23 21:22 UTC · supported until 2027-01-28) · **15.0.15** (15.x LTS, 2026-12-23 21:08 UTC · supported until 2027-07-15) |
| 16.x | **End of life (2026-10-29), no patch** → move to 17.0.5 |
| Root cause | PR creation accepts a base that is not a named branch (`IsBranchExist` resolves arbitrary revisions) + PR contents are exposed in the base repository as `refs/pull/<n>/head` |
| Preconditions | Vulnerable version + **Actions enabled** (default `true` since v1.21) + a signed-in account + repository secrets + a runner that accepts the job |
| Exploitation | **In the wild**: Forgejo organisation on Codeberg, 2026-12-22 (Codeberg statement). CVE record: "exploited in the wild in December 2026". Not in CISA KEV (checked 2026-12-26); VulnCheck KEV listed 12-23 |
| Public PoC | No public exploit code identified (2026-12-24 to 26) |
| Companion fixes in the same release | CVE-2026-159195 (6.3 Medium, symlink temp-dir writes) · CVE-2026-159196 (3.7 Low, search leak) · CVE-2026-159197 (4.2 Medium, SSH principals) |
| Check script | Read-only `check_forgejo_actions.sh` (`--self-test` **82/82**, `--json`, `--quiet`, exit codes 0/1/2, no network calls) |
| DM keyword | `FORGEJO` |

## 1. What happened — the mechanism

Forgejo Actions runs workflow files under `.forgejo/workflows/`. Different events read workflows from different sides of a pull request:

- `pull_request`: runs the **PR head (fork)** workflow and does not give fork PRs repository secrets.
- `pull_request_target`: runs the **base branch** workflow **with repository secrets and a write token**. It is built on the assumption that only someone with write access can change the base branch.

Up to Forgejo 17.0.4 that assumption did not hold (Forgejo 17.0.5 release notes, PR #15767 / 15.0.15 PR #15766):

> "Pull request creation did not protect against unexpected git references being used as a base branch during their creation. As the contents of pull requests are exposed in the base repository, and future pull requests could exploit their presence as a base branch, it was possible to execute an attacker-supplied workflow with a `pull_request_target` event, which provided an arbitrary workflow with access to repository secrets."

### The chain (per the release notes and fix)

1. **PR #1** — The attacker opens a PR from a fork. Its head commit adds a workflow under `.forgejo/workflows/` that runs on `pull_request_target` and sends `${{ secrets.* }}` out. Forgejo keeps PR contents in the base repository as `refs/pull/<number>/head` ("the contents of pull requests are exposed in the base repository").
2. **PR #2** — Its **base** is set to a git describe-style name pointing at the first PR's commit (e.g. `main-1-g<commit-hash>`). On PR creation, `IsBranchExist` handed `refs/heads/<name>` to `IsReferenceExist` → `git cat-file --batch-check`, which accepts **any revision expression**, not only a branch name (Corgea analysis).
3. **Execution** — Opening PR #2 fires `pull_request_target`; Forgejo resolves the base to that commit, loads the attacker's `.forgejo/workflows/*` and **runs it with the repository's secrets**. No maintainer approval, merge or review is required.

The CVSS vector (`AV:N / AC:L / PR:L / UI:N / S:C / C:H / I:H / A:L`) reflects network reach, low complexity, any signed-in account and no user interaction.

### Plain-language analogy

A visitor drops a blueprint in the PR inspection room, and the robot runs it **without checking whether a staff member put it there**. `pull_request_target` was supposed to run only blueprints kept on the base branch, but the visitor's blueprint could be named as the base.

### The fix

Per Corgea's analysis of commit `5069c3aa` (backports `5891ab58` for 17.0 and `1b495220` for 15.0):

- `IsBranchExist` stops resolving revisions and asks Git for an exact branch ref with `git show-ref --verify --quiet -- refs/heads/<name>`.
- PR creation rejects a base that is not a branch (`ErrBaseIsNotBranch`; web and API handlers return 400/422).
- The Actions notifier checks again before loading `pull_request_target` workflows, covering pull requests that were already open before the upgrade.

## 2. The Codeberg incident — 2026-12-22

- **12-22 16:48 UTC** — An unsigned commit landed in the main Forgejo repository on Codeberg, changing one README line to `hi! if you read this, your forgejo instance was compromised :3`; a second commit pointed to a fork called Forkejo. Neither Codeberg nor Forgejo publicly confirmed a link between the README change and the Actions exploit.
- **12-22 19:02 UTC** — Codeberg: *"A Forgejo contributor found and used a security exploit against the Forgejo organisation on Codeberg. No other organisations or users on Codeberg have been affected. To mitigate the exploit, we have temporarily disabled Forgejo Actions until a fix has been deployed. We recommend that people hosting their own public Forgejo instances do the same."*
- **12-22 19:26 UTC** — Forgejo warned that an unpatched vulnerability affected all Forgejo instances (the actor must be signed in / allowed to run jobs) and recommended setting `ENABLED=false` under `[actions]`.
- **12-23 21:08 UTC · 21:22 UTC** — **15.0.15 · 17.0.5** released. Forgejo: *"after deploying the following versions you can safely enable Forgejo actions again."*
- **12-23 15:49 UTC** — Codeberg reported hosted Actions available again, working through more than 1,000 queued jobs (third-party report, CyberSIXT).
- **12-24** — MITRE published CVE-2026-159194 ("as exploited in the wild in December 2026"); GitHub Advisory DB (GHSA-vvr4-4jjm-86rw) and the Belgian CCB advisory ("Patch Immediately!") followed the same day.
- Attribution is disputed: Codeberg called the actor "a Forgejo contributor"; hloth rejects that description and says details stay unpublished until 2026-12-29. Both are **self-reported** and not confirmed by Forgejo.

> As of 2026-12-24 the only named exploitation is **one: the Forgejo organisation on Codeberg**. No other affected instances or overall exposure count has been published.

## 3. Preconditions and exceptions

| Condition | Detail |
| --- | --- |
| Version | Forgejo `< 15.0.15` or `16.0.0` – `17.0.4`. The 2026-12-17 security releases **17.0.4 and 15.0.14 do not contain this fix**. |
| Actions | Must be **enabled** — **default `true` since Forgejo v1.21** (admin guide). `[actions] ENABLED=false` closes this path. |
| Account | The attacker needs **a signed-in account**. With open registration (`DISABLE_REGISTRATION=false`, the default) anyone can register and try; with registration closed only existing accounts can. |
| Secrets | What leaks is whatever secrets the workflow can reach (repository/organisation secrets: deploy keys, registry tokens, cloud credentials) plus the write token. No secrets, nothing to read. |
| Runner | Some Forgejo Runner must accept and run the job. |
| Not affected | Instances with Actions disabled; fixed versions (15.0.15+ or 17.0.5+). Plain `pull_request` (not `_target`) workflows do not get repository secrets for fork PRs. |

**Impact:** repository secret theft, repository/release/package tampering with the write token, and compromise of anything those secrets reach (deployments, cloud, registries). CCB warns of data breaches, system compromise and operational downtime.

## 4. Patch status (checked 2026-12-27 06:15 KST)

| Line | Status | Fixed version / notes |
| --- | --- | --- |
| Forgejo **17.x** (stable) | Patched | **17.0.5** (2026-12-23 21:22 UTC, supported until 2027-01-28). `17.0.0–17.0.4` affected; **17.0.4 (12-17) does not fix it** |
| Forgejo **15.x** (LTS) | Patched | **15.0.15** (2026-12-23 21:08 UTC, supported until 2027-07-15). `< 15.0.15` affected; **15.0.14 (12-17) does not fix it** |
| Forgejo **16.x** | **No patch · end of life** | EOL 2026-10-29. `16.0.0–16.0.7` affected → **move to 17.0.5** |
| Forgejo 14.x and older | End of life | Inside the affected range (`< 15.0.15`) → 15.0.15 or 17.0.5 |

### Companion fixes in the same release (4 MITRE CVEs, all published 2026-12-24)

| CVE | CVSS 3.1 | Summary |
| --- | --- | --- |
| **CVE-2026-159194** | **9.9 Critical** | This post. Non-branch PR base ref → `pull_request_target` workflow with secrets (CWE-843) |
| CVE-2026-159195 | 6.3 Medium | Symlink attacks on writes inside a temporary directory during repository initialisation (CWE-61) — a follow-on path to the 15.0.14/17.0.4 RCE fix |
| CVE-2026-159196 | 3.7 Low | bleve, Elasticsearch and Meilisearch search implementations reveal information about an issue in a public repository with a private owner (requires "Rebuild issue indexer") |
| CVE-2026-159197 | 4.2 Medium | With a trusted CA configured, SSH keys/deploy keys/principals share one table → SSH access to unintended user accounts |

### Threat intelligence

- **CVE record (MITRE, 2026-12-24):** "as exploited in the wild in December 2026". NVD published 2026-12-24 with status **Deferred** (no NVD analysis; the 9.9 CVSS 3.1 is the CNA's).
- **GHSA-vvr4-4jjm-86rw** (GitHub Advisory DB, 2026-12-24, Critical 9.9, Unreviewed, EPSS 0.917% · 62nd percentile).
- **VulnCheck KEV**: listed 2026-12-23. **CISA KEV**: not listed (catalog `2026.12.23`, 1,867 entries; checked 2026-12-26). **ENISA EU KEV**: not listed (ExploitPulse, 12-26).
- **Public PoC**: no public exploit code identified (2026-12-24 to 26 — CVE references, Mallory, Ostorlab). Analysts note the base field is ordinary PR API/web-form input, so it can be reproduced without a released tool.
- **Belgian CCB** (2026-12-24): "Warning: Critical Vulnerability in Forgejo Exploited in the Wild, Patch Immediately!" — patch first, raise monitoring, and note that **patching does not remediate historic compromise**.

## 5. What to do now

```bash
# 1) Check your Forgejo version
#    container tag: docker ps --format '{{.Image}}' | grep -i forgejo
#    package:       dpkg -l forgejo 2>/dev/null || rpm -q forgejo
#    binary:        forgejo --version 2>/dev/null
# 2) app.ini (common paths)
#    /etc/forgejo/app.ini · /var/lib/forgejo/custom/conf/app.ini · ./custom/conf/app.ini
grep -nE '^\[(actions|service)\]|ENABLED|DISABLE_REGISTRATION' /etc/forgejo/app.ini 2>/dev/null
```

1. **Upgrade first.** 17.x → **17.0.5**, 15.x LTS → **15.0.15**, **16.x → 17.0.5** (no patch on 16.x). 17.0.4 and 15.0.14 (12-17) do not include the fix.
2. **If you cannot upgrade today** — add the following to `app.ini` and restart Forgejo. Actions can be enabled again after upgrading.
   ```ini
   [actions]
   ENABLED = false

   [service]
   DISABLE_REGISTRATION = true
   ```
   `DISABLE_REGISTRATION` only narrows who can get an account and is not a substitute for `ENABLED=false`. Codeberg disabled Actions site-wide on 12-22.
3. **If the flaw may already have been used** — look for PRs from December whose base is not a real branch and for the Actions runs they triggered, then rotate every repository/organisation/user secret those repositories could reach (deploy keys, registry tokens, cloud keys, CI tokens). Patching does not take back a secret already read (CCB).
4. **After upgrading** — if you use the bleve, Elasticsearch or Meilisearch issue indexer, run **"Rebuild issue indexer"** from the admin cron panel to apply the CVE-2026-159196 fix.

## 6. Check script — `check_forgejo_actions.sh`

Read-only · no network · does not run Forgejo. Reads the dpkg status file, `app.ini`, the `--compose` file and the `--workflows` directory only.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/112_forgejo_actions_rce_dec2026/check_forgejo_actions.sh
bash check_forgejo_actions.sh --self-test          # 82/82
bash check_forgejo_actions.sh --json               # this host
bash check_forgejo_actions.sh --forgejo-version 17.0.4
bash check_forgejo_actions.sh --app-ini /etc/forgejo/app.ini --workflows /srv/git/repo/.forgejo/workflows
bash check_forgejo_actions.sh --root /mnt/host --quiet
```

- Exit codes: `0` no HIGH/WARN finding · `1` finding (HIGH/WARN) · `2` bad option / root not found
- Main finding IDs:

| ID | Severity | Meaning |
| --- | --- | --- |
| `VER-VULN` | HIGH | Forgejo `< 15.0.15` or `16.0.0–17.0.4` (from `--forgejo-version`, dpkg `forgejo`, or `--compose` tag) |
| `VER-EOL16` | HIGH | 16.x is end of life (2026-10-29) with no patch → move to 17.0.5 |
| `VER-FIXED` | INFO | 15.0.15+ (15.x LTS) or 17.0.5+ (stable) |
| `VER-UNKNOWN` | WARN | Version not found (see `--forgejo-version`, `--compose`, `--root`) |
| `CFG-ACTIONS-ENABLED` | INFO | Actions enabled (default `true` since v1.21 even without an app.ini setting) |
| `CFG-ACTIONS-DISABLED` | INFO | `[actions] ENABLED=false` |
| `CFG-REGISTRATION-OPEN` / `-CLOSED` | INFO | `[service] DISABLE_REGISTRATION` value |
| `CFG-APPINI-NOT-FOUND` | INFO | No app.ini found — defaults assumed (Actions ON, registration open) |
| `EXPOSURE-OPEN-REGISTRATION` | HIGH | Vulnerable + Actions on + open registration → anyone can try now |
| `EXPOSURE-ACCOUNT` | WARN | Vulnerable + Actions on + closed registration → any signed-in account can try |
| `MITIGATION-ACTIONS-OFF` | INFO | Vulnerable, but Actions disabled (temporary mitigation) |
| `WF-PULL-REQUEST-TARGET` | WARN (vulnerable) / INFO (fixed) | A workflow file in `--workflows` uses `pull_request_target` |
| `WF-PRT-SECRETS` | WARN (vulnerable) / INFO (fixed) | That workflow references `secrets.*` |
| `WF-NONE` | INFO | No `pull_request_target` workflow found |

> The script only reports. Upgrading, config changes and secret rotation are on you.

## 7. Confirmed / unconfirmed

**Confirmed (as of 2026-12-27 06:15 KST)**

- CVE-2026-159194: Forgejo `< 15.0.15`, `16.x < 17.0.5`; non-branch PR base → `pull_request_target` workflow with repository secrets; exploited in the wild in December 2026.
- CVSS 3.1 **9.9 Critical** (CNA MITRE), CWE-843. NVD published 12-24, Deferred.
- Affected/fixed: `< 15.0.15`, `16.0.0–17.0.4` → **15.0.15 / 17.0.5**, both released 2026-12-23. 17.0.4 and 15.0.14 (12-17) lack the fix.
- 16.x is end of life (2026-10-29, Forgejo security-announcements #63) and gets no patch.
- Actions default has been `true` since Forgejo v1.21 (Forgejo admin guide).
- 12-22 exploitation against the Forgejo organisation on Codeberg; Codeberg disabled Actions site-wide (Codeberg Mastodon). No other org/user on Codeberg affected (Codeberg statement).
- Belgian CCB "Patch Immediately" advisory 12-24. VulnCheck KEV 12-23. Not in CISA KEV or ENISA EU KEV (12-26).
- No public PoC identified. Companion CVEs in the same release: 159195 (6.3), 159196 (3.7), 159197 (4.2).

**Unconfirmed**

- CISA KEV status (currently not listed; may change).
- Exploitation of any Forgejo instance other than Codeberg; global count of exposed instances.
- What secrets the Codeberg attacker actually read. Neither Forgejo nor Codeberg said what was changed or whether secrets were read.
- Whether the README defacement commit (16:48 UTC) is linked to the Actions exploit — neither project confirmed it.
- Attacker identity (Codeberg's "contributor" claim vs the person's denial) — self-reported, unconfirmed.
- Whether earlier PRs on an instance already running 17.0.4 / 15.0.14 were abused — needs per-instance review.

## 8. Sources

- CVE.org — [CVE-2026-159194](https://www.cve.org/CVERecord?id=CVE-2026-159194) (CNA MITRE, 2026-12-24) · [CVE-2026-159195](https://www.cve.org/CVERecord?id=CVE-2026-159195) · [CVE-2026-159196](https://www.cve.org/CVERecord?id=CVE-2026-159196) · [CVE-2026-159197](https://www.cve.org/CVERecord?id=CVE-2026-159197)
- NVD — [CVE-2026-159194](https://nvd.nist.gov/vuln/detail/CVE-2026-159194) (2026-12-24, Deferred)
- GitHub Advisory DB — [GHSA-vvr4-4jjm-86rw](https://github.com/advisories/GHSA-vvr4-4jjm-86rw) (2026-12-24, Critical 9.9, EPSS 0.917%)
- Forgejo security-announcements — [#66 Forgejo v15.0.15 and v17.0.5](https://codeberg.org/forgejo/security-announcements/issues/66) (2026-12-23) · [#63 (16.x EOL 2026-10-29)](https://codeberg.org/forgejo/security-announcements/issues/63)
- Forgejo release notes — [17.0.5.md](https://codeberg.org/forgejo/forgejo/src/branch/forgejo/release-notes-published/17.0.5.md) · [15.0.15.md](https://codeberg.org/forgejo/forgejo/src/branch/forgejo/release-notes-published/15.0.15.md)
- Forgejo releases — [forgejo.org/releases](https://forgejo.org/releases/) (v17.0.5 stable until 2027-01-28 · v15.0.15 LTS until 2027-07-15 · 16.x discontinued)
- Forgejo Actions administrator guide — [Enabling/Disabling](https://forgejo.org/docs/latest/admin/actions/) ("As of Forgejo v1.21, Actions is enabled by default")
- Codeberg (Mastodon) — [statement, 2026-12-22 19:02 UTC](https://social.anoxinon.de/@Codeberg/117831508891479730)
- Forgejo (FLOSS.social) — [warning, 2026-12-22 19:26 UTC](https://floss.social/@forgejo/117831604053194879)
- CCB Belgium — [Warning: Critical Vulnerability in Forgejo Exploited in the Wild, Patch Immediately!](https://ccb.belgium.be/advisories/warning-critical-vulnerability-forgejo-exploited-wild-patch-immediately) (2026-12-24)
- Analysis and coverage — Corgea, [Forgejo Actions flaw exploited on Codeberg](https://corgea.com/research/forgejo-actions-pull-request-target-base-ref-cve-2026-159194-december-2026) · HOL, [Forgejo Actions Unpatched Exploit Hits Codeberg Repo](https://hol.org/blog/forgejo-actions-unpatched-exploit) · Ostorlab, [Forgejo Actions Flaw Exposes Secrets](https://blog.ostorlab.co/forgejo-actions-flaw-secrets-cve-2026-159194.html) · Rescana, [Forgejo Pull Request Base Branch Flaw](https://www.rescana.com/post/forgejo-cve-2026-159194-pull-request-target-actions-secret-theft-upgrade-now) · Patronum, [Exploited Forgejo flaw exposes Actions secrets](https://patronum.si/blog/forgejo-pull-request-secrets-exposure-exploited) · ExploitPulse, [CVE-2026-159194 (VulnCheck KEV, not in CISA KEV)](https://exploitpulse.com/cve/CVE-2026-159194) · CyberSIXT, [Forgejo Actions flaw CVE-2026-159194 exploited, fix released](https://cybersixt.com/originals/forgejo-actions-vulnerability) · Radixical, [Forgejo releases its security fix and says Actions can go back on](https://radixical.com/forgejo-actions-unpatched-flaw-december-2026) · SecurityOnline, [Forgejo Zero-Day CVE-2026-159194 Exploited in the Wild](https://securityonline.info/forgejo-zero-day-cve-2026-159194-exploited/)
