# GitHub `gh secure` & Secret Scanning for Actions Workflow Logs (GA, 2026-12-08)

[한국어](README.md) | [English](README_en.md)

Two GitHub Security announcements shipped on the same day, 8 Dec 2026: `gh secure`, a CLI extension that turns on five core repository security settings in one pass, and general availability of **secret scanning for GitHub Actions workflow logs**, which reads a workflow's logs after the run finishes.

- `gh secure` is free and usable on any **public repository where you have admin access**. It changes repository settings only, never your source code.
- Workflow log scanning is available to **GitHub Enterprise Cloud customers with GitHub Secret Protection or GitHub Advanced Security**. It is **off by default** and only scans runs that complete after you enable it.
- Neither one removes or rotates a credential. They raise alerts. A leaked value still has to be revoked and reissued by you.

Verified 2026-12-10 (KST). Primary sources: GitHub Blog (2026-12-08), GitHub Changelog (2026-12-08), and the `GitHubSecurityLab/gh-secure` README.

---

## 1. `gh secure` — five settings, one command

A free GitHub CLI extension from the GitHub Security Lab (MIT; ★783, 116 forks, latest commit `a04d1c1` as of 2026-12-10). It checks what is already enabled and configures what is missing.

### What it turns on

| Setting | Shortcut | What happens while it is off |
| --- | --- | --- |
| Branch protection | `bp` | Unreviewed pushes land on the default branch — the path used when a backdoor reached PHP's source in 2021 under a `[skip-ci] Fix typo` commit |
| Private vulnerability reporting | `vr` | Reporters cannot find a private channel and file a **public** issue instead |
| Secret scanning + push protection | `ss` | Pushes containing supported tokens land, and history is not scanned |
| Dependabot alerts + security updates | `dep` | A published advisory and available fix can sit next to a vulnerable version in production (the Equifax–Struts pattern) |
| CodeQL code scanning | `cs` | Nothing checks pull requests or the default branch for injection, XSS and similar patterns |

Per the README, secret scanning with push protection covers **300+ token types from more than 180 providers**.

### Install and run

```bash
gh extension install GitHubSecurityLab/gh-secure

gh secure status                 # report only, changes nothing
gh secure --yes --dry-run        # preview, changes nothing
gh secure --yes                  # all five, no prompts
gh secure bp ss cs -y            # selected features only
gh secure --repo owner/repo code-scanning
```

| Flag | Meaning |
| --- | --- |
| `-r`, `--repo <owner/repo>` | Target repository (default: current repository) |
| `-y`, `--yes` | Enable selected features without prompting |
| `-n`, `--dry-run` | Simulate without applying |
| `-v`, `--version` / `-h`, `--help` | Version / help |

### Conditions and limits

- Needs **admin or maintain permission on a public repository**. For organization repositories a 403 usually means you need `gh auth refresh -s admin:org`.
- If the repository already has **active rulesets**, it **warns and asks** before enabling legacy branch protection, so rules do not overlap. Expect that prompt in automated runs.
- **Source code is untouched.** CodeQL starts analyzing, and Dependabot starts opening dependency PRs. Branch protection can break release scripts or bots that push straight to the default branch — review those workflows first.
- It does **not** create the `SECURITY.md` file from GitHub's six-setting list. That one is on you.
- CodeQL supports a fixed set of languages, and availability on private repositories depends on your plan.
- **Already-leaked secrets are not removed.** Deleting them from the latest commit leaves them in history: revoke and reissue.

---

## 2. Secret scanning for Actions workflow logs — GA 2026-12-08

Existing Actions masking only hides secrets it already knows about. This feature reads the logs after a run completes and flags **supported provider patterns** that stayed visible.

### How it works

1. When a workflow run **completes**, its logs are scanned.
2. Matching supported patterns create secret scanning alerts in the repository.
3. Filter the alert list by `location:actions-logs` to find them.
4. **Alerts do not remove the value from the logs.** Rotate the credential and check other runs of the same workflow.

### Limits that matter in practice

| Limit | Detail |
| --- | --- |
| Plan | **GitHub Enterprise Cloud with GitHub Secret Protection or GitHub Advanced Security** only. Free secret scanning on public repositories does **not** include it |
| Enablement | Enterprise settings `Policies > Advanced Security` → "Secret scanning for Actions workflow logs" → All repositories: Enabled. **Off by default**; applies only to repositories with secret scanning enabled |
| Scope | **Only runs that complete after you enable it.** Existing logs are not scanned |
| Patterns | Supported provider patterns only. **Generic patterns, custom patterns, and AI-detected secrets are excluded** |
| Cap | In private and internal repositories, up to **10 alerts per secret type per workflow** (closed alerts count). Public repositories have no such cap |

### What existing masking already covers (everyone, any plan)

Actions masks these before storing logs, so they do not create alerts:

| Provider | Already masked (examples) |
| --- | --- |
| GitHub | 40-character classic PATs, 93-character fine-grained PATs |
| Azure | Identifiable Storage and Cosmos DB keys |
| npm | `npm_` tokens with a 36-character suffix |
| NuGet | `oy2` API keys |

Secrets passed to the job, `GITHUB_TOKEN`, and `add-mask` values are masked too. Values masking does not know — a token pulled from an API response, a key baked into a build artifact — stay in the log.

---

## 3. They do not replace each other

| | `gh secure` | Actions log scanning |
| --- | --- | --- |
| Covers | Repository settings | Workflow run logs |
| Detection point | From the moment settings are on | **After** a run completes |
| Blind spots | Runtime values, already-leaked history | Committed code, past logs, generic/custom patterns |
| Cost | Free on public repositories | Enterprise Cloud + SP/GHAS |
| Default | Off | Off |
| Automatic action | Changes settings only | Creates alerts only |

Committed secrets are covered by secret scanning and push protection; secrets that were never committed but printed in a log are covered by workflow log scanning. Both assume a human rotates the credential.

---

## 4. Checklist

1. **Start with state**: `gh secure status` — changes nothing.
2. **Agree before applying**: run `gh secure --yes --dry-run`, then confirm with whoever owns organization policy. The default mode does change settings.
3. **Check branch protection collisions**: find release scripts or bots pushing directly to the default branch first.
4. **Find log alerts**: filter secret scanning alerts by `location:actions-logs`. Enterprise customers should confirm the policy is actually enabled.
5. **Handle exposures**: revoke and rotate the credential, then check other runs of the same workflow.
6. **Mask runtime tokens**: hide values masking does not know with `::add-mask::` before printing.
7. **`SECURITY.md` and `permissions:`** are not handled by `gh secure`. Add them yourself and keep workflow permissions minimal.

```yaml
# Masking a runtime token in a workflow
- run: |
    TOKEN=$(curl -s "$API" | jq -r .token)
    echo "::add-mask::$TOKEN"
```

---

## 5. Read-only check script

`check_gh_secure_readiness.sh` — GET/status lookups only. It never changes settings or code and never prints token values.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-gh-secure-actions-log-scanning-2026-12/check_gh_secure_readiness.sh
bash check_gh_secure_readiness.sh --self-test      # 5 logic cases
bash check_gh_secure_readiness.sh --repo owner/repo
bash check_gh_secure_readiness.sh --dir .          # scan .github/workflows
```

It checks: `gh` install and login, whether `gh-secure` is installed, `gh secure status` output when available, secret scanning / push protection / Dependabot security updates, private vulnerability reporting, branch protection, ruleset count, and inside `.github/workflows`: lines that print `secrets.*`, `set -x`, `::add-mask::` usage, and `permissions:` blocks.

Exit codes: `0` all clear, `1` items to fix, `2` items that could not be verified.

**Not verified**: we found no public API that reports the "Actions workflow log scanning" policy state per repository (`[unverified]`). Check it in enterprise settings.

---

## References

- GitHub Blog, "Secure your repository in two minutes with gh secure" (2026-12-08, Xavier René-Corail) — https://blog.github.com/security/secure-your-repository-in-two-minutes-gh-secure/
- GitHub Changelog, "Secret scanning for GitHub Actions workflow logs is generally available" (2026-12-08) — https://blog.github.com/changelog/2026-12-08-secret-scanning-alerts-for-github-actions-workflow-logs/
- `GitHubSecurityLab/gh-secure` README, flags, feature names (MIT) — https://github.com/GitHubSecurityLab/gh-secure
- Help Net Security, "GitHub repository security gaps close in one pass with gh secure" (2026-12-09)
- Kyberkit, "gh secure: GitHub turns on repo protections in one command" (2026-12-09) — secondary write-up, including the warning that branch protection can break automation
- Azeem Hassni, "GitHub secret scanning now checks your Actions workflow logs" (2026-12-09) — secondary note that the preview began in November

Plans, pricing, and feature scope can change. Re-check the primary documents above before applying.
