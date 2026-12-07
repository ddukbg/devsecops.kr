# HashiCorp CI 침해 — 릴리스 서명 키 유출 (HCSEC-2026-64)

[한국어](README.md) | [English](README_en.md)

2026년 12월 5일 HashiCorp CI 시스템에서 악성 활동이 확인됐고, 조사 과정에서 **릴리스를 서명하고 배포하는 자격증명이 CI 밖으로 나간 정황**이 드러났습니다. HashiCorp는 12월 7일 18:51 UTC에 공식 보안 공지 `HCSEC-2026-64`를 올리면서 **새 소프트웨어 릴리스 제한**을 걸었습니다. 이 폴더는 Terraform·Vault·Consul·Packer를 쓰는 팀이 지금 확인할 내용만 정리했습니다.

- 공식 공지: <https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844>
- 최초 공개: Aikido Security, 2026-12-07 — <https://www.aikido.dev/blog/stolen-hashicorp-release-keys-users-at-risk>
- 2차 분석: StepSecurity, 2026-12-07 — <https://www.stepsecurity.io/blog/hashicorp-ci-bot-compromise-timeline>
- 언론: BleepingComputer, 2026-12-07 — <https://www.bleepingcomputer.com/news/security/hashicorp-github-breach-exposes-keys-used-to-publish-software/>

> 이 사건은 CVE가 아닙니다. 특정 제품 버전의 취약점이 아니라 **공급망(빌드·서명·배포 경로) 침해**이고, 그래서 "패치하면 끝"이 아니라 "키 회전 공지가 나올 때까지 새 릴리스를 받지 않는다"가 조치입니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 사건 확인 | 2026-12-05 (토요일) 13:59 UTC 첫 악성 브랜치 푸시 |
| 침해 계정 | `hc-github-team-secure-vault-core`(2021-04 생성), `hashibot-web`(2020-03 생성) — GitHub App이 아닌 장기 머신 유저 |
| 확산 규모 | 12개 `hashicorp` 저장소에 악성 브랜치·워크플로·Go 테스트 푸시 |
| 자격증명 유출 확인 | 6개 저장소(Vault, Packer, dev-portal, terraform-provider-aws·google·azurerm) + `terraform-provider-hcp` 가능성 높음 |
| 배포본 변조 | 기본 브랜치·릴리스 브랜치·게시된 릴리스·프로덕션 개발자 사이트에서 악성 코드 발견되지 않음(12-07 기준) |
| 현재 상태 | HashiCorp가 신규 릴리스 제한, 자격증명 회전 진행 중. 회전 완료 공지는 아직 없음 |
| 실무 조치 | 12-05 이전 버전 고정 · 자동 업그레이드 중지 · `.terraform.lock.hcl` 커밋 · IOC 로그 점검 |

## 무슨 일이 있었나

1. **13:59:38 UTC** — `hc-github-team-secure-vault-core`가 `hashicorp/vault`에 `probe-6223-vault-31` 브랜치를 만들고, `docs-check`라는 이름의 워크플로를 실행했습니다. 이 워크플로는 저장소 시크릿 8개(AWS CI 키, Artifactory 자격증명 3개, `ELEVATED_GITHUB_TOKEN`, Consul 라이선스)를 읽어 `lhr.life` 터널로 POST했고 7초 만에 성공했습니다. 브랜치는 2분 뒤 삭제됐습니다.
2. **14:07 UTC부터 3시간** — `probe-*` 브랜치가 `consul`, `hcp`, `enos`, `go-discover`, `terraform-provider-aws`·`-google`·`-google-beta`·`-azurerm`·`-hcp`로 퍼졌습니다. 푸시 트리거가 각 브랜치에만 걸려 있어 기본 브랜치는 건드리지 않았고, 워크플로 이름은 `docs-link-check`처럼 평범했습니다.
3. **PR로 우회** — 브랜치 워크플로로 시크릿에 닿지 않으면 PR을 열어 저장소 자체 테스트 잡을 실행시켰습니다. `zz_probe_6404_test.go`(azurerm), `zz_probe_6582_test.go`(hcp)는 Go 테스트 바이너리가 시작되는 순간 환경변수를 모아 전송합니다. 대부분 PR은 열린 뒤 몇 초 안에 닫혔습니다.
4. **18:47 UTC부터 두 번째 계정** — `hashibot-web`이 `dev-portal`의 미리보기 URL 등록 스크립트를 환경변수 덤프로 바꿔 Vercel 토큰·팀 ID·CloudIDP 키를 webhook.site로 보냈고, `next.config.ts`를 고쳐 Vercel 빌드에서 시크릿을 긁었으며, `packer`에서는 수용 테스트 AWS 키를 16진수로 인코딩해 공개 잡 로그에 찍었습니다. GitHub은 원본 값만 마스킹하고 인코딩 사본은 마스킹하지 않습니다.
5. **실패한 부분** — HashiCorp CI Vault는 GitHub 호스팅 러너의 접속을 거부해 Vault 로그인은 성공하지 못했고, AWS STS는 `enos` 역할 가정을 `InvalidIdentityToken`으로 거절했으며, GitHub의 의심 워크플로 탐지가 `probe6404` 일부 실행을 보류했습니다.

## 무엇이 나갔나

저장소별로 확인된 시크릿은 다음과 같습니다(Aikido 분류).

| 저장소 | 확인된 자격증명 |
| --- | --- |
| `terraform-provider-google` | `HC_RELEASES_KEY_PROD`, `HC_RELEASES_KEY_STAGING`, `SIGNORE_CLIENT_ID`·`SIGNORE_CLIENT_SECRET`, `HASHI_SIGNORE_GITHUB_TOKEN`, `HASHI_RELEASES_GITHUB_TOKEN`, `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN`, 릴리스 호스트 값 2개 |
| `vault` | AWS CI 액세스 키와 역할 ARN, Artifactory 자격증명 3개, `ELEVATED_GITHUB_TOKEN`, Consul 라이선스 |
| `terraform-provider-azurerm` | Azure 서비스 주체 인증서와 비밀번호 |
| `terraform-provider-aws` | GitHub App 개인 키, Slack·Jira·TeamCity 자격증명, HCP Vault OIDC 토큰 |
| `dev-portal` | Vercel API 토큰·팀 ID, CloudIDP 미리보기 배포 개인 키 |
| `packer` | 수용 테스트 AWS 액세스 키·시크릿 키·역할 ARN |
| `terraform-provider-hcp` | 수용 테스트용 HCP 서비스 주체 (유출 가능성 높음) |

이 중 `HC_RELEASES_KEY_PROD`·`SIGNORE_*`는 릴리스 서명에, Artifactory 자격증명은 빌드 산출물 게시에, 레지스트리 동기화 토큰은 Terraform Registry 배포에, Vercel 토큰은 `developer.hashicorp.com`의 다운로드 링크·설치 문구 수정에 쓰입니다.

## 왜 위험한가

Terraform은 제공자 릴리스를 서명으로 검증하고, 설치 시 lock 파일의 체크섬을 함께 확인합니다. 그런데 **서명 키가 유출됐다면 새 릴리스에 붙은 유효한 서명은 신뢰 근거가 되지 못합니다.** 공격자가 정상 릴리스처럼 서명할 수 있기 때문입니다.

- 이미 lock 파일에 들어 있는 체크섬은 지금 쓰는 버전을 계속 보호합니다. 그래서 "지금 쓰는 버전"은 안전하고 "다음 버전"이 위험합니다.
- 12월 7일 16:23 UTC 기준, 침해 이후 영향 프로젝트에서 새 릴리스는 나오지 않았습니다(StepSecurity 확인).

## 지금 할 일

1. **버전 고정** — `.terraform.lock.hcl`을 저장소에 커밋하고, 영향 프로젝트는 12월 5일 이전 릴리스로 고정합니다.
   - `terraform-provider-aws` **v6.75.0** (12-03) · `terraform-provider-azurerm` **v5.16.0** (12-03) · `terraform-provider-google` / `google-beta` **v8.12.0** (11-17)
   - `terraform-provider-hcp` **v0.115.0** (10-22) · `Consul` **v2.1.1** (12-01) · `Vault` **v2.2.2** (11-12)
2. **자동 업그레이드 중지** — Dependabot·Renovate의 Terraform/제공자 업데이트, `terraform init -upgrade`, `:latest` 이미지 태그를 조사가 끝날 때까지 멈춥니다.
3. **로그 점검** — HashiCorp가 공개한 IOC 5종과 악성 커밋 작성자 이메일을 CI·VCS·프록시 로그에서 찾습니다.
4. **설치 문구 확인** — `developer.hashicorp.com`에서 복사한 설치 커맨드·다운로드 링크는 다른 출처와 대조한 뒤 사용합니다(Vercel 토큰 유출).
5. **새 릴리스 판단** — 릴리스가 나와도 서명 검증만으로 통과시키지 말고, 공식 릴리스 채널·태그·체인지로그·공지가 함께 맞는지 확인합니다. 평소와 다른 시각·계정에서 나온 릴리스는 의심합니다.

## IOC (HashiCorp 공식)

| 구분 | 값 |
| --- | --- |
| IP | `154.192.25.245`, `32.197.127.15`, `84.75.40.249` |
| 도메인 | `euploading.com`, `app.lhr.life` |
| 추가(Aikido·StepSecurity) | `82.47.0.124`, `webhook.site`, `*.lhr.life` 터널 |
| 악성 커밋 | `Vault Automation <github-team-secure-vault-core@ibm.com>` (실제 봇 주소는 `@hashicorp.com`) |
| 악성 브랜치 패턴 | `probe-[0-9]{4}-*`, `ci/envprobe-*`, `ci/awsex-*`, `ci/preview-env-*` |
| 워크플로 이름 | `docs-check`, `docs-link-check`, `probe6404`, `ci-exfil-17396`, `zz-probe-*.yml` |
| 로그 마커 | `PROBE6404B:`, `B64:<n>:`, `PROBE_TOTAL:` |

12월 7일 16:23 UTC 기준으로 공격자 브랜치 8개가 `vault`·`consul`·`enos`·`terraform-provider-google`·`dev-portal`·`packer`에 남아 있었습니다. 저장소 관리자는 이 브랜치 존재 여부도 확인하세요.

## 점검 스크립트

`check_hashicorp_pinning.sh` — 읽기 전용. 아무것도 수정하지 않습니다.

```bash
# 저장소 버전 고정 상태 점검
./check_hashicorp_pinning.sh .

# CI/감사 로그에서 IOC 검색
./check_hashicorp_pinning.sh --log ./ci-2026-12-05.log .

# 스크립트 자체 검증 (임시 픽스처 11케이스)
./check_hashicorp_pinning.sh --self-test
```

점검 항목은 ① `.terraform.lock.hcl` 존재 여부 ② `.tf`의 느슨한 버전 제약(`>=`, `~>`) ③ lock 파일의 HashiCorp 제공자 버전과 12-05 이전 기준선 대조 ④ Dependabot/Renovate 자동 업그레이드 설정 ⑤ 워크플로의 `terraform init -upgrade`·`:latest` ⑥ 로그의 IOC 5종·악성 커밋 이메일입니다. 경고나 위험이 하나라도 있으면 종료 코드 1을 돌려주므로 CI 게이트로도 쓸 수 있습니다.

## 이 문서에서 확인하지 못한 것

- **최초 침입 경로.** 두 봇 계정의 토큰이 어떻게 탈취됐는지는 공개되지 않았습니다. StepSecurity는 `hashibot-web` 토큰이 공격 도중 수집됐을 가능성을 제시하지만 확인된 사실이 아닙니다.
- **자격증명 회전 완료 여부.** HashiCorp는 회전을 진행 중이라고만 밝혔습니다. 회전 완료 공지는 아직 없습니다(12-07 18:51 UTC 공지 기준).
- **새 릴리스의 안전성.** 침해 이후 릴리스가 아직 없어서 "새 릴리스가 안전한지" 판단할 사례 자체가 없습니다.
- **`hashicorp/vault-enterprise` 등 비공개 저장소 영향.** 공격자가 비공개 저장소의 브랜치를 재사용 워크플로로 참조한 정황이 있으나 실제 푸시 여부는 공개 데이터로 확인되지 않습니다.
- **Packer·enos의 고정 버전.** StepSecurity는 이 두 프로젝트의 12-05 이전 최신 버전을 명시하지 않았습니다.

## 참고

- HashiCorp HCSEC-2026-64 (2026-12-07 18:51 UTC): <https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844>
- Terraform Dependency Lock File: <https://developer.hashicorp.com/terraform/language/files/dependency-lock>
- Terraform Registry: <https://registry.terraform.io/>
- Aikido Security 분석: <https://www.aikido.dev/blog/stolen-hashicorp-release-keys-users-at-risk>
- StepSecurity 타임라인: <https://www.stepsecurity.io/blog/hashicorp-ci-bot-compromise-timeline>
- BleepingComputer: <https://www.bleepingcomputer.com/news/security/hashicorp-github-breach-exposes-keys-used-to-publish-software/>

정리 기준 시각: 2026-12-07 22:00 UTC. 이후 공지로 바뀐 내용은 HashiCorp 원문을 확인하세요.
