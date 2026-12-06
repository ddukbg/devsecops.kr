# GitHub Dependabot 1년 비활성 저장소 알림 자동 중단 (2026-12-08 시행)

> 확인 기준일: **2026-12-06 (KST)**  
> 공식 출처: [GitHub Changelog — Dependabot alerts will pause on inactive repositories (2026-11-10)](https://github.blog/changelog/2026-11-10-dependabot-alerts-will-pause-on-inactive-repositories)

---

## 0. 일상 비유로 먼저 이해하기

매일 출퇴근하며 멀쩡히 살고 있는 집인데, **"최근 1년 동안 벽지를 안 바꿨으니 빈집으로 보고 화재경보기를 끄겠습니다"**라는 안내를 받는 것과 비슷합니다.

실무에서도 가장 안정적으로 돌아가는 결제·인증 마이크로서비스나 공통 Terraform·Helm 저장소는 1년 이상 새 코드 커밋 없이 프로덕션에서 계속 운영됩니다. **2026년 12월 8일**부터는 바로 이런 '조용하지만 중요한 저장소'의 Dependabot 취약점 알림이 자동으로 일시정지됩니다.

---

## 1. 핵심 변경 요약

- **시행일**: `2026-12-08`
- **동작**: 최근 **1년간 활동이 없는 대부분의 저장소**에서 Dependabot 취약점 알림(Dependabot alerts)을 자동 비활성화(pause)합니다.
- **기존 알림 처리**: 삭제되지 않고 **보관(archived)** 상태로 전환됩니다. 추후 저장소에 push하거나 설정에서 알림을 다시 켜면 보관된 알림이 복원되고 1년 타이머가 초기화됩니다.
- **배경**: 취약점 공개 건수와 알림량이 급증함에 따라, 활성 개발 저장소에서 Dependabot의 속도와 신뢰성을 유지하기 위한 조치입니다.

---

## 2. 활동 인정 기준 (`01 / ROOT CAUSE`)

| 구분 | 항목 | 1년 타이머 리셋 |
| --- | --- | :---: |
| **활동 인정 O** | 브랜치 또는 태그에 `git push` (기본 브랜치 외 포함) | **리셋됨** |
| **활동 인정 O** | 저장소 신규 생성 | **리셋됨** |
| **활동 인정 O** | 저장소 설정 등에서 Dependabot 알림 수동 활성화 | **리셋됨** |
| **활동 인정 X (실무 함정)** | **GitHub Actions 정기 빌드·배포 워크플로우 실행** | **리셋 안 됨** |
| **활동 인정 X (실무 함정)** | Issue · Pull Request 생성 및 댓글 작성 | **리셋 안 됨** |
| **활동 인정 X (실무 함정)** | 저장소 코드 조회 · 클론(read) | **리셋 안 됨** |

> **핵심 주의점**: CI/CD 파이프라인이 매주 컨테이너 이미지를 다시 빌드·배포하고 있더라도, 저장소 자체에 `git push`가 1년간 없었다면 GitHub는 이를 **비활성 저장소**로 간주합니다.

---

## 3. 적용 범위 · 예외 환경 · 클라우드 영향

### 적용 대상
- `github.com` 모든 플랜 (Free, Team, Enterprise)
- **GitHub Enterprise Cloud (GHEC)** — Data Residency 환경 포함(보관된 알림도 동일 리전에 저장)

### 제외 및 예외 환경
- **GitHub Enterprise Server (GHES)**: 미적용
- **Enforced Security Configuration**: 조직/엔터프라이즈에서 Dependabot alerts를 활성화한 보안 구성을 **강제(enforced)** 적용한 저장소는 비활성 기간과 무관하게 알림 유지
- **엔터프라이즈 정책 잠금**: 저장소 관리자가 Dependabot alerts를 임의로 켜거나 끌 수 없도록 엔터프라이즈 정책으로 제한된 저장소는 제외

### 클라우드(AWS/EKS/GCP/Azure) 실무 영향
- **레거시 마이크로서비스**: 기능 변경 없이 EKS·ECS·Lambda에서 상시 가동 중인 인증·결제·배치 API 저장소의 신규 Critical CVE 알림 누락 위험
- **공통 IaC · 베이스 이미지 저장소**: Terraform 모듈, Helm 차트, 사내 공통 Dockerfile 저장소는 수정 주기가 길어 365일을 쉽게 초과
- **공급망 사각지대**: 조직 대시보드에서 알림 건수가 갑자기 줄어들며 '보안 상태가 좋아진 것처럼' 착시 발생 가능

---

## 4. 즉시 점검 및 권장 완화

### 1) 읽기 전용 전수 점검 스크립트 실행
이 폴더의 [`check_dependabot_inactive.sh`](./check_dependabot_inactive.sh)는 **읽기 전용(`GET` 요청만 수행)**으로 다음을 확인합니다.

1. 조직의 Code Security Configuration 중 `dependabot_alerts == "enabled"` 및 `enforcement == "enforced"` 설정 유무
2. 보관(`archived`)되지 않은 저장소 중 마지막 `pushed_at`이 365일(또는 임박 330일) 경과한 목록
3. 각 비활성 저장소의 현재 Dependabot alerts 활성화 여부(`GET /repos/{owner}/{repo}/vulnerability-alerts` → `204` 활성 / `404` 비활성)

```bash
chmod +x check_dependabot_inactive.sh
./check_dependabot_inactive.sh <YOUR_ORG_NAME>
```

### 2) 단일 저장소 빠른 확인 (`gh api`)

```bash
# 조직 내 미보관 저장소의 마지막 push 일시 조회
gh api --paginate /orgs/YOUR_ORG/repos \
  --jq '.[] | select(.archived == false) | [.full_name, .pushed_at] | @tsv'

# 특정 저장소의 Dependabot alerts 활성화 여부 확인 (204 = 활성, 404 = 비활성/권한없음)
gh api -i /repos/YOUR_ORG/YOUR_REPO/vulnerability-alerts
```

### 3) 권장 완화 조치 (규모별)
1. **조직·엔터프라이즈 (권장)**: `Settings → Code security → Configurations`에서 `Dependabot alerts: Enabled`를 포함한 구성을 만들고 대상 저장소에 **Enforce(강제 적용)**합니다.
2. **개인·소규모 팀**: 프로덕션 연동 비활성 저장소를 목록화해 의존성 업데이트 PR/푸시 주기를 6개월 이내로 정기화하거나, 12/8 이후 비활성화된 저장소 설정에서 수동으로 알림을 재활성화합니다.

---

## 5. 교차 검증 출처

1. [GitHub Changelog — Dependabot alerts will pause on inactive repositories (2026-11-10)](https://github.blog/changelog/2026-11-10-dependabot-alerts-will-pause-on-inactive-repositories)
2. [GitHub REST API Docs — Dependabot alerts (`vulnerability-alerts`) & Code Security Configurations (`/orgs/{org}/code-security/configurations`)](https://docs.github.com/en/rest)
