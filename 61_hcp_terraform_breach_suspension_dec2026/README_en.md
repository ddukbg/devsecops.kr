# Unauthorized access in HCP Terraform — services suspended (`HCSEC-2026-64`, 2026-12-11)

[한국어](README.md)

On **2026-12-09 16:13 UTC** HashiCorp confirmed unauthorized access inside the HCP Terraform environment (formerly Terraform Cloud) and **suspended the service**. The notice sits in the same bulletin as the 12-05 CI incident (`HCSEC-2026-64`) but as a separate entry, and HashiCorp has not said whether the two are connected. Facts checked **2026-12-11 08:00 KST**.

> **Summary**: the status page still reads **Investigating · Full outage** at 08:00 KST on 12-11, with a **single update** posted since the disclosure — **31 hours** in. Two components are down, **HCP Terraform and HCP Waypoint**. The bulletin states **self-managed and on-premises products are out of scope**. Whether customer state, variables or secrets were accessed, and when the service returns, are not public.

## At a glance

| Item | Detail |
| --- | --- |
| Bulletin | `HCSEC-2026-64` (published 12-07, **updated 12-09**), entry dated 12-09 16:13 UTC |
| Status page | `status.hashicorp.com/incidents/01M9DS6RZCX399J3JDHHHVJ65W` — **Investigating · Full outage** |
| Components affected | **HCP Terraform**, **HCP Waypoint** |
| Outage start | 2026-12-09 16:13 UTC (2026-12-10 01:13 KST) |
| Elapsed at check | 2026-12-11 08:00 KST → **~31 hours**, **one** status update |
| Restoration | **not announced** |
| Intrusion start / path | **not disclosed** |
| Customer data | **unconfirmed** (bulletin: clients will be notified if impact is determined) |
| Link to the CI incident | **unconfirmed** (same bulletin, separate entry) |

## 1) What happened

- **12-05**: HashiCorp identified malicious activity in its CI systems. Two bot accounts (`hc-github-team-secure-vault-core`, `hashibot-web`) pushed secret-stealing workflows to 12 repositories; credentials left the CI environment of at least six repositories (Vault, Packer, the developer portal, and the AWS/GCP/Azure Terraform providers), as Aikido Security reported on 12-07.
- **12-07 18:51 UTC**: first `HCSEC-2026-64` bulletin — release restrictions and five indicators of compromise.
- **12-08 21:49 UTC**: update — **no evidence the Signore1 signing key was compromised or exfiltrated**, no unauthorized release signing between 12-04 and 12-08, repository and Vault release integrity verified. The bulletin stresses the assessment covers only the systems and artifacts examined.
- **12-09 16:13 UTC**: the same bulletin adds **unauthorized access within the HCP Terraform environment** and the service suspension. The status page lists `HCP Terraform` and `HCP Waypoint` as **Full outage**.
- **12-10 – 12-11**: no further bulletin or status update. A separate `HCP Registry Availability` incident (5xx responses that broke `terraform init`) ran from 12-10 00:46 UTC and was **resolved at 03:45 UTC**; it is not this outage.

## 2) Scope drawn by the bulletin

| | |
| --- | --- |
| **Affected** | HCP Terraform (remote runs, state, workspaces), HCP Waypoint |
| **Not affected** | Self-managed / on-premises **Vault, Terraform, Packer, Boundary, Consul, Nomad** |
| **Verified** | Releases on `releases.hashicorp.com` and IBM Passport Advantage; HashiCorp-maintained Terraform providers (AWS, Azure, GCP) and Vault plugins |
| **Out of scope** | Third-party, community and partner providers — they do not run through HashiCorp CI or signing |

In short: teams running `terraform plan`/`apply` **on HCP Terraform** are blocked on runs, state and workspace APIs. Pipelines using a local or self-hosted backend are not stopped by this outage. **Dynamic Provider Credentials**, however, are issued by HCP Terraform, so no new short-lived credentials are minted until the service returns.

## 3) Why state and variables come first

HCP Terraform holds more than a run console:

- **State**: full resource attributes, which can include initial database passwords, API tokens and private keys in plaintext.
- **Workspace variables and variable sets**: standing cloud access keys and provider credentials.
- **User, team, organization and agent tokens**: the authority to read or change state, workspaces and APIs.
- **VCS connections**: which repositories a workspace can reach.

HashiCorp has not said who touched any of these. The work that can be done now is therefore not waiting, but **deciding what to rotate and who owns each credential** — the same direction Aikido Security recommends.

## 4) Four steps for teams

1. **Inventory**: list secrets in workspace variables, variable sets and state by file and key name, with an owner and a rotation path for each.
2. **Tokens**: list user, team, organization and agent tokens by where they are used, plus how to revoke and reissue. Organization and team tokens are the widest and should come first.
3. **Cloud-side permissions**: for Dynamic Provider Credentials, review **IAM roles and trust policies** — without long-lived keys, a broad role still grants the same authority. Check the reach of VCS connections too.
4. **Audit logs**: in CloudTrail, Azure Activity Log and Google Cloud Audit Logs, look for calls made with Terraform's roles or keys that do not match your own runs. HCP Terraform audit trails can be reviewed once the service is back.

HashiCorp's standing guidance (12-07 / 12-08 bulletins): review activity logs against the published IOCs, **pin dependencies with lock files**, use official distribution channels, and **pause automated upgrades of Terraform, providers and other HashiCorp software** until the investigation ends.

## 5) Check script

`check_tf_secrets_audit.sh` — **read-only**. It creates and changes nothing and never calls Terraform.

```bash
bash check_tf_secrets_audit.sh --self-test        # runs 11 assertions against a temp fixture
bash check_tf_secrets_audit.sh                    # current directory
bash check_tf_secrets_audit.sh --dir /srv/infra   # a specific repository
```

| ID | Meaning | Severity |
| --- | --- | --- |
| `STATE_PRESENT` | state file on disk | check |
| `STATE_TRACKED` | state tracked by git (plaintext in history) | **act now** |
| `STATE_SECRET_KEYS` | secret-looking **key names** in state (values never printed) | **act now** |
| `GITIGNORE_TFSTATE` | no `*.tfstate` rule | check |
| `TFVARS_SECRET` | plaintext secret variable in tfvars | check |
| `LOCK_MISSING` | module directory without `.terraform.lock.hcl` | check |
| `AUTO_UPGRADE` | Dependabot/Renovate configured for Terraform upgrades | check |
| `HCP_BACKEND` | traces of `cloud` / `backend "remote"` (HCP Terraform usage) | info |
| `ENV_PLAINTEXT` | credentials in `.env` | check |

Exit codes: `0` clean, `1` review recommended, `2` act now.

## 6) Not public

- When and how the attackers entered, and which credentials were used.
- Whether customer **state, variables or secrets** were accessed, and how many customers are affected.
- Whether this is connected to the **12-05 CI incident**, or whether stolen CI credentials were used here.
- **Restoration timing**; HashiCorp only promises regular updates on resumption.

## 7) Sources

- HashiCorp bulletin `HCSEC-2026-64` — <https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems-updated-december-9-2026/78844>
- HashiCorp status page, incident `01M9DS6RZCX399J3JDHHHVJ65W` — <https://status.hashicorp.com/incidents/01M9DS6RZCX399J3JDHHHVJ65W>
- Aikido Security, 2026-12-09 (updated 12-10) — <https://www.aikido.dev/blog/hcp-terraform-unauthorized-access>
- BleepingComputer, 2026-12-09 — <https://www.bleepingcomputer.com/news/security/hashicorp-confirms-terraform-cloud-breach-suspends-services/>
- TechTarget, 2026-12-10 — <https://www.techtarget.com/news/hashicorp-takes-hcp-terraform-offline-after-confirmed-intrusion/877029/>
- Wikitree (Korean), 2026-12-10 — <https://www.wikitree.co.kr/articles/1182109>

Related article (Newspic): <https://im.newspic.kr/9vw8WB0>

[Notice] Newspic Partners affiliate link; clicking may earn a commission.
