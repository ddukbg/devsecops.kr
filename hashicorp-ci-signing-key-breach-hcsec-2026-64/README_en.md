# HashiCorp CI compromise — release signing keys exposed (HCSEC-2026-64)

[한국어](README.md) | [English](README_en.md)

On 5 December 2026 HashiCorp identified malicious activity in its CI systems. The investigation found that **credentials used to sign and ship releases left the CI environment**. HashiCorp published `HCSEC-2026-64` on 7 December 2026 at 18:51 UTC and **restricted new software releases**. This folder collects what teams running Terraform, Vault, Consul and Packer need to check now.

- Official bulletin: <https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844>
- First disclosure: Aikido Security, 2026-12-07 — <https://www.aikido.dev/blog/stolen-hashicorp-release-keys-users-at-risk>
- Second analysis: StepSecurity, 2026-12-07 — <https://www.stepsecurity.io/blog/hashicorp-ci-bot-compromise-timeline>
- Press: BleepingComputer, 2026-12-07 — <https://www.bleepingcomputer.com/news/security/hashicorp-github-breach-exposes-keys-used-to-publish-software/>

> This is not a CVE. It is a **supply-chain compromise** of the build, signing and distribution path, so the action is not "patch and close" but "do not take a new release until the key rotation is confirmed".

## At a glance

| Item | Detail |
| --- | --- |
| First observed | 2026-12-05 (Saturday) 13:59 UTC, first malicious branch push |
| Accounts | `hc-github-team-secure-vault-core` (created 2021-04), `hashibot-web` (2020-03) — long-lived machine users, not GitHub Apps |
| Spread | Malicious branches, workflows and Go tests pushed to 12 `hashicorp` repositories |
| Confirmed credential exposure | 6 repositories (Vault, Packer, dev-portal, terraform-provider-aws/google/azurerm), plus `terraform-provider-hcp` highly likely |
| Published artefacts | No malicious code found on default branches, release branches, published releases or the production developer site (as of 12-07) |
| Current state | HashiCorp has restricted new releases and is rotating credentials. No rotation-complete notice yet |
| Practical action | Pin to versions published before 12-05, hold automatic upgrades, commit `.terraform.lock.hcl`, hunt the IOCs in logs |

## What happened

1. **13:59:38 UTC** — `hc-github-team-secure-vault-core` created `probe-6223-vault-31` in `hashicorp/vault` and ran a workflow named `docs-check`. It read eight repository secrets (AWS CI keys, three Artifactory credentials, `ELEVATED_GITHUB_TOKEN`, a Consul licence) and POSTed them to an `lhr.life` tunnel, succeeding in seven seconds. The branch was deleted two minutes later.
2. **From 14:07 UTC, over three hours** — `probe-*` branches spread to `consul`, `hcp`, `enos`, `go-discover` and the `terraform-provider-aws`, `-google`, `-google-beta`, `-azurerm` and `-hcp` repositories. Push triggers were scoped to each branch, so default branches were never touched, and workflow names looked routine (`docs-link-check`).
3. **Pivot through pull requests** — where branch workflows did not reach the wanted secrets, the attacker opened a PR so the repository's own test jobs ran the payload. `zz_probe_6404_test.go` (azurerm) and `zz_probe_6582_test.go` (hcp) collect the job environment the moment the Go test binary starts. Most PRs were closed within seconds of opening.
4. **From 18:47 UTC, a second account** — `hashibot-web` replaced the preview-URL registration script in `dev-portal` with an environment dump and sent the Vercel token, team ID and CloudIDP key to webhook.site; it also edited `next.config.ts` so the Vercel build collected secrets, and in `packer` printed acceptance-test AWS keys hex-encoded into the public job log. GitHub masks the original values, not encoded copies.
5. **What failed for the attacker** — HashiCorp's CI Vault refused connections from GitHub-hosted runners, so no Vault login succeeded; AWS STS rejected the `enos` role assumptions with `InvalidIdentityToken`; GitHub's suspicious-workflow detection held some `probe6404` runs.

## What was taken

Credentials confirmed per repository (Aikido classification):

| Repository | Credentials |
| --- | --- |
| `terraform-provider-google` | `HC_RELEASES_KEY_PROD`, `HC_RELEASES_KEY_STAGING`, `SIGNORE_CLIENT_ID` / `SIGNORE_CLIENT_SECRET`, `HASHI_SIGNORE_GITHUB_TOKEN`, `HASHI_RELEASES_GITHUB_TOKEN`, `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN`, two release-host values |
| `vault` | AWS CI access keys and a role ARN, three Artifactory credentials, `ELEVATED_GITHUB_TOKEN`, a Consul licence |
| `terraform-provider-azurerm` | Azure service principal certificate and password |
| `terraform-provider-aws` | GitHub App private key, Slack / Jira / TeamCity credentials, an HCP Vault OIDC token |
| `dev-portal` | Vercel API token and team ID, CloudIDP preview deployment private key |
| `packer` | Acceptance-test AWS access key, secret key and role ARN |
| `terraform-provider-hcp` | HCP service principal used by acceptance tests (highly likely) |

`HC_RELEASES_KEY_PROD` and `SIGNORE_*` sign releases; the Artifactory credentials publish build artefacts; the registry sync token feeds the Terraform Registry; the Vercel token can change download links and install instructions on `developer.hashicorp.com`.

## Why it matters

Terraform verifies provider release signatures and checks the checksums recorded in your lock file. **If the signing key is stolen, a valid signature on a new release is no longer evidence of trust**, because the attacker can sign like the vendor.

- Checksums already in your lock file still protect the versions you run today. Your current version is fine; the next one is the risk.
- As of 7 December 16:23 UTC no affected project had published a release since the compromise (StepSecurity).

## What to do now

1. **Pin versions** — commit `.terraform.lock.hcl` and pin affected projects to releases published before 5 December.
   - `terraform-provider-aws` **v6.75.0** (3 Dec) · `terraform-provider-azurerm` **v5.16.0** (3 Dec) · `terraform-provider-google` / `google-beta` **v8.12.0** (17 Nov)
   - `terraform-provider-hcp` **v0.115.0** (22 Oct) · `Consul` **v2.1.1** (1 Dec) · `Vault` **v2.2.2** (12 Nov)
2. **Hold automatic upgrades** — pause Dependabot / Renovate Terraform updates, `terraform init -upgrade` and `:latest` image tags until the investigation closes.
3. **Hunt logs** — search CI, VCS and proxy logs for the five official IOCs and the attacker commit email.
4. **Check install commands** — verify any install command or download link copied from `developer.hashicorp.com` against another source (the Vercel token was taken).
5. **Judge new releases** — do not pass a release on signature verification alone. Check the normal release channel, matching tag, changelog and announcement. A release published at an unusual time or by an unusual account is suspect.

## Indicators of compromise (HashiCorp official)

| Type | Value |
| --- | --- |
| IP | `154.192.25.245`, `32.197.127.15`, `84.75.40.249` |
| Domain | `euploading.com`, `app.lhr.life` |
| Additional (Aikido / StepSecurity) | `82.47.0.124`, `webhook.site`, `*.lhr.life` tunnels |
| Attacker commits | `Vault Automation <github-team-secure-vault-core@ibm.com>` (the real bot uses `@hashicorp.com`) |
| Attacker branch patterns | `probe-[0-9]{4}-*`, `ci/envprobe-*`, `ci/awsex-*`, `ci/preview-env-*` |
| Workflow names | `docs-check`, `docs-link-check`, `probe6404`, `ci-exfil-17396`, `zz-probe-*.yml` |
| Log markers | `PROBE6404B:`, `B64:<n>:`, `PROBE_TOTAL:` |

As of 7 December 16:23 UTC, eight attacker branches were still live in `vault`, `consul`, `enos`, `terraform-provider-google`, `dev-portal` and `packer`. Repository owners should check for them.

## Check script

`check_hashicorp_pinning.sh` — read-only, changes nothing.

```bash
# check version pinning in a repository
./check_hashicorp_pinning.sh .

# search CI / audit logs for the IOCs
./check_hashicorp_pinning.sh --log ./ci-2026-12-05.log .

# verify the script itself (11 fixture cases)
./check_hashicorp_pinning.sh --self-test
```

It checks ① presence of `.terraform.lock.hcl` ② loose version constraints (`>=`, `~>`) in `.tf` ③ HashiCorp provider versions in the lock file against the pre-12-05 baseline ④ Dependabot / Renovate automatic upgrade settings ⑤ `terraform init -upgrade` and `:latest` in workflows ⑥ the five IOCs and the attacker commit email in a log file. It exits 1 on any warning or risk, so it can be used as a CI gate.

## What this document does not establish

- **Initial access.** How the two bot tokens were obtained is not public. StepSecurity suggests the `hashibot-web` token may have been harvested during the attack, but that is a hypothesis.
- **Rotation completion.** HashiCorp says rotation is in progress; no completion notice exists as of the 2026-12-07 18:51 UTC bulletin.
- **Safety of future releases.** No release has shipped since the compromise, so there is no case to judge.
- **Private repositories such as `hashicorp/vault-enterprise`.** The attacker referenced a branch there as a reusable workflow; whether anything was pushed is not visible in public data.
- **Pinned versions for Packer and enos.** StepSecurity did not list their latest pre-12-05 releases.

## References

- HashiCorp HCSEC-2026-64: <https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844>
- Terraform Dependency Lock File: <https://developer.hashicorp.com/terraform/language/files/dependency-lock>
- Terraform Registry: <https://registry.terraform.io/>
- Aikido Security: <https://www.aikido.dev/blog/stolen-hashicorp-release-keys-users-at-risk>
- StepSecurity timeline: <https://www.stepsecurity.io/blog/hashicorp-ci-bot-compromise-timeline>
- BleepingComputer: <https://www.bleepingcomputer.com/news/security/hashicorp-github-breach-exposes-keys-used-to-publish-software/>

Compiled at 2026-12-07 22:00 UTC. Check the HashiCorp bulletin for later changes.
