# GitHub Dependabot Alerts Auto-Pause on Inactive Repositories (Effective 2026-12-08)

> Verified as of: **2026-12-06 (KST)**  
> Primary Source: [GitHub Changelog — Dependabot alerts will pause on inactive repositories (2026-11-10)](https://github.blog/changelog/2026-11-10-dependabot-alerts-will-pause-on-inactive-repositories)

---

## 0. Everyday Analogy

Imagine living in your house every single day, yet the alarm company turns off your fire detector simply because you haven't renovated a wall in 12 months.

In production cloud environments, the most stable microservices and shared Terraform/Helm repositories often go a full year without a single code commit while still serving live traffic. Starting **December 8, 2026**, GitHub automatically pauses Dependabot alerts on those dormant repositories unless exempted.

---

## 1. What Is Changing

- **Effective Date**: `2026-12-08`
- **Behavior**: GitHub turns off Dependabot alerts on most repositories with **no qualifying activity in the past year**.
- **Existing Alerts**: Existing alerts are **archived, not deleted**. Pushing to the repository or re-enabling alerts in repository settings restores archived alerts and resets the 1-year clock.

---

## 2. What Counts as Activity (and What Doesn't)

| Status | Event | Resets 1-Year Clock? |
| --- | --- | :---: |
| **Counts** | Pushing to any branch or tag | **Yes** |
| **Counts** | Creating the repository | **Yes** |
| **Counts** | Turning on Dependabot alerts | **Yes** |
| **Does NOT count** | Scheduled / triggered **GitHub Actions** builds & deployments | **No** |
| **Does NOT count** | Opening or commenting on Issues / Pull Requests | **No** |
| **Does NOT count** | Reading / cloning repository code | **No** |

---

## 3. Scope, Exemptions & Cloud Impact

- **In Scope**: All plans on `github.com` and **GitHub Enterprise Cloud (GHEC)** (including Data Residency; archived alerts remain in the enterprise's region).
- **Out of Scope / Exempt**:
  - **GitHub Enterprise Server (GHES)**
  - Repositories covered by an **enforced security configuration** that enables Dependabot alerts
  - Repositories in enterprises whose Dependabot alerts policy prevents repo admins from toggling alerts
- **Cloud / DevOps Risk**: Production EKS/ECS/Lambda workloads built from rarely updated repositories or shared IaC modules can silently lose CVE visibility, creating false-clean security dashboards.

---

## 4. Read-Only Audit Script & Remediation

Run the read-only script [`check_dependabot_inactive.sh`](./check_dependabot_inactive.sh) (uses `GET` requests only) to audit your organization before December 8:

```bash
chmod +x check_dependabot_inactive.sh
./check_dependabot_inactive.sh <YOUR_ORG_NAME>
```

### Recommended Mitigation
- **Organizations / Enterprises**: Apply an **Enforced Security Configuration** with `dependabot_alerts: "enabled"` across all production and shared infrastructure repositories.
- **Individual / Small Teams**: Audit repos with `pushed_at` older than 365 days, schedule periodic dependency hygiene pushes, or re-enable alerts in repository settings.

---

## 5. References

1. [GitHub Changelog (2026-11-10): Dependabot alerts will pause on inactive repositories](https://github.blog/changelog/2026-11-10-dependabot-alerts-will-pause-on-inactive-repositories)
2. [GitHub REST API Documentation: Vulnerability Alerts & Code Security Configurations](https://docs.github.com/en/rest)
