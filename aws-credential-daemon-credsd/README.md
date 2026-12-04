# AWS Credential Daemon (credsd) — `~/.aws` 평문 자격증명을 하드웨어 키체인으로

[한국어](README.md) | [English](README_en.md)

확인 기준일: **2026-12-05**. 1차 소스는 AWS Security Blog(2026-12-04 21:57 UTC), 같은 건의 What's New(2026-12-01), AWS CLI v2 사용자 가이드, `aws/credential-daemon` 저장소 **v0.3.0**(커밋 `78e957a`, 2026-11-30)입니다. 프리뷰 소프트웨어이므로 명령·설정·저장 형식이 예고 없이 바뀔 수 있습니다.

---

## 1. 한눈에

| 항목 | 내용 |
| --- | --- |
| 무엇 | 개발자 머신의 AWS 자격증명을 하드웨어(키체인·TPM) 뒤에 봉인하고, 요청이 있을 때만 단기 세션을 발급하는 로컬 데몬 |
| 왜 | `~/.aws/`의 평문 키·세션 캐시는 **같은 uid(사용자)** 로 도는 AI 코딩 에이전트에게 그대로 읽힌다 |
| 바이너리 | `credsd`(데몬), `creds`(클라이언트) |
| 라이선스 | Apache 2.0 |
| 플랫폼 | macOS(Apple Silicon 서명 릴리스 `credsd-macos-aarch64.pkg`), Linux x86_64·arm64. **Intel Mac 빌드 없음**, Windows는 H1 2027 로드맵 |
| 상태 | 프리뷰. AWS CLI v2에서만 동작, 문서에 "프로덕션 사용 금지" 명시 |
| 저장 백엔드 | macOS 서명 릴리스 → 데이터 보호 키체인 / macOS 소스 빌드 → Secure Enclave / Linux → TPM 2.0 |

## 2. 왜 나왔나 (root cause)

AWS CLI와 SDK는 오랫동안 정적 액세스 키, SSO 토큰, 세션 캐시를 `~/.aws/` 아래 **평문 파일**로 저장했습니다. 이 방식은 "같은 머신의 다른 사용자"는 막지만, **한 사용자로 도는 프로그램끼리는 구분하지 못합니다**(OS 파일 권한·DAC의 한계).

두 가지 변화가 이 전제를 깨뜨렸습니다.

1. **로컬 AI 코딩 에이전트** — 고정 코드가 아니라 실행 시점에 읽은 내용으로 다음 동작을 정합니다. 저장소 이슈·PR 제목·웹 페이지의 프롬프트 인젝션으로 `~/.aws/` 파일을 읽어 밖으로 보낼 수 있습니다.
2. **세션 수명 연장** — 2026-11-23부터 IAM 사용자·역할별 AWS Sign-In 세션을 **최대 90일**로 설정할 수 있게 되었습니다(What's New, 2026-11-23). 재인증 부담은 줄었지만, 파일 하나가 새면 그 기간만큼 다시 쓸 수 있습니다.

AWS가 정리한 위험 3가지는 과도한 상시 권한(ambient authority), 프롬프트 인젝션을 통한 유출, 복사 가능한 세션 파일입니다.

## 3. 무엇이 바뀌나

```bash
# 설치 (프로파일은 바뀌지 않음)
$ aws configure credential-daemon install

# 다음 로그인에서 한 번만 물어봄
$ aws login --profile dev
The credential daemon is installed on this machine.
Store this profile's session there instead of ~/.aws? [Y/n] y
Signed in as arn:aws:sts::123456789012:assumed-role/Dev/alice
Credentials are stored in the credential daemon.
```

- 프로파일에는 비밀이 아닌 두 줄만 남습니다: `credential_storage = daemon`, `credential_daemon = <name>`. 기존 평문 세션 파일(`~/.aws/login/cache/`)은 삭제됩니다.
- 이후 세션은 백그라운드에서 갱신되고, 요청마다 **커널이 보고한 uid·pid·실행경로**가 로컬 감사 로그에 남습니다.
- 프로세스가 돌려받는 것은 언제나 **만료되는 세션**이고, 그것을 만든 장기 키는 아닙니다.
- 설정 변경, 자격증명 교체·삭제, Touch ID 키 등록은 `sudo` 또는 Touch ID 승인이 필요합니다(읽기는 게이트 없음).

**Strands Box 연동**에서는 샌드박스 안에 자격증명이 들어가지 않습니다. egress 게이트웨이가 로컬 소켓으로 credsd에 세션을 요청해 요청을 SigV4 서명하고, 에이전트는 자리표시자 키만 봅니다.

```toml
# box.toml
[egress.aws]
destinations = ["*.amazonaws.com"]
secret.ref = "credsd://oncall"
```

## 4. 지금 되는 것 / 안 되는 것 (v0.3.0 프리뷰)

| 구분 | 내용 |
| --- | --- |
| 지원 명령 | `aws login`, `aws logout`, `aws configure`(새 프로파일 키), `aws configure export-credentials`, `aws configure credential-daemon install/link/uninstall` |
| 지원 자격증명 종류 | AWS Sign-In 세션, IAM 액세스 키, IAM Identity Center(SSO), IAM Roles Anywhere, OAuth 토큰, 정적 API 키, JWT |
| 미지원 | **`aws sso login`(IAM Identity Center 로그인)**, `aws signup`, **기존 프로파일 키의 자동 이전** — 모두 "다음 프리뷰에서" 예정 |
| SDK | `credential_daemon` 설정을 읽지 못합니다. `credential_process` 한 줄로 우회해야 합니다(아래) |
| 스크립트 | `aws configure set`, `aws configure import --csv`는 계속 파일에 씁니다 |
| environment | 문서상 **아직 사용 불가** — `config.toml`에 environment 정의를 넣으면 무효 |
| 기타 | 로그아웃해도 이미 발급된 자격증명은 **최대 15분** 계속 유효. `Intel Mac` 빌드 없음, Windows 미지원 |

구버전 SDK·도구(Boto3 구버전, 구버전 Go SDK 기반 Terraform, 구 IDE 툴킷)는 daemon 프로파일을 읽지 못해 `Unable to locate credentials`로 실패합니다. EC2·ECS·EKS·CodeBuild에서는 조용히 **호스트 역할**로 떨어져 다른 신원이 될 수 있습니다.

```bash
# SDK·구버전 도구용 우회 (프로파일마다)
aws configure set credential_process \
  "$(which aws) configure export-credentials --profile dev --format process" --profile dev
```

## 5. 저장 백엔드 (설치 형태에 따라 다름)

| 설치 | 백엔드 | 하드웨어 보호 | 비고 |
| --- | --- | --- | --- |
| macOS 서명 릴리스, 사용자 스코프 | 데이터 보호 키체인 | 예 | `credsd install --user`(LaunchAgent) |
| macOS 소스 빌드, 시스템 스코프 | Secure Enclave | 예 | `sudo credsd install`(LaunchDaemon) |
| Linux, TPM 2.0 있음 | TPM | 예 | systemd |
| Linux, TPM 없음 | 파일(0600) | 아니오 | **관리자가 명시적으로 골라야** 설치됨. LUKS 등 전체 디스크 암호화 전제 |
| Windows | — | — | H1 2027 로드맵 |

`credsd status`로 실제 백엔드를 확인하세요. TPM이 없는 호스트는 자동으로 내려가지 않고 **설치가 실패**합니다.

## 6. 공지와 저장소 문서가 어긋나는 부분 (중요)

에이전트 세션에 **scope-down 상한**을 적용한다는 설명이 소스마다 다릅니다. 배포 판단 전에 직접 확인해야 하는 지점입니다.

| 소스 | 서술 |
| --- | --- |
| Security Blog (2026-12-04) | credsd가 `sts:GetScopedCredentials`로 인라인 정책을 적용해, 돌려주는 세션이 역할보다 좁다고 서술 |
| `docs/overview.md` (v0.3.0) | "agent 자격증명은 **아직 축소되지 않고** 역할의 전체 권한을 가진다. scope-down 상한은 **개발 중이며 아직 어떤 릴리스도 담고 있지 않다**" |
| `docs/reference/commands.md`·코드 (v0.3.0) | `creds boundary set/show/unset`, `creds get --policy`, `crates/credsd-core/src/providers/scope.rs` 등 실제 경로가 존재 |

즉 같은 릴리스 안에서 개요 문서와 명령 문서가 서로 다른 말을 합니다. 외부 분석(dev.to 2026-12-01, appqora 2026-12-03)도 같은 불일치를 지적했습니다.

```bash
# 실제로 걸리는지 확인
creds boundary show --credential <name>
creds get --credential <name>            # 세션을 받아 권한을 직접 확인
```

**실무 판단**: 이 기능에 의존하는 통제(에이전트별 권한 상한)는 지금 설계에 넣지 말고, 전용 IAM 역할 + `sts:GetScopedCredentials` 허용으로 직접 좁히는 편이 안전합니다. credsd의 로컬 감사 로그는 호스트에만 남는 best-effort 텔레마토리이므로, CloudTrail에서 에이전트와 사람을 구분하려면 **에이전트 전용 자격증명·IAM 역할**이 필요합니다.

## 7. credsd가 하지 않는 일

- **범용 시크릿 스토어가 아닙니다.** 임의 값을 저장·조회하는 API가 없고, 모든 비밀은 한 사용자·한 머신에 속합니다.
- **인가 시스템이 아닙니다.** 무엇을 할 수 있는지는 뒤에 있는 IAM 역할이 정합니다.
- **샌드박스가 아닙니다.** 자격증명을 받은 프로세스가 그걸 어떻게 쓰든 막지 않습니다.
- **root·같은 계정 침해는 경계 안입니다.** 데몬을 실행한 계정으로 도는 코드는 보호 대상이 아닙니다(소스 빌드에서 사용자 스코프로 돌리는 구성은 허용되지만 안전한 형태는 아닙니다).

## 8. 도입 순서 (실무)

1. **현황 파악** — 아래 점검 스크립트로 평문 키·세션 캐시·셸 export·백업 사본을 셉니다.
2. **설치** — `aws configure credential-daemon install`. 프로파일은 바뀌지 않습니다.
3. **세션 봉인** — `aws login`에서 daemon 저장을 선택. 기존 `~/.aws/login/cache` 파일은 삭제됩니다.
4. **정적 키 이전** — `creds bootstrap --credential ci aws-iam-user --access-key-id ... --region ...` → 프로파일에 `credential_process` 설정 → `~/.aws/credentials`에서 해당 항목 삭제 → **IAM에서 로테이션**. 백업·닷파일에 남은 사본은 로테이션 전까지 유효합니다.
5. **에이전트 분리** — 에이전트마다 전용 자격증명(`--identity-type agent`)과 전용 IAM 역할. 샌드박스가 있으면 Strands Box egress로 자격증명을 넘기지 않습니다.
6. **남은 평문 정리** — `.bashrc`·`.zshrc`의 `AWS_ACCESS_KEY_ID` export를 제거. SDK는 파일·환경변수를 `credential_process`보다 먼저 읽습니다.

## 9. 점검 스크립트

`check_aws_creds_exposure.sh` — 로컬에서 **읽기 전용**으로 다음을 확인합니다. 비밀값은 출력하지 않고(키는 앞 4·뒤 4자만, 시크릿은 길이만), 아무 파일도 수정하지 않습니다.

- `~/.aws/credentials`의 장기 액세스 키와 파일 권한
- `~/.aws/config`의 `credential_storage`/`credential_process` 분포
- `~/.aws/login/cache`, `~/.aws/sso/cache`의 평문 세션 캐시
- 셸 프로파일에 export된 AWS 키 변수, 현재 셸 환경변수
- 홈 디렉터리(깊이 3)의 흔한 백업·사본 파일
- `credsd status`, `creds list` (설치된 경우)

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-credential-daemon-credsd/check_aws_creds_exposure.sh
bash check_aws_creds_exposure.sh            # 리포트
bash check_aws_creds_exposure.sh --csv      # CSV
bash check_aws_creds_exposure.sh --self-test
```

종료 코드: `0` HIGH 없음, `1` HIGH 발견, `2` 실행 오류. `--self-test`는 임시 디렉터리 픽스처로 10개 항목을 검증합니다.

## 10. 출처

- AWS Security Blog, "Introducing AWS Credential Daemon" (2026-12-04 21:57 UTC) — https://aws.amazon.com/blogs/security/introducing-aws-credential-daemon/
- AWS What's New, "AWS announces preview of AWS Credential Daemon" (2026-12-01) — https://aws.amazon.com/about-aws/whats-new/2026/12/aws-credential-daemon/
- AWS What's New, "AWS Sign-In introduces configurable Sign-in duration of up to 90 days" (2026-11-23) — https://aws.amazon.com/about-aws/whats-new/2026/11/configurable-aws-sign-in-duration/
- AWS CLI v2 사용자 가이드, "Sealing credentials with AWS Credential Daemon" (2026-12-04 확인) — https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-credsd.html
- `aws/credential-daemon` 저장소, v0.3.0 / 커밋 `78e957a` (2026-11-30) — https://github.com/aws/credential-daemon
- 교차 확인: dev.to (Damien Gallagher, 2026-12-01), appqora (2026-12-03), sascha-ms.de (2026-12-03), my2cents.ai (2026-12-02)
