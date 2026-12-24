# Argo CD advisory trio — a committed file runs commands on the repo-server, and Dex writes SSO secrets world-readable (as of 2026-12-25)

[한국어](README.md) | [English](README_en.md)

On 2026-12-15 the Argo CD project published two GitHub Security Advisories with patched releases, and on 2026-12-24 VulnCheck (as CNA) assigned **CVE-2026-159562**, **CVE-2026-159564** and **CVE-2026-159575** (an earlier Dex advisory from 2026-11-25 patched on 2026-11-24). Two are Critical command-execution issues on `argocd-repo-server` (and `argocd-commit-server` when the Source Hydrator is enabled); one writes the resolved Dex configuration — including plaintext SSO credentials — to `/tmp/dex.yaml` with `0644`.

> In one line: **Argo CD below 3.4.19 · 3.5.13 · 3.6.7 (Dex below 3.4.15 · 3.5.9 · 3.6.3) is vulnerable. One path triggers with only `applications,get`; the v1 and v2 lines get no patch. Check your version and `kustomize.buildOptions` now.** As of 2026-12-25 there is **no confirmed in-the-wild exploitation, no CISA KEV entry and no public PoC**.

## At a glance

| CVE / GHSA | Severity | Affected | Fixed | Summary |
| --- | --- | --- | --- | --- |
| **CVE-2026-159562** · [GHSA-32j2-vqvw-hj3m](https://github.com/argoproj/argo-cd/security/advisories/GHSA-32j2-vqvw-hj3m) (GHSA DB [GHSA-m992-v75w-c7fm](https://github.com/advisories/GHSA-m992-v75w-c7fm)) | CVSS 3.1 **9.9 Critical** · CVSS 4.0 **9.4** · CWE-59 | `1.8.0 < 2.0.0` · `2.0.0–2.14.21` (no patch) · `3.0.0 < 3.4.19` · `3.5.0 < 3.5.13` · `3.6.0 < 3.6.7` | **3.4.19 · 3.5.13 · 3.6.7** (2026-12-15) | Committed symlinks point into the clone's `.git` and overwrite `HEAD`; the next fetch runs a command from a committed Git config |
| **CVE-2026-159564** · [GHSA-43vj-mr2c-f2gw](https://github.com/argoproj/argo-cd/security/advisories/GHSA-43vj-mr2c-f2gw) (GHSA DB [GHSA-5m4x-mj2m-p4j2](https://github.com/advisories/GHSA-5m4x-mj2m-p4j2)) | CVSS 3.1 **9.9 Critical** · CVSS 4.0 **9.4** · CWE-88 | `2.1.0–2.14.21` (no patch) · `3.0.0 < 3.4.19` · `3.5.0 < 3.5.13` · `3.6.0 < 3.6.7` | **3.4.19 · 3.5.13 · 3.6.7** (2026-12-15) | Kustomize `helmCharts` `releaseName` argument injection (`--post-renderer=/bin/sh`) → repo-server RCE with only `applications,get` |
| **CVE-2026-159575** · [GHSA-8cfq-7w4v-ggm3](https://github.com/argoproj/argo-cd/security/advisories/GHSA-8cfq-7w4v-ggm3) (GHSA DB [GHSA-jmq5-8w58-phm7](https://github.com/advisories/GHSA-jmq5-8w58-phm7)) | Repo advisory Moderate **6.5** (CVSS 3.1) · CVE/GHSA DB **8.2 High** (CVSS 4.0) · CWE-538·CWE-732 | `0.3.3 < 2.0.0` · `2.0.0–2.14.21` (no patch) · `3.0.0 < 3.4.15` · `3.5.0 < 3.5.9` · `3.6.0 < 3.6.3` | **3.4.15 · 3.5.9 · 3.6.3** (2026-11-24) | Resolved Dex config (plaintext `$secret`s) written to `/tmp/dex.yaml` with `0644`; `argocd-dex gendexcfg -o` output too |
| **Common** | — | — | — | No in-the-wild exploitation · not in CISA KEV (2026.12.23) · no public PoC · full weaponized exploit for 159564 withheld |
| **Check script** | — | — | — | Read-only `check_argocd_exposure.sh` (`--self-test` **45/45**, `--json`, `--dir`, `--dex-file`, `--gitconfig`, exit 0/1/2, no network calls) |
| **DM keyword** | — | — | — | `ARGOCD3` |

Note: for **CVE-2026-159575** the argon project's own advisory rates it **Moderate 6.5 (CVSS 3.1)**, while the GitHub Advisory Database CVE entry and the CVE record (CNA VulnCheck) rate it **CVSS 4.0 8.2 High (CVSS 3.1 6.5 Medium)**.

## 1. CVE-2026-159562 — symlinks into `.git` overwrite `HEAD`

Original advisory `GHSA-32j2-vqvw-hj3m` (leoluz, 2026-12-15, Critical 9.9, CWE-59; reported by `@oss-scanner`). CVE published 2026-12-24 20:29 UTC by VulnCheck.

- The repo-server (and the commit-server when the Source Hydrator is enabled) writes files into its own clone of a repository. Its symlink check rejects links leaving the repository but **does not reject links into `.git`**.
- Two repo-server writes follow such a link: **inline Kustomize patches** (set on the Application or in the repository's `.argocd-source.yaml`) are added to `kustomization.yaml` and written back; a **Helm dependency marker** is written into the chart directory after building dependencies. The commit-server writes `hydrator.metadata`, `README.md`, `manifest.yaml` and `.gitattributes` when hydrating.
- Once `HEAD` is overwritten, Git treats the checked-out files as a bare repository, including a Git configuration file committed to the repository. **The next fetch runs a command from that configuration** as the server user.
- The repo-server user's environment includes the Redis password in standard manifests, and the clones of all repositories belong to the same user, so an attacker can read other projects' repositories and change manifests rendered for other projects. The overwritten clone is not repaired automatically — the command re-runs on later fetches until the clone is removed.
- Routes (from the advisory): **Kustomize** — a user who can view one Application (`applications,get`, e.g. built-in `role:readonly`) and push to any branch of the tracked repo; **Helm** — anyone who can push to a repo tracked by two Applications with Helm sources (needs to win a race, likely with a push webhook); **Source Hydrator** — anyone who can push to the hydrated branch (Beta, off by default, no race).
- **Fixed** in v3.6.7, v3.5.13, v3.4.19: Git uses a bare repository only when one is named explicitly (`safe.bareRepository=explicit`).
- **Workaround**: mount a custom `/etc/gitconfig` with `[safe] bareRepository = explicit` into `argocd-repo-server` and, if used, `argocd-commit-server`. Keep the image's Git LFS filter settings if you use Git LFS.

## 2. CVE-2026-159564 — Kustomize `helmCharts` `releaseName` argument injection

Original advisory `GHSA-43vj-mr2c-f2gw` (leoluz, 2026-12-15, Critical 9.9, CWE-88; submitted with AI assistance, reported by `@hoang-prod`). CVE published 2026-12-24 20:29 UTC.

- Requires an authenticated user with **`applications,get`** on a single Kustomize Application, Kustomize Helm support enabled (`--enable-helm` in `kustomize.buildOptions`) and Helm 3.
- Through `ApplicationService.GetManifestsWithFiles` the attacker uploads a Kustomization and a local Helm chart where:

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

helmCharts:
  - name: test
    releaseName: "--post-renderer=/bin/sh"
    nameTemplate: test
```

- Kustomize passes `releaseName` to `helm template` as a positional argument without a `--` separator, so Helm parses it as a flag. Helm 3's post-renderer runs the executable and feeds it the attacker-controlled rendered chart on stdin; a command substitution in the template executes and its output is returned in the API's `grpc-message` response (advisory PoC: `$(hostname >&2)`; a full weaponized exploit script is withheld).
- **No sync or deployment is needed** — it happens during manifest generation. The repo-server serves multiple Applications and repositories, so repository contents, credentials and other data handled by the service can be exposed.
- **Fixed** in v3.6.7, v3.5.13, v3.4.19: a helm wrapper installed ahead of `helm` on the `kustomize build` subprocess refuses `--post-renderer` flags and invalid release names. Kustomize v5.8.2+ also rejects flag-like release names.
- **Workaround**: remove `--enable-helm` from `kustomize.buildOptions` in `argocd-cm` if Kustomize's Helm integration is not needed, or replace the bundled kustomize binary with v5.8.2+.

## 3. CVE-2026-159575 — `/tmp/dex.yaml` with plaintext SSO secrets, `0644`

Original advisory `GHSA-8cfq-7w4v-ggm3` (crenshaw-dev, shown as 2026-11-25, Moderate 6.5; reported by `@Wernerina`). Fixed in v3.6.3, v3.5.9, v3.4.15 (2026-11-24); later issued as CVE-2026-159575 (2026-12-24 20:29 UTC, CVSS 4.0 **8.2 High** · CVSS 3.1 6.5 Medium).

- When Dex is enabled, `argocd-dex-server` builds the Dex configuration from `argocd-cm`, resolves every `$secret` reference to plaintext and writes it to `/tmp/dex.yaml` with world-readable **`0644`**. `argocd-dex gendexcfg -o <file>` writes the same content with the same permissions.
- The file holds the OAuth2 client secret Argo CD uses with Dex and every connector credential: OIDC client secrets, GitHub and GitLab OAuth application secrets, LDAP bind passwords and anything referenced from `dex.config`.
- **Local access is required**: running code in the `argocd-dex-server` container or another container/process that mounts the `/tmp` volume **under a different user ID than Dex**, or a local account on a machine where an operator ran `argocd-dex gendexcfg -o`. In the default installation `/tmp` in the Dex pod is a dedicated volume used only by the Dex container, so exposure depends on extra sidecars, shared volumes or multi-user hosts. Anyone running as the Dex user or root on the node could read the file regardless — the fix does not change that.
- With these secrets an attacker can authenticate to upstream identity providers as Argo CD's registered application, expose any OAuth application shared with other services, and pose as Argo CD's client to Dex. Affected from `0.3.3`; `0.3.2` and earlier are not, and the 3.3 line and older are out of support with no patch.
- **Fixed**: patched versions write the file so only its owner can read and write (`0600`) — both `/tmp/dex.yaml` and `argocd-dex gendexcfg -o` output. No SSO configuration change is needed.
- **Workarounds**: do not add sidecars/containers that mount the Dex `/tmp` volume under a different user ID · write `argocd-dex gendexcfg -o` output to a directory only you can read (or run with `umask 077`) and delete it when done · if you do not need Dex, use your existing OIDC provider directly and do not run `argocd-dex-server`.

## 4. Who is exposed

| CVE | Affected | Condition / exception |
| --- | --- | --- |
| **159562** | `1.8.0 < 2.0.0`, `2.0.0–2.14.21`, `3.0.0 < 3.4.19`, `3.5.0 < 3.5.13`, `3.6.0 < 3.6.7` | v1.7.14 and earlier not affected · no patch for v1 1.8.0+ and v2 · Kustomize route needs `applications,get` + push, Helm route two Helm-source Applications + race, Source Hydrator Beta (off by default) |
| **159564** | `2.1.0–2.14.21`, `3.0.0 < 3.4.19`, `3.5.0 < 3.5.13`, `3.6.0 < 3.6.7` | Kustomize Application with **`--enable-helm`** + Helm 3 + `applications,get` · removing the flag or Kustomize 5.8.2+ closes the path |
| **159575** | `0.3.3 < 2.0.0`, `2.0.0–2.14.21`, `3.0.0 < 3.4.15`, `3.5.0 < 3.5.9`, `3.6.0 < 3.6.3` | Dex enabled + different UID can reach the `/tmp` volume or gendexcfg output · default install has a Dex-only `/tmp` volume |
| **Fixed** | — | 159562·159564 → **3.4.19 / 3.5.13 / 3.6.7** (2026-12-15) · 159575 → **3.4.15 / 3.5.9 / 3.6.3** (2026-11-24) |

The 2026-12-15 releases also carry other Argo CD security fixes: stored XSS in the status badge (`GHSA-88wr-8qw5-5gwv`, High), client-supplied extension headers forwarded to backends (`GHSA-fjhc-m6c2-3224`, High), and more. The 2026-11-24 releases fixed seven advisories including the Dex item and Helm release name template evaluation (`GHSA-v2hj-322q-6cg4`). Upgrade to the latest patch release in one step.

## 5. What to do now

1. **Check versions** — `kubectl -n argocd get deploy -o yaml | grep -E 'argocd.*:v?[0-9]'` or `check_argocd_exposure.sh --dir ./argocd`.
2. **Upgrade** — 3.4.19 · 3.5.13 · 3.6.7 (if coming from before 2026-11-24, the Dex fix 3.4.15 · 3.5.9 · 3.6.3 is included).
3. **Check `--enable-helm`** in `argocd-cm` `kustomize.buildOptions`; remove it if Kustomize Helm is not needed, or use Kustomize 5.8.2+.
4. **Temporary workaround** — `/etc/gitconfig` with `[safe] bareRepository = explicit` on repo-server and (if used) commit-server; keep Git LFS filter settings.
5. **Repositories** — look for symlinks into `.git` and `helmCharts.releaseName` starting with `--`.
6. **Dex** — `dex.config` present, extra containers sharing `/tmp`, `/tmp/dex.yaml` mode `0644`.
7. **After patching** — delete repo-server's cached clones; an overwritten clone is not repaired automatically.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/104_argocd_rce_dex_secret_dec2026/check_argocd_exposure.sh
bash check_argocd_exposure.sh --self-test        # 45 checks
bash check_argocd_exposure.sh --dir ./argocd --json
kubectl -n argocd get deploy,cm -o yaml > argocd-dump.yaml
bash check_argocd_exposure.sh --dir . --dex-file ./dex.yaml --gitconfig ./gitconfig
```

## 6. Check script — `check_argocd_exposure.sh`

Read-only: it only reads YAML/Helm/Kustomize files, the repo directory and a local dex file. No network calls, no Kubernetes API calls, no changes.

- **Version verdicts**: finds Argo CD image tags (`quay.io/argoproj/argocd:vX.Y.Z`, `argoproj/argocd:...`) and Argo CD Helm values `tag`; classifies against 3.4.19·3.5.13·3.6.7 (159562/159564) and 3.4.15·3.5.9·3.6.3 (159575). Marks v1 1.8.0+ and v2 ≤2.14.21 as "no patch".
- **Condition checks**: `--enable-helm` in `kustomize.buildOptions` · `helmCharts` `releaseName` starting with `--` · symlinks into `.git` · `dex.config` and `argocd-dex-server` with 2+ containers · `dex.yaml` world-readable mode · `--gitconfig` `safe.bareRepository = explicit`.
- **Exit codes**: 0 OK · 1 action needed (HIGH/WARN) · 2 cannot determine. Options: `--dir`, `--dex-file`, `--gitconfig`, `--json`, `--quiet`, `--self-test` (45 checks).
- Limits: does not inspect digest-only image references, live cluster state, who holds `applications,get`, or repository history. Use the output as a guide and confirm version/config directly.

## 7. Confirmed / unconfirmed

**Confirmed (direct reads 2026-12-25 08:20–08:35 KST)**: GHSA-32j2-vqvw-hj3m (2026-12-15, Critical 9.9) · GHSA-43vj-mr2c-f2gw (2026-12-15, Critical 9.9) · GHSA-8cfq-7w4v-ggm3 (2026-11-25, Moderate 6.5) — affected ranges, fixed versions, routes and workarounds. GitHub Advisory Database GHSA-m992-v75w-c7fm / GHSA-5m4x-mj2m-p4j2 / GHSA-jmq5-8w58-phm7 (2026-12-24; CVSS 4.0 9.4 / 9.4 / 8.2). CVE records (CNA VulnCheck, 2026-12-24 20:29 UTC; CWE-59 / CWE-88 / CWE-538). Releases v3.6.7/v3.5.13/v3.4.19 (2026-12-15) and v3.6.3/v3.5.9/v3.4.15 (2026-11-24) with matching changelog items. NVD (2026-12-24, Received). **Not known to be exploited in the wild · not in CISA KEV (2026.12.23) · no public PoC.**

**Unconfirmed**: real-world exploitation, number of exposed clusters, actual attacker payloads, full 159564 exploit details, any Dex exposure case beyond the advisory's conditional description.

**Sources**: the three GHSA advisories (github.com/argoproj/argo-cd/security/advisories), github.com/advisories GHSA-m992-v75w-c7fm · GHSA-5m4x-mj2m-p4j2 · GHSA-jmq5-8w58-phm7, cve.org CVE-2026-159562 · 159564 · 159575, nvd.nist.gov, github.com/argoproj/argo-cd/releases/tag/v3.6.7 · v3.5.13 · v3.4.19.

> **Newspic Partners**: no affiliate link included for this post (partners search login `NO_LOGIN`).
