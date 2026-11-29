# GitHub AI security & agent trends, four picks — Claude-BugHunter · PyRIT · OpenSandbox/CubeSandbox · Hody

On the morning of 30 November 2026, the top of GitHub Trending was a security tool. `elementalsouls/Claude-BugHunter` held #1 at 28,350 stars (+1,219 in a day), Microsoft shipped `PyRIT` v1.2.0 the same fortnight, and the agent sandboxes `OpenSandbox` (18,010★) and `CubeSandbox` (13,489★) published releases and benchmarks. Add the young Go debugger `Hody` (v0.2.0) and you have four tools at three different layers. This page sorts them by what they actually protect.

- Verified: 2026-11-30 04:50 KST
- Method: `github.com/trending` (daily) read directly, GitHub API metadata per repository (stars, forks, license, last push), repository READMEs and release notes, the `microsoft/PyRIT` v1.2.0 release body
- **Note**: stars measure attention, not safety or quality. Figures are as of the check time and the projects keep moving. Re-read each repository's `SECURITY.md` and release notes before adopting anything.

## 1. Why these four — a three-layer map

Last year's AI only talked. Today's agent opens a shell, drives a browser, runs `kubectl`, and calls external services with API keys. Once it has hands, three things become necessary.

| Layer | Question | Tools |
| --- | --- | --- |
| Attack validation (red team) | How far can this agent/app be pushed? | Claude-BugHunter, PyRIT |
| Execution isolation (sandbox) | If it errs or is compromised, how far can it reach? | OpenSandbox, CubeSandbox |
| Evidence masking (prompt gate) | What do we show the model at all? | Hody |

This grouping is ours, not a vendor taxonomy, and the layers overlap in practice (sandboxes also inject credentials; red-team bundles also enforce scope).

## 2. Claude-BugHunter — a bug-bounty and external red-team skill bundle

| Item | Value (2026-11-30 04:50 KST) |
| --- | --- |
| Repository | <https://github.com/elementalsouls/Claude-BugHunter> |
| Stars / forks | 28,350★ / 2,935 |
| Today | +1,219★ (GitHub Trending #1) |
| Language / license | Python 90.7% / MIT (code) + CC BY 4.0 (skills, docs) |
| Contents | 85 skills, 16 slash commands, 681 disclosed HackerOne report patterns across 24 vulnerability classes, enterprise identity + infrastructure attack matrices |
| Latest activity | pushed 2026-11-29, 392 commits |

**For practitioners**

- Scope is the **external attack surface**: web, API and SaaS (GraphQL, OAuth, SSRF, file upload, IDOR), enterprise perimeter (M365/Entra, Okta, SharePoint, vCenter, SSL VPN), cloud IAM misconfiguration and post-credential escalation.
- Internal AD attacks (BloodHound, Kerberoasting), C2, post-exploitation and AV/EDR evasion are **deliberately out of scope**. It will not help an internal red-team phase.
- Install: plugin path (`/plugin marketplace add elementalsouls/Claude-BugHunter`) or `pipx install claude-bughunter` for the CLI.

**Checks before adopting (stated in the README)**

1. **Authorised assets only.** The README restricts use to assets you own or are authorised in writing to assess (in-scope bounty targets, engagement letters, CTF, your own infrastructure); a seven-question gate asks about scope.
2. **Anthropic's real-time cyber safeguards.** By default the models block "vulnerability exploitation or offensive security tooling development". Authorised professionals must enrol in the free, application-based **Cyber Verification Program (CVP)**; on Opus 5, exploit generation, binary-based scanning and penetration-testing requests can **fall back to Opus 4.8** (the response is labelled with the model that answered).
3. **Report hygiene.** The bundle ships an `evidence-hygiene` skill to keep cookies and PII out of evidence screenshots, but a human still reviews before submission.

## 3. PyRIT v1.2.0 — automated LLM red teaming

| Item | Value (2026-11-30 04:50 KST) |
| --- | --- |
| Repository | <https://github.com/microsoft/PyRIT> |
| Latest | v1.2.0 (2026-11-13); v1.2.1 is a packaging-only patch (2026-11-18) |
| Stars / license | 5,189★ / MIT |
| Python | `>=3.11, <3.15` (3.10 dropped) |
| This release | CoPyRIT GUI overhaul, scenario presets and suites, Operations/Findings, result comparison and Word/Markdown reports |

**For practitioners**

- It attacks your own LLM app (chatbot, agent, RAG) with jailbreak, prompt-injection and leakage attempts, then scores the results. v1.2 added GOAT, role-play and multi-turn jailbreak delivery, plus A2A, HackAPrompt and GitHub Copilot targets.
- The point of the release is turning a one-off scan into a **reusable scenario**, with human-reviewed findings collected under an Operation.
- Install: `pip install pyrit==1.2.1` (or pin 1.2.0). For a CoPyRIT deployment, build the backend, frontend and CLI from the **same source commit**: compatibility-enforcing backends reject clients built from a different commit even when the version matches.

**Upgrade cautions (from the release notes)**

- **Breaking**: Python 3.10 unsupported, custom scenarios moved to the parameter/context APIs with argument-free `initialize_async()`, dataset selection now needs explicit sources/policies/limits, the `MessageScorer` hook changed, and the Gandalf target/scorer was removed.
- **Database**: Alembic migrations touch persisted scores, scenarios, conversations, target identities, observations and attack results. Back up a production database and verify the migration path; treat rollback as a coordinated application-and-database operation.
- **Authorisation**: creating targets that use server-stored credentials or execute model-repository code is now administrator-only.

## 4. OpenSandbox · CubeSandbox — isolated runtimes for agents

The moment an agent runs code or opens a browser, "sandbox" becomes a performance figure as much as a security control. Both projects run isolated environments for agents locally and on Kubernetes.

| Item | OpenSandbox | CubeSandbox |
| --- | --- | --- |
| Repository | <https://github.com/opensandbox-group/OpenSandbox> | <https://github.com/TencentCloud/CubeSandbox> |
| Stars | 18,010★ (1.7k forks, 201 contributors) | 13,489★ (1.3k forks, 156 contributors) |
| Governance / license | Agentic AI Foundation (AAIF) project / Apache-2.0 | Tencent / Apache-2.0 (per README) |
| Isolation | containers to Firecracker MicroVMs, optional Kata and confidential PeerPods | RustVMM + KVM microVMs, eBPF kernel isolation |
| Create latency | 65.3 ms P50 serial, 70.9 ms P50 at 16 concurrent | under 60 ms single, 67 ms average at 50 concurrent (P99 137 ms) |
| Density / overhead | 800 live MicroVMs per Fastlet, ~10.2 MiB PSS per 2 GiB sandbox | thousands per node, under 5 MB per sandbox |
| Credentials | Credential Vault — outbound TLS injection, keys never enter the workload | CubeEgress L7 proxy — domain/path/method policy, credential injection and audit |
| Deployment | Docker then Kubernetes, five SDKs, `osb` CLI, MCP server | x86_64 Linux + KVM (PVM path avoids nested virtualisation), E2B-compatible SDK, K8s and Terraform, WebUI on :12088 |
| Latest | 1.2.1 (2026-11-13), 1.3.0-rc line | v0.8.0 (2026-11-12): JuiceFS backend, scheduler plugins, Prometheus/Grafana observability |

**For practitioners**

- **The isolation grade is the threat model.** Container (shared kernel) and MicroVM (dedicated kernel) differ for multi-tenancy. If you run customer code, default to VM-grade isolation and keep containers inside the trust boundary.
- **Keep credentials out of the box.** Both offer a path where keys never enter the sandbox and the proxy injects them. That single decision separates many agent-leak incidents from non-incidents.
- **Verify images.** The OpenSandbox README states that current umbrella releases have a **tracked signing and provenance gap**. Pin by digest in production and follow the release-verification guide.
- **E2B compatibility lowers migration cost.** CubeSandbox says the E2B SDK works by changing one environment variable. Its roadmap still lists remaining E2B spec gaps, so test the features you actually use.

## 5. Hody v0.2.0 — the gate before your logs reach the model

| Item | Value (2026-11-30 04:50 KST) |
| --- | --- |
| Repository | <https://github.com/astro-dally/Hody-AI> |
| Version | v0.2.0 (2026-11-28), early project, 2 stars |
| Language / license | Go 78% / MIT, single binary (stdlib + Kubernetes client) |
| What it does | Diagnoses why a Docker container or Kubernetes pod failed. **Read-only**: it never changes containers, clusters or files, and never applies a fix |
| Model | Ollama or any OpenAI-compatible endpoint (`HODY_LLM_BASE_URL`, `HODY_LLM_MODEL`) |

**How it works (README and SECURITY.md)**

1. **READ** — collects logs, events and manifests with read-only tools. Secret objects are never read; ConfigMaps give up key names, not values.
2. **GATE** — every tool result passes `gateway.Process`, which redacts the raw text first (key names, patterns, entropy) and replaces each distinct value with a session-stable `[SECRET_n]`.
3. **FLAG** — lines that try to instruct the model are marked by nine heuristics and passed as **data**; evidence is wrapped in delimiters with a per-session nonce.
4. **CHECK** — code verifies the AI's citations actually exist, and every suggested fix is reviewed by 11 safety rules plus a separate AI critic, with the stricter verdict winning.

**Published live results (qwen3:32b, real Docker and Kubernetes)**

- 11 of 12 failure scenarios passed every check
- Across four runs, no planted secret reached the model in 194 requests
- All 48 planted injection lines were caught
- Open problem: in the "no findable cause" case the model still names a cause (1 of 12)

**Limits (the project lists them)**

- Secrets shorter than four characters are not redacted
- Hex-only secrets (and dashes) are exempt from the entropy layer so container IDs, digests and commit hashes stay readable
- A low-entropy secret that appears only in free text, with no secret-looking key and no known format, can be missed on first appearance
- Hody is not immune to prompt injection, and anything sent to a model provider is outside your control

## 6. Four-tool comparison

| Tool | Layer | Stack | Scale | Check first |
| --- | --- | --- | --- | --- |
| Claude-BugHunter | attack validation | Python, Claude Code skills | 28,350★ | authorisation doc, Anthropic CVP |
| PyRIT v1.2 | attack validation | Python 3.11–3.14 | 5,189★ | 3.10 dropped, DB migration |
| OpenSandbox | execution isolation | Go, Docker/K8s | 18,010★ | pin image digests, egress defaults |
| CubeSandbox | execution isolation | Rust/Go/C, KVM | 13,489★ | x86_64 + KVM, E2B coverage |
| Hody | evidence masking | Go single binary | v0.2.0, 2★ | early project, wrong-answer case |

## 7. Four checks before adoption

1. **Stars are not security.** Look at SBOMs, release signing, least privilege and issue response separately from popularity.
2. **Red-team tools stay inside authorisation.** Get the approval and the scope document first, check the CVP route, and point tools at staging or your own models rather than production traffic.
3. **Check the isolation grade.** Container vs MicroVM vs hardware isolation; for multi-tenancy, start at VM grade.
4. **Masking is not a guarantee.** Short keys and hex values can slip through. Cut the logs at the source (stop logging sensitive fields) and read the model provider's data terms before adding another tool.

## 8. Quick check script

Read-only: reports what your machine has and prints install commands without running them.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-ai-security-agents-2026-11/README_tools.sh
bash README_tools.sh                   # environment check
bash README_tools.sh --print-install   # print install commands only
```

## 9. Sources

- GitHub Trending (daily), read 2026-11-30 04:50 KST — <https://github.com/trending?since=daily>
- `elementalsouls/Claude-BugHunter` README, SECURITY, releases (v2.1), GitHub API metadata
- `microsoft/PyRIT` v1.2.0 and v1.2.1 release notes, repository metadata
- `opensandbox-group/OpenSandbox` README and benchmark, release 1.2.1, `docs/architecture/fast-sandbox`
- `TencentCloud/CubeSandbox` README, benchmark table, architecture, v0.8.0 changelog
- `astro-dally/Hody-AI` README, `docs/SECURITY.md`, `docs/LIVE_EVAL.md`, v0.2.0 release
- Cross-check: the AWS Security Blog guide to re:Invent 2026 (2026-11-19), whose security track shares the MCP tool poisoning and agent control themes

Figures are as of the check time and will change with releases. Patch and adoption decisions belong to your organisation's security policy.
