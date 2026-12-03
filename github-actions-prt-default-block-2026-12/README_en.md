# GitHub Actions `pull_request_target` Blocked by Default (2026-12-02)

[한국어](README.md) | [English](README_en.md)

Verified as of: **2026-12-03 (KST)** · Cross-checked sources: GitHub Changelog (2026-12-02 / 2026-11-02), GitHub Docs, GitHub Security Lab, Socket.dev, The Hacker News.

> **Disclaimer**: This guide and audit script are **read-only diagnostic helpers**. Apply Actions event policy changes, workflow refactors, and AWS IAM OIDC adjustments according to your organization's security and change-management policies.

---

## 1. Executive Summary

- **Plain-Language Analogy**: Misusing `pull_request_target` ("Pwn Request") is like a building guard wearing the **CEO's master key (Base Secrets, Write `GITHUB_TOKEN`, AWS OIDC role)** while opening an unverified package from an outside courier (Fork PR) and blindly executing the instructions printed inside.
- **What Changed (Effective 2026-12-02 UTC 13:44)**: GitHub Actions now **blocks `pull_request_target` workflows by default** in affected **public repositories** unless an applicable GitHub Actions event policy explicitly allows them.

| Field | Details |
| --- | --- |
| **Enforcement Date** | **2026-12-02** (postponed from Nov 2 on 2026-11-02; preceded by 2-hour brownouts on Nov 9 & Nov 16 UTC 16:00–18:00) |
| **Affected Scope** | **Public repositories** on GitHub Free, GitHub Team, and GitHub Enterprise Cloud without an explicit event policy |
| **Unaffected Scope** | **Private & Internal repositories**, **GitHub Enterprise Server (GHES)**, and repos with an already-configured applicable event policy |
| **Defense-in-Depth** | 1) `actions/checkout` v7+ (and backports) refuses unsafe fork PR checkouts under `pull_request_target`/`workflow_run` unless `allow-unsafe-pr-checkout: true` is explicitly set<br>2) `pull_request_target` gets **read-only default branch cache** by default to block cache poisoning |
| **PoC & Exploitation** | Public PoCs documented by GitHub Security Lab; actively exploited across numerous OSS/CI supply-chain compromises in 2025–2026 |

---

## 2. Root Cause — `pull_request` vs `pull_request_target`

- `pull_request` runs the workflow from the PR merge commit with a **read-only `GITHUB_TOKEN`** and **no secrets** for fork PRs.
- `pull_request_target` runs from the **base repository's default branch** with access to **base secrets** and a **privileged token**.
- A **Pwn Request** vulnerability occurs when all three conditions align:
  1. Elevated trigger (`pull_request_target`, `workflow_run`, or `issue_comment`)
  2. Explicit checkout/fetch of untrusted fork code (`head.sha`, `head.ref`, `refs/pull/*/merge`, `repository: ...head.repo.full_name`, `git fetch`, `gh pr checkout`, or untrusted fork artifacts)
  3. Execution of any attacker-controlled code or config (`npm install`, `make test`, `pytest`, linters, build scripts) inside `$GITHUB_WORKSPACE`

> **Blind Spot Warning**: The Dec 2 default block does **not** cover private/internal repositories, nor does it block `workflow_run` or `issue_comment` Pwn Request patterns.

---

## 3. AWS & EKS Infrastructure Impact

1. **Security Risk (AWS OIDC Compromise)**: Any `pull_request_target` (or private-repo) workflow using `aws-actions/configure-aws-credentials` (`id-token: write`) that executes fork code exposes **AWS STS temporary credentials**, risking ECR image tampering, S3 data exfiltration, or EKS deployment abuse. Always scope IAM OIDC Trust Policy `sub` claims strictly (e.g., `repo:ORG/REPO:ref:refs/heads/main` or `environment:production`).
2. **Operational Breakage (Public Repos)**: Public OSS, Helm chart, Terraform module, or SDK repos relying on `pull_request_target` for auto-labeling, triage bots, Terraform plan comments, or EKS preview cleanup will see runs **blocked starting 2026-12-02**. Audit **Settings → Actions → Policies → Policy insights** immediately.

---

## 4. Read-Only Audit Script (`check_gha_prt_policy.sh`)

```bash
# Local repository / directory scan (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-actions-prt-default-block-2026-12/check_gha_prt_policy.sh
chmod +x check_gha_prt_policy.sh
./check_gha_prt_policy.sh --dir .

# Organization-wide scan via authenticated gh CLI (read-only)
./check_gha_prt_policy.sh --org YOUR_ORG --csv > gha_prt_audit.csv
```

---

## 5. Remediation Checklist

1. **Check Policy Insights**: Inspect blocked runs under `Settings → Actions → Policies`.
2. **Migrate to `pull_request`**: Replace `pull_request_target` for build/test jobs that do not need write tokens or secrets.
3. **Scoped Event Policies**: For legitimate metadata-only bots (labeling/commenting), confirm zero fork code execution, restrict `permissions:` to least privilege, pin/upgrade `actions/checkout@v7`, and explicitly allow only the specific workflow file using **workflow file targeting**.
4. **Two-Stage Pattern**: Separate untrusted fork builds (`pull_request`) from secret/comment handling (`workflow_run` parsing artifacts strictly as data, never executing them).

---

## 6. Sources

1. GitHub Changelog (2026-12-02): https://github.blog/changelog/2026-12-02-github-actions-will-block-pull-request-target-by-default-in-affected-public-repo/
2. GitHub Changelog (2026-11-02): https://github.blog/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2/
3. GitHub Docs: https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target
4. GitHub Docs: https://docs.github.com/actions/how-tos/administer/control-workflow-execution
