# Docker Hub 2026 — Security Metadata · Sandbox Kits · GitHub Actions OIDC

[한국어](README.md) | [English](README_en.md)

Docker가 2026-12-18 공개한 연말 정리 「What we shipped on Docker Hub in 2026」와 Docker Docs, 실제 Docker Hub 화면(2026-12-20 조회)을 정리했습니다. 2026년 Docker Hub의 중심 변화는 **AI 코딩 에이전트가 이미지를 고르는 첫 접점이 됐다는 것**이고, 그에 맞춰 ① 보안 메타데이터를 웹 화면에 표시, ② 이미지·태그·검색 페이지를 서버 사이드 렌더링(SSR)으로 전환, ③ 코딩 에이전트 환경을 OCI 이미지로 묶은 **Sandbox Kits**와 11월의 **Launch** 버튼, ④ GitHub Actions **OIDC** 단기 토큰과 조직 통제가 함께 나왔습니다.

> 핵심 한 줄: **Docker Hub의 Security metadata는 게시자가 붙인 메타데이터를 그대로 표시(as-is)할 뿐, 서명이 유효한지·누가 서명했는지는 검증하지 않습니다.** 배포 전 검증은 `cosign verify` 같은 도구로 따로 해야 합니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 공개 | Docker Blog 「What we shipped on Docker Hub in 2026」 (2026-12-18, Dan Berezin Stelzer) · Docker Hub release notes 2026-12-18 |
| 규모 | Docker Hub 월 **200억+ pull** (Docker 공식) · Sandbox Kits 검색 **867개**, Cloud 필터 **134개** (2026-12-20 조회) |
| Security metadata | 검색 결과·리포 목록·태그 목록 indicator, 태그 페이지 `Security metadata` 탭에서 서명·SBOM·provenance attestations 표시 |
| 검증 | **Docker는 검증하지 않음.** 공식 문서: “Docker doesn't verify that a signature is valid or check who signed it.” → `cosign` 또는 `ORAS`로 직접 검증 |
| Sandbox Kits | 에이전트·도구·접근 정책을 OCI 이미지 하나로 패키징. 2026년 11월 `Launch` 버튼으로 Docker Agentic Platform 클라우드 샌드박스 즉시 실행 |
| CI 인증 | GitHub Actions **OIDC** 단기 토큰(실행마다 발급, 분 단위 만료·재사용 불가). Docker Team/Business/DHI/DSOS 조직만, GitHub만 지원 |
| 조직 통제 | `Disable public repositories`(조직 public 리포 생성 차단, Business) · `Namespace access control`(개인 네임스페이스 push·새 리포 생성 차단, Business) |
| 점검 스크립트 | 읽기 전용 `check_docker_supply_chain.sh` (`--self-test` 29/29, `--json`) |

## 1. 이미지를 고르는 주체가 사람에서 AI 에이전트로

- Docker Hub는 월 **200억+ pull**을 처리하는 세계 최대 컨테이너 레지스트리입니다. Docker는 “2026년에는 코딩 에이전트가 베이스 이미지 선택, 개발 환경 구성, 테스트까지 개발자가 하던 결정을 대신하게 됐고, 개발자가 Docker Hub 저장소와 처음 만나는 접점도 점점 에이전트가 됐다”고 씁니다.
- Docker Hub에 올라오는 콘텐츠도 컨테이너 이미지를 넘어 **models, MCP servers, sandbox kits**로 넓어졌습니다.
- **서버 사이드 렌더링(SSR)**: 많은 코딩 에이전트가 JavaScript를 실행하지 않고 HTML만 읽기 때문에, 이미지·태그·검색 페이지를 SSR로 바꿔 저장소 설명·태그·메타데이터를 **초기 HTML 응답**에 넣었습니다.
- **Verified Publisher 셀프서비스**: 벤더가 영업팀 문의 없이 Docker Hub에서 직접 신청하고, Docker가 개별 심사합니다(2026-08-20 릴리스 노트).

## 2. Security metadata — 화면에서 보는 것과 검증의 경계

### 화면에서 보는 것

- **검색 결과·리포지토리 목록**: 보안 메타데이터가 붙은 이미지에 shield 아이콘.
- **태그 목록**: 메타데이터가 있는 태그에 초록 점. 리포 페이지의 security summary에서 태그를 고르면 `View security metadata`로 이동.
- **태그 페이지 `Security metadata` 탭**: 그 태그에 게시자가 첨부한 항목(서명, SBOM, build provenance attestations)을 Table(유형·다이제스트·크기·annotation) 또는 Raw(JSON)로 표시.
- Docker가 예로 드는 저장소: **Bitnami 이미지**, **Docker Hardened Images(DHI) 미러**.
- 지원 형식(Docker Docs): BuildKit이 이미지 인덱스에 넣는 attestation manifest, OCI referrers(DHI가 쓰는 서명 attestation), 이미지 옆에 태그로 push된 attestation(`sha256-<digest>.att`, `<tag>-metadata`).

### 표시일 뿐, 검증이 아닙니다

- Docker Blog 원문: “Hub displays security metadata as published. Signature verification remains a separate step using tools such as cosign.”
- Docker Docs 「Security metadata」 원문: “Docker Hub shows security metadata exactly as the publisher attached it. **Docker doesn't verify that a signature is valid or check who signed it.** To confirm that the metadata is authentic, verify it yourself with a tool such as cosign or ORAS.”
- 실제 화면(2026-12-20 조회, `hub.docker.com/r/sbx/vibe` → `latest` 태그 `Security metadata` 탭)의 안내 배너: “Security metadata attached to this image is displayed as-is and has not been verified by Docker. To confirm authenticity, verify independently using cosign or oras.”
- 그 태그에 표시된 항목은 4개였습니다: SPDX SBOM 2개, SLSA provenance v1 2개. 리포 페이지의 배지도 `Security metadata 4 items`.
- 따라서 이 화면은 **후보를 고르는 발견 도구**이고, 배포를 막는 강제 지점이 아닙니다. CI/CD에서는 태그가 아니라 다이제스트로 `cosign verify`를 실행하고 실패하면 배포를 중단해야 합니다.

```bash
# keyless(예: GitHub Actions가 서명한 이미지) 검증의 일반형
cosign verify <image>@sha256:<digest> \
  --certificate-identity <signer-workflow-identity> \
  --certificate-oidc-issuer <issuer>

# Docker Hardened Images는 Docker 공개 키로 검증 (공식 문서)
cosign verify <attestation-digest> \
  --key https://registry.scout.docker.com/keyring/dhi/latest.pub \
  --insecure-ignore-tlog=true
```

## 3. Sandbox Kits와 클라우드 Launch

- **Sandbox Kit**는 코딩 에이전트, 그 도구, **접근 정책**을 OCI 이미지 하나로 패키징한 새 콘텐츠 유형입니다. 컨테이너를 배포하던 인프라 그대로 사전 구성된 에이전트 환경을 배포할 수 있습니다. Docker Hub에 전용 리포지토리 페이지와 검색 필터가 생겼습니다.
- **Launch 버튼(2026년 11월)**: 지원되는 sandbox kit 페이지에서 Docker Hub를 통해 **Docker Agentic Platform** 클라우드 샌드박스를 로컬 설정 없이 바로 띄웁니다. 로컬 실행은 리포 페이지가 안내하는 CLI 명령을 씁니다(예: `sbx run sbx/vibe:latest`, macOS `brew install docker/tap/sbx`, Windows `winget install Docker.sbx`).
- **현재 수(2026-12-20 06:09~06:10 KST, hub.docker.com 검색 화면)**:
  - `hub.docker.com/search?type=sbx_kit`: “1 - 30 of **867** available Sandbox kits.”
  - `Cloud` 필터(`sbx_supported=cloud`): “1 - 30 of **134** available Sandbox kits.”
  - Docker Blog는 “100개 이상의 kit가 클라우드 실행을 지원하며 커뮤니티 게시 kit를 포함한다”고 씁니다.
- **실무 주의**:
  - `sbx/vibe` 리포 페이지 기준 SPECIFICATION은 **v3**(Sandbox Kit v3)이고, Docker Docs는 v3를 kit 작성자에게 권장하며 v2/v3 형식 배지를 둡니다. v3 kit는 CLI 쪽 지원을 확인해야 합니다.
  - Launch는 **커뮤니티 게시 kit**에도 붙습니다. Docker Verified Publisher 밖의 kit는 리뷰·업데이트 통제를 별도로 봐야 합니다.
  - **관련 전례 — CVE-2026-136998** (Endor Labs 2026-11-30, Docker Sandboxes **v0.43.0 ~ v0.55.0 미만**, CVSS 3.1 **8.2**, Docker Sandboxes **v0.55.0**에서 수정): 승인된 서드파티 kit가 같은 참조(tag·branch·디렉터리)로 업데이트되면서 자격증명 주입 도메인을 공격자 호스트로 바꾸면, 이전에 받은 승인을 그대로 재사용해 호스트 프록시가 **실제 Anthropic·OpenAI·GitHub 키**를 공격자에게 보냈습니다. 승인이 kit 내용·다이제스트가 아니라 서비스 이름에 묶여 있었고, 주입 로그도 남지 않았습니다. 완화: v0.55.0 이상 업그레이드, `~/.config/sbx/credentials.yaml`의 서드파티 kit 바인딩 검토, `sbx secret set --sandbox`로 키 범위 축소, kit를 고정 커밋·다이제스트로 고정하고 `inject` 도메인·`permissions.network.allow`를 매번 확인.

## 4. CI/CD와 조직 거버넌스 (2026년 나온 것)

### GitHub Actions OIDC 단기 토큰

- Docker Blog(2026-07-31) 「Docker OIDC connections for GitHub Actions available for Docker Orgs」와 Docker Docs가 원문 기준입니다.
- 흐름: GitHub이 워크플로 실행마다 서명된 OIDC JWT(repo·branch·environment 등)를 발급 → `docker/login-action`이 Docker에 제시 → Docker가 GitHub 공개키로 서명을 검증하고 Admin Console의 ruleset과 대조 → 규칙에 맞으면 **리소스·권한이 제한된 단기 Docker 액세스 토큰**(분 단위 만료, 재사용 불가)을 발급합니다. 저장된 PAT/OAT가 없습니다.
- 요구사항·제약(Docker Docs, GitHub Docs):
  - **Docker Team, Docker Business, Docker Hardened Images(DHI) 또는 Docker Sponsored Open Source(DSOS)** 조직만.
  - **GitHub만 지원**. GitHub Enterprise Cloud(GHEC)·GitHub Enterprise Server(GHES) 미지원.
  - **조직 네임스페이스만** 로그인 가능(`username`은 Docker 조직 이름).
  - **`docker/login-action` v4.5.0 이상**, 워크플로에 `permissions: id-token: write`, 환경변수 `DOCKERHUB_OIDC_CONNECTIONID`.
  - 연결당 **ruleset 최대 5개**, conditions는 `sub` claim(`repo:org/repo:ref:refs/heads/main` 등)으로 좁게. 2026-07-15 이후 생성·이름 변경된 GitHub 리포는 불변 ID가 `sub`에 들어갑니다.
  - OIDC는 인증 단계만 바꿉니다. 기존 PAT/OAT도 계속 동작하며, 전환을 확인한 뒤 GitHub secrets에서 삭제합니다.
- 함께 나온 것: 조직 액세스 토큰(OAT) 권한 확장, **Cloudsmith**의 Docker Hub·DHI 업스트림 인증 관리(2026-06-29), Verified Publisher 셀프서비스(2026-08-20).

### 관리자 통제

| 설정 | 내용 | 플랜·제약 |
| --- | --- | --- |
| `Disable public repositories` | 조직 멤버가 조직 네임스페이스에 **public 리포지토리를 만들지 못하게** 함 (Settings > Default privacy) | **Business**, org 네임스페이스만. **기존 public 리포는 그대로 남음** |
| `Namespace access control` | 조직 멤버가 **개인 네임스페이스에 push하거나 새 리포지토리를 만들지 못하게** 함 (Docker Home > Docker Desktop > Namespace access) | **Business**. 여러 조직에 속한 사용자는 **한 조직만 켜도** 그 사용자의 개인 네임스페이스 push가 막힘. 기존 리포 조회·pull은 유지 |

- `docker push`가 막힐 때 나오는 오류: `authentication required - namespace access restriction from an organization you belong to prevents pushing new content in your personal namespace. Restriction applied by: <organizations>.`

## 3분 점검

### 저장소에서 자동 점검

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/86_dockerhub_2026_supply_chain_oidc_dec2026/check_docker_supply_chain.sh
bash -n check_docker_supply_chain.sh
bash check_docker_supply_chain.sh --self-test        # 29건
bash check_docker_supply_chain.sh --dir .            # 이 저장소 점검
bash check_docker_supply_chain.sh --dir . --json     # 기계 판독
```

이 스크립트는 읽기 전용으로 다음을 봅니다: `.github/workflows/*.yml`의 `docker/login-action`·`docker login` 로그인 방식(저장된 password/PAT/OAT secret → 경고, `DOCKERHUB_OIDC_CONNECTIONID` → OIDC), OIDC인데 `id-token: write`가 없거나 `docker/login-action`이 v4 미만이거나 `username`이 개인 계정 secret인 경우, `cosign verify` 유무와 `@sha256:` 다이제스트 고정 여부, `docker push`·`docker pull`에 cosign verify가 없는 경우, `pull_request_target`·`permissions: write-all`·시크릿 로그 출력, 로컬 Docker 이미지의 `:latest` 태그, `~/.config/sbx/credentials.yaml`의 Docker Sandboxes 자격증명 바인딩.

### Docker Hub에서 직접 확인 (관리자)

1. **OIDC connections**: Docker Home > Identity & auth > OIDC connections에서 연결과 ruleset의 repo·branch 조건, 리소스·스코프 확인. 전환한 워크플로가 성공하면 GitHub 저장소 secrets의 PAT/OAT를 삭제.
2. **Security metadata**: 팀이 쓰는 태그의 `Security metadata` 탭을 확인하고, 배포 파이프라인에는 `cosign verify`를 다이제스트 기준으로 강제. 뱃지가 있어도 검증으로 대체하지 않습니다.
3. **조직 설정**: Settings > Default privacy의 `Disable public repositories`, Docker Desktop > Namespace access의 개인 네임스페이스 push 차단을 켜고, `docker push <personal-namespace>/...`로 실제 차단되는지 시험.
4. **Sandbox Kits**: 커뮤니티 kit는 다이제스트·커밋으로 고정하고 `inject` 도메인·`permissions.network.allow`·자격증명 바인딩을 매번 확인. Docker Sandboxes는 v0.55.0 이상.

## 확인·미확인

**확인(공식 문서·공식 블로그·실제 화면 직접 조회, 2026-12-20)**
- Docker Blog 「What we shipped on Docker Hub in 2026」(2026-12-18)과 Docker Hub release notes 2026-12-18.
- Docker Docs 「Security metadata」(표시 방식·지원 형식·“Docker doesn't verify…”), Docker Docs OIDC connections, Docker Docs Settings, Namespace access control, Docker Docs 「Launch a kit in the web console」.
- Docker Blog OIDC(2026-07-31), GitHub Docs OIDC in Docker.
- hub.docker.com/r/sbx/vibe, `latest` 태그 Security metadata 탭, `hub.docker.com/search?type=sbx_kit`(867개)·Cloud 필터(134개) 실제 조회.
- CVE-2026-136998: Endor Labs(2026-11-30), Docker security announcements, BleepingComputer·The Hacker News(2026-12-01).
- 독립 보도 교차 확인: CloudNinjas(2026-12-19), Blozhik(2026-12-19), geekfan(2026-12-19).

**미확인·주의**
- Docker Blog는 Security metadata가 붙는 예시로 Bitnami·DHI 미러를 들지만, **모든 리포지토리에 적용되는지·적용 범위**는 밝히지 않았습니다.
- Sandbox Kits의 **커뮤니티 게시 kit 리뷰 절차**는 Docker Docs에 구체적으로 공개돼 있지 않습니다. “100개 이상”은 12-18 블로그 기준이고, 12-20 검색 화면 수치는 그날의 실측(867·134)입니다.
- OIDC ruleset·DHI 키링 등 조직 계정에서만 보이는 값은 이 환경에서 확인하지 않았습니다.
- `hub.docker.com` 검색 화면의 kit 수는 수시로 변합니다. 문서의 867·134는 2026-12-20 06:10 KST 기준입니다.

## 읽기 전용 점검 스크립트

`check_docker_supply_chain.sh` — 워크플로의 Docker Hub 로그인 방식(장기 토큰 vs OIDC), OIDC 필수 조건(`id-token: write`, login-action v4 이상, org username), `cosign verify` 유무·다이제스트 고정, `pull_request_target`·`write-all`·시크릿 로그 출력, 로컬 이미지 `:latest`, Docker Sandboxes 자격증명 바인딩을 점검합니다. `--self-test` 29건, `--dir`, `--json`, `--help`. 아무 파일도 수정하지 않습니다.

## 출처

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
- Docker Hub 실제 화면 (2026-12-20 조회) — https://hub.docker.com/r/sbx/vibe · https://hub.docker.com/layers/sbx/vibe/latest/images/security-metadata · https://hub.docker.com/search?type=sbx_kit · https://hub.docker.com/search?type=sbx_kit&sbx_supported=cloud
- CloudNinjas (2026-12-19) — https://cloudninjas.ca/containers/docker-hub-ui-now-shows-security-metadata-and-introduces-sandbox-kits-for-ai-driven-agent-workflows/
- Blozhik (2026-12-19) — https://blozhik.com/post/docker-hub-adds-security-metadata-sandbox-kits-and-cloud-launch-in-2026

## 카드뉴스 원본

- `slides/` — 1080×1350 7장(1·3번 MP4 포함) + `threads_cover.png`
- `caption.txt` — 인스타그램 캡션(497자)
- `threads.txt` — Threads 3타래 원고
