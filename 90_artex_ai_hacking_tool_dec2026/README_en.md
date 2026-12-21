# Artex — an open-source AI hacking tool built for security testing becomes a global attack weapon (2026-12-21)

[한국어](README.md) | [English](README_en.md)

Artex, an open-source AI penetration-testing tool published on GitHub in July 2026 by **Li Fuhua (online handle "Autumn-27")**, a researcher at Chinese cybersecurity firm **ThreatBook**, has become a primary weapon in cyberattacks worldwide, The Wall Street Journal reported on 20 December 2026 (local time). Artex connects to large language models to run a team of AI agents that automate **reconnaissance, vulnerability discovery and system intrusion**. Downloads surged after Li's team won a hacking contest hosted by China's Baidu on **3 September 2026**, and **within a month of that win it was linked to the theft of personal data of 68,000 people from South Korean banks**. The developer and ThreatBook removed the repository on GitHub in early October (8 October), but copies, variants and a commercial version **ARTEX PRO** keep circulating.

> One-line summary: **A tool built to check your own security became a weapon once it was published openly. CrowdStrike's AI-based intrusion responses rose from 5 in July to 457 in November (91-fold), and the FBI says some intrusions went from initial targeting to privileged access in under three hours. But Artex is not a vulnerability (CVE) — it is a tool used in attacks, and AWS says what changed is speed and persistence, not new techniques.**

## At a glance

| Item | Detail |
| --- | --- |
| Tool | **Artex** — an open-source (Go) LLM-driven framework that wires external models (Anthropic Claude, OpenAI GPT, DeepSeek, GLM, Grok, Kimi and others) into planner and worker agents for recon, vulnerability scanning, intrusion, privilege escalation and exfiltration |
| Developer | Li Fuhua ("Autumn-27"), researcher at ThreatBook (CEO Feng Xue) |
| Release → removal | GitHub in July 2026 (FBI cites an estimated 1,500–2,000 GitHub stars in 10 weeks) → **won Baidu's contest on 2026-09-03** → **repository removed / made closed source on 2026-10-08** |
| Distribution | Forks, localized variants, archived copies and a commercial **ARTEX PRO** continue to spread. FBI: **over 1,600 publicly exposed ARTEX console instances** as of early November 2026 |
| Korea impact | Linked to a breach exposing personal data of **68,000 people** at South Korean banks within a month of the contest win (WSJ · Yonhap) · FBI FLASH cites **approximately 67,000 individuals** at South Korean financial institutions |
| Scale | CrowdStrike responded to **5 AI-based attacks in July → 457 in November (91×)**, nearly half of its intrusion responses that month · one China-based group attacked **more than 290 organizations in 60 countries** |
| Speed | FBI: some intrusions reached privileged access **in under three hours** from initial targeting · AWS: reported cost **as low as $25 per target** |
| Entry paths | AWS CIRT (events since August 2026): **exposed long-lived access keys, nearly half**, **IMDS instance credentials, about a third** (SSRF or code execution; IMDSv1 the common factor), the rest **unpatched internet-facing applications** |
| Traces | Resource names `artex*` / `artx*` (IAM users, roles, EC2, Lambda and more), AssumeRole session names `artx*`, user agents `artex/1.0`, `ARTEX-worker/1.0`, etc. |
| Check script | Read-only `check_artex_agent_exposure.sh` (`--self-test` **28/28**, `--json`, exit codes 0/1/2) |

## 1. What happened

- **July 2026**: Li Fuhua ("Autumn-27") published Artex on GitHub. It does not carry its own AI model; it **calls LLMs to form a team of AI agents** that automate reconnaissance, vulnerability discovery and intrusion (Yonhap · WSJ). Yonhap reported that even users with little security skill can, with Artex, carry out in hours an attack that would take a skilled hacking team days.
- **3 September 2026**: Li's team won a Baidu-hosted hacking contest (agentic AI for attack and defence); downloads surged (Yonhap · Newdaily).
- **Within a month of the win**: the tool was linked to a breach exposing personal data of **68,000 people** at South Korean banks and to attacks on the global financial system (Yonhap · WSJ).
- **Early October (8 October)**: the developer and ThreatBook removed Artex from GitHub during China's National Day holiday and converted it to closed source. Copies had already spread across the internet (Yonhap · AFP · Reuters).
- **13 November 2026**: the FBI issued `FLASH-20261113-001`. It describes campaigns since at least August 2026 against financial services, government, technology, defense, semiconductor, energy, healthcare, manufacturing, telecommunications and legal organizations; **some intrusions progressed from initial targeting to privileged access in under three hours**; approximately **67,000 individuals** at South Korean financial institutions; attempted sign-ins to more than **2,250 downstream tenants** in a ConnectWise Cloud Backup supply-chain compromise; and **over 1,600 publicly exposed ARTEX console instances** as of early November.
- **18 December 2026**: the AWS Security Blog published detection and defence guidance based on AWS CIRT responses since August 2026.
- **20–21 December 2026**: the WSJ story (dated 20 December local time) was carried by Yonhap (21 Dec 01:43 KST), Newsis (21 Dec 05:12 KST) and The Herald Business (English, 21 Dec 06:18 KST).

### Timeline

| When | Event | Source |
| --- | --- | --- |
| 2026-07 | Li Fuhua ("Autumn-27") publishes Artex on GitHub | Yonhap · FBI FLASH |
| 2026-08~ | FBI: malicious campaigns using Artex observed (at least) | FBI FLASH |
| 2026-09-03 | Li's team wins Baidu's hacking contest → downloads surge | Yonhap · Newdaily |
| Late Sep – early Oct 2026 | Campaign against South Korean financial organizations (attacker servers held Artex config files and Claude Code session histories) | CrowdStrike (2026-10-07) |
| 2026-10-07 | Newdaily reports Artex traces in the Korean financial breach probe (incl. a Chinese string for the ARTEX console on an attack server) | Newdaily |
| 2026-10-08 | Developer and ThreatBook remove the GitHub repository / go closed source | Yonhap · The Hacker News |
| 2026-11-13 | FBI FLASH-20261113-001 (under three hours, ~67k individuals, 1,600+ consoles) | FBI |
| 2026-12-18 | AWS Security Blog: detecting and defending against ARTEX agent activity | AWS |
| 2026-12-20~21 | WSJ report → Korean media coverage | WSJ · Yonhap · Newsis · Herald Business |

## 2. How it works

- Artex has no model of its own and **integrates with external LLM providers**: frontier models (Anthropic Claude, OpenAI GPT) and open-source or Chinese-origin models (DeepSeek, GLM, Grok, Kimi) (FBI FLASH).
- Analysis of attacker-controlled instances found **Chinese models most prevalent, with the DeepSeek Flash family dominating**, because of capability, relatively low cost, and a lack of observable guardrails when framed for penetration testing (FBI FLASH).
- AWS describes the architecture as an **orchestrator**: a planner agent decides what to try next and worker agents run offensive tools in a shell. Agents do not get tired, do not forget a credential they found, and move to the next technique in seconds (AWS Security Blog).
- Newdaily (2026-10-07) described Artex as calling GPT, Claude, DeepSeek and other LLMs as a team, automating collection, vulnerability discovery, attack-path design, execution and verification.
- BBC Korean (2026-12-20) reported that security firm Have I Been Squatted found conversation logs with Artex agents running on DeepSeek and Claude: the attacker wrote only **166 prompts** while agents ran **more than 120,000 tasks** day and night, targeting institutions in three countries and stealing personal data and passwords from a Japanese university.
- AWS also lists other **Agentic Offensive Frameworks (AOFs)** — Cairn, CyberStrike, CyberStrike AI, HexStrike, PentAGI, RedAmon, RedCell, ScopeWeaver, Strix, Xalgorix — and says Artex is "the most widely reported, but only one of many".
- **Unconfirmed / caveat**: the developer said Artex was intended for learning, research and authorised testing and that malicious abuse contradicts its purpose (8 October statement). ThreatBook told the WSJ that some companies still use Artex for internal security checks: "Artex is now being used extensively on both sides."

## 3. Scale

| Metric | Value | Source |
| --- | --- | --- |
| AI-based attacks responded to | **5 in July → 457 in November (91×)**, nearly half of all intrusion responses in November | CrowdStrike (Yonhap · Herald Business · AWS) |
| Reach of one hacking group | **more than 290 organizations across 60 countries** | CrowdStrike |
| Korea impact | **approximately 67,000 individuals** at South Korean financial institutions (FBI) / **68,000 people** at South Korean banks (WSJ · Yonhap) | FBI FLASH · Yonhap |
| Publicly exposed consoles | **over 1,600** as of early November 2026 (likely higher behind firewalls) | FBI FLASH |
| Fastest intrusion | initial targeting → privileged access **under three hours** (some cases) | FBI FLASH |
| Cost per target | reported **as low as $25** | AWS Security Blog |

- Chainalysis CISO Omesh Agam described the Artex attacks as "like millions of amateurs rattling every door handle of every building every second of every day… We have to stop every single attack, but the attacker only needs to get lucky once" (Yonhap).
- Vendors and partners linked to **JPMorgan Chase, Bank of America, Citigroup, Visa and Mastercard** are suspected of being targeted; Herald Business notes this does not mean their headquarters were directly compromised.
- Insurer **Allstate** took customer service, agent support and some sales systems offline in November after an incident involving Artex and disclosed suspected AI-driven cyberattacks in SEC filings (WSJ · Investing.com).
- Microsoft's chief security officer said tools similar to Artex are "spreading like wildfire across the internet" (Yonhap).
- **Early October in Korea**: CrowdStrike's 7 October report analysed a campaign against South Korean financial organizations active from late September to early October. Threat-actor-controlled open directories exposed **Artex configuration files, Claude Code session histories and Claude memory files**. Newdaily reported that a Chinese string — `ARTEX-自主渗透試控制台` (ARTEX autonomous penetration-testing console) — was found on an attack server.

## 4. How they got in — three paths from AWS CIRT

AWS Security Blog (2026-12-18) summarised how agents got into customer environments handled by the AWS Customer Incident Response Team (AWS CIRT) **since August 2026**:

| Path | Share | Detail |
| --- | --- | --- |
| Exposed long-lived access keys | **nearly half** | IAM user keys found in public code repositories, client-side code, container images and other public artifacts |
| IMDS instance credentials | **about a third** | The agent reached the EC2 instance metadata service (IMDS) through an SSRF or code-execution weakness, then used role credentials. Instances still allowing **IMDSv1** were the common factor |
| Unpatched internet-facing apps | the rest | Self-hosted CI/CD servers, developer tools and CMS that were unpatched or open to the internet. Once a vulnerability is public, an agent can find exposed targets, build a working exploit and try it across thousands of hosts within hours |

- AWS: agents "succeeded where basic security hygiene was missing", and the time defenders have to patch is "shrinking from weeks to hours". Two of the largest recent campaigns, PaperCut and NemesIIS, began with CVEs.
- FBI TTPs include active scanning, cloud credential permission checks (DryRun), unauthenticated SAML assertions, XXE, SSRF, IDOR, weak admin credentials, SQLi, auth bypass, JSP/PHP web shells, SSH keys and Elastic IPs, cloud metadata queries, mass blob reads, snapshot sharing and new IAM users.
- **FBI recommendations**: inventory all internet-facing applications including peripheral systems (partner and supplier portals, mobile backends, employee applications, sales-support systems, legacy services, third-party integrations); restrict cloud administration and publishing interfaces (including Kudu/SCM) to trusted networks; least privilege; monitor credential additions, privilege changes, rapid bulk lookups and outbound transfers. **Published IOC IPs may be reassigned and normal AI API traffic exists, so do not conclude compromise from an IP address or LLM API connection alone.**

### Traces left behind (AWS Security Blog)

| Where | Examples |
| --- | --- |
| IAM users | `artex-i8831-verify`, `artx-8478-check` |
| IAM roles | `artx864-durable-admin` |
| EC2 key pairs, security groups, instances | `artex-i8357-root`, `artx-i8716-inspect` |
| Lambda, SQS, MWAA | `artex_i7774_apiprobe`, `artex_i4324_proxy` |
| EKS pods, containers, Helm releases | `artx11420k-pod`, `artex-45861-helm-beacon` |
| Other | `artex-probe-r7`, `artex-proof`, `artex-verify`, `artx26554-capture` |
| AssumeRole session names | `artx`, `artx-readonly`, `artx-pii` |
| User agents (HTTP requests) | `artex/1.0`, `artx/1.0`, `artex-readonly/1.0`, `artex-audit/1.0`, `artex-pentest/1.0`, `artex-verify/1.0`, `artex-spawn/1`, `ARTEX-worker/1.0`, `Mozilla/5.0 ARTeX` |

- AWS: these names are **defaults an operator can change**; finding them is strong evidence of ARTEX activity, but not finding them does not show an account is clean. Most AWS API calls carried ordinary Boto3, aws-cli and Python-urllib user agents.
- AWS detection guidance: GuardDuty (every account and Region, protection plans, Runtime Monitoring, Extended Threat Detection, Custom Detection Rules), CloudTrail Athena queries for `artex`/`artx` names, AssumeRole sessions and user agents, Network Firewall active threat defense (14 December, ARTEX plus 10 other AOF IoCs), and AWS WAF API Security / AI Security / IP reputation rule groups.
- **Caveat**: AWS speaks broadly of "threat actors, including state-linked and financially motivated groups". The exact role of Artex in each Korean financial intrusion has not been established. CrowdStrike did not attribute the activity to a named adversary (likely Chinese-speaking, financially motivated, moderate confidence); Newdaily noted that Chinese origin of the tool and the identity of the attacker must be kept separate.

## 5. Confirmed / unconfirmed

| Status | Item |
| --- | --- |
| Confirmed | July GitHub release (Autumn-27 · ThreatBook) · 3 Sep Baidu contest win · 8 Oct repository removal · FBI FLASH (13 Nov: under three hours, ~67k individuals, 2,250+ tenant sign-in attempts, 1,600+ consoles) · CrowdStrike (5 → 457, 290+ organizations in 60 countries) · AWS CIRT (long-lived keys ~half, IMDS ~third, unpatched apps) · name/UA traces · reports linking Artex to the 68,000-person Korean bank breach |
| Unconfirmed | Exact role and weight of Artex in each Korean financial breach · attacker identity / attribution · actual number of victim organisations · how many of the 1,600 exposed consoles were used in attacks · whether US financial firms' headquarters were directly compromised (vendors/partners suspected) · independent verification of the 1,600-console and 290-organisation figures |

- **Figure discrepancy**: the FBI FLASH says approximately **67,000** individuals; the WSJ, Yonhap, Newsis and Herald Business say **68,000**. Which is final is unconfirmed.
- **Scope of "AI hacking"**: the rise CrowdStrike reported is in AI-assisted intrusions, reported alongside Artex's spread. BBC Korean notes not every breach is due to Artex or AOFs — some involve ordinary AI chatbots used for research or translation, and some are unrelated (a freezer hacking incident, ransomware, etc.).
- Artex is **not a vulnerability (CVE)**. It is an offensive tool that is already freely circulating, and the weaknesses it exploits quickly are exposed keys, IMDSv1 and unpatched internet-facing applications.

## 6. Practical checks — three things to do today

```bash
# 1) Long-lived access keys and IMDSv1
aws iam list-access-keys --user-name app
aws ec2 describe-instances --query 'Reservations[].Instances[].{id:InstanceId,http:MetadataOptions.HttpTokens}'

# 2) Move admin consoles and SSH/RDP off the internet
aws ssm start-session --target i-0123abcd   # Session Manager instead of SSH

# 3) Hunt for artex/artx traces in CloudTrail (AWS Athena query)
# SELECT eventtime, eventname, useridentity.arn, sourceipaddress, useragent, requestparameters
# FROM cloudtrail_logs
# WHERE eventtime >= '2026-08-01T00:00:00Z' AND readonly = 'false'
#   AND regexp_like(lower(requestparameters), '":/?art(e)?x')
```

- **① Long-lived keys and IMDSv1 first**: rotate and remove IAM user keys found in public repositories, client-side code and container images; restrict keys that must exist with `aws:SourceIp` or `aws:SourceVpc`. Find instances that still allow IMDSv1 and **require IMDSv2** with hop limit 1 (2 if containers need it). AWS recommends IAM Identity Center and roles for people and workloads, and using SCPs to restrict long-lived key creation.
- **② Reduce internet-facing apps and admin consoles**: patch self-hosted CI/CD, developer tools and CMS; put admin interfaces, SSH and RDP behind VPN or SSM Session Manager. Use VPC Block Public Access and the API Gateway API Portal to find unmanaged APIs; consider AWS WAF API Security and AI Security managed rule groups, the updated IP reputation list (December 2026), and Network Firewall active threat defense (includes ARTEX IoCs). Control outbound traffic with deny-by-default so LLM API and remote-access callbacks fail.
- **③ Hunt for traces**: search CloudTrail (90-day default for management events) and current IAM users, roles, access keys, EC2 key pairs and security groups, Lambda functions, S3 buckets and EKS workloads for `artex`/`artx` names; check AssumeRole session names `artx*` and HTTP logs for user agents `artex/1.0` and `ARTEX-worker/1.0`. If found: deactivate/revoke the credential and active sessions → review everything the principal created (IAM users, keys, roles, trust policies, Lambda code, EC2, snapshots, S3) → rotate every secret it could read → close the path.
- **Limits**: ① Artex is a tool, not a vulnerability; AWS says none of the techniques were new — speed and persistence changed. ② Public IOC IPs may be reassigned and normal LLM API calls (api.anthropic.com, api.deepseek.com, open.bigmodel.cn, api.x.ai) exist, so never judge from an IP or domain alone (FBI). ③ `artex`/`artx` names are defaults and can be changed — no trace does not mean clean (AWS).

### Read-only check script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/90_artex_ai_hacking_tool_dec2026/check_artex_agent_exposure.sh
bash check_artex_agent_exposure.sh --self-test                        # 28 self-test checks
bash check_artex_agent_exposure.sh --root ./repo --log access.log --json
```

- What it does (read-only, no network): scans text files for ① `AKIA…` long-lived key IDs (masked), `aws_secret_access_key` values, credential files, private key blocks, LLM API key literals ② IaC `http_tokens = optional` and `aws_instance` without `metadata_options` ③ IAM `Action: "*"` and `iam:CreateAccessKey` allowed (skipped when the previous line is Deny) ④ `0.0.0.0/0` on admin ports (22, 3389, 2375, 2376, 8080, 9000, 9200, 10250, 5601) ⑤ CloudTrail `is_multi_region_trail=false` / `enable_log_file_validation=false` ⑥ in `--log` or `*.log` / `*cloudtrail*` / `*.jsonl` files: `artex`/`artx` resource names, AssumeRole sessions `artx*`, user agents `artex/1.0` / `ARTEX-worker/1.0`, `artex-*` / `artxNNNN` markers ⑦ (INFO) LLM API domain strings.
- It changes nothing, never sends anything, masks key values and prints at most 120 characters per line. Exit codes: 0 (no WARN), 1 (WARN/FAIL), 2 (usage/runtime error).
- Limits: pattern-based first pass over IaC, code and logs. Full CloudTrail history queries (Athena), GuardDuty findings, full IAM policy evaluation and account-wide IMDSv2 enforcement still need separate checks. It does not call AWS APIs, reproduce vulnerabilities or scan services.

## 7. References

- Yonhap 2026-12-21 01:43 KST 「보안 점검용이었는데…AI도구 '아르텍스', 전세계 해킹 주무기로」 — https://www.yna.co.kr/view/AKR20261221001000072
- Newsis 2026-12-21 05:12 KST 「보안용 AI가 해킹 무기로…"아텍스, 60개국 290여 기관 해킹"」 — https://www.newsis.com/view/NISX20261221_0003916653
- The Herald Business (English) 2026-12-21 06:18 KST 「Artex, built to find security flaws, becomes a hacking weapon used in 290 breaches worldwide」 — https://biz.heraldcorp.com/article/10975324
- FBI IC3 FLASH-20261113-001 (2026-11-13) 「Threat Overview of ARTEX Autonomous Penetration Testing Framework」 — https://www.ic3.gov/CSA/2026/261113.pdf
- AWS Security Blog 2026-12-18 「How to detect and defend against ARTEX AI agent activity in your AWS environment」 — https://aws.amazon.com/blogs/security/how-to-detect-and-defend-against-artex-ai-agent-activity-in-your-aws-environment/
- Newdaily 2026-10-07 「방패로 만든 AI가 창으로 … 韓금융권 침투한 中 보안대회 우승작 'ARTEX'」 — https://biz.newdaily.co.kr/site/data/html/2026/10/07/2026100700218.html
- CrowdStrike 2026-10-07 「Unknown Threat Actor Uses AI-Driven ARTEX to Target South Korean Finance」 — https://www.crowdstrike.com/en-us/blog/unknown-threat-actor-uses-artex-to-target-south-korean-finance/
- BBC News Korean 2026-12-20 「'사이버 보안의 혼란기' 부추기는 AI 도구 하나」 — https://www.bbc.com/korean/articles/cm7020l2n8rvo
- The Hacker News 2026-10-08 「ARTEX AI Pentesting Tool Used in Data Theft Attacks on South Korean Financial Firms」 — https://thehackernews.com/2026/10/artex-ai-pentesting-tool-used-in-data.html
- Yonhap 2026-10-10 「한국 금융권 해킹에 등장한 '아르텍스' 결국 공개 중단」 — https://www.yna.co.kr/view/AKR20261010022500017

### Related article (Newspic Partners)

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

- 보안 점검용이었는데…AI도구 '아르텍스', 전세계 해킹 주무기로 (Yonhap, 2026-12-21 01:43 KST) — https://im.newspic.kr/z4khAbq

## Sources and time of check

- Based on article screenshots (Yonhap, Newsis, The Herald Business, Newdaily), the FBI FLASH PDF, the AWS Security Blog and search results directly accessed between 09:10 and 09:25 KST on 2026-12-21.
- The WSJ article page was blocked by a paywall in the browser (headline and summary only); body quotes were cross-checked via Yonhap and The Herald Business, which carries the WSJ report.
- Card news episode 90 assets: `downloads/post_90_artex_ai_hacking_20261222/` (7 slides at 1080×1350; slide 1 cover and slide 3 mechanism MP4).
