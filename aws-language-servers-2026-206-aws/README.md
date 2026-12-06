# Amazon Q Developer · Language Servers for AWS 5건 보안 권고 (`2026-206-AWS`)

[English](README_en.md) | 한국어

확인 기준일: **2026-12-06 (KST)**  
DM 키워드: `AWSLSP`

2026년 12월 1일(PST, 한국시간 12월 2일 오전 5시), AWS가 IDE AI 코딩 에이전트 **Amazon Q Developer**의 핵심 백엔드 런타임인 **Language Servers for AWS**(`@aws/lsp-codewhisperer`)에서 발견된 5건의 취약점(`CVE-2026-137931` ~ `CVE-2026-137935`)을 보안 권고 `2026-206-AWS`로 일괄 공개했습니다. VS Code, JetBrains, Eclipse, Visual Studio용 Amazon Q Developer 플러그인이 이 런타임을 공유합니다.

---

## 쉽게 이해하기 (일상 비유)

회사 보안실 경비원에게 **"이 프로젝트 작업실 안에서만, 사전에 승인한 도구만 실행하라"**는 지침을 줬다고 가정해 봅시다.

1. **MCP 승인 우회 (`CVE-2026-137931` · `137932`)**: 출입증 검사 시 *"도구 설정 지문 **AND** 작업실 위치"* 둘 다 일치해야 통과시켜야 하는데, 코드가 **둘 중 하나(`OR`)**만 맞아도 통과시켰거나, 실행 시 합쳐지는 **환경변수·헤더 일부를 지문 계산에서 누락**했습니다.
2. **코드 리뷰 명령 주입 (`CVE-2026-137933`)**: 서류 파일 이름에 특수문자(셸 명령)를 섞어두자, 경비원이 결재(승인 팝업)도 없이 파일 이름을 그대로 터미널 명령줄에 붙여 실행해 버렸습니다.
3. **심볼릭 링크 경계 탈출 (`CVE-2026-137934` · `137935`)**: 작업실 안에 외부 기밀 보관함(`~/.aws`, `~/.kube`)으로 이어지는 **비밀 쪽문(심볼릭 링크)**을 숨겨뒀는데, 경비원이 쪽문 너머 실제 도착지(`realpath`)를 확인하지 않거나, 아직 파일이 없는 빈 자리(dangling symlink)를 작업실 내부로 오인해 승인 없이 읽거나 새 파일을 만들어 버렸습니다.

---

## 5건 취약점 한눈에 보기

> 아래 표는 AWS Security Bulletin `2026-206-AWS`, GitHub Security Advisories(`Amazon-Q-Developer/language-servers`), NIST NVD 2.0 API 3개 1차 소스를 교차 검증해 정리했습니다. (CVSS v3.1과 v4.0 점수가 달라 둘 다 병기합니다.)

| CVE / GHSA | CWE | 유형 | CVSS 3.1 / 4.0 | 영향 버전 (LSP / npm `@aws/lsp-codewhisperer`) | 패치 버전 | 핵심 조건 및 예외 환경 |
| --- | --- | --- | --- | --- | --- | --- |
| **CVE-2026-137931**<br>`GHSA-g7wj-xm2j-mhq3` | CWE-1023 | MCP 승인 지문 환경변수·헤더 누락<br>*(CVE-2026-12957 불완전 패치)* | 7.8 / 7.3<br>(High) | `>= 1.65.0, < 1.78.0`<br>`>= 0.0.113, < 0.0.127` | `1.78.0`<br>`0.0.127` | Registry mode 활성 + 기존 승인된 npm/PyPI MCP 서버 필요. **직접 실행 명령·인자 지정 또는 컨테이너 이미지 지정 MCP는 미영향** |
| **CVE-2026-137932**<br>`GHSA-jx5v-92wj-37jp` | CWE-480<br>CWE-863 | MCP 승인 매칭 `OR` 로직 오류<br>*(CVE-2026-12957 불완전 패치)* | 7.8 / 7.3<br>(High) | `>= 1.65.0, < 1.71.0`<br>`>= 0.0.113, < 0.0.120` | `1.71.0`<br>`0.0.120` | 동일 이름 MCP 기존 승인 필요(같은 워크스페이스 내 설정 변조 또는 상대 경로 명령을 타 워크스페이스로 복사) |
| **CVE-2026-137933**<br>`GHSA-x53h-xqf8-8m93` | CWE-78 | 코드 리뷰 도구 OS 명령 주입 | 7.8 / **8.5**<br>(High) | `< 1.81.0`<br>`>= 0.0.65, < 0.0.130` | `1.81.0`<br>`0.0.130` | **승인 팝업 없음 · 사용자가 코드 리뷰를 요청하지 않아도 발동 가능**. **VS Code·JetBrains만 영향**(Eclipse·Visual Studio는 해당 도구 미등록으로 미영향) |
| **CVE-2026-137934**<br>`GHSA-j73h-965f-wh4f` | CWE-59 | 셸 명령 도구 심볼릭 링크 읽기 우회 | 5.5 / 6.7<br>(Medium) | `< 1.81.0`<br>`>= 0.0.33, < 0.0.130` | `1.81.0`<br>`0.0.130` | read-only 분류 명령만 승인 없이 통과. 수정·삭제·네트워크 명령은 승인 필요. 읽은 내용은 채팅 반환(외부 유출엔 추가 단계 필요) |
| **CVE-2026-137935**<br>`GHSA-m5cv-9xgc-5v4v` | CWE-61 | 미존재 대상(dangling) 심볼릭 링크 파일 생성 우회<br>*(CVE-2026-12958 불완전 패치)* | 7.8 / **8.5**<br>(High) | `>= 1.69.0, < 1.74.0`<br>`>= 0.0.117, < 0.0.123` | `1.74.0`<br>`0.0.123` | 대상 파일이 아직 존재하지 않고 상위 디렉터리가 쓰기 가능해야 함. **기존 파일 조용한 덮어쓰기는 미입증** |

> **이전 버전 추가 주의**: `Language Servers for AWS < 1.65.0`은 원조 `CVE-2026-12957`, `< 1.69.0`은 원조 `CVE-2026-12958`(`2026-047-AWS`, 2026-06-23 공개)에도 함께 영향받습니다.

---

## 실무 점검 포인트 (PoC · 클라우드 영향 · 숨은 함정)

### 1. PoC 공개 및 악용 현황 (2026-12-06 기준)
- **공개 무기화 PoC / 야생 악용**: 보고 없음.
- **CISA KEV 등재 여부**: 미등재.
- **공식 우회 조치(Workaround)**: **없음** (AWS 공식 권고 및 5개 GHSA 모두 "No workarounds are available" 명시).

### 2. AWS · EKS 등 클라우드 인프라 영향
- **클라우드 컨트롤 플레인 자체 결함 아님**: Amazon EKS, EC2, IAM 등 AWS 관리형 서버 측 서비스의 취약점이 아닙니다.
- **개발자·운영자 워크스테이션 경유 2차 피해가 핵심**: 취약한 에이전트 명령은 **로컬 OS 사용자 권한**으로 실행됩니다. 따라서 개발자 PC에 남아 있는 아래 자산이 그대로 반경에 노출됩니다.
  - `~/.aws/credentials`, `~/.aws/sso/cache/` (AWS 장기 키·SSO 세션)
  - `~/.kube/config` (EKS 클러스터 접근 토큰·인증서)
  - `~/.ssh/`, `~/.gitconfig`, Terraform `*.tfvars` / `terraform.tfstate`
- 외부 오픈소스 저장소나 신뢰하지 않은 PR 브랜치를 VS Code·JetBrains에서 열어 Amazon Q 에이전트 채팅을 쓰는 순간 발동 조건이 갖춰집니다.

### 3. 실무에서 가장 놓치기 쉬운 함정
- AWS 권고 본문에 명시돼 있듯 **Amazon Q Developer IDE 플러그인 버전만 봐서는 실제 구동 중인 Language Servers 런타임 버전을 알 수 없습니다.**
- 정상 환경은 IDE 시작 시 최신 호환 런타임을 자동 다운로드하지만, **폐쇄망·기업 프록시·런타임 버전 고정(pinning)·fallback 런타임·오프라인 DevContainer/VDI** 환경은 자동 업데이트가 실패해 취약 버전이 계속 남아 있을 수 있습니다.

---

## 즉시 점검 및 대응 방법

### 1. 읽기 전용 점검 스크립트 실행
아래 스크립트는 로컬 파일이나 설정을 변경하지 않고(읽기 전용), 설치된 `@aws/lsp-codewhisperer` / Language Servers 캐시 버전, 워크스페이스 MCP 설정, 외부/dangling 심볼릭 링크를 점검합니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-language-servers-2026-206-aws/check_aws_lsp_exposure.sh
bash check_aws_lsp_exposure.sh --dir /path/to/workspace
# CSV 출력
bash check_aws_lsp_exposure.sh --dir /path/to/workspace --csv
```

### 2. 패치 및 검증 절차
1. **IDE 플러그인 최신화**: VS Code, JetBrains, Eclipse, Visual Studio의 Amazon Q Developer 플러그인을 최신 버전으로 업데이트합니다.
2. **IDE 완전 재시작(네트워크 연결 상태)**: Language Servers for AWS **`1.81.0` 이상** (npm 직접 의존 시 `@aws/lsp-codewhisperer >= 0.0.130`)이 내려받아져 로드되도록 IDE를 완전히 종료 후 재시작합니다.
3. **프록시/폐쇄망 확인**: 자동 다운로드가 막혀 있다면 `aws-language-servers.amazonaws.com` 허용 여부 또는 사내 미러·포크 저장소의 `v1.81.0+` 반영 여부를 확인합니다.
4. **신뢰 경계 점검**: 외부 저장소를 열기 전에 워크스페이스 내 `.amazonq/mcp.json`과 외부 대상 심볼릭 링크(`find . -type l`)를 확인합니다.

---

## 참고 자료 (교차 검증 소스)

- AWS Security Bulletin `2026-206-AWS`: https://aws.amazon.com/security/security-bulletins/2026-206-aws/
- GitHub Security Advisories (`Amazon-Q-Developer/language-servers`):
  - `CVE-2026-137931`: https://github.com/Amazon-Q-Developer/language-servers/security/advisories/GHSA-g7wj-xm2j-mhq3
  - `CVE-2026-137932`: https://github.com/Amazon-Q-Developer/language-servers/security/advisories/GHSA-jx5v-92wj-37jp
  - `CVE-2026-137933`: https://github.com/Amazon-Q-Developer/language-servers/security/advisories/GHSA-x53h-xqf8-8m93
  - `CVE-2026-137934`: https://github.com/Amazon-Q-Developer/language-servers/security/advisories/GHSA-j73h-965f-wh4f
  - `CVE-2026-137935`: https://github.com/Amazon-Q-Developer/language-servers/security/advisories/GHSA-m5cv-9xgc-5v4v
- Fixed Release (`v1.81.0`): https://github.com/Amazon-Q-Developer/language-servers/releases/tag/v1.81.0
- NIST NVD: `CVE-2026-137931` ~ `CVE-2026-137935`
