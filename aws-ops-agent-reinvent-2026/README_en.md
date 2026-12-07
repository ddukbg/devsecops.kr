# AWS Ops Agent (formerly DevOps Agent) — re:Invent 2026 Expansion, Security & Cost Guardrails

> Verified: 2026-12-07 KST | Category: AWS re:Invent 2026 Cloud · DevOps · AI SRE | DM Keyword: `OPSAGENT`

## 1. Plain-Language Analogy

Think of **AWS Ops Agent** as a 24/7 AI on-call SRE who walks into the data center at 3 AM before a human wakes up—checking the security cameras (logs), floor plans (topology), and utility bills (FinOps), then leaving a root-cause report and draft remediation plan on your desk.

Still, handing that on-call assistant a master key (`AdministratorAccess`) or letting every minor sensor blip dispatch a paid emergency crew (`$0.0083/agent-second`) invites both security risk and unexpected bills.

## 2. What Changed at AWS re:Invent 2026 (2026-12-02)

- **Rebranding & Backward Compatibility**: `AWS DevOps Agent` (GA since 2026-03-31) evolved into **`AWS Ops Agent`** on December 2, 2026. Existing Agent Spaces, integrations, APIs, AWS CLI commands, SDKs, IAM actions (`aidevops:*`), and managed policies remain unchanged. Legacy `Release testing` was removed on December 2, 2026 and replaced by `Code Change Risk Analysis` + `automatic verification testing`.
- **Code Change Risk Analysis (GA)**: Validates PRs/code changes against live production topology, IAM/resource policies, and CloudWatch alarms before deployment. Configurable per branch via `.aws-code-review.yaml` (Static analysis vs Verification testing with AWS KMS CMK support). **Free through February 2, 2027.**
- **Agent Space Constellations (GA, commercial `aws` partition)**: A lead Agent Space acts as an incident commander and coordinates cross-team, cross-account member Agent Spaces in real time while preserving team IAM boundaries. Not available in AWS GovCloud (US).
- **Domain Specialists**:
  - *Networking Specialist (Preview)*: Automated reasoning for cross-account/region connectivity & firewalls (10 regions including Tokyo; **Seoul `ap-northeast-2` not included**).
  - *FinOps Specialist (Preview)*: Org-wide cost anomaly and rightsizing analysis (**`us-east-1` only**).
  - *AI Workload Operations*: Skills built from 30,000+ real AWS Support cases for Bedrock, AgentCore, and SageMaker.
  - *Well-Architected Optimization*: Infrastructure and IaC (Terraform/CDK/CFN) assessments across all commercial Regions.
- **Directed Mitigation Plans**: Executes remediation steps one stage at a time inside chat with mandatory human approval before each stage. **Disabled by default** as a prompt-injection safeguard; approved steps execute under the operator's elevated role.

## 3. Pricing & Two Practical Cost Traps

| Capability | Pay-As-You-Go Rate | Notes |
| --- | --- | --- |
| Investigations / Evaluations / On-demand SRE | `$0.0083 / agent-second` (`~$29.88/hr`) | `$0` when idle |
| Code Change Risk Analysis (Static) | Free until 2027-02-02, then `$0.0036/sec` | `~$12.96/hr` |
| Code Change Risk Analysis (Verification Testing) | Free until 2027-02-02, then `$0.0042/sec` | `~$15.12/hr` |

1. **Fast Agent Enabled by Default**: Introduced on 2026-11-26, Fast Agent runs in parallel with the main investigation to show a preliminary root cause—and its runtime **counts toward billed investigation time**. Disable it under Agent Space → `Configuration` if unwanted.
2. **Alert Storm Webhooks**: Wire only P1/P2 critical alarms into automatic investigation triggers and monitor Service `DevOpsAgent` usage types in Cost Explorer + AWS Budgets.

## 4. Read-Only Readiness Audit Script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-ops-agent-reinvent-2026/check_aws_ops_agent_readiness.sh
bash check_aws_ops_agent_readiness.sh --region ap-northeast-2
```

## 5. Sources

- https://aws.amazon.com/about-aws/whats-new/2026/12/aws-ops-agent-adds-domain-expertise/
- https://aws.amazon.com/about-aws/whats-new/2026/12/aws-ops-agent-constellations/
- https://aws.amazon.com/about-aws/whats-new/2026/12/ops-agent-code-change-analysis/
- https://docs.aws.amazon.com/devopsagent/latest/userguide/whats-new.html
- https://aws.amazon.com/ops-agent/pricing/
- https://dev.classmethod.jp/en/articles/aws-devops-agent-cost-check/
