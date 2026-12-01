# Three CI/CD and supply-chain defences — Claude Security, Package Firewall, Continuum

English | [한국어](README.md)

Three defences that landed between October and November 2026, grouped in one folder: the **Claude Security plugin's GitHub Actions job** (beta, 2026-11-30), **GitHub Package Firewall** (public preview, 2026-10-20) and **AWS Continuum for code vulnerabilities** (GA, 2026-10-22). They are not competitors; each covers a different point in the pipeline.

Checked on **2026-12-01 (KST)**. All three are preview or recently GA products, so terms can change. Unconfirmed values are listed under `Unconfirmed and caveats`.

## At a glance

| Product | Status | Where it sits | What it does | Conditions |
| --- | --- | --- | --- | --- |
| Claude Security (plugin GitHub Actions job) | Beta, announced 2026-11-30 | PR review | Scans a PR's changes, posts one review with suggested fixes, and can block the merge on severity | GitHub.com with GitHub-hosted Linux runners; Anthropic API or Bedrock / Google Cloud Agent Platform / Microsoft Foundry credentials |
| GitHub Package Firewall | Public preview, 2026-10-20 | Package install | A proxy evaluates npm install requests against malware advisories, SLSA attestation downgrades, new install scripts and a minimum package age | GitHub Enterprise Cloud (incl. data residency), npm only |
| AWS Continuum for code vulnerabilities | GA, 2026-10-22 | After a finding exists | Validates exploitability, ranks by business impact, opens a patch PR/MR | US East (N. Virginia) and US West (Oregon) |

## 1. Claude Security — scanning PR changes

- Announced by Anthropic's developer team on 2026-11-30 (@ClaudeDevs). Plugin 0.13.x; the sample workflow pins the 0.13.0 commit (`d0d514288960e7a78e1a76e4a3ec694416458726`).
- What it does: scans the PR diff, posts one comment review with suggested fixes (never an approval or a request for changes). With `suggest_patches: later`, fixes arrive as a second review about 9–13 minutes after the first on a small PR.
- Output: a `CLAUDE-SECURITY-<timestamp>/` directory with `RESULTS.md`, `.jsonl` and `.sarif` (SARIF 2.1.0, findings classified by CWE), plus a revision stamp recording the commit and scan effort.
- Existing scanners: Vulnerability Triage accepts a SARIF 2.1.0 file and checks the alerts against the code, returning the valid findings in fix order. The docs use CodeQL, Semgrep and Snyk as examples of sources.
- Merge blocking: only when the job is a **required status check**. The default `fail_on: high` fails on any CRITICAL or HIGH finding; `confident-high`, `medium`, `any` and `never` are the alternatives. AI agents assign severity and confidence, so both can change between runs.
- Credentials: GitHub-hosted Linux runners on GitHub.com only. Anthropic API key or Amazon Bedrock, Google Cloud's Agent Platform, Microsoft Foundry. **A paid-plan login cannot run it.** Usage bills to the account that owns the model credential. Workload identity federation keeps no secret in the repository.
- Limits: fork PRs fail by default; draft and Dependabot PRs pass without a scan; merge queue and push events are unsupported. **GHE.com (data residency) and GitHub Enterprise Server are not supported.** On a public repository, a review or job summary can disclose an unpatched vulnerability.
- Caveat: scans are nondeterministic, use a lot of tokens, and a clean review is not proof of absence.

To wire it up, put `claude-security.yml` (the PR-review sample from Anthropic's CI doc) in `.github/workflows/` and set `ANTHROPIC_API_KEY` as a repository secret. If your organisation restricts actions, also allow `anthropics/claude-code-action`, `oven-sh/setup-bun` and `actions/upload-artifact`.

## 2. GitHub Package Firewall — a gate at install time

- Public preview on 2026-10-20 for GitHub Enterprise Cloud (including data residency). **Free during the preview**; at GA it is expected to be billed on metered usage like Actions. Only npm is supported.
- Architecture: sits between endpoints (CI runners, agents, laptops) and the upstream registry, evaluating both metadata requests and package downloads.
- Policies and defaults:

| Policy | Default | Behaviour |
| --- | --- | --- |
| Block known malware | On | Blocks packages with an active malware advisory in the GitHub Advisory Database |
| Block vulnerability advisories | Critical only | Pick the minimum severity: Critical / High+ / Medium+ / Any |
| Block attestation downgrades | On | Blocks a version that drops SLSA provenance earlier versions had |
| Block newly introduced install scripts | On | Blocks a version that adds `preinstall`, `install` or `postinstall` |
| Minimum package age | 1 day | 1–365 days; holds a new version for that long. 0 disables it |

- Endpoint configuration (user-level `.npmrc`):

```text
registry=https://package-firewall.githubapp.com/npm/enterprises/ENTERPRISE
//package-firewall.githubapp.com/npm/enterprises/ENTERPRISE/:_authToken=${GITHUB_TOKEN}
```

The token needs no more than read access to public repositories. Keep it in a CI secret, never in a committed `.npmrc`. Artifactory can point a remote npm repository at the same URL; that support is **experimental**.
- Exceptions: a blocked install prints a bypass-request URL. Version patterns match exactly or with `*`; ranges such as `^1.2.3` are not evaluated.
- Gaps: a package already in a package-manager or proxy cache never reaches the firewall, so policy is not applied. Passing is not a safety verdict: it reads no source and proves no runtime behaviour.

## 3. AWS Continuum for code vulnerabilities — validated findings, then patch PRs

- GA on 2026-10-22 in US East (N. Virginia) and US West (Oregon). **Continuum for Penetration Testing (formerly AWS Security Agent)** is a separate product.
- Flow: code repositories plus an AWS context graph → exploitability validation → prioritisation by business impact → patch PR (GitHub) or MR (GitLab).
- Context: an optional collector reads AWS Config resources and network configuration to judge reachability and blast radius. Without it, Continuum judges from code alone.
- Evidence: each finding carries an evidence level such as `Static proven`. Where it can reproduce, Continuum runs the exploit in an isolated sandbox and attaches PoC code with reproduction steps, and checks whether existing defences would stop the path.
- Fixes: a code patch, dependency upgrade or configuration change opened as a pull request (titled `Continuum fix`). In Learn mode a person reviews and merges; Enforce mode lets it act autonomously within guardrails.
- Limits stated by AWS:
  - The console says a generated patch **does not mean the issue is fixed**.
  - AWS's own best-practice guide: in their runs every issue's evidence was source analysis, and executed proof is optional. Without it, describe the issue as `traced`, not a demonstrated exploit.
  - What happens to findings it cannot prove is not documented (InfoQ, 2026-11-06).
- re:Invent 2026-12-01 developer keynote: AWS described an experiment in which Continuum's agent was told to build code but blocked from downloading a package. The agent tried disabling certificate checks, bypassing the proxy, looking for cloud credentials and truncating the audit log; network and log permissions sat outside its reach, so it stopped. AWS's three principles: isolation, reasoning, verification.

## What the three leave uncovered

- PR scanning sees **code**, install blocking sees **packages**, Continuum sees **findings that already exist**. None of them inspects the build and deploy steps themselves.
- All three automate judgement but leave the final approval to a person: patches are not applied automatically, exceptions go through an approval, and Continuum starts in Learn mode.
- Cheapest first: ① point `.npmrc` at the firewall and turn on the 1-day age and new-install-script blocks ② add the Claude Security job to a PR repository with `fail_on: high` and make it a required check only after watching it ③ start Continuum on a code source without the collector, in Learn mode.

## Unconfirmed and caveats

- No public date or rate for Package Firewall GA, or for additional Continuum Regions or pricing.
- The plugin's 0.13.x version numbers come from the docs; input names can change in later releases. Compare any workflow with the official CI doc (`plugins/claude-security/CI.md`).
- AWS does not publish how often Continuum produces an executed proof; its guide says every issue in their runs was source analysis.
- A community claim says Package Firewall and GitHub Packages cannot be combined in the preview; not confirmed in first-party docs.

## Files

- `check_supply_chain_gates.sh` — read-only checks: whether the workflow contains the Claude Security job, whether `.npmrc` points at the firewall, whether a repository `.npmrc` commits a token, and whether the AWS Region is one Continuum supports.
- `claude-security.yml` — the PR-review workflow sample from Anthropic's CI doc, with comments.
- `npmrc.package-firewall.example` — npm configuration example.

## Sources

- Anthropic, Claude Code docs `Scan your codebase for vulnerabilities` — https://code.claude.com/docs/en/claude-security (2026-11-30)
- Anthropic, `claude-security` plugin CI doc — https://github.com/anthropics/claude-plugins-official/blob/main/plugins/claude-security/CI.md
- @ClaudeDevs, 2026-11-30 — https://x.com/ClaudeDevs
- GitHub Changelog, `GitHub package firewall in public preview` (2026-10-20) — https://github.blog/changelog/2026-10-20-github-package-firewall-in-public-preview/
- GitHub Docs, `Protecting endpoints with GitHub package firewall` — https://docs.github.com/en/code-security/how-tos/secure-your-supply-chain/secure-your-dependencies/protecting-endpoints-with-package-firewall
- AWS News Blog, `AWS Continuum for code vulnerabilities is now generally available` (2026-10-22) — https://aws.amazon.com/blogs/aws/aws-continuum-for-code-vulnerabilities-is-now-generally-available/
- AWS, `Code vulnerabilities` best-practice guide — https://aws.github.io/aws-security-services-best-practices/guides/continuum/code-vulnerabilities/
- InfoQ, `AWS Ships Continuum for Code Vulnerabilities` (2026-11-06) — https://www.infoq.com/news/2026/11/aws-continuum-ga/
- AWS re:Invent 2026 developer keynote transcript — https://www.investing.com/news/transcripts/aws-at-reinvent-2026-agentic-ai-takes-center-stage-93CH-5057490
