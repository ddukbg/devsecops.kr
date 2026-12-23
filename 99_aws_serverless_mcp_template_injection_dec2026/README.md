# AWS Serverless MCP Server 웹 앱 배포 도구 템플릿 주입 — CVE-2026-155803 / GHSA-55vw-9v3p-3p7g (2026-12-24 기준)

[한국어](README.md) | [English](README_en.md)

**AWS Serverless MCP Server**는 AI 코딩 에이전트(Cursor·VS Code·Kiro·Cline 등)가 AWS 위에 서버리스 앱을 만들고 배포할 때 쓰는 오픈소스 MCP 서버입니다. 이 서버의 **웹 앱 배포 도구(`deploy_webapp`)가 배포 요청 값을 검증·인용 없이 생성된 SAM 템플릿에 그대로 적는 문제**(`CVE-2026-155803`, `GHSA-55vw-9v3p-3p7g`)가 2026-12-21 공개됐습니다.

> 한 줄 요약: **AI 코딩 에이전트가 읽은 외부 콘텐츠의 문장이 배포 요청 값이 되어, `--allow-write`로 켜 둔 로컬 MCP 서버가 내 AWS 권한으로 IAM 역할 같은 리소스를 만들거나 CloudFront Function을 바꿀 수 있습니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| **CVE / GHSA / AWS Bulletin** | `CVE-2026-155803` · `GHSA-55vw-9v3p-3p7g` · AWS Security Bulletin `2026-237-AWS` (2026-12-21 11:30 AM PST, Important) |
| **패키지** | `awslabs.aws-serverless-mcp-server` (pip, Apache-2.0, Python >= 3.10) |
| **영향 버전 / 패치** | **`< 0.2.5`** → **`0.2.5`** (PyPI 배포 2026-12-21 09:35 UTC) |
| **약점** | `CWE-94`(코드 생성 부적절 통제) · `CWE-1336`(템플릿 엔진 특수 문자 미무력화) |
| **CVSS** | CVSS 4.0 **8.4 High** (`AV:L/AC:L/AT:N/PR:N/UI:A/VC:H/VI:H/VA:H/SC:N/SI:N/SA:N`) · CVSS 3.1 **7.8 High** (`AV:L/AC:L/PR:N/UI:R/S:U/C:H/I:H/A:H`) — CNA Amazon |
| **발동 조건** | ① 로컬 서버를 **`--allow-write` 옵션과 함께 실행**(AWS 공식 README의 권장 설치 예시가 이 옵션을 켬) ② 에이전트가 공격자가 통제하는 외부 콘텐츠(PR·이슈·문서·저장소)를 처리한 뒤 웹 앱 배포 도구를 호출 |
| **영향** | 사용자 AWS 계정에 **IAM 역할 등 리소스 생성**, 배포된 웹사이트를 서빙하는 **CloudFront Function 변경** 가능 |
| **배포 방식** | 로컬에서 사용자 본인 AWS 자격증명으로 실행 · **호스팅·원격 모드 없음** |
| **패치 후 주의** | **업그레이드는 이미 배포된 리소스를 바꾸지 않음** — `deploy_webapp`으로 만든 CloudFormation 스택에서 예상치 못한 리소스(특히 IAM 역할)를 직접 검토 |
| **임시 완화** | 업그레이드 전까지 **`--allow-write` 없이 실행** → 웹 앱 배포 도구와 계정 변경 도구 전체 비활성 |
| **악용·PoC·KEV** | 2026-12-24 기준 야생 악용 사례·AWS 공식 PoC 확인 안 됨 · CISA KEV(2026.12.23, 1,867건) **미등재** · CISA-ADP SSVC `Exploitation none` · `Automatable no` · `Technical Impact total` |
| **점검 스크립트** | 읽기 전용 `check_aws_mcp_config.sh` (`--self-test` **39/39**, `--json`, 종료 코드 0/1/2) |
| **1차 출처** | GitHub Advisory `https://github.com/awslabs/mcp/security/advisories/GHSA-55vw-9v3p-3p7g` · AWS Bulletin `https://aws.amazon.com/security/security-bulletins/2026-237-aws/` · NVD `https://nvd.nist.gov/vuln/detail/CVE-2026-155803` · CVE.org `https://www.cve.org/CVERecord?id=CVE-2026-155803` |

## 1. 무슨 일이 있었나

### 1.1 공개 일정

| 날짜 (UTC/PT) | 내용 |
| --- | --- |
| **2026-12-15** | 수정 PR `awslabs/mcp#5320` "fix(aws-serverless-mcp-server): validate deploy_webapp template values" 생성 |
| **2026-12-16 15:22 UTC** | PR #5320 머지 (`9ea99636`) — `deploy_webapp` 템플릿 값 검증·인용 패치 |
| **2026-12-16 16:53 UTC** | 제3자 자동 분석 저장소(`vulnerability-spoiler-alert#54`)가 패치 커밋을 분석해 공개 이슈 게시 (예시 페이로드 포함, AWS가 배포한 PoC는 아님) |
| **2026-12-18** | CVE 예약 (`CVE-2026-155803`) |
| **2026-12-21 09:35 UTC** | PyPI `awslabs.aws-serverless-mcp-server 0.2.5` 배포 (직전 0.2.4는 2026-11-30) |
| **2026-12-21 11:30 AM PST** | AWS Security Bulletin `2026-237-AWS` 게시 (Important) |
| **2026-12-21** | GitHub Advisory `GHSA-55vw-9v3p-3p7g` 게시 · CVE.org 등재 (CNA Amazon) · NVD 게시 |
| **2026-12-22** | CISA-ADP Vulnrichment SSVC 갱신 · NVD 최종 수정 (평가 대기, Awaiting Enrichment) |

### 1.2 GHSA·AWS Bulletin 원문 요지

- GHSA Summary: “An issue exists where, under certain circumstances, **the web application deployment tool in AWS Serverless MCP Server writes deployment request values into the generated deployment template without neutralizing them.**”
- GHSA Impact: “This issue might allow an actor who controls content the agent processes to **create resources, including IAM roles, in the user's AWS account** via crafted deployment request values. The actor might also be able to **change the CloudFront Function that serves the deployed website.** This affects **servers started with write access enabled, as in the README's recommended configuration.** The server should run locally with the user's own AWS credentials and has no hosted or remote mode.”
- Patches: “This issue has been addressed in awslabs.aws-serverless-mcp-server version **0.2.5**. … **Upgrading does not change resources that were already deployed.** We recommend reviewing **CloudFormation stacks deployed with the web application deployment tool** for unexpected resources, particularly IAM roles.”
- Workarounds: “If you cannot upgrade immediately, **start AWS Serverless MCP Server without the `--allow-write` option.** This disables the web application deployment tool, along with the server's other tools that make changes to your AWS account.”
- Acknowledgement: Asish Agarwalla (coordinated vulnerability disclosure).

## 2. 왜 발생했나 — 템플릿에 값을 그대로 적은 구조

`deploy_webapp`은 배포 요청 값을 Jinja2 템플릿(`backend.j2`, `frontend.j2`, `fullstack.j2`)과 `samconfig.toml`에 렌더해 SAM/CloudFormation 템플릿을 만듭니다. 패치 PR `#5320` 요약에 따르면, 패치 전에는 값이 검증·인용 없이 그대로 들어갔습니다.

| 단계 | 내용 |
| --- | --- |
| ① 요청 값을 그대로 렌더 | `deploy_webapp`이 `stage`, `built_artifacts_path`, `startup_script`, `runtime`, 환경변수 값, `region`, `stack_name` 등을 템플릿에 그대로 기입 |
| ② Jinja2 오토이스케이프가 `.j2`에 무효 | 렌더러가 `select_autoescape(['html', 'xml'])`를 썼지만 `.j2` 템플릿에는 적용되지 않음 (PR #5320 원문: “which doesn't apply to `.j2` templates”) |
| ③ 줄바꿈이 YAML 구조를 바꿈 | 값 안의 줄바꿈·따옴표·콜론이 YAML 구조를 바꿔, 예를 들어 `StageName:` 아래에 새 리소스 블록(IAM 역할 등)을 끼워 넣을 수 있음. `samconfig.toml`의 `stack_name = "…"` 문자열도 같은 방식으로 깨질 수 있음 |
| ④ 내 권한으로 배포 | 템플릿은 SAM이 사용자 자격증명과 `CAPABILITY_IAM`으로 배포 — 요청 값에 섞인 리소스가 그대로 생성됨 |

### 0.2.5에서 바뀐 것 (PR #5320, 2026-12-16 머지)

- `models.py`: `runtime`, `stage`, `framework`, `region`, 환경변수 이름, frontend 필드(`index_document`, `error_document`, `custom_domain`, `certificate_arn`)에 **allowlist 패턴** 적용. `built_artifacts_path`, `startup_script`, `entry_point`는 **제어 문자 거부**. 템플릿이 이미 설정하는 환경변수 이름(`PORT`, `AWS_LAMBDA_EXEC_WRAPPER`, DB 구성 시 `TABLE_NAME`)은 거부.
- `backend.j2`, `fullstack.j2`: `CodeUri`, `Handler`, 환경변수 값을 **`| tojson`**으로 렌더.
- `renderer.py`: `.j2`에 적용되지 않던 `select_autoescape(['html','xml'])`를 제거하고, **비출력(non-printable) 문자를 포함한 값을 거부하는 `finalize` 훅**으로 교체.
- `deploy_service.py`: `samconfig.toml` 값을 **JSON 문자열(= TOML 기본 문자열)**로 인용.
- 테스트: `tests/test_template_rendering.py` 추가 (PR 본문: 전체 519 passed).

## 3. 누가 영향 받나 — 발동 조건과 예외

| 구분 | 영향 받음 | 해당 없음 · 주의 |
| --- | --- | --- |
| **실행 옵션** | `--allow-write`를 켜고 실행 | **기본값(read-only)으로 실행** → 웹 앱 배포 도구 등 계정 변경 도구 전체 비활성 |
| **버전** | `awslabs.aws-serverless-mcp-server < 0.2.5` | `0.2.5` 이상 (패치됨) |
| **배포 방식** | 로컬 서버 · 사용자 본인 AWS 자격증명 | **호스팅·원격 모드는 없음** (GHSA: “has no hosted or remote mode”) |
| **설치 안내** | AWS 공식 README의 설치 예시 `args`에 `--allow-write`와 `--allow-sensitive-data-access`가 들어 있음 | README 안내대로 붙였다면 노출 조건을 이미 만족 |
| **발동 조건** | 에이전트가 공격자가 통제하는 외부 콘텐츠(PR·이슈·문서·저장소)를 처리하고 `deploy_webapp`을 호출 | CVSS 4.0 `UI:A` (사용자 상호작용 능동) · `AV:L` (로컬) · `PR:N` |
| **같은 권한의 다른 도구** | `deploy_webapp` 외에 `sam_deploy`, `configure_domain`, `update_frontend`, `sam_init`, `sam_build` 등도 `--allow-write`에서 활성 | 완화책은 `--allow-write` 제거(도구 전체 비활성) |

- `--allow-write`를 켜면 서버가 계정을 바꾸는 도구 전체를 엽니다: `sam_init`, `sam_build`, `sam_local_invoke`, `sam_deploy`, `deploy_webapp`, `configure_domain`, `update_frontend`, `esm_guidance`, `esm_optimize`, `esm_kafka_troubleshoot` (README 기준).
- 서버 README의 보안 안내도 “Read-Only Mode by Default … Only explicitly enable write access when necessary”, “Disable auto-approve”, “Use separate roles for read-only and write operations”를 권고합니다. 설치 예시와 보안 권고가 서로 다른 방향이라는 점을 함께 봐야 합니다.

## 4. 업그레이드 함정과 영향 범위

- **업그레이드는 새 배포부터 막습니다.** 이미 배포된 CloudFormation 스택, 그 안에 만들어진 IAM 역할·CloudFront Function은 자동으로 바뀌지 않습니다 (GHSA·AWS Bulletin Patches: “Upgrading does not change resources that were already deployed”).
- AWS 권고: `deploy_webapp`으로 만든 **CloudFormation 스택에서 예상치 못한 리소스, 특히 IAM 역할을 검토**하십시오.
- 영향 가능 리소스: 사용자 AWS 계정의 리소스(예: IAM 역할), 배포된 웹사이트를 서빙하는 CloudFront Function.
- 임시 완화: 업그레이드 전까지 `--allow-write` 없이 실행. 이 경우 웹 앱 배포 도구와 계정 변경 도구 전체가 비활성화됩니다.

### 기존 스택·함수 확인 명령 (읽기 전용)

```bash
# 1) 스택 목록 (배포 완료 상태)
aws cloudformation list-stacks \
  --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE

# 2) 특정 스택의 리소스 유형·논리 ID 확인 — AWS::IAM::Role, AWS::CloudFront::Function 등
aws cloudformation list-stack-resources \
  --stack-name <stack> --output table

# 3) CloudFront Function 목록
aws cloudfront list-functions

# 4) (선택) 최근 CloudTrail 이벤트에서 비정상 배포·IAM 변경 확인
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=EventName,AttributeValue=CreateRole \
  --max-results 20
```

- 스택 이름·리전은 배포 기록과 CloudTrail에서 확인합니다. `deploy_webapp`이 만든 스택은 `project_name`을 스택 이름으로 사용합니다.
- 예상하지 못한 IAM 역할(특히 `AdministratorAccess` 같은 넓은 정책), 낯선 Lambda·CloudFront Function이 보이면 접근 키 회전과 리소스 정리를 먼저 하십시오.

## 5. 3분 점검과 조치

| 순서 | 할 일 | 확인 명령·경로 |
| --- | --- | --- |
| ① MCP 설정 확인 | 내 MCP 설정에 `aws-serverless-mcp-server`가 있고 `--allow-write`가 붙었는지 확인 | `~/.cursor/mcp.json`, `.vscode/mcp.json`, `~/.kiro/settings/mcp.json`, `~/.aws/amazonq/mcp.json`, `claude_desktop_config.json`, `.mcp.json` 등 |
| ② 업그레이드 또는 옵션 제거 | `0.2.5` 이상으로 올리거나, 당분간 `args`에서 `--allow-write` 제거 | `pip install -U awslabs.aws-serverless-mcp-server>=0.2.5` · `uvx awslabs.aws-serverless-mcp-server@0.2.5 --help` |
| ③ 기존 배포 스택 점검 | `deploy_webapp`으로 만든 CloudFormation 스택의 IAM 역할·CloudFront Function 확인 | 위 4장 AWS CLI 명령 |
| ④ 자격증명 범위 줄이기 | MCP 서버용 전용 IAM 역할(최소 권한), 읽기·쓰기 역할 분리, 가능하면 쓰기 작업은 별도 계정·프로필 | README “Role scoping recommendations” |
| ⑤ 자동 승인 끄기 | MCP 클라이언트의 `autoApprove`를 비워 도구 호출마다 사용자 확인 | 설정 파일의 `autoApprove` 배열 |
| ⑥ 감사 기록 | CloudTrail로 서버가 만든 API 호출·리소스 태그 확인 | CloudTrail 이벤트 이력 |

```bash
# MCP 설정에서 서버·옵션 찾기
grep -rn "aws-serverless-mcp-server" ~/.cursor ~/.kiro ~/.aws/amazonq .vscode 2>/dev/null
grep -rn -- "--allow-write" ~/.cursor ~/.kiro ~/.aws/amazonq .vscode 2>/dev/null

# 설치 버전 확인 (uv 캐시·pip)
ls ~/.cache/uv 2>/dev/null | head
python3 -m pip show awslabs.aws-serverless-mcp-server 2>/dev/null | grep -E "^(Name|Version):"
```

## 6. 점검 스크립트 — `check_aws_mcp_config.sh`

로컬 MCP 설정 파일과 pip/uvx 캐시·의존성 잠금 파일을 **읽기만 해서** 노출 조건을 점검합니다. 아무것도 실행·수정·전송하지 않고 AWS API도 호출하지 않습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/99_aws_serverless_mcp_template_injection_dec2026/check_aws_mcp_config.sh
bash check_aws_mcp_config.sh --self-test
bash check_aws_mcp_config.sh
bash check_aws_mcp_config.sh --dir ./my-project --dir ~/.cursor --cache ~/.cache/uv --json
```

- 종료 코드: `0` WARN 없음(INFO만) · `1` WARN 발견 · `2` 사용법/실행 오류
- WARN 검사:
  - `mcp_allow_write` — MCP 설정에 `aws-serverless-mcp-server` + `--allow-write`
  - `mcp_auto_approve` — 같은 설정에 비어 있지 않은 `autoApprove`
  - `config_version_below` — 설정 `args`에 박힌 버전이 `< 0.2.5`
  - `installed_below_patched` — pip/uvx 캐시의 `dist-info` 버전이 `< 0.2.5`
  - `pin_below_patched` — `requirements*.txt`·`pyproject.toml`·`uv.lock` 등의 핀 버전이 `< 0.2.5`
- INFO: `mcp_read_only`, `config_version_ok`, `uses_latest_tag`, `installed_patched`, `scan.files`
- 옵션: `--dir PATH`(반복) · `--cache PATH`(반복) · `--home PATH` · `--json` · `--quiet` · `--self-test`
- 자체 시험: `--self-test` **39/39** 통과 (버전 비교·설정 이름 판별·dist-info 버전 추출·노출/안전 홈 종단 검사·JSON/텍스트 출력·종료 코드)

## 7. 확인된 사실과 확인되지 않은 것

**확인 (2026-12-24 KST 직접 열람)**
- GitHub Advisory `GHSA-55vw-9v3p-3p7g` (2026-12-21): `awslabs.aws-serverless-mcp-server (pip)` 영향 `< 0.2.5`, 패치 `0.2.5`, CVSS 4.0 **8.4 High**, CWE-94·CWE-1336. Summary·Impact·Patches·Workarounds 원문 확인.
- AWS Security Bulletin `2026-237-AWS` (2026-12-21 11:30 AM PST, Important): 같은 내용, “affects servers started with the `--allow-write` option, which the README's recommended configuration enables”.
- NVD `CVE-2026-155803` (2026-12-21 게시, Awaiting Enrichment): CVSS 4.0 8.4 · CVSS 3.1 7.8 (CNA AMZN), CWE-94·CWE-1336, NVD 자체 평가는 아직 없음.
- CVE.org: CNA Amazon, 2026-12-21 게시, CISA-ADP SSVC(2026-12-22) `Exploitation none` · `Automatable no` · `Technical Impact total`.
- PyPI: `0.2.5` 2026-12-21 09:35 UTC 배포 (0.2.4는 2026-11-30).
- `awslabs/mcp` PR `#5320`: 2026-12-15 생성 → 2026-12-16 머지, 커밋 `9ea99636`. `deploy_webapp`이 `backend.j2`/`frontend.j2`/`fullstack.j2`와 `samconfig.toml`에 값을 렌더하며, 패치 전에는 값이 그대로 들어갔고 줄바꿈이 템플릿 구조를 바꿀 수 있었음.
- `awslabs/mcp` README(2026-12-24 확인): 설치 예시 JSON `args`에 `"awslabs.aws-serverless-mcp-server@latest"`, `"--allow-write"`, `"--allow-sensitive-data-access"`. `deploy_webapp`은 `--allow-write`에서 활성.
- CISA KEV 카탈로그 2026.12.23(1,867건): `CVE-2026-155803` 미등재.
- 제3자 공개 분석: `GangGreenTemperTatum/vulnerability-spoiler-alert#54` (2026-12-16)가 패치 커밋을 분석해 YAML 주입 예시 페이로드(예: `stage`에 줄바꿈과 IAM 역할 블록)를 게시. **AWS가 배포한 공식 PoC가 아니며, 실제 악용은 확인되지 않음.**

**미확인**
- 야생 악용 사례·공격 캠페인, 피해 조직.
- AWS가 배포한 공식 PoC·익스플로잇 도구.
- 실제 공격에 쓰인 정확한 필드·페이로드 (AWS·GHSA 미공개, PR #5320 설명과 제3자 분석만 존재).
- CISA KEV 등재 (2026-12-24 기준 미등재).
- 공급망 파생 코드·포크의 패치 현황.

## 8. 출처 (2026-12-24 KST 직접 열람)

- GitHub Advisory `GHSA-55vw-9v3p-3p7g` — `https://github.com/awslabs/mcp/security/advisories/GHSA-55vw-9v3p-3p7g` (2026-12-21 게시)
- AWS Security Bulletin `2026-237-AWS` — `https://aws.amazon.com/security/security-bulletins/2026-237-aws/` (Publication Date 12/21/2026 11:30 AM PST, Content Type Important)
- NVD `CVE-2026-155803` — `https://nvd.nist.gov/vuln/detail/CVE-2026-155803` (게시 2026-12-21, 최종 수정 2026-12-22)
- CVE.org `CVE-2026-155803` — `https://www.cve.org/CVERecord?id=CVE-2026-155803` (CNA Amazon, 2026-12-21)
- Red Hat Bugzilla `#2604498` — `https://bugzilla.redhat.com/show_bug.cgi?id=2604498` (2026-12-21 등록)
- PyPI `awslabs.aws-serverless-mcp-server 0.2.5` — `https://pypi.org/project/awslabs.aws-serverless-mcp-server/0.2.5/`
- `awslabs/mcp` PR `#5320` — `https://github.com/awslabs/mcp/pull/5320` · README — `https://github.com/awslabs/mcp/blob/main/src/aws-serverless-mcp-server/README.md`
- CISA KEV 카탈로그 — `https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json` (2026.12.23)
- 제3자 분석 이슈 — `https://github.com/GangGreenTemperTatum/vulnerability-spoiler-alert/issues/54` (2026-12-16, 자동 생성)

## 9. 저작권 및 주의

- 스크린샷은 공개 권고·문서 페이지를 요약·인용 목적으로 캡처한 것이며 저작권은 각 발행처에 있습니다.
- 2026-12-24 기준 공개 자료로 정리했습니다. 이후 벤더 공지·수치가 바뀔 수 있습니다.
- 패치 적용·계정 권한·리소스 정리 판단은 소속 조직의 보안 정책과 승인 절차를 따르세요.

## 10. 카드뉴스 자산 (99편)

- 슬라이드 7장 (1080×1350): `slides/slide_01_cover.mp4`(6.5초 켄번즈 무음) · `slide_02_root_cause.png` · `slide_03_attack_flow.mp4`(12초 코드 애니메이션 무음) · `slide_04_conditions.png` · `slide_05_upgrade_trap.png` · `slide_06_check_fix.png` · `slide_07_follow_dm.png`
- Threads 커버 `slides/threads_cover.png` · `caption.txt`(인스타 캡션) · `threads.txt`(Threads 3타래 원고 + 라이브 링크)
- DM 키워드: `AWSMCP`
