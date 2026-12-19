# Fake interview coding assignment — 1Password's 24-minute breach and Binance's $6.3B CITA Lab heist

[한국어](README.md) | [English](README_en.md)

Two incidents disclosed in November–December 2026 started the same way: a **fake recruiter got a developer to run a "live coding challenge" repository on their own computer**. At 1Password, malware that began on a personal PC crossed an established SSH connection to a corporate Linux machine, stole a GitHub CLI token and three GitHub App private keys, and a malicious release tag bypassed PR review and deployed to a production backend for **24 minutes**. At Binance, a coding assignment from **CITA Lab** — a fictitious startup run by North Korean TraderTraitor actors — led through two wallet-team engineers' PCs to the theft of **$6.3B (about KRW 8.5 trillion)**, according to reporting.

> Facts checked against the primary pages on 2026-12-19 14:05 KST. We did not analyse the malware; this note relies only on published reports, law-enforcement advisories and press coverage.

## At a glance

| | 1Password | Binance (CITA Lab) |
| --- | --- | --- |
| Disclosed | 2026-12-17 · 1Password official blog (root cause, remediation) + technical analysis | 2026-12-17 FBI PSA I-121726-PSA · 12-18 The Record · 12-19 Bloomberg |
| Entry | Early November LinkedIn "recruiter" → **11/14 live coding challenge on a personal PC** | September contact on MaiMai (Chinese job site) → Telegram second interview → **coding assignment** |
| Next step | Established **SSH connection** to a corporate Linux device with partial security tooling → GitHub CLI OAuth token stolen | Work-PC malware → internal **AI coding assistant** → two wallet-team engineers compromised |
| End | Unprotected `audit-*` branch workflow overwrite → 3 GitHub App private keys → `release/2026.11.19.dump-git` tag **auto-deployed to production** | 10/20 wallet-team PCs → 10/29 wallet signing service → **$6.3B within an hour** |
| Impact | Some U.S. (`1Password.com`) account records downloaded · **vault data, Secret Key, `.ca`/`.eu` not affected** | About KRW 8.5 trillion (largest crypto heist); North Korea denied involvement |
| One line | **Rolled back 24 minutes after the malicious version went live** | **Fake hiring → internal AI tool → wallets** |

## 1Password — what happened

Stages and UTC times from 1Password's technical analysis (2026-12-17).

| Time (UTC) | Stage | Event |
| --- | --- | --- |
| 11/14 | Zero | Ran a fake recruiter's "live coding challenge" repository on a **personal computer** → malware infection |
| 11/14–17 | Zero | Used an established **SSH connection** to pivot to the developer's corporate Linux device (partial security tooling) → stole the GitHub CLI OAuth token (`gist`, `read:org`, `read:packages`, `repo`, `workflow`) |
| 11/17 20:35:39 | One | First use of the stolen token · `45[.]155[.]39[.]82` · User-Agent `credential-audit/1.0` · **first repositories cloned in under 9 minutes** |
| 11/19 04:23 | Two | Tested an AWS key hard-coded in a repository (could only list one non-production bucket) |
| 11/19 12:31–13:31 | Three | Surveyed per-repository rulesets and secret names to find **unprotected branches and tag paths** |
| 11/19 13:40:28 | Four | Created unprotected branch `audit-<repo>-<number>`, overwrote a workflow and printed **encoded secrets** to the job log (GitHub secret masking does not catch encoded values) |
| 11/19 13:40:41 | Six | Pushed tag `release/2026.11.19.dump-git` (author `dump-bot <dump-bot@localhost>`) → production backend auto-deployed **without PR review** |
| 11/19 13:46:49 | Six | First deployment live · five pushes and three successful deployments in 21 minutes · release workflow rewritten to strip tests |
| 11/19 13:53 | Seven | Service ran a DB dump → chunks written to customer attachment bucket → downloaded via signed CDN links (`f.1passwordusercontent.com`) |
| 11/19 14:11 | Eight | **Rolled back 24 minutes after going live** (4 of the 24 minutes were CDN propagation) · CD tooling suspended · 11 App-unsuspend attempts blocked |
| 11/20–11/26 | Nine | Retries against removed routes and rotated credentials · User-Agent `OpenCode/1.0.0`, `OpenCode-User/1.0` · last evidence 11/26 13:58:41 |

### What was taken and what was not

- **Taken**: rows from the `users` and `file_references` tables — names, email addresses, language setting, internal identifiers and account metadata/timestamps, user status/type/permissions/preferences, **SRP verifiers and parameters, public keys**, the non-secret format and identifier prefix of a Secret Key, some invitation and recovery email tokens, file-reference metadata, and private repository source code.
- **Not taken**: vault data and items, **Secret Keys**, Account Passwords and Device Keys (the server never had them). The Canadian (1Password.ca) and European (1Password.eu) environments run on separate infrastructure and were not affected. 1Password says the malicious code ran in a single production service and did not change apps, browser extensions or customer data; CrowdStrike is validating the investigation and has found no contradicting evidence so far.
- **Risk of the data**: 1Password concluded the downloaded data cannot give anyone access to an account or vault data. SRP verifiers are non-reversible, and invitation/recovery links also need the email confirmation code. The company nevertheless raised recovery and provisioning codes from six numeric digits to **10 alphanumeric characters**.

### Three root causes 1Password named

1. **A path from a personal device to a corporate one**: a remote session opened from a personal PC could reach a corporate Linux device that lacked the full security tool stack.
2. **Unreviewed code deployment**: gaps in organisation- and repository-level tag protections let the actor tag their own unreviewed commit with `release/...` and ride the deployment pipeline. PR approval was meant to be the trust boundary.
3. **Secrets reachable from unreviewed branches**: branch protection covered only `main` and release branches, while repository secrets were readable by workflows on any branch. Encoding the values bypassed log masking. The GitHub CLI token was not bound to a device and worked from any network.

### What 1Password changed

- **Blocked inbound remote access** to corporate devices at the technical-control level.
- Allowed Linux devices to reach sensitive resources only with the full mandated security stack, and is **fully deprecating internal Linux corporate devices**.
- **Only approved release automation can create tags**; every change needs a maintainer's PR approval; publishing credentials are issued per job to reviewed code only.
- Deleted broad CI roles, moved long-lived release tokens into protected environments, improved detections, and raised recovery/provisioning codes to 10 alphanumeric characters.

## Binance — the CITA Lab front company

- **FBI PSA I-121726-PSA (2026-12-17)**: North Korean TraderTraitor actors ran a front company, `CITA Lab`, since at least late July 2026. It posed as a blockchain infrastructure provider and posted openings on LinkedIn, Job3.co, Medium, dejob.ai, bebee, jooble, X and Facebook. Recruiters approached DevOps employees at blockchain and crypto companies via LinkedIn and the Chinese job site **Maimai**, asked them to take a "skills test" or "code review test", and had them clone and run repositories on `git.citalab[.]com` or `git.citalab[.]net`. Associated domains: `citalab[.]com`, `git.citalab[.]com`, `citalab[.]net`, `git.citalab[.]net`. The campaign infrastructure was taken offline in October 2026.
- **Bloomberg / Business Standard (2026-12-19)**: CITA Lab claimed to be based in Singapore and founded in April 2026, but no such entity appears in Singapore's registry, and an address in the site's code led to a 45-year-old public housing block. It hired real recruiters and **paid them in USDT**. In September a recruiter reached a Binance engineer on Maimai; after a first interview, a supposed CITA Lab CEO interviewed him on **Telegram**, then gave him a coding assignment. Downloading code from CITA Lab's site infected his computer. A Binance spokesperson confirmed the investigation identified CITA Lab as the company used to target the employee. The FBI PSA itself does not name Binance, and North Korea denied the hack.
- **Binance post-mortem (2026-11-03, as reported by The Register, StepSecurity and Poisoned Pipeline)**: In June, Wallet DevOps engineer A searched for an AI coding tool and installed a tampered Homebrew package (Binance detected it, replaced the device and rotated credentials). In September, engineer B was approached on a legitimate recruitment platform, went through a video "HR" call and a chat with a supposed "CEO", and downloaded an assignment repository onto his **work computer**; during setup malware replaced `pyenv`. On 20 October the attacker used B's computer and an internal AI coding assistant (described by Bloomberg as a GitHub Copilot-like tool **built by Binance's CI/CD team**) to take control of the computers of wallet engineers A and C, and found a **container deployment token** on A's computer. On 29 October, between 17:15 and 19:56 UTC, the attacker worked from C's computer with A's credentials, deployed a container and triggered a script that reached an internal wallet signing service and initiated transactions outside the normal withdrawal flow. **Nine days later, within less than an hour, $6.3B was stolen.** Binance says it stopped **57** other suspected North Korea-linked attempts in 2026.

> Binance's post-mortem does not explain in detail how the internal AI tool gave access to other engineers' PCs, and no software zero-day, prompt injection or MCP exploit was identified (per Bloomberg). On current evidence this reads as **an attacker abusing an AI tool and credentials that lived on developer PCs**, not "an AI hacking on its own".

## Why it worked — three holes on developer PCs

1. **Personal PC ↔ corporate device remote path**: code run on a personal machine had a route into a company device. The FBI also recommends not cloning or running repositories from unverified sources on company or personal devices, and using a contained environment if necessary.
2. **Long-lived tokens without device binding**: the GitHub CLI OAuth token worked from any network once copied. Internal AI-tool access tokens and container deployment tokens also sat on developer PCs.
3. **Release-tag automation that skips PR review**: with branch protection only on `main`/release and loose tag protection, anyone who can push a commit can attach a `release/...` tag and trigger deployment. Workflows outside protected branches reading repository secrets is the same hole.

## 3-minute check

### Automated repository check (read-only)

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/85_fake_interview_coding_trap_dec2026/check_dev_release_isolation.sh
bash -n check_dev_release_isolation.sh
bash check_dev_release_isolation.sh --self-test        # 23 checks
bash check_dev_release_isolation.sh --dir .            # scan this repository
bash check_dev_release_isolation.sh --dir . --json     # machine-readable
```

The script checks `~/.ssh/config` for `RemoteForward`, `AllowTcpForwarding yes`, `GatewayPorts yes`, `ForwardAgent yes`; looks for private-key files (`id_rsa`, `*.pem`, `*.key`, …), PEM blocks and token-like strings in the repository; and flags `.github/workflows/*.yml` using `pull_request_target`, `permissions: write-all`, tag/release triggers that reference `secrets.`, missing `environment:` gates and patterns that print secrets into logs.

### Check on GitHub directly

```bash
gh auth status                                           # token scopes and expiry
gh api repos/{owner}/{repo}/rulesets                     # tag and branch rulesets
gh api orgs/{org}/rulesets                               # organisation-level rulesets
gh api repos/{owner}/{repo}/actions/permissions          # Actions permissions
gh api repos/{owner}/{repo}/environments                 # approval gates
```

- Restrict release tags (`release/*`) so **only approved release automation creates them**, and require PR approval and Environment approval for workflows deployed by tags.
- Keep secrets only inside **Environments with required reviewers**, and stop workflows outside protected branches from reading repository secrets.
- Verify `pull_request_target` never lets untrusted PR code reach secrets.
- Reduce OAuth/PAT scopes and expiry; replace long-lived automation tokens with short-lived OIDC credentials, device binding or SSO policies.
- Run external coding assignments and unknown repositories only in a **disposable VM, DevContainer or Codespaces**. Block inbound SSH/remote access from personal devices to corporate devices.
- Verify the hiring company through multiple independent channels — business registry, domain WHOIS (creation date), contact details obtained independently.

### If you suspect compromise — indicators 1Password published

- IP `45[.]155[.]39[.]82`; User-Agents `credential-audit/1.0`, `repo-inventory/1.0`, `repository-audit-readonly`, `dump-assessment`, `offline-dump-downloader`, `OpenCode/1.0.0`, `OpenCode-User/1.0`
- Branches `audit-{repo}-{number}` / `audit-identity-{repo}-{number}`; tags `release/{YYYY.MM.DD}.dump-git`; commit author `dump-bot <dump-bot@localhost>`; file `offline.go`
- Added routes `/api/v2/template/default/offline`, `/offline/table?table={table}`; AssumeRole session name `read-only-inventory`

## Confirmed vs. unconfirmed

**Confirmed (primary documents, advisories and major reporting read directly)**
- 1Password stages, times, data taken and remediation: 1Password's two official posts (2026-12-17).
- CITA Lab front company, domains, scam flow and advice: FBI IC3 PSA I-121726-PSA (2026-12-17).
- CITA Lab–Binance link, USDT-paid recruiters, Telegram interview, $6.3B: Bloomberg (2026-12-19, via Business Standard) and Binance spokesperson confirmation.
- Binance June–October stages (tampered Homebrew, `pyenv` replacement, internal AI coding tool, two wallet engineers, 10/29 17:15–19:56 UTC): Binance post-mortem (2026-11-03) as reported by The Register, StepSecurity and Poisoned Pipeline.

**Unconfirmed / caveats**
- The FBI PSA does not explicitly name Binance (it describes targeting of DevOps employees at blockchain and crypto companies in general). The link rests on Bloomberg's reporting and Binance's investigation.
- The name, permissions and exact access path of Binance's internal AI tool, and how autonomously AI was involved, are not public.
- 1Password's "no vault/Secret Key exposure" is based on its investigation and CrowdStrike's ongoing validation (no contradicting evidence so far).
- Victim counts and amounts frozen/recovered are out of scope for this note.

## Read-only check script

`check_dev_release_isolation.sh` — checks SSH config, private-key and token exposure, and workflow tag-deployment, secret, permission and `pull_request_target` risks. `--self-test` (23 checks), `--dir`, `--json`, `--help`. It modifies nothing.

## Related article (Newspic Partners)

- Edaily 2026-12-19, 「이직 면접서 코딩 과제 풀었더니…北에 8.5조 털린 바이낸스」 (Korean) — https://im.newspic.kr/tuX8lWP
- [Notice] Newspic Partners affiliate link; clicking may earn a commission.

## Sources

- 1Password, *November 2026 security incident: Root cause and remediation* (2026-12-17) — https://1password.com/blog/security-incident-root-cause-remediation-nov-2026
- 1Password, *Technical analysis of the November 2026 security incident* (2026-12-17) — https://1password.com/blog/security-incident-technical-analysis-nov-2026
- FBI IC3, *North Korean TraderTraitor Operated Fictitious Company "CITA Lab" to Target Blockchain and Cryptocurrency Company DevOps Employees*, PSA I-121726-PSA (2026-12-17) — https://www.ic3.gov/PSA/2026/PSA261217
- The Record, *FBI warns of fake 'CITA Lab' company operating as North Korean front for blockchain attacks* (2026-12-18) — https://therecord.media/fbi-warns-of-fake-cita-lab-company-operating-as-north-korean-front
- Bloomberg (via Business Standard), *Fake startup CITA Lab linked to record $6.3 billion Binance crypto heist* (2026-12-19) — https://www.business-standard.com/markets/cryptocurrency/fake-startup-cita-lab-linked-to-record-6-3-billion-binance-crypto-heist-126121900091_1.html
- The Register, *North Korean fake job interview led to $6.3B Binance heist* (2026-11-03) — https://www.theregister.com/security/2026/11/03/north-korean-fake-job-interview-led-to-63b-binance-heist/5307398
- StepSecurity, *Binance's $6.34 Billion Hack: Developer Machines, AI Tooling, and Wallet Signing* (2026-10-30) — https://www.stepsecurity.io/blog/binance-hack-developer-machine-security

## Card news originals

- `slides/` — seven 1080×1350 slides (slides 1 and 3 are MP4) + `threads_cover.png`
- `caption.txt` — Instagram caption (395 characters)
- `threads.txt` — three-post Threads copy
