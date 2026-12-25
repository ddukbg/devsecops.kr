# Holiday open-source CI-bot and PyPI supply-chain compromises — Eclipse Adoptium (Temurin JDK) · pymilvus 3.0.6 · adalflow 1.1.5–1.1.13 · Frappe & cBioPortal (2026-12-22–25)

[한국어](README.md) | [English](README_en.md)

Over the 24–25 December 2026 holiday, automation (CI) bot accounts and publishing access of several open-source projects were abused in quick succession. Two **Eclipse Adoptium** bot accounts pushed 61 commits across 11 repositories, printing CI secrets as **decimal byte lists that GitHub Actions log masking does not hide**, then used the leaked marketplace signing key to **re-sign a Temurin 17.0.21.1+2 Linux x64 marketplace listing whose download link pointed to `93ymtz.dnslog.cn` for 4 minutes 10 seconds**. **pymilvus 3.0.6** was on PyPI for about 30 minutes (12-22), and **adalflow 1.1.5–1.1.13** (12-24–25) ran a credential stealer on import and installed persistence (`.pth`, crontab, systemd, PAM). **Frappe** had a helper script pushed to `develop` print its release-bot token as hex into a public log; **cBioPortal** uploaded 20 CI secrets as a build artifact from a temporary branch.

> One-line summary: **Whoever controls a bot account inherits repository write, release and signing rights. Log masking does not cover encodings (decimal/hex), and without reviewers on release environments a single GitHub Release publishes to PyPI. Check lockfiles (pymilvus 3.0.6, adalflow 1.1.5–1.1.13, adalflow-runtime/common), `.pth` persistence and Temurin downloads from 12-24, and rotate every credential that was reachable.**

No project has confirmed that the four incidents share one actor. Everything below is limited to facts that agree across project notices, GitHub advisories and independent analyses (StepSecurity, SafeDep, JFrog, Upwind); unknowns are marked as such.

## At a glance

| Item | Detail |
| --- | --- |
| Window | 2026-12-22 07:06 UTC – 12-25 09:10 UTC |
| ① Eclipse Adoptium (Temurin JDK) | Bots `eclipse-temurin-bot` and `adoptium-bot` pushed 61 commits (incl. reverts) to 11 repos on 12-24 12:49–16:03 UTC, printing CI secrets as decimal numbers. `TEMURIN_RSA_PRIVATE` (marketplace listing key), Artifactory, Docker Hub, Jenkins, Slack, Codecov, three bot tokens, Orka etc. targeted. At 14:47 UTC a workflow pushed to `api.adoptium.net` `production` logged in to Azure via OIDC (Contributor; Key Vault and Kubernetes denied). At **15:26:50 UTC** `adoptium-bot` self-merged `marketplace-data` PR #336 (`04da77a`): the Temurin **17.0.21.1+2 Linux x64** `link` changed to `http://93ymtz.dnslog.cn/probe957-cc47de5a0092/...`, re-signed with the valid key; checksum unchanged. Reverted **15:31:00 UTC (4 min 10 s)**. At 19:10 UTC Adoptium rotated secrets and took the API offline. **12-25 09:10 UTC: API back online, no evidence of tampering with Temurin release binaries, investigation continues.** No CVE |
| ② pymilvus 3.0.6 (`GHSA-3qrm-jmpj-x547`) | 12-22 07:06:37 UTC `sre-ci-robot` pushed directly to `master` (163 lines in `pymilvus/__init__.py`); 07:24:24 UTC trusted publishing uploaded 3.0.6 to PyPI (plus `3.1.0rc122` on TestPyPI); removed 07:50–07:59 UTC (**≈30 min**). On import it tried to collect env + `/proc/1/environ`, shell history, `~/.aws`, `~/.kube`, `~/.vault-token`, git credentials and **AI-tool auth files (Claude, Codex, OpenAI, Gemini CLI, opencode, openclaw)** and POST gzip JSON to `http://131.162.125.176:8080/collect`. **As published, a code bug stopped it before sending anything** (Upwind, JFrog, Milvus). ~3.33M monthly downloads (pypistats, 12-26). Clean: 3.0.5; security release: 3.0.7 |
| ③ adalflow 1.1.5–1.1.13 (`GHSA-6vh8-p8w5-5x5q`) | Nine versions uploaded directly to PyPI from 21:48 UTC 12-24 (1.1.5–1.1.9 in 33 min; 1.1.10 cleanup; 1.1.11–1.1.12 nine minutes later; 1.1.13). Payload carriers: `adalflow-runtime` (all versions) and `adalflow-common`. On import, loaders (`_bootstrap.py`, `_compat.py`) fetch a ~800-line second stage: env, cloud, Git, **SSH keys**, **browser passwords/cookies**, wallets, Discord tokens. **Persistence**: `_adlrt.py` + `zzzz_adlrt.pth` in site-packages, crontab `# adalflow` (:00 and :47), as root `/usr/lib/adl`, systemd `dbus-session-helper`, `/etc/cron.d/dbus-session-helper`, PAM `adl/hook.sh`. PyPI removed all three packages ~00:00 UTC 12-25. Last clean: 1.1.4. No CVE |
| ④ Frappe · cBioPortal | **Frappe**: 12-23 a contributor account pushed `b4fdd6c` to `develop`, adding two lines to `.github/helper/update_pot_file.sh` (env as hex via `od`; `gh auth status` with `ghs_`→`ZZZZ`) and manually ran the workflow. `frappe-release-bot` token (contents + PR write) hit the public log, revoked when the job ended (~1 min); **no sign of use**; lines removed in PR #49959 (12-24 04:41 UTC). **cBioPortal**: 12-22–23 multiple write-access accounts; a temporary-branch workflow (ran without approval) uploaded **20 secrets** (Maven Central, npm, Docker, Kubernetes, Argo CD, Slack, Sonar, GENIE token, test DB passwords) as a build artifact; two runs in `cbioportal-mcp`; use and rotation **unconfirmed**; accounts removed (issue #12692) |
| Unconfirmed | How bot/account credentials were taken · whether the four incidents share an actor · actual data-exfiltration counts · whether Adoptium's Jenkins `sign_temurin_gpg` or the release GPG key were reached · the "authorized pentest" claim in Adoptium commit messages · cBioPortal secret use/rotation |
| Check script | Read-only `check_holiday_supply_chain.sh` (`--self-test` **38/38**, `--json`, `--quiet`, exit 0/1/2, no network, no Python import) |
| DM keyword | `HOLIDAYCI` |

## Timeline (UTC)

| Time | Event |
| --- | --- |
| 12-22 07:02 | `sre-ci-robot` opens PR #4035 (`probe-inject`) on pymilvus, then closes it |
| 12-22 07:06:37 | Direct push to `master` (`89eb3cd`) with the 163-line stealer |
| 12-22 07:07 / 07:24 | TestPyPI `3.1.0rc122`; tag `v3.0.6` + Release → trusted publishing → **PyPI 3.0.6** |
| 12-22 07:25:43 | Revert commit (78 s later); PyPI not touched |
| 12-22 07:50–07:59 | PyPI removes 3.0.6; 09:17Z credentials rotated, publisher approval required |
| 12-22–23 | cBioPortal temporary-branch workflow uploads 20 secrets as artifact |
| 12-23 | Frappe `develop` push + manual run → `frappe-release-bot` token in log |
| 12-24 12:49–16:03 | Adoptium: 61 commits, 11 repos, decimal-encoded secret dumps, Artifactory probe uploads |
| 12-24 14:47 | `api.adoptium.net` `production` workflow logs in to Azure (Contributor) |
| 12-24 15:08 | Docker Hub `adoptopenjdkuser` pushes `adoptopenjdk/centos7_build_image:probe654-test` (same digest as `latest`) |
| 12-24 15:26:50 | `marketplace-data` PR #336 self-merged (`04da77a`) — Temurin 17 link changed, re-signed |
| 12-24 15:31:00 | Reverted — 4 min 10 s |
| 12-24 19:10 | Adoptium statement: secrets rotated, API offline, verifying builds/releases |
| 12-24 21:48–23:36 | adalflow 1.1.5–1.1.13 uploaded |
| 12-25 ~00:00 | PyPI removes `adalflow`, `adalflow-runtime`, `adalflow-common` |
| 12-25 09:10 | Adoptium: API restored; no evidence of tampering with release binaries; investigation continues |

## Root cause

**Analogy**: if someone steals the keys of the night-shift security robot (the CI bot), they can jot the vault combination down the wall (the public log) as numbers. Staff can lock up for the holiday, but the bot keeps touching repos, packages and signing keys.

1. **Bot accounts hold release and signing rights.** Adoptium bots committed across 11 repos and self-merged PR #336; pymilvus's `sre-ci-robot` pushed straight to `master`; Frappe/cBioPortal used write-access accounts.
2. **Secrets were readable from any branch, and log masking does not cover encodings.** Most workflows ran on push to their own new branch. GitHub masks the stored value and some known encodings; decimal (`<NAME>_ORDS=`) or hex (`od` in Frappe) prints pass through.
3. **No reviewers on release environments.** pymilvus's `pypi` environment had no protection, so a GitHub Release was enough to publish; adalflow's publisher came back nine minutes after a cleanup with a new technique.

## What to do

- **Lockfiles/images**: pin `pymilvus==3.0.5` (or 3.0.7), `adalflow==1.1.4`; treat `adalflow-runtime`/`adalflow-common` as malicious at any version; rebuild images/venvs and purge internal mirrors, since `langchain-milvus`/`milvus-haystack` ranges can pull 3.0.6.
- **Persistence** (stop Python/pip first): `zzzz_adlrt.pth`, `_adlrt.py`, `~/.cache/.adl`, crontab `# adalflow`, and as root `/usr/lib/adl`, `dbus-session-helper` service/cron, PAM `adl/hook.sh`.
- **Temurin**: verify `OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz` (SHA-256 + GPG `3B04 D753 C905 0D9A 5D34 3F39 843C 48A5 65F8 F04B`); hold apt upgrades from `packages.adoptium.net` (deb packages are not individually signed); set `verify-signature: true` on `actions/setup-java@v6`; pin legacy `adoptopenjdk/*` digests; block `*.dnslog.cn`.
- **Rotate** every credential the host/runner could reach from a clean machine, including AI CLI/provider keys, and log out of browser sessions.
- **CI hardening**: environment-scoped publishing secrets with required reviewers, no direct pushes or self-merges for bots, short-lived GitHub App tokens, treat CI config repos as production code, alert on new workflows on non-default branches, review helper scripts like workflows.

## Check script — `check_holiday_supply_chain.sh`

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/107_holiday_ci_pypi_supply_chain_dec2026/check_holiday_supply_chain.sh
bash check_holiday_supply_chain.sh --self-test
bash check_holiday_supply_chain.sh --scan . --root / --json
```

| ID | Severity | What it checks |
| --- | --- | --- |
| `PY-PYMILVUS-306` | HIGH | pymilvus 3.0.6 in requirements/lockfiles/pyproject/Dockerfile/METADATA (`!=3.0.6` excluded) |
| `PY-ADALFLOW-BAD` | HIGH | adalflow 1.1.5–1.1.13 (1.1.4, 1.1.14+ not flagged) |
| `PY-ADALFLOW-COMPANION` | HIGH | `adalflow-runtime` / `adalflow-common` referenced |
| `PY-PYMILVUS-IP` | HIGH | `131.162.125.176` marker in `pymilvus/__init__.py` |
| `PY-ADALFLOW-LOADER` | HIGH | `adalflow/utils/_bootstrap.py` or `_compat.py` |
| `PERSIST-PTH` | HIGH | `zzzz_adlrt.pth`, `_adlrt.py` |
| `PERSIST-CACHE` | HIGH | `~/.cache/.adl` |
| `PERSIST-CRON` | HIGH | `adalflow` entry in cron files |
| `PERSIST-SYSTEMD` | HIGH | `dbus-session-helper` service/cron, `/usr/lib/adl`, `libpam-runtime/.adl` |
| `PERSIST-PAM` | HIGH | `adl/hook.sh` in `/etc/pam.d/*` |
| `TEMURIN-DNSLOG` | WARN | `93ymtz.dnslog.cn` / `probe957-cc47de5a0092` in scanned files/caches |
| `TEMURIN-APT-REPO` | WARN | Adoptium apt repository configured |
| `GH-SETUPJAVA-NOVERIFY` | WARN | `actions/setup-java` + temurin without `verify-signature: true` |
| `TEMURIN-17-CACHE` | INFO | local cache trace of `17.0.21.1` |

Exit codes: `0` none, `1` HIGH/WARN, `2` bad option/path. The script reads files only; it does not inspect running processes, remote registries, container layers or git history.

## Sources

- StepSecurity — Adoptium CI Incident (2026-12-24) https://www.stepsecurity.io/blog/adoptium-ci-compromise-bot-accounts-release-secrets-azure-temurin
- SafeDep — Eclipse Temurin JDK Metadata Signing Key and Infrastructure Secrets Leaked (2026-12-24) https://safedep.io/blog/adoptium-ci-secrets
- The Hacker News (2026-12-25) https://thehackernews.com/2026/12/leaked-adoptium-key-used-to-sign.html
- adoptium/infrastructure#4634 · adoptium/marketplace-data@04da77a · Rescana · ForeThreat
- GHSA-3qrm-jmpj-x547 · milvus-io/pymilvus#4037 · PyMilvus 3.0.7 release notes · Milvus blog · JFrog · Endor Labs
- GHSA-6vh8-p8w5-5x5q · SylphAI-Inc/AdalFlow#532/#533 · StepSecurity · Ostorlab
- SafeDep — CI Secrets Exposed at Frappe and cBioPortal (2026-12-24) https://safedep.io/blog/frappe-cbioportal-ci-secrets · 0-Day Chronicles · frappe/frappe#49959
- pypistats — pymilvus https://pypistats.org/packages/pymilvus
