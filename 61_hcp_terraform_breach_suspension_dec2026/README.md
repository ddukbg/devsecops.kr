# HCP Terraform 비인가 접근 확인 · 서비스 전면 중단 — `HCSEC-2026-64` (2026-12-11)

[English](README_en.md)

HashiCorp가 **2026-12-09 16:13 UTC**에 HCP Terraform(구 Terraform Cloud) 환경에서 비인가 접근을 확인하고 서비스를 **전면 중단**했습니다. 같은 보안 공지(`HCSEC-2026-64`)의 12-05 CI 침해 건과 **별개 항목으로 추가**된 공지이며, 두 사건의 연결 여부는 아직 밝혀지지 않았습니다. 확인 기준 **2026-12-11 08:00 KST**.

> **요약**: 상태 페이지는 **12-11 08:00 KST까지 Investigating · Full outage**이고, 올라온 업데이트는 **1건뿐**입니다(공지 이후 **31시간**). 영향은 **HCP Terraform과 HCP Waypoint** 두 서비스이며, **셀프호스팅·온프레미스 제품은 범위 밖**이라고 공지에 명시돼 있습니다. 고객 state·변수·시크릿 접근 여부와 복구 시점은 공개되지 않았습니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 공지 | `HCSEC-2026-64` (12-07 게시, **12-09 갱신**), 12-09 16:13 UTC 항목 |
| 상태 페이지 | `status.hashicorp.com/incidents/01M9DS6RZCX399J3JDHHHVJ65W` — **Investigating · Full outage** |
| 영향 컴포넌트 | **HCP Terraform**, **HCP Waypoint** |
| 중단 시작 | 2026-12-09 16:13 UTC (2026-12-10 01:13 KST) |
| 확인 기준 경과 | 2026-12-11 08:00 KST → **약 31시간**, 상태 페이지 업데이트 **1건** |
| 복구 시점 | **미공지** |
| 침투 시점·경로 | **미공지** |
| 고객 데이터 영향 | **미확인**(공지: 영향이 확인되면 개별 통지) |
| CI 침해와 연결 | **미확인**(같은 보안 공지에 실렸을 뿐) |

## 1) 무슨 일이 있었나

- **12-05**: HashiCorp이 CI 시스템의 악성 활동을 식별했습니다. 봇 계정 2개(`hc-github-team-secure-vault-core`, `hashibot-web`)가 12개 저장소에 시크릿 탈취 워크플로를 푸시했고, 최소 6개 저장소(Vault·Packer·개발자 포털·AWS/GCP/Azure Terraform 프로바이더)에서 자격증명이 CI 밖으로 나갔습니다(Aikido Security 12-07 보도, 53편 정리본 참고).
- **12-07 18:51 UTC**: `HCSEC-2026-64` 1차 공지. 신규 릴리스 제한, IOC 5종 공개.
- **12-08 21:49 UTC**: 업데이트. **Signore1 서명 키 탈취 증거 없음**, 12-04~12-08 **무단 릴리스 서명 없음**, 저장소 무결성·Vault 릴리스 검증 완료. 다만 "조사한 시스템·자격증명·산출물에 한정된 평가"라고 명시했습니다.
- **12-09 16:13 UTC**: 같은 공지에 **HCP Terraform 환경의 비인가 접근**과 **서비스 중단**이 추가됐습니다. 상태 페이지는 `HCP Terraform`·`HCP Waypoint`를 **Full outage**로 표시합니다.
- **12-10~12-11**: 추가 공지 없음. 12-10 03:45 UTC에 별건인 `HCP Registry Availability`(레지스트리 5xx, `terraform init` 실패) 장애가 있었으나 **해당 장애는 해소**됐고 이번 중단과 별개입니다(같은 날 `registry.terraform.io` HTTP 200 확인).

## 2) 영향 범위 — 공지에 그어진 선

| 구분 | 내용 |
| --- | --- |
| **영향** | HCP Terraform(원격 실행·state·워크스페이스), HCP Waypoint |
| **비영향** | 셀프호스팅/온프레미스 **Vault · Terraform · Packer · Boundary · Consul · Nomad** |
| **검증 완료** | `releases.hashicorp.com`·IBM Passport Advantage 배포본 무결성, HashiCorp 관리 Terraform 프로바이더(AWS·Azure·GCP)·Vault 플러그인 무결성 |
| **범위 밖** | 서드파티·커뮤니티·파트너 프로바이더 — HashiCorp CI·서명 과정에 참여하지 않음 |

정리하면 **`terraform plan`/`apply`를 HCP Terraform에서 돌리는 팀만** 실행·state·워크스페이스 API가 멈춘 상태입니다. 로컬·자체 백엔드로 도는 파이프라인은 이번 중단으로 멈추지 않습니다. 단, **Dynamic Provider Credentials**로 발급받던 단기 자격증명은 발급 지점이 HCP Terraform이므로 복구 전까지 새로 발급되지 않습니다.

## 3) 왜 state와 변수를 먼저 보나

HCP Terraform은 단순 실행 화면이 아니라 다음을 보관합니다.

- **state**: 리소스 속성 전체. 초기 DB 비밀번호, API 토큰, 프라이빗 키가 평문으로 남는 경우가 있습니다.
- **워크스페이스 변수·variable set**: 클라우드 액세스 키, 프로바이더 자격증명이 상주합니다.
- **유저·팀·조직·에이전트 토큰**: state·워크스페이스·API를 조작할 수 있는 권한입니다.
- **VCS 연결**: 워크스페이스가 닿는 저장소 범위.

HashiCorp는 이 네 곳에 누가 접근했는지 아직 밝히지 않았습니다. 그래서 지금 할 수 있는 일은 **복구를 기다리는 것이 아니라, 교체 대상 목록과 소유자를 미리 정해 두는 것**입니다(Aikido Security 권고도 같은 방향입니다).

## 4) 실무 대응 4단계

1. **자격증명 목록화**: 워크스페이스 변수, variable set, state 안의 시크릿을 파일·키 이름 단위로 뽑고, 각 항목의 **소유자와 교체 방법**을 적습니다.
2. **토큰 정리**: 유저·팀·조직·에이전트 토큰을 사용처별로 목록화하고, 폐기·재발급 절차를 확인합니다. 조직·팀 토큰은 범위가 넓으므로 우선순위가 높습니다.
3. **클라우드 쪽 권한 점검**: Dynamic Provider Credentials를 쓰면 **IAM Role과 신뢰 정책**을 봅니다. 장기 액세스 키가 없어도 역할이 넓으면 권한은 그대로 남습니다. VCS 연결이 닿는 저장소 범위도 함께 확인합니다.
4. **감사 로그 헌팅**: CloudTrail, Azure Activity Log, Google Cloud Audit Logs에서 **Terraform이 쓰는 역할·키로 내 실행과 맞지 않는 호출**이 있었는지 확인합니다. HCP Terraform 감사 로그는 서비스 복구 후 확인합니다.

HashiCorp 권고(12-07·12-08 공지 유지): 활동 로그에서 IOC 검토, **의존성 lock 파일 고정**, 공식 배포 채널 사용, **조사 종료까지 Terraform·프로바이더 자동 업그레이드 일시 중지**.

## 5) 점검 스크립트

`check_tf_secrets_audit.sh` — **읽기 전용**. 파일을 만들거나 바꾸지 않고, terraform 명령도 실행하지 않습니다.

```bash
# 동작 확인(임시 fixture로 판정 로직 11개 검증, 저장소는 건드리지 않음)
bash check_tf_secrets_audit.sh --self-test

# 현재 디렉터리 점검
bash check_tf_secrets_audit.sh

# 특정 인프라 저장소 점검
bash check_tf_secrets_audit.sh --dir /srv/infra
```

확인 항목:

| ID | 뜻 | 심각도 |
| --- | --- | --- |
| `STATE_PRESENT` | state 파일이 디스크에 있음 | 확인 |
| `STATE_TRACKED` | state가 git 추적 대상(이력에 평문) | **즉시** |
| `STATE_SECRET_KEYS` | state에 자격증명으로 보이는 **키 이름**(값은 출력하지 않음) | **즉시** |
| `GITIGNORE_TFSTATE` | `.gitignore`에 `*.tfstate` 없음 | 확인 |
| `TFVARS_SECRET` | tfvars에 평문 시크릿 변수 | 확인 |
| `LOCK_MISSING` | `.terraform.lock.hcl`이 없는 모듈 디렉터리 | 확인 |
| `AUTO_UPGRADE` | Dependabot/Renovate에 Terraform 자동 업그레이드 설정 | 확인 |
| `HCP_BACKEND` | `cloud`·`backend "remote"` 등 HCP Terraform 사용 흔적 | 참고 |
| `ENV_PLAINTEXT` | `.env`에 자격증명 항목 | 확인 |

종료 코드: `0` 발견 없음, `1` 확인 권고, `2` 즉시 조치 권고.

## 6) 미확인

- 침투 **시점과 경로**, 사용된 자격증명.
- 고객 **state·변수·시크릿 접근 여부**, 피해 고객 수.
- **12-05 CI 침해와의 연결 여부**, 유출된 CI 자격증명이 HCP Terraform 접근에 쓰였는지.
- **복구 일정**. HashiCorp는 "서비스 재개 관련 정기 업데이트"만 약속했습니다.

## 7) 출처

- HashiCorp 보안 공지 `HCSEC-2026-64` — <https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems-updated-december-9-2026/78844>
- HashiCorp 상태 페이지(인시던트 `01M9DS6RZCX399J3JDHHHVJ65W`) — <https://status.hashicorp.com/incidents/01M9DS6RZCX399J3JDHHHVJ65W>
- Aikido Security, 2026-12-09(12-10 갱신) — <https://www.aikido.dev/blog/hcp-terraform-unauthorized-access>
- BleepingComputer, 2026-12-09 — <https://www.bleepingcomputer.com/news/security/hashicorp-confirms-terraform-cloud-breach-suspends-services/>
- TechTarget, 2026-12-10 — <https://www.techtarget.com/news/hashicorp-takes-hcp-terraform-offline-after-confirmed-intrusion/877029/>
- 위키트리, 2026-12-10 — <https://www.wikitree.co.kr/articles/1182109>

관련 기사(뉴스픽): <https://im.newspic.kr/9vw8WB0>

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.
