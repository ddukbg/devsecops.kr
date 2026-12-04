# AWS Credential Daemon (credsd) — moving plaintext `~/.aws` credentials into the hardware keystore

[한국어](README.md) | [English](README_en.md)

Verification date: **2026-12-05**. Primary sources: the AWS Security Blog post (2026-12-04 21:57 UTC), the matching What's New (2026-12-01), the AWS CLI v2 user guide, and the `aws/credential-daemon` repository at **v0.3.0** (commit `78e957a`, 2026-11-30). This is preview software: commands, configuration and on-disk formats can change without a migration path.

---

## 1. At a glance

| Item | Detail |
| --- | --- |
| What it is | A local daemon that seals AWS credentials behind hardware (keychain or TPM) and vends short-lived sessions on request |
| Why it exists | Plaintext keys and session caches under `~/.aws/` are readable by any AI coding agent running as the **same uid** as the developer |
| Binaries | `credsd` (daemon), `creds` (client) |
| Licence | Apache 2.0 |
| Platforms | macOS (signed release `credsd-macos-aarch64.pkg`, Apple Silicon), Linux x86_64 and arm64. **No Intel Mac build**; Windows on the H1 2027 roadmap |
| Status | Preview. AWS CLI v2 only; the docs say not to use it in production |
| Storage backend | macOS signed release → data protection keychain / macOS source build → Secure Enclave / Linux → TPM 2.0 |

## 2. Root cause

The AWS CLI and SDKs have kept static access keys, SSO tokens and session caches as **plaintext files** under `~/.aws/`. File permissions keep other local users out, but they cannot tell one program running as you from another.

Two changes broke that assumption.

1. **Local AI coding agents** read files and choose the next command at run time. Prompt injection in a repository issue, a PR title or a web page can make an agent read `~/.aws/` and send it elsewhere.
2. **Longer sessions** — since 2026-11-23 an administrator can configure AWS Sign-In sessions for individual IAM users and roles for **up to 90 days** (What's New, 2026-11-23). Less re-authentication, but one leaked file stays usable for that whole window.

AWS names three risks: ambient authority beyond the task, prompt injection through untrusted input, and portable session files.

## 3. What changes

```bash
# Install (profiles are untouched)
$ aws configure credential-daemon install

# Asked once, at the next sign-in
$ aws login --profile dev
The credential daemon is installed on this machine.
Store this profile's session there instead of ~/.aws? [Y/n] y
Signed in as arn:aws:sts::123456789012:assumed-role/Dev/alice
Credentials are stored in the credential daemon.
```

- The profile keeps only two non-secret lines: `credential_storage = daemon` and `credential_daemon = <name>`. The old plaintext session file under `~/.aws/login/cache/` is deleted.
- Sessions refresh in the background, and every request is logged locally with the **kernel-reported uid, pid and executable path**.
- A process always receives a **session that expires**, never the long-lived key behind it.
- Changing configuration, replacing or removing a credential, and enrolling a Touch ID key need `sudo` or Touch ID approval. Reads are not gated.

With **Strands Box**, the credential never enters the sandbox: the egress gateway asks credsd over a local socket, SigV4-signs the outbound request, and the agent only sees placeholder keys.

```toml
# box.toml
[egress.aws]
destinations = ["*.amazonaws.com"]
secret.ref = "credsd://oncall"
```

## 4. Preview scope (v0.3.0)

| Area | Status |
| --- | --- |
| Supported commands | `aws login`, `aws logout`, `aws configure` (new profile keys), `aws configure export-credentials`, `aws configure credential-daemon install/link/uninstall` |
| Credential sources | AWS Sign-In sessions, IAM access keys, IAM Identity Center (SSO), IAM Roles Anywhere, OAuth tokens, static API keys, JWTs |
| Not yet | **`aws sso login` (IAM Identity Center sign-in)**, `aws signup`, **moving an existing profile's keys** — all promised for later previews |
| SDKs | Do not understand the `credential_daemon` setting; use a `credential_process` line as a workaround |
| Scripted commands | `aws configure set` and `aws configure import --csv` keep writing to files |
| environments | Documented as **unavailable** — a `config.toml` containing an environment definition is invalid |
| Other | Credentials already issued stay valid for **at most 15 minutes** after sign-out. No Intel Mac build; no Windows |

Older SDKs (older Boto3, Terraform built on an older AWS SDK for Go, older IDE toolkits) fail with `Unable to locate credentials`. On EC2, ECS, EKS or CodeBuild many of them silently fall back to the **host role**, which is a different identity.

```bash
# Workaround for SDKs and older tools
aws configure set credential_process \
  "$(which aws) configure export-credentials --profile dev --format process" --profile dev
```

## 5. Storage backends

| Install | Backend | Hardware-protected | Note |
| --- | --- | --- | --- |
| macOS signed release, user scope | Data protection keychain | Yes | `credsd install --user` (LaunchAgent) |
| macOS source build, system scope | Secure Enclave | Yes | `sudo credsd install` (LaunchDaemon) |
| Linux with TPM 2.0 | TPM | Yes | systemd |
| Linux without a TPM | File (0600) | No | Must be chosen **explicitly**; relies on full-disk encryption such as LUKS |
| Windows | — | — | H1 2027 roadmap |

Check the actual backend with `credsd status`. On a host without a hardware TPM, installation **fails** rather than downgrading.

## 6. Where the announcement and the repository disagree

The scope-down ceiling for agent credentials is described differently by each source. Check it yourself before you rely on it.

| Source | Says |
| --- | --- |
| Security Blog (2026-12-04) | credsd applies an inline policy at issuance through `sts:GetScopedCredentials`, so the returned session is narrower than the role |
| `docs/overview.md` (v0.3.0) | "`agent` credentials are **not yet scoped down** and carry their role's full permissions"; the ceiling is "in development and **no release carries it yet**" |
| `docs/reference/commands.md` and the code (v0.3.0) | `creds boundary set/show/unset`, `creds get --policy`, and `crates/credsd-core/src/providers/scope.rs` all exist |

So within one release the overview and the command reference contradict each other. Independent write-ups (dev.to 2026-12-01, appqora 2026-12-03) flag the same gap.

```bash
creds boundary show --credential <name>
creds get --credential <name>     # fetch a session and check what it can do
```

**Practical stance**: do not build agent permission ceilings on this yet. Narrow the scope yourself with a dedicated IAM role that allows `sts:GetScopedCredentials`. credsd's audit log is best-effort telemetry that stays on the host; to tell agents from humans in CloudTrail, give the agent its **own credential and IAM role**.

## 7. What credsd is not

- **Not a general-purpose secret store.** No API to store and read arbitrary values; every secret belongs to one user on one machine.
- **Not an authorization system.** What a credential can do is decided by the IAM role behind it.
- **Not a sandbox.** It does not contain what a process does with the credential it receives.
- **Not protection from root.** Root, or code running as the daemon's own account, is inside the boundary.

## 8. Rollout order

1. **Assess** — run the check script below to count plaintext keys, session caches, shell exports and backup copies.
2. **Install** — `aws configure credential-daemon install`; profiles stay as they are.
3. **Seal sessions** — choose the daemon at `aws login`. The old `~/.aws/login/cache` file is removed.
4. **Migrate static keys** — `creds bootstrap --credential ci aws-iam-user --access-key-id ... --region ...`, point the profile at `credential_process`, delete the `~/.aws/credentials` entry, then **rotate in IAM**. Copies left in backups or dotfiles stay usable until you do.
5. **Separate agents** — one credential (`--identity-type agent`) and one IAM role per agent; with a sandbox, hand the credential to the egress layer instead of the agent.
6. **Clean the leftovers** — remove `AWS_ACCESS_KEY_ID` exports from `.bashrc`/`.zshrc`; SDKs read files and environment variables before `credential_process`.

## 9. Check script

`check_aws_creds_exposure.sh` runs **read-only** and never prints a secret (access keys are masked to the first and last four characters, secret keys are reported by length only).

- long-term access keys and file permissions in `~/.aws/credentials`
- `credential_storage` / `credential_process` distribution in `~/.aws/config`
- plaintext session caches under `~/.aws/login/cache` and `~/.aws/sso/cache`
- AWS key variables exported in shell profiles and present in the environment
- common backup and copy files in the home directory (depth 3)
- `credsd status` and `creds list` when installed

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-credential-daemon-credsd/check_aws_creds_exposure.sh
bash check_aws_creds_exposure.sh            # report
bash check_aws_creds_exposure.sh --csv      # CSV
bash check_aws_creds_exposure.sh --self-test
```

Exit codes: `0` no HIGH findings, `1` HIGH findings, `2` execution error. `--self-test` builds a temporary fixture and verifies 10 expectations.

## 10. Sources

- AWS Security Blog, "Introducing AWS Credential Daemon" (2026-12-04 21:57 UTC) — https://aws.amazon.com/blogs/security/introducing-aws-credential-daemon/
- AWS What's New, "AWS announces preview of AWS Credential Daemon" (2026-12-01) — https://aws.amazon.com/about-aws/whats-new/2026/12/aws-credential-daemon/
- AWS What's New, "AWS Sign-In introduces configurable Sign-in duration of up to 90 days" (2026-11-23) — https://aws.amazon.com/about-aws/whats-new/2026/11/configurable-aws-sign-in-duration/
- AWS CLI v2 User Guide, "Sealing credentials with AWS Credential Daemon" (checked 2026-12-04) — https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-credsd.html
- `aws/credential-daemon`, v0.3.0 / commit `78e957a` (2026-11-30) — https://github.com/aws/credential-daemon
- Cross-checks: dev.to (Damien Gallagher, 2026-12-01), appqora (2026-12-03), sascha-ms.de (2026-12-03), my2cents.ai (2026-12-02)
