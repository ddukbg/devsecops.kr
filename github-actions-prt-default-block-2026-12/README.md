# GitHub Actions `pull_request_target` 기본 차단 시행 (2026-12-02)

[한국어](README.md) | [English](README_en.md)

확인 기준일: **2026-12-03 (KST)** · 교차 검증 소스: GitHub Changelog (2026-12-02 / 2026-11-02), GitHub Docs, GitHub Security Lab, Socket.dev, The Hacker News.

> **외부 안내**: 본 문서와 점검 스크립트는 **읽기 전용 진단 및 대응 보조** 목적입니다. 실제 Actions Event Policy 변경, 워크플로우 수정, AWS IAM OIDC 정책 변경은 소속 조직의 보안·변경관리 절차에 따라 적용하세요.

---

## 1. 한눈에 보기 (비전공자용 일상 비유 포함)

- **일상 비유**: 외부 택배 기사(Fork PR)가 건넨 미확인 상자를 회사 현관에서 열 때, 경비원이 **사장실 마스터키(Base 저장소 Secrets · Write `GITHUB_TOKEN` · AWS OIDC 권한)**를 목에 건 채 상자 안의 설명서(포크 코드·빌드 스크립트)를 그대로 실행해 버리는 구조가 바로 `pull_request_target` 오용(**Pwn Request**)입니다.
- **핵심 변경 (2026-12-02 발효)**: GitHub가 **2026년 12월 2일(UTC 13:44 공식 발효)**부터 별도의 Actions Event Policy 허용이 없는 **공개 저장소(Public Repositories)**의 `pull_request_target` 워크플로우 실행을 **기본 차단(Blocked by Default)**으로 영구 전환했습니다.

| 항목 | 상세 내용 |
| --- | --- |
| **영구 시행일** | **2026-12-02** (당초 11/02 예정 → 11/02 공지로 1개월 연기, 11/09·11/16 각 2시간 브라운아웃 실시) |
| **기본 차단 대상** | **GitHub Free · Team · Enterprise Cloud의 Public 저장소** (적용 가능한 Event Policy 미설정 시) |
| **비영향(예외) 환경** | **Private / Internal 저장소**, **GitHub Enterprise Server (GHES)**, 이미 명시적 Event Policy가 설정된 저장소 |
| **연계 보호 장치** | ① `actions/checkout` v7+(및 백포트)의 포크 PR 체크아웃 기본 거부(`allow-unsafe-pr-checkout: true` 미설정 시 차단)<br>② `pull_request_target` 실행 시 기본 브랜치 캐시 **읽기 전용(Read-Only)** 강제(캐시 포이즈닝 방지) |
| **PoC · 악용 현황** | GitHub Security Lab 공식 PoC 공개 완료 · 2025~2026년 다수 OSS/CI 공급망 침해에서 활성 악용된 검증된 공격 벡터 |

---

## 2. 기술적 원인 (`01 / ROOT CAUSE`) — `pull_request` vs `pull_request_target`

| 구분 | `pull_request` (기본 권장) | `pull_request_target` (고위험 권한) |
| --- | --- | --- |
| **실행 워크플로우 출처** | PR의 머지 커밋 (Fork 제어) | **Base 저장소 기본 브랜치** |
| **`GITHUB_TOKEN` 권한** | Fork PR 기준 **Read-Only** | **Base 저장소 Read/Write 가능** |
| **Repository / Org Secrets** | Fork PR에 **미제공** | **접근 가능** |
| **AWS OIDC Role Assume** | 통상 차단·제한 | **Base 컨텍스트로 OIDC 토큰 발급 가능** |
| **기본 `actions/checkout`** | PR 머지 커밋 체크아웃 | Base 기본 브랜치 체크아웃 (명시적 `ref` 오버라이드 시 위험) |

### Pwn Request 실무 발동 3조건 (모두 충족 시 비밀키 탈취)
1. **고권한 트리거**: `on: pull_request_target` (또는 `workflow_run`, `issue_comment`) 사용
2. **포크 코드 인출**: `actions/checkout`에 아래 중 하나를 명시하거나 셸로 포크 코드를 가져옴
   - `ref: ${{ github.event.pull_request.head.sha }}` 또는 `head.ref`
   - `ref: refs/pull/${{ github.event.pull_request.number }}/merge` (또는 `/head`)
   - `repository: ${{ github.event.pull_request.head.repo.full_name }}`
   - `git fetch`, `gh pr checkout`, 또는 포크 `pull_request`가 업로드한 아티팩트 다운로드
3. **신뢰 경계 내 실행**: 체크아웃한 작업 디렉터리(`$GITHUB_WORKSPACE`)에서 `npm install`, `make test`, `pytest`, `go test`, 린터/설정 파일 로딩 등 공격자가 제어할 수 있는 파일이 실행됨

```yaml
# [위험 예시 — 절대 사용 금지] 전형적인 Pwn Request 패턴
on: pull_request_target
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
        with:
          ref: ${{ github.event.pull_request.head.sha }}
      - run: make test # Fork의 Makefile이 Base Secrets·OIDC 권한으로 실행됨
```

> **주의 (Blind Spot)**: 이번 12월 2일 기본 차단은 공개 저장소의 `pull_request_target`만 막습니다. **Private 저장소**는 제외되며, **`workflow_run` · `issue_comment`**에서 포크 PR 코드나 미검증 아티팩트를 실행하는 Pwn Request 패턴은 여전히 별도 감사가 필요합니다.

---

## 3. AWS · EKS · 클라우드 인프라 영향

1. **보안 측면 (AWS IAM OIDC 권한 탈취)**:
   - `aws-actions/configure-aws-credentials`와 `id-token: write`를 사용하는 워크플로우가 Pwn Request에 노출되면, 공격자가 Fork PR 하나로 **AWS STS 임시 자격증명**을 탈취해 ECR 이미지 변조, S3 비밀 데이터 열람, EKS 배포 권한까지 장악할 수 있습니다.
   - IAM OIDC Trust Policy의 `token.actions.githubusercontent.com:sub` 조건이 `repo:ORG/REPO:*`처럼 과도하게 열려 있으면 위험이 증폭됩니다. 배포용 Role은 반드시 `repo:ORG/REPO:ref:refs/heads/main` 또는 `repo:ORG/REPO:environment:production`으로 제한하세요.
2. **운영 측면 (공개 저장소 CI/CD 갑작스러운 중단)**:
   - 공개 오픈소스·Helm 차트·Terraform 모듈·SDK 저장소에서 포크 PR 자동 라벨링, CLA/트리아지 코멘트, Terraform Plan PR 코멘트, EKS 프리뷰 환경 정리를 `pull_request_target`으로 운영하던 팀은 **2026-12-02 이후 워크플로우가 오류 어노테이션과 함께 자동 차단**됩니다.
   - 즉시 저장소/조직의 **Settings → Actions → Policies → Policy insights**에서 차단된 실행 이력을 확인해야 합니다.

---

## 4. 즉시 실행 가능한 점검 스크립트 (`check_gha_prt_policy.sh`)

로컬 저장소 또는 `gh` CLI가 로그인된 GitHub 조직의 워크플로우(`.github/workflows/*.yml`, `*.yaml`)를 **읽기 전용**으로 전수 스캔해 다음을 자동 판별합니다.

- `CRITICAL`: `pull_request_target` + 포크 `head.sha`/`head.ref`/`refs/pull/`/`gh pr checkout` 체크아웃 또는 `allow-unsafe-pr-checkout: true` 사용 (Pwn Request 고위험)
- `HIGH`: `pull_request_target` + `aws-actions/configure-aws-credentials` / `id-token: write` / `${{ secrets.* }}` 노출 또는 공개 저장소 기본 차단 영향
- `MEDIUM`: `pull_request_target` 메타데이터 전용 사용(Event Policy 파일 타기팅 필요) 또는 `workflow_run` / `issue_comment` + 아티팩트·체크아웃 검토 필요

### 실행 방법

```bash
# 1) 현재 로컬 Git 저장소(또는 멀티 리포 상위 디렉터리) 점검
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-actions-prt-default-block-2026-12/check_gha_prt_policy.sh
chmod +x check_gha_prt_policy.sh
./check_gha_prt_policy.sh --dir .

# 2) GitHub 조직 전체 저장소 원격 점검 (gh CLI 인증 필요, 읽기 전용)
./check_gha_prt_policy.sh --org YOUR_ORG --csv > gha_prt_audit.csv
```

---

## 5. 안전한 전환 및 완화 가이드

1. **기본 원칙 — `pull_request`로 전환**:
   - 일반 빌드·테스트·정적 분석 등 비밀키나 Base 쓰기 권한이 필요 없는 잡은 `pull_request` 이벤트로 변경합니다.
2. **불가피한 메타데이터 봇(라벨링·코멘트) — Event Policy 파일 타기팅 + 최소 권한**:
   - 체크아웃한 포크 코드를 **절대 실행하지 않음**을 검증한 뒤, `Settings → Actions → Policies`에서 **Workflow File Targeting**으로 해당 YAML 파일만 명시적 허용합니다.
   - 워크플로우 상단에 최소 권한을 선언합니다:
     ```yaml
     permissions:
       contents: read
       pull-requests: write
     ```
   - `actions/checkout`은 최신 v7(또는 SHA 핀닝된 백포트 버전)을 유지하고 `allow-unsafe-pr-checkout: true`를 사용하지 않습니다.
3. **권한 분리 패턴 (`pull_request` + `workflow_run`)**:
   - 1단계(`pull_request`): 권한 없는 환경에서 포크 코드 빌드·테스트 후 결과값(JSON/커버리지 수치 등 순수 데이터)만 아티팩트로 업로드.
   - 2단계(`workflow_run`): 아티팩트를 다운로드하되 **절대 셸/스크립트로 실행하지 않고 데이터로만 파싱**해 PR 코멘트 작성.

---

## 6. 교차 검증 출처

1. GitHub Changelog (2026-12-02): [pull_request_target enforcement begins December 2](https://github.blog/changelog/2026-12-02-github-actions-will-block-pull-request-target-by-default-in-affected-public-repo/)
2. GitHub Changelog (2026-11-02): [pull_request_target blocked by default December 2](https://github.blog/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2/)
3. GitHub Docs: [Securely using pull_request_target](https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target) & [Control workflow execution](https://docs.github.com/actions/how-tos/administer/control-workflow-execution)
4. Socket.dev / GitHub Security Lab / The Hacker News: `actions/checkout` v7 default fork checkout block & "Preventing pwn requests" research
