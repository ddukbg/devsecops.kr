# AWS re:Invent 2026 — four agent infrastructure and security launches

[한국어](README.md) | [English](README_en.md)

Notes on four agent-governance announcements from AWS re:Invent 2026 (2026-12-01~02), written for people who have to operate agents rather than demo them. Verified 2026-12-03. Status (preview/GA), regions and prices are as announced and can change. Contract and purchasing decisions follow your organization's policy.

DM keyword: `GREENLIGHT`

## At a glance

| Service | Status | What it does | Operational limit |
| --- | --- | --- | --- |
| AWS Greenlight | Preview, 7 Regions | Turns natural-language rules into deterministic rules and checks every tool call outside the agent harness (Strands Box or AgentCore Gateway) | Only calls that pass through the enforcement engine are covered. Cumulative or split-request limits must be written into the rules |
| IAM for Agents · EKS workload identity | Preview | A verifiable SPIFFE identity per agent or workload, short-lived JWT and X.509 credentials, CloudTrail attribution | On EKS, no additional charge in all commercial Regions except Middle East (Bahrain) and (UAE) |
| Amazon Bedrock Gateway | Gated preview (request enrollment) | Per-user, per-group and per-IAM-role dollar budgets, blocked before the model call, per-request logs to S3 | Select customers; enrollment is required |
| Amazon Ergo | GA (Bedrock, Hugging Face) | 1.1T-parameter MoE with 55B active per token, 1M context, 400+ output tok/s, $1 input / $3 output per 1M tokens | Custom `Amazon Ergo Open-Weights License`. A model-as-a-service business above $20M annual revenue needs a separate agreement |

## Why these arrived together

Agents inherited the roles and keys of the people who built them, so three things were missing at once.

- **Identity**: when several agents share one IAM role, CloudTrail records the role and not which agent ran the call.
- **Enforcement**: a guardrail that lives in the prompt or the agent's code can be skipped by the model. Tests only cover cases someone thought to write.
- **Cost boundary**: without a per-caller limit, one loop can produce a bill. Alerts arrive after the spend.

The design answer is to move control outside the agent. An issuer attests identity (IAM for Agents), the budget is cut in front of the model (Bedrock Gateway), and a sandbox decides on each call before it runs (Greenlight). Ergo lowers the per-token cost of the model itself.

## AWS Greenlight

- **Where the check happens**: approved policies deploy to `Strands Box` (an open-source agent sandbox that enforces Dogwood policies from `policy.dw`) or to `Amazon Bedrock AgentCore Gateway`. Both sit outside the agent harness, so the agent cannot read or change the rules. A call that breaks a rule is blocked before it runs.
- **Rule drafting**: an LLM drafts rules from procedures, security standards, AWS Context graphs and prior traces; automated reasoning then checks the combinations with mathematical logic and flags conflicts or access paths you did not approve before you accept them.
- **Default posture**: a new agent starts deny-by-default, with only the tools, data and network destinations you approve.
- **Developer entry points**: a Kiro power and plugins for Claude Code and Codex. Prompting "govern my agent" starts rule suggestions.
- **Regions (7)**: `us-east-1`, `us-east-2`, `us-west-2`, `eu-central-1`, `eu-west-1`, `eu-north-1`, `ap-southeast-2`.
- **Limits**
  - Policies apply to calls that go through the enforcement engine (Strands Box or AgentCore Gateway). Actions leaving by another path need separate controls.
  - Rules are evaluated per call, so a rule such as "approve up to $200 per request" passes two $150 requests. Write the cumulative condition into the rule.
  - Without a deployment target you can still draft and check policies against a tool schema and export them, but that mode does not read live traffic.
  - It is a preview; multi-agent support and deeper AWS Context integration are announced, not shipped.

## IAM for Agents · EKS workload identity

- Each agent or workload (a non-human caller) gets a verifiable identity on top of its IAM role. **The role defines what it can do; the identity shows who made the request.**
- Identities are SPIFFE-compliant and issued only after the service running the workload proves what it is. Short-lived JWT and X.509 credentials renew automatically, and setup is once per account or organization, scaling to millions of agents and workloads.
- Identities can be referenced in IAM policies and audited in CloudTrail, which removes the "only the role name survives" problem.
- On EKS you enable it through Pod Identity (console, CLI, API or CloudFormation). **Available at no additional charge in all commercial Regions except Middle East (Bahrain) and Middle East (UAE)**, and it also works with AgentCore Runtime and AgentCore Gateway.
- Shipped alongside: `AWS IAM Credential Broker` (preview, credentials for external services) and `Enterprise-Managed Authorization for AWS Sign-In` (simpler access to the AWS MCP Server).

## Amazon Bedrock Gateway · smart routing

- Connect your identity provider (Okta, Microsoft Entra ID) or IAM, point applications and coding tools at the gateway, and keep using the Anthropic and OpenAI SDKs.
- Requests are tied to a person or application; model access is scoped per user and group; **daily, weekly or monthly dollar limits** are enforced before the request reaches a model, retries stay inside the budget, and every change is logged in CloudTrail. Each response reports the remaining budget.
- Every request is recorded in your own S3 bucket with caller, model and cost, with CloudWatch, OpenTelemetry and CloudTrail for observability.
- **Smart routing** sends complex tasks to frontier models and simple ones to cheaper models without routing rules. Early results claim comparable quality at **40–50% lower inference cost** (Monday.com reports 57%). Shadow mode shows the choices and projected savings on live traffic before you switch.
- **Status**: both are in gated preview for select customers; enrollment happens in the console.

## Amazon Ergo

- **Specs**: 1.1T total parameters in a mixture-of-experts transformer, 55B active per token, 1M-token context, 128K maximum output.
- **Price and speed (Bedrock)**: $1 input / $3 output per 1M tokens, $0.03 cached input, **400+ output tok/s** on Trainium3. Turbo mode (Trainium3SR) reaches 2,200 tok/s but is a limited preview with pricing still unannounced.
- **Deployment**: Amazon Bedrock, open weights with SGLang or vLLM, SageMaker AI, and the Claude Code, Codex, OpenCode and Kiro coding tools.
- **Data**: on Bedrock, zero data retention — prompts and outputs are not stored or used for training, on Nitro System infrastructure with zero operator access.
- **License caution**: the `Amazon Ergo Open-Weights License` is not an OSI license. Running, modifying, redistributing and embedding it in commercial products is free of charge, with these conditions:
  - include the license, follow the acceptable use policy, and do not attempt to reconstruct training data;
  - **if you operate a model-as-a-service business and annual revenue exceeds US$20 million, you need a separate written agreement with Amazon** (internal use, research, and powering features of your own product are excluded);
  - if you self-host or fine-tune, safeguarding your runtime data and controls is your responsibility.

## Ten-minute check

1. Does every agent have its own identity? A shared role cannot be separated in CloudTrail.
2. Is there a dollar limit on model calls? It has to sit in front of the call, not after the incident.
3. Do blocking rules live outside the agent harness? A rule inside the prompt can be skipped.

```bash
# Read-only check (AWS CLI v2, changes nothing)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-reinvent-2026-agent-guardrails-iam/check_agent_guardrails.sh
bash check_agent_guardrails.sh                    # baseline checks
bash check_agent_guardrails.sh --cluster my-eks   # include EKS Pod Identity
bash check_agent_guardrails.sh --csv > guardrails.csv
```

`greenlight_rules_example.md` in this folder holds draft natural-language rules for Greenlight. They are requirement statements, not official syntax; validate any real policy in the console before approving it.

## Sources

- aboutamazon.com — *AWS re:Invent 2026: AI innovations, AWS news and launches* (updated 2026-12-02)
- aws.amazon.com/whats-new — *AWS Greenlight (Preview)* and *Amazon Bedrock Gateway and smart routing are now available in gated preview* (2026-12-01)
- aws.amazon.com/greenlight — product page and FAQ (2026-12-01)
- aboutamazon.com — *AWS Greenlight lets organizations trust AI agents with their most complex work* (2026-12-01)
- aws.amazon.com/whats-new — *IAM announces support for agent and workload identity (preview)* and *Amazon EKS announces support for agent and workload identity (Preview)* (2026-12-01)
- aboutamazon.com/amazon-ergo — *Introducing Amazon Ergo* (2026-12-01)
- huggingface.co/Amazon-FMR/Ergo — `LICENSE.md` (Amazon Ergo Open-Weights License, AUP dated 2026-12-01)
