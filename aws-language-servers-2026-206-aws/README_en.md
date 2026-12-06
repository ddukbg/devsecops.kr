# Amazon Q Developer · Language Servers for AWS 5-CVE Advisory (`2026-206-AWS`)

English | [한국어](README.md)

Verified as of: **2026-12-06 (KST)**  
DM Keyword: `AWSLSP`

On December 1, 2026 (PST), AWS published Security Bulletin **`2026-206-AWS`** covering five vulnerabilities (`CVE-2026-137931` through `CVE-2026-137935`) in **Language Servers for AWS** (`@aws/lsp-codewhisperer`), the open-source runtime powering Amazon Q Developer agentic chat across VS Code, JetBrains, Eclipse, and Visual Studio.

---

## Plain-English Analogy

Think of the IDE security guard checking badges before running tools inside a project room:

1. **MCP Consent Bypass (`CVE-2026-137931` & `137932`)**: The guard was supposed to verify both the tool's config fingerprint **AND** the room location, but checked **OR** instead—or omitted merged environment variables and headers from the badge fingerprint.
2. **Code Review OS Command Injection (`CVE-2026-137933`)**: Unsanitized special characters in a file path were handed directly to a shell command by a code review tool that runs **without an approval prompt**, even when the user never asked for a code review.
3. **Symlink Boundary Escape (`CVE-2026-137934` & `137935`)**: A symbolic link inside the workspace acted like a hidden backdoor to sensitive host directories (`~/.aws`, `~/.kube`), and the guard either failed to resolve the symlink before checking boundaries or treated a dangling symlink (non-existent target) as safely inside the workspace.

---

## Summary of All 5 CVEs

Cross-verified across AWS Security Bulletin `2026-206-AWS`, GitHub Security Advisories (`Amazon-Q-Developer/language-servers`), and NIST NVD 2.0 API:

| CVE / GHSA | CWE | Issue | CVSS 3.1 / 4.0 | Affected (LSP / npm) | Fixed In | Trigger Conditions & Exceptions |
| --- | --- | --- | --- | --- | --- | --- |
| **CVE-2026-137931**<br>`GHSA-g7wj-xm2j-mhq3` | CWE-1023 | Incomplete MCP consent fingerprint (env vars/headers omitted; incomplete fix for `CVE-2026-12957`) | 7.8 / 7.3 (High) | `>= 1.65.0, < 1.78.0`<br>`>= 0.0.113, < 0.0.127` | `1.78.0`<br>`0.0.127` | Requires registry mode + previously approved npm/PyPI MCP server. **Direct command/args or container-image MCP configs are unaffected.** |
| **CVE-2026-137932**<br>`GHSA-jx5v-92wj-37jp` | CWE-480<br>CWE-863 | MCP consent check accepted fingerprint **OR** workspace (incomplete fix for `CVE-2026-12957`) | 7.8 / 7.3 (High) | `>= 1.65.0, < 1.71.0`<br>`>= 0.0.113, < 0.0.120` | `1.71.0`<br>`0.0.120` | Requires prior approval of an MCP server with the same name (modified in same workspace or copied with relative command into another workspace). |
| **CVE-2026-137933**<br>`GHSA-x53h-xqf8-8m93` | CWE-78 | OS command injection in code review tool | 7.8 / **8.5** (High) | `< 1.81.0`<br>`>= 0.0.65, < 0.0.130` | `1.81.0`<br>`0.0.130` | **Runs without approval prompt; user does not need to request a code review.** **Affects VS Code & JetBrains only** (Eclipse & Visual Studio unaffected). |
| **CVE-2026-137934**<br>`GHSA-j73h-965f-wh4f` | CWE-59 | Shell command tool symlink workspace read bypass | 5.5 / 6.7 (Medium) | `< 1.81.0`<br>`>= 0.0.33, < 0.0.130` | `1.81.0`<br>`0.0.130` | Bypass affects commands classified as read-only only; modifying/destructive/network commands still require approval. |
| **CVE-2026-137935**<br>`GHSA-m5cv-9xgc-5v4v` | CWE-61 | Dangling symlink arbitrary file creation outside workspace (incomplete fix for `CVE-2026-12958`) | 7.8 / **8.5** (High) | `>= 1.69.0, < 1.74.0`<br>`>= 0.0.117, < 0.0.123` | `1.74.0`<br>`0.0.123` | Target file must not already exist and parent directory must be writable. Silent overwrite of existing files is not established. |

---

## Operational Notes

- **Exploitation / KEV**: No public weaponized PoC or active in-the-wild exploitation reported as of 2026-12-06; not listed in CISA KEV.
- **Workarounds**: **None available.** Upgrading to **Language Servers for AWS `>= 1.81.0`** (`@aws/lsp-codewhisperer >= 0.0.130`) and restarting the IDE is required.
- **Cloud / EKS Impact**: Not a vulnerability in AWS managed services (EKS/EC2/IAM control planes). However, commands execute with the **local developer's OS user privileges**, placing `~/.aws/credentials`, `~/.aws/sso/cache`, `~/.kube/config`, `~/.ssh`, and Terraform state directly within blast radius.
- **Hidden Operational Trap**: The Amazon Q Developer IDE plugin version alone does **not** indicate which Language Servers runtime version is active. Air-gapped, proxied, pinned-runtime, or fallback setups may silently stay on vulnerable runtimes.

---

## Read-Only Audit Script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-language-servers-2026-206-aws/check_aws_lsp_exposure.sh
bash check_aws_lsp_exposure.sh --dir /path/to/workspace
bash check_aws_lsp_exposure.sh --dir /path/to/workspace --csv
```

## Primary References

- AWS Security Bulletin `2026-206-AWS`: https://aws.amazon.com/security/security-bulletins/2026-206-aws/
- GitHub Security Advisories (`Amazon-Q-Developer/language-servers`): `GHSA-g7wj-xm2j-mhq3`, `GHSA-jx5v-92wj-37jp`, `GHSA-x53h-xqf8-8m93`, `GHSA-j73h-965f-wh4f`, `GHSA-m5cv-9xgc-5v4v`
- Release `v1.81.0`: https://github.com/Amazon-Q-Developer/language-servers/releases/tag/v1.81.0
