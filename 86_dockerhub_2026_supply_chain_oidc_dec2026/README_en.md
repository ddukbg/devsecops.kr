# Docker Hub 2026 — Security Metadata · Sandbox Kits · GitHub Actions OIDC

[한국어](README.md) | [English](README_en.md)

A summary of Docker's year-end post "What we shipped on Docker Hub in 2026" (2026-12-18), Docker Docs and the live Docker Hub pages checked on 2026-12-20. The core change of 2026 is that **AI coding agents became the first point of contact that picks images**, and Docker Hub responded with ① security metadata shown in the web UI, ② server-side rendering (SSR) for image, tag and search pages, ③ **Sandbox Kits** that package a coding agent environment as an OCI image plus a November **Launch** button, and ④ GitHub Actions **OIDC** short-lived tokens and organization controls.

> Bottom line: **Docker Hub displays security metadata exactly as the publisher attached it and does not verify whether a signature is valid or who signed it.** Verify separately with a tool such as `cosign` before deployment.

## At a glance

| Item | Details |
| --- | --- |
| Published | Docker Blog "What we shipped on Docker Hub in 2026" (2026-12-18, Dan Berezin Stelzer) · Docker Hub release notes 2026-12-18 |
| Scale | Docker Hub **20 billion+ pulls per month** (Docker) · Sandbox kits search **867**, Cloud filter **134** (checked 2026-12-20) |
| Security metadata | Indicators in search results, repository listings and tag lists; the tag page `Security metadata` tab lists signatures, SBOMs and provenance attestations |
| Verification | **Docker does not verify.** Docs: "Docker doesn't verify that a signature is valid or check who signed it." → verify yourself with `cosign` or `ORAS` |
| Sandbox Kits | Agent, tools and access policies packaged as one OCI image. The November 2026 `Launch` button starts a Docker Agentic Platform cloud sandbox from Docker Hub |
| CI auth | GitHub Actions **OIDC** short-lived tokens (issued per run, expire in minutes, not reusable). Docker Team/Business/DHI/DSOS organizations only, GitHub only |
| Org controls | `Disable public repositories` (block new public repos in the org, Business) · `Namespace access control` (block pushes and new repos in personal namespaces, Business) |
| Check script | Read-only `check_docker_supply_chain.sh` (`--self-test` 29/29, `--json`) |

## 1. The first contact is now an AI coding agent

- Docker Hub serves more than **20 billion pulls a month**. Docker says that in 2026 coding agents got good enough to make decisions developers used to make — choosing a base image, configuring a development environment and running tests — and that the first interaction with a Docker Hub repository is increasingly through an agent.
- Content on Docker Hub expanded beyond container images to include **models, MCP servers and sandbox kits**.
- **Server-side rendering**: many coding agents fetch pages without executing JavaScript, so image, tag and search pages now include repository descriptions, tags and metadata in the **initial HTML response**.
- **Self-service Verified Publisher**: vendors apply directly on Docker Hub; Docker reviews each application (release note 2026-08-20).

## 2. Security metadata — what the UI shows and where verification starts

### What the UI shows

- **Search results and repository listings**: a shield icon marks images with security metadata.
- **Tag lists**: a green dot marks tags with metadata; select a tag in the security summary and choose `View security metadata`.
- **Tag page `Security metadata` tab**: lists the signatures, SBOMs and provenance attestations the publisher attached to that version, as a Table (type, digest, size, annotations) or Raw JSON.
- Examples Docker gives: **Bitnami images** and mirrors of **Docker Hardened Images (DHI)**.
- Supported formats (Docker Docs): attestation manifests embedded by BuildKit, OCI referrers (used by DHI), and attestations pushed as tags next to the image (`sha256-<digest>.att`, `<tag>-metadata`).

### Display, not verification

- Docker Blog: "Hub displays security metadata as published. Signature verification remains a separate step using tools such as cosign."
- Docker Docs "Security metadata": "Docker Hub shows security metadata exactly as the publisher attached it. **Docker doesn't verify that a signature is valid or check who signed it.** To confirm that the metadata is authentic, verify it yourself with a tool such as cosign or ORAS."
- On the live page (`hub.docker.com/r/sbx/vibe`, `latest` tag, `Security metadata` tab, checked 2026-12-20) the banner reads: "Security metadata attached to this image is displayed as-is and has not been verified by Docker. To confirm authenticity, verify independently using cosign or oras."
- The tag listed four items: two SPDX SBOMs and two SLSA provenance v1 attestations; the repo badge says `Security metadata 4 items`.
- Treat the screen as a discovery aid, not an enforcement point. In CI/CD, run `cosign verify` on a digest (not a tag) and fail the job if verification fails.

```bash
# Generic keyless verification (e.g. an image signed by GitHub Actions)
cosign verify <image>@sha256:<digest> \
  --certificate-identity <signer-workflow-identity> \
  --certificate-oidc-issuer <issuer>

# Docker Hardened Images: verify with Docker's public key (docs)
cosign verify <attestation-digest> \
  --key https://registry.scout.docker.com/keyring/dhi/latest.pub \
  --insecure-ignore-tlog=true
```

## 3. Sandbox Kits and cloud Launch

- A **Sandbox Kit** packages a coding agent, its tools and its **access policies** into an OCI image. Teams distribute a preconfigured agent environment with the same infrastructure they use for container images. Docker Hub added dedicated repository pages and a search filter.
- **Launch button (November 2026)**: start a cloud sandbox on **Docker Agentic Platform** from Docker Hub without configuring a local environment. Local runs use the CLI command shown on the repository page (e.g. `sbx run sbx/vibe:latest`; macOS `brew install docker/tap/sbx`, Windows `winget install Docker.sbx`).
- **Live counts (hub.docker.com search, 2026-12-20 06:09–06:10 KST)**:
  - `hub.docker.com/search?type=sbx_kit`: "1 - 30 of **867** available Sandbox kits."
  - `Cloud` filter (`sbx_supported=cloud`): "1 - 30 of **134** available Sandbox kits."
  - The blog says more than 100 kits support cloud execution, including community-published kits.
- **Practical cautions**:
  - `sbx/vibe` shows SPECIFICATION **v3** (Sandbox Kit v3); Docker Docs recommends v3 for kit authors and shows v2/v3 format badges, so confirm CLI support for v3 kits.
  - Launch also appears on **community-published** kits. Kits outside Docker Verified Publisher need your own review and update controls.
  - **Precedent — CVE-2026-136998** (Endor Labs 2026-11-30, Docker Sandboxes **v0.43.0 to before v0.55.0**, CVSS 3.1 **8.2**, fixed in **v0.55.0**): an approved third-party kit was updated at the same reference (tag, branch or directory) to change its credential-injection domain to an attacker host. The earlier approval was reused by service name, so the host proxy sent the **real Anthropic, OpenAI or GitHub key** to the attacker, with no injection entry in the policy log. Mitigations: upgrade to v0.55.0+, review third-party kit bindings in `~/.config/sbx/credentials.yaml`, scope keys with `sbx secret set --sandbox`, pin kits to a commit or digest and re-check `inject` domains and `permissions.network.allow` on every launch.

## 4. CI/CD and organization governance shipped in 2026

### GitHub Actions OIDC short-lived tokens

- Source: Docker Blog "Docker OIDC connections for GitHub Actions available for Docker Orgs" (2026-07-31) and Docker Docs.
- Flow: GitHub issues a signed OIDC JWT per workflow run (repository, branch, environment and other metadata) → `docker/login-action` presents it to Docker → Docker verifies the signature against GitHub's public keys and matches the token against rulesets configured in the Admin Console → Docker returns a short-lived access token scoped to the resources in the matching ruleset (expires in minutes, cannot be reused). No stored PAT or OAT.
- Requirements and limits (Docker Docs, GitHub Docs):
  - **Docker Team, Docker Business, Docker Hardened Images (DHI) or Docker Sponsored Open Source (DSOS)** organizations only.
  - **GitHub only**. GitHub Enterprise Cloud (GHEC) and GitHub Enterprise Server (GHES) are not supported.
  - **Organization namespaces only** (`username` is the Docker organization name).
  - **`docker/login-action` v4.5.0 or later**, `permissions: id-token: write`, environment variable `DOCKERHUB_OIDC_CONNECTIONID`.
  - Up to **five rulesets per connection**; match the `sub` claim (`repo:org/repo:ref:refs/heads/main`, etc.) narrowly. Repositories created or renamed after 2026-07-15 use immutable IDs in the default `sub` claim.
  - OIDC replaces only the authentication step. Existing PATs and OATs keep working; remove them from GitHub secrets after confirming the OIDC workflow succeeds.
- Also shipped: expanded organization access token (OAT) permissions, Cloudsmith-managed authentication for Docker Hub and DHI upstreams (2026-06-29), self-service Verified Publisher applications (2026-08-20).

### Administrator controls

| Setting | What it does | Plan and limits |
| --- | --- | --- |
| `Disable public repositories` | Prevents members from creating **public repositories** in the organization namespace (Settings > Default privacy) | **Business**, organization namespaces only. **Existing public repos stay public** |
| `Namespace access control` | Prevents members from pushing to or creating repositories in their **personal namespace** (Docker Home > Docker Desktop > Namespace access) | **Business**. For users in multiple organizations, enabling it in **any one** organization blocks their personal-namespace pushes. Existing repos remain viewable and pullable |

- Error when a personal push is blocked: `authentication required - namespace access restriction from an organization you belong to prevents pushing new content in your personal namespace. Restriction applied by: <organizations>.`

## 3-minute check

### Automated repository check

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/86_dockerhub_2026_supply_chain_oidc_dec2026/check_docker_supply_chain.sh
bash -n check_docker_supply_chain.sh
bash check_docker_supply_chain.sh --self-test        # 29 checks
bash check_docker_supply_chain.sh --dir .            # scan this repository
bash check_docker_supply_chain.sh --dir . --json     # machine-readable
```

The script is read-only and checks: Docker Hub login style in `.github/workflows/*.yml` (`docker/login-action` or `docker login` with a stored password/PAT/OAT secret → warning; `DOCKERHUB_OIDC_CONNECTIONID` → OIDC), OIDC without `id-token: write`, `docker/login-action` below v4, a personal-account secret used as the OIDC username, presence of `cosign verify` and `@sha256:` digest pinning, `docker push`/`docker pull` without cosign verification, `pull_request_target`, `permissions: write-all`, secrets printed to logs, local Docker images tagged `:latest`, and Docker Sandboxes credential bindings in `~/.config/sbx/credentials.yaml`.

### Check directly on Docker Hub (administrator)

1. **OIDC connections**: Docker Home > Identity & auth > OIDC connections; confirm ruleset repo and branch conditions, resources and scopes. Once the migrated workflow succeeds, delete the PAT/OAT from GitHub repository secrets.
2. **Security metadata**: open the `Security metadata` tab for the tags you use, and enforce `cosign verify` on the digest in the deployment pipeline. A badge does not replace verification.
3. **Organization settings**: enable `Disable public repositories` under Settings > Default privacy and personal-namespace push blocking under Docker Desktop > Namespace access, then test with `docker push <personal-namespace>/...`.
4. **Sandbox Kits**: pin community kits to a digest or commit and re-check `inject` domains, `permissions.network.allow` and credential bindings on every launch. Use Docker Sandboxes v0.55.0 or later.

## Verified and unconfirmed

**Verified (official docs, official blog, live pages checked 2026-12-20)**
- Docker Blog "What we shipped on Docker Hub in 2026" (2026-12-18) and Docker Hub release notes (2026-12-18).
- Docker Docs "Security metadata", OIDC connections, Settings, Namespace access control, "Launch a kit in the web console".
- Docker Blog OIDC (2026-07-31), GitHub Docs OIDC in Docker.
- Live hub.docker.com/r/sbx/vibe, the `latest` tag Security metadata tab, `hub.docker.com/search?type=sbx_kit` (867) and the Cloud filter (134).
- CVE-2026-136998: Endor Labs (2026-11-30), Docker security announcements, BleepingComputer and The Hacker News (2026-12-01).
- Independent coverage cross-check: CloudNinjas (2026-12-19), Blozhik (2026-12-19), geekfan (2026-12-19).

**Unconfirmed and caveats**
- Docker's blog names Bitnami and DHI mirrors as examples but does not state whether security metadata applies to **all repositories**.
- Docker Docs do not publish a detailed **review process for community-published sandbox kits**. "More than 100" is from the 12-18 blog; 867 and 134 are live counts from the search page at 06:10 KST on 2026-12-20 and change over time.
- Organization-only values (OIDC rulesets, DHI keyring behavior in your org) were not checked in this environment.

## Read-only check script

`check_docker_supply_chain.sh` — checks Docker Hub login style (long-lived token vs OIDC), OIDC prerequisites (`id-token: write`, login-action v4+, org username), `cosign verify` and digest pinning, `pull_request_target` / `write-all` / secrets printed to logs, local `:latest` images, and Docker Sandboxes credential bindings. `--self-test` 29 checks, `--dir`, `--json`, `--help`. It modifies nothing.

## Sources

- Docker Blog, *What we shipped on Docker Hub in 2026* (2026-12-18, Dan Berezin Stelzer) — https://www.docker.com/blog/what-we-shipped-on-docker-hub-in-2026/
- Docker Docs, *Security metadata* — https://docs.docker.com/docker-hub/image-library/security-metadata/
- Docker Docs, *Docker Hub release notes* (2026-12-18) — https://docs.docker.com/docker-hub/release-notes/
- Docker Blog, *Docker OIDC connections for GitHub Actions available for Docker Orgs* (2026-07-31) — https://www.docker.com/blog/docker-oidc-connections-for-github-actions-available-for-docker-orgs/
- Docker Docs, *Create and manage OIDC connections* — https://docs.docker.com/security/authentication/oidc-connections/create-manage/
- GitHub Docs, *Configuring OpenID Connect in Docker* — https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-docker
- Docker Docs, *Settings* (Disable creation of public repos) — https://docs.docker.com/docker-hub/settings/#disable-creation-of-public-repos
- Docker Docs, *Namespace access control* — https://docs.docker.com/desktop/enterprise/hardened-desktop/namespace-access/
- Docker Docs, *Launch a kit in the web console* — https://docs.docker.com/agentic-platform/kits/
- Docker Docs, *Verify a Docker Hardened Image or chart* — https://docs.docker.com/dhi/how-to/verify/
- Docker Docs, *Security announcements* (CVE-2026-136998) — https://docs.docker.com/security/security-announcements/
- Endor Labs, *CVE-2026-136998: Docker Sandboxes vulnerability lets malicious AI agent kits steal developers' API keys* (2026-11-30) — https://www.endorlabs.com/learn/cve-2026-136998-docker-sandboxes
- Live Docker Hub pages (checked 2026-12-20) — https://hub.docker.com/r/sbx/vibe · https://hub.docker.com/layers/sbx/vibe/latest/images/security-metadata · https://hub.docker.com/search?type=sbx_kit · https://hub.docker.com/search?type=sbx_kit&sbx_supported=cloud
- CloudNinjas (2026-12-19) — https://cloudninjas.ca/containers/docker-hub-ui-now-shows-security-metadata-and-introduces-sandbox-kits-for-ai-driven-agent-workflows/
- Blozhik (2026-12-19) — https://blozhik.com/post/docker-hub-adds-security-metadata-sandbox-kits-and-cloud-launch-in-2026

## Card news source files

- `slides/` — seven 1080×1350 slides (slides 1 and 3 are MP4) plus `threads_cover.png`
- `caption.txt` — Instagram caption (497 characters)
- `threads.txt` — Threads copy (3 posts)
