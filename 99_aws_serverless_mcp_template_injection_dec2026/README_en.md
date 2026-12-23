# AWS Serverless MCP Server web app deployment tool template injection — CVE-2026-155803 / GHSA-55vw-9v3p-3p7g (as of 2026-12-24)

[한국어](README.md) | [English](README_en.md)

**AWS Serverless MCP Server** is an open-source Model Context Protocol (MCP) server that AI coding agents (Cursor, VS Code, Kiro, Cline, and others) use to build and deploy serverless applications on AWS. Its **web application deployment tool (`deploy_webapp`) wrote deployment request values into the generated SAM template without neutralizing them** — disclosed on 2026-12-21 as `CVE-2026-155803` / `GHSA-55vw-9v3p-3p7g`.

> In one line: **text the AI coding agent reads from outside content becomes a deployment request value, and a local MCP server started with `--allow-write` can create resources such as IAM roles in your AWS account — or change the CloudFront Function serving your site.**

## At a glance

| Item | Detail |
| --- | --- |
| **CVE / GHSA / AWS Bulletin** | `CVE-2026-155803` · `GHSA-55vw-9v3p-3p7g` · AWS Security Bulletin `2026-237-AWS` (2026-12-21 11:30 AM PST, Important) |
| **Package** | `awslabs.aws-serverless-mcp-server` (pip, Apache-2.0, Python >= 3.10) |
| **Affected / patched** | **`< 0.2.5`** → **`0.2.5`** (PyPI, 2026-12-21 09:35 UTC) |
| **Weaknesses** | `CWE-94` (improper control of code generation) · `CWE-1336` (improper neutralization of special elements used in a template engine) |
| **CVSS** | CVSS 4.0 **8.4 High** (`AV:L/AC:L/AT:N/PR:N/UI:A/VC:H/VI:H/VA:H/SC:N/SI:N/SA:N`) · CVSS 3.1 **7.8 High** (`AV:L/AC:L/PR:N/UI:R/S:U/C:H/I:H/A:H`) — CNA Amazon |
| **Trigger** | ① run the local server **with `--allow-write`** (the README's recommended install example enables it) ② the agent processes attacker-controlled external content (PR, issue, document, repository) and calls the web app deployment tool |
| **Impact** | **Create resources, including IAM roles, in the user's AWS account**; **change the CloudFront Function** that serves the deployed website |
| **Deployment model** | Runs locally with the user's own AWS credentials · **no hosted or remote mode** |
| **After patching** | **Upgrading does not change resources already deployed** — review CloudFormation stacks deployed with `deploy_webapp` for unexpected resources, particularly IAM roles |
| **Workaround** | Start without **`--allow-write`** → disables the web app deployment tool and other account-mutating tools |
| **Exploitation / PoC / KEV** | As of 2026-12-24: no in-the-wild exploitation or AWS-published PoC confirmed · not in CISA KEV (2026.12.23, 1,867 entries) · CISA-ADP SSVC `Exploitation none` · `Automatable no` · `Technical Impact total` |
| **Check script** | Read-only `check_aws_mcp_config.sh` (`--self-test` **39/39**, `--json`, exit 0/1/2) |
| **Primary sources** | GitHub Advisory `https://github.com/awslabs/mcp/security/advisories/GHSA-55vw-9v3p-3p7g` · AWS Bulletin `https://aws.amazon.com/security/security-bulletins/2026-237-aws/` · NVD `https://nvd.nist.gov/vuln/detail/CVE-2026-155803` · CVE.org `https://www.cve.org/CVERecord?id=CVE-2026-155803` |

## 1. What happened

### 1.1 Timeline

| Date (UTC/PT) | Event |
| --- | --- |
| **2026-12-15** | Fix PR `awslabs/mcp#5320` "fix(aws-serverless-mcp-server): validate deploy_webapp template values" opened |
| **2026-12-16 15:22 UTC** | PR #5320 merged (`9ea99636`) — validation and quoting of `deploy_webapp` template values |
| **2026-12-16 16:53 UTC** | A third-party auto-generated analysis issue (`vulnerability-spoiler-alert#54`) published a patch-diff-based write-up with an example payload (not an AWS-published PoC) |
| **2026-12-18** | CVE reserved (`CVE-2026-155803`) |
| **2026-12-21 09:35 UTC** | PyPI `awslabs.aws-serverless-mcp-server 0.2.5` released (0.2.4 was 2026-11-30) |
| **2026-12-21 11:30 AM PST** | AWS Security Bulletin `2026-237-AWS` published (Important) |
| **2026-12-21** | GitHub Advisory `GHSA-55vw-9v3p-3p7g` published · CVE.org record (CNA Amazon) · NVD published |
| **2026-12-22** | CISA-ADP Vulnrichment SSVC updated · NVD last modified (Awaiting Enrichment) |

### 1.2 What the advisory says (quotes)

- GHSA Summary: “An issue exists where, under certain circumstances, **the web application deployment tool in AWS Serverless MCP Server writes deployment request values into the generated deployment template without neutralizing them.**”
- GHSA Impact: “This issue might allow an actor who controls content the agent processes to **create resources, including IAM roles, in the user's AWS account** via crafted deployment request values. The actor might also be able to **change the CloudFront Function that serves the deployed website.** This affects **servers started with write access enabled, as in the README's recommended configuration.** The server should run locally with the user's own AWS credentials and has no hosted or remote mode.”
- Patches: “This issue has been addressed in awslabs.aws-serverless-mcp-server version **0.2.5**. … **Upgrading does not change resources that were already deployed.** We recommend reviewing **CloudFormation stacks deployed with the web application deployment tool** for unexpected resources, particularly IAM roles.”
- Workarounds: “If you cannot upgrade immediately, **start AWS Serverless MCP Server without the `--allow-write` option.** This disables the web application deployment tool, along with the server's other tools that make changes to your AWS account.”
- Acknowledgement: Asish Agarwalla (coordinated vulnerability disclosure).

## 2. Root cause — request values written straight into the template

`deploy_webapp` renders request values into Jinja2 templates (`backend.j2`, `frontend.j2`, `fullstack.j2`) and `samconfig.toml` to produce a SAM/CloudFormation template. Per the PR #5320 description, before the fix those values were written into the generated files as-is, without validation or quoting.

| Step | What happens |
| --- | --- |
| ① Raw interpolation | `deploy_webapp` renders `stage`, `built_artifacts_path`, `startup_script`, `runtime`, environment variable values, `region`, `stack_name` and others into the template |
| ② Jinja2 autoescape does not apply to `.j2` | The renderer used `select_autoescape(['html', 'xml'])`, which “doesn't apply to `.j2` templates” (PR #5320) |
| ③ A newline changes the YAML structure | A newline, quote or colon in a value can break out of its YAML scalar and inject additional resources (e.g. an IAM role) under `StageName:`; the quoted `stack_name = "…"` in `samconfig.toml` can be broken the same way |
| ④ Deployed with the user's credentials | SAM deploys the template with the caller's credentials and `CAPABILITY_IAM`, so injected resources are created |

### What changed in 0.2.5 (PR #5320, merged 2026-12-16)

- `models.py`: allowlist patterns for `runtime`, `stage`, `framework`, `region`, environment variable names, and frontend fields (`index_document`, `error_document`, `custom_domain`, `certificate_arn`); control characters rejected in `built_artifacts_path`, `startup_script`, `entry_point`; environment variable names already set by the templates (`PORT`, `AWS_LAMBDA_EXEC_WRAPPER`, and `TABLE_NAME` when a database is configured) rejected.
- `backend.j2`, `fullstack.j2`: `CodeUri`, `Handler`, and environment variable values rendered with **`| tojson`**.
- `renderer.py`: replaces `select_autoescape(['html','xml'])` with a **`finalize` hook rejecting non-printable characters**.
- `deploy_service.py`: `samconfig.toml` values written as quoted JSON (= TOML basic) strings.
- Tests: added `tests/test_template_rendering.py` (PR: 519 passed).

## 3. Who is exposed — conditions and exceptions

| Area | Affected | Not affected · note |
| --- | --- | --- |
| **Run option** | Started with `--allow-write` | **Default read-only** → the web app deployment tool and other mutating tools are disabled |
| **Version** | `awslabs.aws-serverless-mcp-server < 0.2.5` | `0.2.5` or later (patched) |
| **Deployment model** | Local server · the user's own AWS credentials | **No hosted or remote mode** (“has no hosted or remote mode”) |
| **Install docs** | The AWS README install example carries `--allow-write` and `--allow-sensitive-data-access` in `args` | Following the README install example satisfies the exposure condition |
| **Trigger** | Agent processes attacker-controlled external content (PR, issue, document, repository) and calls `deploy_webapp` | CVSS 4.0 `UI:A` (active user interaction) · `AV:L` (local) · `PR:N` |
| **Other tools with same rights** | `sam_deploy`, `configure_domain`, `update_frontend`, `sam_init`, `sam_build` etc. are also enabled by `--allow-write` | Workaround is removing `--allow-write` (disables all these tools) |

- With `--allow-write`, the server enables all account-mutating tools: `sam_init`, `sam_build`, `sam_local_invoke`, `sam_deploy`, `deploy_webapp`, `configure_domain`, `update_frontend`, `esm_guidance`, `esm_optimize`, `esm_kafka_troubleshoot` (per README).
- The server README's own security guidance says “Read-Only Mode by Default … Only explicitly enable write access when necessary”, “Disable auto-approve”, “Use separate roles for read-only and write operations” — note the gap between the install example and the security guidance.

## 4. Upgrade trap and impact

- **Upgrading stops new deployments from being affected.** Already-deployed CloudFormation stacks, IAM roles and CloudFront Functions are not changed automatically (GHSA / AWS Bulletin Patches: “Upgrading does not change resources that were already deployed”).
- AWS recommends reviewing **CloudFormation stacks deployed with `deploy_webapp` for unexpected resources, particularly IAM roles**.
- Possible affected resources: resources in the user's AWS account (e.g. IAM roles) and the CloudFront Function serving the deployed website.
- Workaround: run without `--allow-write` until you upgrade. This disables the web app deployment tool and the server's other account-mutating tools.

### Commands to inspect existing stacks and functions (read-only)

```bash
# 1) Completed stacks
aws cloudformation list-stacks \
  --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE

# 2) Resource types and logical IDs in a stack — AWS::IAM::Role, AWS::CloudFront::Function, etc.
aws cloudformation list-stack-resources \
  --stack-name <stack> --output table

# 3) CloudFront Functions
aws cloudfront list-functions

# 4) Optional: recent CreateRole calls in CloudTrail
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=EventName,AttributeValue=CreateRole \
  --max-results 20
```

- Find stack names and regions in your deployment records and CloudTrail. `deploy_webapp` uses `project_name` as the stack name.
- If you find an unexpected IAM role (especially with broad policies such as `AdministratorAccess`), unfamiliar Lambda functions or a CloudFront Function, rotate access keys and remove the resource first.

## 5. 3-minute check and fix

| Step | Action | Where / command |
| --- | --- | --- |
| ① Check MCP config | Look for `aws-serverless-mcp-server` and `--allow-write` in your MCP configuration | `~/.cursor/mcp.json`, `.vscode/mcp.json`, `~/.kiro/settings/mcp.json`, `~/.aws/amazonq/mcp.json`, `claude_desktop_config.json`, `.mcp.json`, etc. |
| ② Upgrade or drop the option | Upgrade to `0.2.5`+ or remove `--allow-write` from `args` for now | `pip install -U awslabs.aws-serverless-mcp-server>=0.2.5` · `uvx awslabs.aws-serverless-mcp-server@0.2.5 --help` |
| ③ Inspect existing stacks | Check IAM roles and CloudFront Functions in stacks created by `deploy_webapp` | AWS CLI commands in section 4 |
| ④ Scope credentials | Dedicated least-privilege IAM role for the MCP server; separate read and write roles; a separate account/profile for write work where possible | README “Role scoping recommendations” |
| ⑤ Turn off auto-approve | Empty `autoApprove` so each tool call needs user confirmation | `autoApprove` array in the config |
| ⑥ Audit | Use CloudTrail to review API calls and resource tags created by the server | CloudTrail event history |

```bash
# Find the server and the option in MCP configs
grep -rn "aws-serverless-mcp-server" ~/.cursor ~/.kiro ~/.aws/amazonq .vscode 2>/dev/null
grep -rn -- "--allow-write" ~/.cursor ~/.kiro ~/.aws/amazonq .vscode 2>/dev/null

# Installed version (uv cache / pip)
ls ~/.cache/uv 2>/dev/null | head
python3 -m pip show awslabs.aws-serverless-mcp-server 2>/dev/null | grep -E "^(Name|Version):"
```

## 6. Check script — `check_aws_mcp_config.sh`

Reads local MCP configuration files, pip/uvx caches and dependency lock files **read-only**. It executes, modifies and transmits nothing and makes no AWS API calls.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/99_aws_serverless_mcp_template_injection_dec2026/check_aws_mcp_config.sh
bash check_aws_mcp_config.sh --self-test
bash check_aws_mcp_config.sh
bash check_aws_mcp_config.sh --dir ./my-project --dir ~/.cursor --cache ~/.cache/uv --json
```

- Exit codes: `0` no WARN (INFO only) · `1` WARN found · `2` usage/execution error
- WARN checks:
  - `mcp_allow_write` — MCP config has `aws-serverless-mcp-server` + `--allow-write`
  - `mcp_auto_approve` — same config has a non-empty `autoApprove`
  - `config_version_below` — version pinned in config `args` is `< 0.2.5`
  - `installed_below_patched` — pip/uvx cache `dist-info` version is `< 0.2.5`
  - `pin_below_patched` — pinned version in `requirements*.txt`, `pyproject.toml`, `uv.lock`, etc. is `< 0.2.5`
- INFO: `mcp_read_only`, `config_version_ok`, `uses_latest_tag`, `installed_patched`, `scan.files`
- Options: `--dir PATH` (repeatable) · `--cache PATH` (repeatable) · `--home PATH` · `--json` · `--quiet` · `--self-test`
- Self-test: `--self-test` **39/39** passed (version comparison, config name matching, dist-info version parsing, exposed/safe home end-to-end, JSON/text output, exit codes)

## 7. Confirmed vs unconfirmed

**Confirmed (viewed directly on 2026-12-24 KST)**
- GitHub Advisory `GHSA-55vw-9v3p-3p7g` (2026-12-21): `awslabs.aws-serverless-mcp-server (pip)` affected `< 0.2.5`, patched `0.2.5`, CVSS 4.0 **8.4 High**, CWE-94 / CWE-1336. Summary, Impact, Patches, Workarounds read in full.
- AWS Security Bulletin `2026-237-AWS` (2026-12-21 11:30 AM PST, Important): same text, “affects servers started with the `--allow-write` option, which the README's recommended configuration enables”.
- NVD `CVE-2026-155803` (published 2026-12-21, Awaiting Enrichment): CVSS 4.0 8.4 · CVSS 3.1 7.8 (CNA AMZN), CWE-94 / CWE-1336, no NVD assessment yet.
- CVE.org: CNA Amazon, published 2026-12-21; CISA-ADP SSVC (2026-12-22) `Exploitation none` · `Automatable no` · `Technical Impact total`.
- PyPI: `0.2.5` released 2026-12-21 09:35 UTC (0.2.4 was 2026-11-30).
- `awslabs/mcp` PR `#5320`: opened 2026-12-15, merged 2026-12-16 (`9ea99636`). `deploy_webapp` renders values into `backend.j2`/`frontend.j2`/`fullstack.j2` and `samconfig.toml`; before the patch values were written as-is and line breaks could change the template structure.
- `awslabs/mcp` README (checked 2026-12-24): install JSON `args` include `"awslabs.aws-serverless-mcp-server@latest"`, `"--allow-write"`, `"--allow-sensitive-data-access"`. `deploy_webapp` is enabled by `--allow-write`.
- CISA KEV catalog 2026.12.23 (1,867 entries): `CVE-2026-155803` not listed.
- Third-party public analysis: `GangGreenTemperTatum/vulnerability-spoiler-alert#54` (2026-12-16) analyzes the patch commit and posts an example YAML-injection payload (e.g. a newline plus IAM role block in `stage`). **It is not an AWS-published PoC, and no actual exploitation is confirmed.**

**Unconfirmed**
- In-the-wild exploitation, campaigns, victim organizations.
- Any AWS-published PoC or exploit tool.
- The exact fields and payloads used in a real attack (not published by AWS/GHSA; only PR #5320 and third-party analysis exist).
- CISA KEV listing (not listed as of 2026-12-24).
- Patch status of forks and derivative code in the supply chain.

## 8. Sources (viewed directly, 2026-12-24 KST)

- GitHub Advisory `GHSA-55vw-9v3p-3p7g` — `https://github.com/awslabs/mcp/security/advisories/GHSA-55vw-9v3p-3p7g` (published 2026-12-21)
- AWS Security Bulletin `2026-237-AWS` — `https://aws.amazon.com/security/security-bulletins/2026-237-aws/` (Publication Date 12/21/2026 11:30 AM PST, Content Type Important)
- NVD `CVE-2026-155803` — `https://nvd.nist.gov/vuln/detail/CVE-2026-155803` (published 2026-12-21, last modified 2026-12-22)
- CVE.org `CVE-2026-155803` — `https://www.cve.org/CVERecord?id=CVE-2026-155803` (CNA Amazon, 2026-12-21)
- Red Hat Bugzilla `#2604498` — `https://bugzilla.redhat.com/show_bug.cgi?id=2604498` (filed 2026-12-21)
- PyPI `awslabs.aws-serverless-mcp-server 0.2.5` — `https://pypi.org/project/awslabs.aws-serverless-mcp-server/0.2.5/`
- `awslabs/mcp` PR `#5320` — `https://github.com/awslabs/mcp/pull/5320` · README — `https://github.com/awslabs/mcp/blob/main/src/aws-serverless-mcp-server/README.md`
- CISA KEV catalog — `https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json` (2026.12.23)
- Third-party analysis issue — `https://github.com/GangGreenTemperTatum/vulnerability-spoiler-alert/issues/54` (2026-12-16, auto-generated)

## 9. Copyright and disclaimer

- Screenshots quote public advisories and documentation pages for review and summary purposes; copyright remains with each publisher.
- Compiled from public sources as of 2026-12-24. Vendor notices and figures may change.
- Patch, account and operational decisions should follow your organization's security policy and approval process.

## 10. Card news assets (Post 99)

- 7 slides (1080×1350): `slides/slide_01_cover.mp4` (6.5 s Ken Burns, silent) · `slide_02_root_cause.png` · `slide_03_attack_flow.mp4` (12 s code animation, silent) · `slide_04_conditions.png` · `slide_05_upgrade_trap.png` · `slide_06_check_fix.png` · `slide_07_follow_dm.png`
- Threads cover `slides/threads_cover.png` · `caption.txt` (Instagram caption) · `threads.txt` (3-thread copy + live links)
- DM keyword: `AWSMCP`
