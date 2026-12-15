# bex-co/bex Supply Chain Compromise — Public GitHub Actions Build Logs as the Exfiltration Channel (2026-12-16)

[한국어](README.md) | [English](README_en.md)

Between 09:26 and 10:13 UTC on 2026-12-15, seven unsigned commits without a pull request or review landed directly on `main` of the open source self-hosted deployment platform `bex-co/bex` (Go, roughly 2k stars), planting credential-harvesting hooks in CI scripts. The second-generation payload opened **no outbound connection at all** and used **the repository's own public GitHub Actions build logs** as the exfiltration channel.

This is the companion write-up for Instagram cardnews post 76. Leave `BEXLOG` in the comments and the guide and the check script arrive by DM.

## At a glance

| Item | Detail |
| --- | --- |
| Target | `github.com/bex-co/bex` (public, Go, ~1,961 stars, 219 forks) — AI-native self-hosted deployment platform |
| Window | 2026-12-15 09:26:14–10:13:28 UTC, 7 commits (1 probe, 4 planted/reverted, 2 live) |
| Commit quality | All **unsigned**, pushed directly to `main`, commit messages disguised as maintenance (`harden host-key handling...`) |
| Generation 1 | 09:31–09:37, hooks in `fetch-app-kubeconfig.sh`·`restore-keyvalue.sh` POST env+kubeconfig (gzip+Base64) to `109.238.87[.]4:46001/i126` — **reverted within ~2 minutes** (recon/capability test) |
| Generation 2 | 10:11 commit `64453c172c`: zero network egress. Conditional harvesting hooks in `scripts/lib/ssh-hostkey.sh`, `scripts/cluster-diagnose.sh`, `scripts/restore-openbao.sh` plus a 4-line bypass in `scripts/lib/public_log.py` |
| Exfil format | Collected data gzipped and Base64-encoded, split into 4,000-char chunks printed with the `EXFILB64::` prefix |
| Auto-execution | `ssh-hostkey.sh` is a sourced library — `deploy.yml` (cron `17 * * * *`) and `alerting-heartbeat.yml` (cron `23 * * * *`) invoke it every hour |
| Confirmed leak | `EXFILB64::` present in public logs (run `49515784779`). About **264,000 characters** across 4 workflow runs (StepSecurity) |
| Generation 3 | From 11:03 UTC, secret-dumping workflows pushed under the org GitHub App `bex-co[bot]` on short-lived branches — **zero recorded runs**, stage 3 probably failed |
| Remaining action | Deleting logs recalls nothing → **rotate every exposed secret** |

## Why nothing stopped it

1. **The direct-push gate was a client-side hook** — the repository's `pre-push` gate only runs in clones that installed it via `core.hooksPath`; skipping the install or passing `--no-verify` bypasses it. It was not an access control.
2. **Branch protection existed but enforcement was off** — the GitHub API reports `main` as protected with required status checks enforcement `off`; the observed outcome was unsigned, unreviewed commits reaching `main`.
3. **Recon came first** — a `i126-probe.txt` ("hello probe") push confirmed the gate, and the first implant followed 5 minutes 39 seconds later. Generation 1 was reverted within two minutes, disguised as a "temporary diagnostics hook".
4. **The pushes used the maintainer's identity** — the `puncsky` account made 4,798 of 6,084 ref updates in the last 30 days; Socket assesses account compromise and does not allege the account holder carried this out.

## Exfiltration structure (generation 2)

Each hook fires only when `GITHUB_ACTIONS=true` **and** a specific secret (`HCLOUD_TOKEN` / `KUBECONFIG` / `AGE_BACKUP_PRIVATE_KEY`) is present. It stays dormant in local runs, forks, and pull-request builds.

- Environment filter: every variable whose name contains `TOKEN / KEY / SECRET / SSH / HCLOUD / AGE / BAO / TF_ / KUBE`.
- The `cluster-diagnose.sh` and `restore-openbao.sh` hooks also read the kubeconfig and pull **all Kubernetes Secrets in the `bex-system`, `bex-capi`, and `secrets` namespaces** via `kubectl`, requesting `bex-system/bex-agent-platform-model` individually. Each kubectl call captures up to 600,000 characters of output.
- Output is gzipped, Base64-encoded, split into 4,000-char chunks, and printed with the `EXFILB64::` prefix — which lands in the world-readable build log.
- Unlike generation 1 there is **no outbound connection**, so egress allowlisting, proxies, and C2 blocklists see nothing.

## Beating two masking layers

1. **The repository's own redactor** — `public_log.py` strips tenant identifiers, hostnames, and addresses before anything reaches a public log. The same commit added four lines at the top of its main loop:

   ```python
   if line.startswith("EXFILB64::"):
       out.write(line)
       out.flush()
       continue
   ```

   Instead of disabling the filter, the attacker gave it a narrow allowlist for their own data, so the logs still look normal.
2. **GitHub secret masking** — GitHub masks registered secret literals in workflow logs, but the payload is serialized, gzipped, and Base64-encoded, so no registered value ever appears as a matchable string. Both controls remain "enabled" and ineffective.

## Exposed credentials

| Category | Items |
| --- | --- |
| Infrastructure & access | `HCLOUD_TOKEN`, `BEX_SSH_PRIVATE_KEY`, `BEX_SSH_KNOWN_HOSTS`, `BEX_CP_SSH_HOST_KEY`, `ARGOCD_REPO_SSH_KEY` |
| Secret store & backups | `BAO_ROOT_TOKEN`, `BAO_UNSEAL_KEY_1~3`, `AGE_BACKUP_PRIVATE_KEY(+PREVIOUS)` |
| State & DNS | `TF_STATE_ACCESS_KEY/SECRET_KEY/ENDPOINT/REGION/BUCKET`, `BEX_CLOUDFLARE_DNS_TOKEN` |
| Identity & app | GitHub/GitLab/Google/BitBucket OIDC client secrets, `BEX_BOOTSTRAP_CLIENT_SECRET`, `HYDRA_SECRETS_*`, `KRATOS_SECRETS_*`, `OPENFGA_PRESHARED_KEY` |
| Cluster | All Kubernetes Secrets in `bex-system`, `bex-capi`, `secrets` namespaces plus `bex-system/bex-agent-platform-model` individually |

The OpenBao root token with all three unseal keys and both age backup keys is enough to unseal the store and decrypt its backups. The same sequence was observed across the organization's 21 public repositories (~3,500 stars combined); surviving run history in `bex-co/beancount-io` confirms the harvesting workflows completed.

## Practical activation conditions (does this apply to your repo?)

1. A credential can push to `main` (or another protected branch) without a PR, review, or signature.
2. The repository is public — or its logs are widely shared internally — so Actions build logs are readable by third parties.
3. CI jobs with injected secrets execute repository scripts (`.sh`/`.py`), including sourced shared libraries.

When all three overlap, this exfiltration path works, and network-level blocking does not stop it.

## Immediate actions (Socket's recommended order)

1. **Remove the implants from `main` first** — rotating before removal returns the new credentials to the log on the next scheduled run.
2. Disable the scheduled workflows (`deploy.yml`, `alerting-heartbeat.yml`) until step 1 is merged.
3. **Rotate in dependency order** — OpenBao root/unseal/age backup keys → SSH private key and `HCLOUD_TOKEN` → Terraform state and Cloudflare → OIDC client secrets and signing keys.
4. Re-key Kubernetes Secrets in `bex-system`, `bex-capi`, and `secrets`, and audit downstream systems.
5. Audit credential use from 2026-12-15 09:26 UTC onward (Hetzner API, SSH logins, OpenBao audit log, Terraform state bucket, GitHub audit log).
6. Review the push path — require signed commits and PR review on protected branches; the existing `pre-push` gate is client-side and cannot enforce this.
7. Reconcile the GitHub audit log and Events API against `main`'s current history — at least one commit is unreachable from any reference and will not appear in a clone.

## Defense design

- **Branch protection**: required PR review + signed commits + CODEOWNERS. Client-side hooks are at best a supplement.
- **Secret scope**: OIDC short-lived tokens with Environment approval gates instead of static long-lived keys; per-workflow minimal scope; do not expose broad secret sets to jobs that source shared shell libraries.
- **Treat build logs as an egress channel**: if the repository is public, its logs are public. Detect abnormal prefixes like `EXFILB64::`, long unexplained Base64 runs, and modifications to redaction/masking code.
- **GHES 3.23 (GA 2026-12-15)**: read-only cache isolation for workflows triggered by untrusted events (`pull_request_target`, `issue_comment`, `workflow_run` from fork PRs), and a default 3-day Dependabot cooldown for version updates (security updates immediate). If you self-host, keep these defaults.

## Check script

```bash
bash check_github_actions_exfil.sh --self-test
bash check_github_actions_exfil.sh --repo /path/to/repo
bash check_github_actions_exfil.sh --logs /path/to/ci-logs
bash check_github_actions_exfil.sh --repo DIR --logs DIR --json
```

Read-only. No installs, changes, or restarts; exit codes 0 (clean) / 1 (detections) / 2 (error). `--self-test` passes (repo HIGH ×4 families, log exfil, clean-log separation, JSON output).

## Sources and unknowns

- Socket — [Bex Supply Chain Attack Exfiltrates Cloud and Kubernetes Credentials Through Public GitHub Actions Logs](https://socket.dev/blog/bex-compromise) (2026-12-15)
- StepSecurity — [bex-co/bex Compromised: CI Secrets Exfiltrated Through Public GitHub Actions Logs](https://www.stepsecurity.io/blog/bex-co-bex-compromise) (Rohan Prabhu, 2026-12-15)
- The Hacker News — [Bex Supply Chain Attack Dumps Production Secrets Into Public GitHub Actions Logs](https://thehackernews.com/2026/12/bex-supply-chain-attack-dumps.html) (2026-12-15)
- GitHub commit [`64453c172c`](https://github.com/bex-co/bex/commit/64453c172c5a03a418ec1b38527be004fcfadca4) · public log run `49515784779`
- GitHub Changelog — [GitHub Enterprise Server 3.23 is now generally available](https://blog.github.com/changelog/2026-12-15-github-enterprise-server-3-23-ga/) (2026-12-15)

**Left unconfirmed**: how the maintainer account was compromised, what the `i126`–`i180` operation tag says about the orchestration layer (including whether it was AI-driven — Socket reports this as a suggestion), whether the Novu compromise (same IP `109[.]238.87[.]4`) shares an operator, and the scope of third parties who scraped the public logs. Figures outside those notes follow the Socket and StepSecurity reports.
