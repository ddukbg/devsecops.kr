# Docker Content Trust (DCT) 영구 종료 대응 및 Cosign · Notation 전환 실무 가이드

> **확인 기준일**: `2026-12-07` (KST)  
> **종료 예정일**: **`2026-12-08`** (`notary.docker.io` Notary v1 서비스 완전 종료)  
> **DM 키워드**: `DCT`  
> **교차 검증 소스**: Docker 공식 블로그 ([2025-07-29](https://www.docker.com/blog/retiring-docker-content-trust/), [2026-06-16](https://www.docker.com/blog/docker-content-trust-retirement-and-migration-guidance/)), Docker 공식 문서 ([Content trust in Docker](https://docs.docker.com/engine/security/trust/)), Microsoft Learn ([Azure Container Registry DCT](https://learn.microsoft.com/en-us/azure/container-registry/container-registry-content-trust))

---

## 1. 한눈에 이해하는 일상 비유

택배 송장(컨테이너 이미지 태그)이 위조되지 않았는지 확인하기 위해 **별도 동네 공증 사무소(`notary.docker.io`)**에 일일이 전화해 확인하던 2015년 방식이 바로 **Docker Content Trust(DCT)**입니다.  
**2026년 12월 8일**, 이 공증 사무소가 영구 폐쇄됩니다. 그런데 사내 CI/CD 출입구 경비원에게 **"옛날 공증 도장(`DOCKER_CONTENT_TRUST=1`)이 없으면 무조건 막아라"**고 설정해 두었다면, 내일 아침부터 정상 배포 이미지까지 전부 입구에서 차단되어 빌드가 멈추게 됩니다.

---

## 2. 왜 종료되는가? (Root Cause)

1. **업스트림 Notary v1 유지보수 중단**: 2015년 TUF(The Update Framework) 기반으로 설계된 Notary v1은 업스트림 개발이 멈췄으며, 클라이언트 로컬에 캐시된 서명 인증서가 자동 갱신되지 않는 구조적 한계가 있었습니다.
2. **극도로 낮은 사용 비중**: Docker 공식 발표 기준, Docker Hub 전체 이미지 pull 중 DCT를 사용하는 비율은 **`0.05%` 미만**입니다.
3. **OCI 네이티브 표준으로의 전면 이동**: 별도의 외부 Trust 서버를 두는 대신, 컨테이너 레지스트리(ECR·ACR·GHCR·Docker Hub) 안에 이미지와 함께 서명 아티팩트(OCI Artifact / Referrers)를 저장하는 **Sigstore Cosign**과 **CNCF Notary Project(Notation)**가 사실상 표준이 되었습니다. Harbor는 v2.9에서 Notary v1 지원을 제거했고, Azure ACR도 2026년 5월 31일 신규 활성화를 차단했습니다.

---

## 3. 단계적 종료 타임라인

| 일자 | 조치 내용 | 비고 |
| --- | --- | --- |
| `2025-07-29` | Docker 공식 블로그 통해 DCT 은퇴 최초 발표 | `2025-08-08`부터 Docker Official Images(DOI) 인증서 순차 만료 |
| `2026-07-14` · `07-15` | 4시간 **Write Brownout** (8AM PT 시작) | 서명·푸시 선제 중단 |
| `2026-08-10` · `08-12` | 4시간 **Read Brownout** (8AM PT 시작) | 검증·풀 선제 중단 |
| **`2026-12-08`** | **`notary.docker.io` 완전 영구 종료 (Full Shutdown)** | 모든 Docker Hub DCT 서명·검증 영구 불가 |

---

## 4. 실무 발동 조건 vs 예외 환경

### 즉시 영향받는 환경 (Action Required)
- 쉘 프로파일(`~/.bashrc`, `/etc/profile`), CI/CD 파이프라인(GitHub Actions, GitLab CI, Jenkins, AWS CodeBuild), `Dockerfile`, `docker-compose.yml` 등에 **`DOCKER_CONTENT_TRUST=1`** 이 설정된 경우
- 배포/감사 스크립트에서 **`docker trust sign`**, **`docker trust inspect`**, **`docker trust revoke`** 를 호출하는 경우
- Kubernetes Admission Controller(구형 Portieris, Connaisseur 등)가 `notary.docker.io`의 DCT 서명을 검증하도록 설정된 경우
- Docker Hub에 DCT 서명 모드로 이미지를 발행하는 퍼블리셔

### 예외 및 무영향 환경 (Unaffected / Grace Period)
- **기본값 OFF (Opt-in)**: `DOCKER_CONTENT_TRUST=1`이나 `docker trust`를 한 번도 활성화한 적 없다면 일반 `docker pull` / `docker push`는 **완전 무영향**입니다.
- **자체 호스팅 사설 Notary v1 서버**: `DOCKER_CONTENT_TRUST_SERVER`로 별도 사설 서버를 지정한 경우 `notary.docker.io` 폐쇄로 즉각 중단되지는 않으나, 업스트림 단종으로 인해 조속한 마이그레이션이 필요합니다.
- **Azure Container Registry (ACR) 기존 활성 레지스트리**: `2026-05-31`부터 신규 활성화가 차단되었으며, 기존 활성 레지스트리는 **`2028-03-31`** 완전 제거 전까지 유예됩니다.
- **미확인 사항**: Docker CLI 바이너리에서 `docker trust` 서브커맨드 자체가 완전히 삭제되는 구체적 엔진 릴리스 버전 및 서드파티 Docker Hub 퍼블리셔별 Cosign/Notation 전환 일정은 개별 벤더 공지를 확인해야 합니다.

---

## 5. 장애 재현 및 AWS · Amazon ECR · EKS 실무 영향

### 장애 재현 (취약점 PoC가 아닌 Breaking Change)
```bash
$ DOCKER_CONTENT_TRUST=1 docker pull alpine:latest
Error: remote trust data does not exist for docker.io/library/alpine:
notary.docker.io does not have trust data for docker.io/library/alpine
```

### AWS · ECR · EKS 영향 및 대응
1. **Amazon ECR 자체**: ECR은 원래 Notary v1(DCT)을 지원하지 않아 ECR 내부 pull 자체는 무영향입니다. 그러나 **AWS CodeBuild · GitHub Actions · Jenkins 러너**에 `DOCKER_CONTENT_TRUST=1`이 남아 있다면 Docker Hub 베이스 이미지(`FROM alpine`, `FROM nginx` 등)를 당겨오지 못해 **EKS 배포용 이미지 빌드가 즉시 실패**합니다.
2. **Amazon EKS Admission Control**: 클러스터에 구형 Notary v1 검증기(Portieris, Connaisseur 등)가 연결되어 있으면 파드 스케줄링이 차단될 수 있습니다.
3. **AWS 권장 대체 아키텍처**:
   - **Amazon ECR + AWS Signer (Notation 플러그인)** 또는 **Sigstore Cosign + AWS KMS**로 이미지 서명
   - **Amazon EKS**에서는 **Kyverno**(`verifyImages`) 또는 **Ratify + OPA Gatekeeper**로 배포 직전 서명 검증 및 `@sha256` 다이제스트 자동 고정

---

## 6. 즉시 실행 가능한 3단계 대응

### Step 1. 읽기 전용 전수 점검 스크립트 실행
```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/docker-content-trust-shutdown-2026-12/check_docker_content_trust.sh
bash check_docker_content_trust.sh --dir .
# EKS/Kubernetes 클러스터 Admission 정책까지 함께 점검할 경우:
bash check_docker_content_trust.sh --dir . --k8s-context prod --csv
```

### Step 2. 긴급 차단 해제 (빌드 복구 우선)
```bash
unset DOCKER_CONTENT_TRUST
export DOCKER_CONTENT_TRUST=0
# CI/CD 환경변수(GitHub Actions Secrets/Vars, GitLab CI Variables, Jenkins Credentials/Env)에서도 제거
```

### Step 3. 불변 Digest 고정 & 현대 서명(Cosign / Notation / DHI) 전환

1. **Digest Pinning (즉시 무결성 확보 — 단, 발행자 신원 증명은 별도 서명 필요)**
```bash
docker images --digests alpine
# Dockerfile / K8s Manifest에서 가변 태그(:latest) 대신 불변 sha256 고정
FROM alpine@sha256:<IMMUTABLE_SHA256_DIGEST>
```

2. **Option A: Sigstore Cosign (OIDC Keyless 또는 AWS KMS + EKS Kyverno)**
```bash
# GitHub Actions 등 OIDC 환경에서 키리스 서명 검증
cosign verify \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp "^https://github.com/<ORG>/" \
  ghcr.io/<org>/<image>@sha256:<digest>
```

3. **Option B: CNCF Notation + AWS Signer (Amazon ECR + Ratify/Kyverno)**
```bash
notation sign \
  --plugin com.amazonaws.signer.notation.plugin \
  --id arn:aws:signer:<region>:<account-id>:/signing-profiles/<profile-name> \
  <account-id>.dkr.ecr.<region>.amazonaws.com/<repo>@sha256:<digest>
```

4. **Option C: Docker Hardened Images (DHI)**
   - Docker Hub 베이스 이미지의 무결성 검증을 위해 DCT를 쓰고 있었다면, 서명·Provenance·SBOM이 기본 내장된 무료 카탈로그 **Docker Hardened Images ([docs.docker.com/dhi](https://docs.docker.com/dhi/) / [dhi.io](https://dhi.io))**로 교체하는 것이 가장 빠른 현대화 경로입니다.

---

## 7. 참고 공식 출처

- Docker Blog (2026-06-16): [Docker Content Trust: Retirement and Migration Guidance](https://www.docker.com/blog/docker-content-trust-retirement-and-migration-guidance/)
- Docker Blog (2025-07-29): [Retiring Docker Content Trust](https://www.docker.com/blog/retiring-docker-content-trust/)
- Docker Docs: [Content trust in Docker](https://docs.docker.com/engine/security/trust/)
- Microsoft Learn: [Manage Signed Images with Docker Content Trust in Azure Container Registry](https://learn.microsoft.com/en-us/azure/container-registry/container-registry-content-trust)
- Sigstore Cosign Quickstart: [docs.sigstore.dev/quickstart/quickstart-cosign](https://docs.sigstore.dev/quickstart/quickstart-cosign/)
- CNCF Notation Quickstart: [notaryproject.dev/docs/quickstart](https://notaryproject.dev/docs/quickstart/)
