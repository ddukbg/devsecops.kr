# Docker Content Trust (DCT) Shutdown (2026-12-08) & Cosign / Notation Migration Guide

> **Verified as of**: `2026-12-07` (KST)  
> **Shutdown Date**: **`2026-12-08`** (Permanent shutdown of `notary.docker.io`, Notary v1)  
> **DM Keyword**: `DCT`  
> **Primary Sources**: Docker Blog ([2025-07-29](https://www.docker.com/blog/retiring-docker-content-trust/), [2026-06-16](https://www.docker.com/blog/docker-content-trust-retirement-and-migration-guidance/)), Docker Docs ([Content trust in Docker](https://docs.docker.com/engine/security/trust/)), Microsoft Learn ([ACR Content Trust](https://learn.microsoft.com/en-us/azure/container-registry/container-registry-content-trust))

---

## 1. Executive Summary

On **December 8, 2026**, Docker is permanently shutting down **Docker Content Trust (DCT)** and the hosted **Notary v1** server at `notary.docker.io`.

- **Why**: Upstream Notary v1 (2015, TUF-based) is unmaintained, cached client certificates cannot rotate cleanly, and fewer than **`0.05%`** of Docker Hub pulls rely on DCT.
- **Who is affected**: Only workflows that explicitly opted in via `DOCKER_CONTENT_TRUST=1`, `docker trust` CLI commands (`sign`, `inspect`, `revoke`), legacy Kubernetes admission controllers querying `notary.docker.io`, or Docker Hub DCT publishers.
- **Who is unaffected**: Standard `docker pull` / `docker push` workflows with DCT disabled (the default) are unaffected. Self-hosted Notary v1 servers (`DOCKER_CONTENT_TRUST_SERVER`) and existing Azure ACR DCT registries (grace period until `2028-03-31`, new enablement blocked since `2026-05-31`) are not immediately cut off by `notary.docker.io`, though migration is strongly recommended.

---

## 2. Retirement Timeline

| Date | Milestone |
| --- | --- |
| `2025-07-29` | Initial retirement announcement (DOI certificate expiry began `2025-08-08`) |
| `2026-07-14` & `07-15` | 4-hour Write Brownouts (starting 8AM PT) |
| `2026-08-10` & `08-12` | 4-hour Read Brownouts (starting 8AM PT) |
| **`2026-12-08`** | **Full permanent shutdown of `notary.docker.io`** |

---

## 3. AWS · Amazon ECR · Amazon EKS Impact

- **Amazon ECR**: ECR never used Notary v1 natively, so direct ECR pulls are unaffected. However, **AWS CodeBuild, GitHub Actions, or Jenkins runners** with `DOCKER_CONTENT_TRUST=1` pulling Docker Hub base images (`FROM alpine`, `FROM nginx`) will fail builds for EKS deployments.
- **Amazon EKS**: Legacy admission controllers (e.g., Portieris, Connaisseur) configured against `notary.docker.io` may block pod admission.
- **Recommended AWS Path**: Sign images with **Amazon ECR + AWS Signer (Notation plugin)** or **Sigstore Cosign + AWS KMS**, and enforce verification at deploy time in EKS using **Kyverno** (`verifyImages`) or **Ratify + Gatekeeper**.

---

## 4. Read-Only Audit & Immediate Triage

### Run the Read-Only Audit Script
```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/docker-content-trust-shutdown-2026-12/check_docker_content_trust.sh
bash check_docker_content_trust.sh --dir . --k8s-context prod --csv
```

### Fast Unblock & Digest Pinning
```bash
unset DOCKER_CONTENT_TRUST
export DOCKER_CONTENT_TRUST=0

# Pin immutable sha256 digests in Dockerfiles & K8s manifests
docker images --digests alpine
# FROM alpine@sha256:<IMMUTABLE_DIGEST>
```
> Note: Digest pinning guarantees content integrity, not publisher identity. Adopt **Cosign**, **Notation**, or **Docker Hardened Images (DHI)** for cryptographic publisher verification.

---

## 5. Modern Alternatives

| Tool | Model | Best Cloud / K8s Fit |
| --- | --- | --- |
| **Sigstore Cosign** | Keyless OIDC / KMS (OCI Artifacts) | GitHub Actions, Amazon EKS + Kyverno |
| **CNCF Notation** | X.509 PKI (Notary v2 / OCI Referrers) | AWS Signer + ECR, Azure ACR, Ratify + Gatekeeper |
| **Docker Hardened Images (DHI)** | Built-in signatures, provenance & SBOM | Direct drop-in base image replacement (`dhi.io`) |
