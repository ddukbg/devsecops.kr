# n8n 2026-12-23 보안 업데이트 — 노드 3개(Code·Onfleet·Edit Image)로 호스트 코드 실행 (2026-12-24 기준)

[한국어](README.md) | [English](README_en.md)

**n8n**은 셀프 호스팅·클라우드로 쓰는 오픈소스 워크플로 자동화 도구입니다. n8n이 **2026-12-23 격주 보안 업데이트**로 공개한 권고는 **7건(High 5 · Moderate 2)** 이고, 그중 **3건은 워크플로를 만들 수 있는 멤버가 노드 하나로 n8n 서버(호스트) 권한의 코드를 실행**하는 경로입니다.

> 한 줄 요약: **`Execute Command` 노드를 꺼 둬도, `Code`·`Onfleet`·`Edit Image` 노드로 같은 서버 권한에 닿습니다.** 세 건 모두 CVSS 4.0 **8.7 High** 이고 무인증이 아니라 **워크플로 생성·실행 권한이 있는 멤버(PR:L)** 기준입니다. 패치는 **v1 1.123.112 · v2 2.50.19 · v3 stable 3.7.5 · v3 beta 3.8.1**, n8n Cloud는 자동 패치입니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| **출처** | n8n GitHub Security Advisories **7건** (2026-12-23, `CharlieKolb` 게시) · n8n Community **“Security update — 23 December 2026”** (n8n Team, Matthew_von_Zweigber) |
| **패키지** | `n8n` (npm, 1.x·2.x만 배포) · `n8nio/n8n` (Docker, 1.x·2.x·3.x) |
| **패치 버전** | **v1 `1.123.112`** · **v2 `2.50.19`** · **v3 stable `3.7.5`** · **v3 beta `3.8.1`** (2026-12-23 릴리스) |
| **핵심 3건 (High · 8.7)** | `GHSA-2mww-g3mx-q2gq` Code 노드 · `GHSA-74cg-w924-5fhq` Onfleet 노드 · `GHSA-grmv-q83v-hvpr` Edit Image 노드 |
| **나머지 4건** | High: `GHSA-35pc-7m6h-6c56`(7.1, Binary Data in Expressions) · `GHSA-p92p-r46p-g8gw`(7.5, 커뮤니티 패키지) / Moderate: `GHSA-w8hp-vwfm-fppx`(5.8, MySQL 노드) · `GHSA-73vr-6rfj-jg48`(6.0, External Secrets) |
| **CVE** | 7건 모두 **CVE 번호 없음** (각 권고 “No known CVE”, No CWEs) |
| **발동 조건** | 워크플로를 **만들고 실행할 수 있는 멤버** 권한(PR:L) · `AV:N/AC:L/AT:N/UI:N` · **무인증 아님** |
| **배포 방식** | **n8n Cloud는 자동 패치(조치 없음)** · 셀프 호스팅(Docker·npm)은 위 고정 버전 미만이면 직접 업그레이드 |
| **임시 완화** | `NODES_EXCLUDE`에 `n8n-nodes-base.code` · `n8n-nodes-base.onfleet` · `n8n-nodes-base.notion` · `n8n-nodes-base.editImage` 추가 + 업그레이드 전까지 비신뢰 사용자의 워크플로 생성·편집 권한 회수 |
| **주의** | `NODES_EXCLUDE`는 기본 차단 목록(`executeCommand`·`localFileTrigger`)을 **대체**함 · 임시 완화이지 근본 해결이 아님 |
| **악용·PoC·KEV** | 2026-12-24 기준 야생 악용 사례·공개 PoC 확인 안 됨(GitHub 저장소 검색 0건) · CISA KEV(2026.12.23, 1,867건) **미등재** |
| **점검 스크립트** | 읽기 전용 `check_n8n_exposure.sh` (`--self-test` **57/57**, `--json`, `--dir`, 종료 코드 0/1/2) |
| **1차 출처** | `https://github.com/n8n-io/n8n/security/advisories` · `https://community.n8n.io/t/security-update-23-december-2026/339735` · `https://docs.n8n.io/hosting/securing/blocking-nodes/` |

## 1. 무슨 일이 있었나 — 7건 전체 요약

n8n은 격주로 보안 업데이트를 냅니다. 2026-12-23 공지에는 지난 공지 이후 게시된 권고 7건이 실렸고, 같은 날 GitHub Advisory 7건이 게시됐습니다(GitHub 저장소 Advisories 목록에서 12-23 게시 7건 확인).

| # | GHSA | 심각도 | CVSS 4.0 | 요지 | 영향 버전 (Docker / npm) |
| --- | --- | --- | --- | --- | --- |
| 1 | `GHSA-2mww-g3mx-q2gq` | High | **8.7** | **Code 노드** HTTP 요청 헬퍼가 `agent` 옵션을 제한 없이 HTTP/TLS 에이전트로 전달 → 호출자가 지정한 경로의 네이티브 라이브러리 로드 → **n8n 프로세스 권한으로 호스트 코드 실행** | Docker `< 1.123.112 · < 2.50.19 · < 3.7.5 · < 3.8.1` / npm `< 1.123.112 · < 2.50.19` |
| 2 | `GHSA-74cg-w924-5fhq` | High | **8.7** | **Onfleet 노드**가 `Resource` 파라미터 값을 목록과 대조하지 않음 → 실행 중인 워크플로의 내부 객체를 데이터로 반환 → **인스턴스 암호화 키 읽기 + 호스트 코드 실행** (`Execute Command` 노드를 꺼 둔 인스턴스에서도) | Docker 4개 브랜치 모두 / npm `< 1.123.112 · < 2.50.19` |
| 3 | `GHSA-grmv-q83v-hvpr` | High | **8.7** | **Edit Image 노드(노드 v1·v1.1)** 가 색상·합성 연산자 파라미터를 검증 없이 GraphicsMagick에 전달 → `@`로 시작하는 값이 옵션 파일로 해석 → **파일 읽기·쓰기 + 호스트 코드 실행** | Docker·npm 모두 `< 1.123.112 · < 2.50.19` (**3.x 없음**) |
| 4 | `GHSA-35pc-7m6h-6c56` | High | **7.1** | **Binary Data in Expressions** — 표현식·Merge(SQL Query)가 작은 바이너리 값을 읽을 때 공유 메모리 버퍼 **전체**가 샌드박스로 복사 → 인스턴스 암호화 키·복호화된 자격증명·다른 사용자 세션 데이터 노출, 그 키로 **owner 로그인 가능** | Docker 4개 브랜치 모두 / npm `< 1.123.112 · < 2.50.19` |
| 5 | `GHSA-p92p-r46p-g8gw` | High | **7.5** | **커뮤니티 패키지 비활성화 우회** — `N8N_COMMUNITY_PACKAGES_ENABLED=false`가 설치·업데이트·기동 시 로드에 적용되지 않음. owner/admin 세션이 패키지를 설치해 코드 실행 (1.x·2.x 기본값인 무검증 패키지 설치 허용 필요) | Docker 4개 브랜치 모두 / npm `< 1.123.112 · < 2.50.19` |
| 6 | `GHSA-w8hp-vwfm-fppx` | Moderate | **5.8** | **MySQL 노드 SQL 인젝션** — 값 인용에 백슬래시 이스케이프를 씀. MySQL·MariaDB 서버 `sql_mode`에 `NO_BACKSLASH_ESCAPES`가 켜져 있으면 Query Parameters(Execute Query) 값으로 SQL 인젝션 | Docker 4개 브랜치 모두 / npm `< 1.123.112 · < 2.50.19` |
| 7 | `GHSA-73vr-6rfj-jg48` | Moderate | **6.0** | **External Secrets 프로젝트 제한 미적용** — 자격증명 테스트·OAuth 연결 경로에서 프로젝트 제한을 무시 → 프로젝트에 공유되지 않은 시크릿 값을 읽을 수 있음 (프로젝트 제한된 external secrets provider가 1개 이상 있을 때) | Docker `< 2.50.19 · < 3.7.5 · < 3.8.1` / npm `< 2.50.19` (**v1 없음**) |

### 핵심 3건 원문 인용 (GHSA 2026-12-23)

- **GHSA-2mww-g3mx-q2gq (Code 노드)**: “The HTTP request helpers available to the Code node passed the agent options of a request to the underlying HTTP and TLS agents without restriction. Some of these options made the n8n process load a native library from a file path chosen by the caller. A member who could create and run workflows could use this to execute code on the n8n host with the privileges of the n8n process.”
  - CVSS 4.0 **8.7 High** `CVSS:4.0/AV:N/AC:L/AT:N/PR:L/UI:N/VC:H/VI:H/VA:H/SC:N/SI:N/SA:N`
  - Workaround: **`NODES_EXCLUDE`에 `n8n-nodes-base.code`** · 인스턴스 접근을 완전 신뢰 사용자로 제한 · 워크플로 생성·편집 권한 회수
- **GHSA-74cg-w924-5fhq (Onfleet 노드)**: “The Onfleet node did not check that the value of its Resource parameter was one of the listed options. A member who could create and run workflows could set a value that made the node return internal objects of the running workflow as item data. Through these objects, the member could read the instance encryption key and execute code on the n8n host with the privileges of the n8n process, **including on instances where the Execute Command node was disabled**.”
  - CVSS 4.0 **8.7 High** (같은 벡터) · 제보 Haruna38
  - Workaround: **`NODES_EXCLUDE`에 `n8n-nodes-base.onfleet` 및 `n8n-nodes-base.notion`** (공식 권고에 notion까지 포함) · 권한 회수
- **GHSA-grmv-q83v-hvpr (Edit Image 노드)**: “In node versions 1 and 1.1, the Edit Image node passed its color and composite operator parameters to GraphicsMagick without validating them. GraphicsMagick read a value that starts with `@` as a file of additional command-line options. A member who could create and run workflows could point such a parameter at a file they had stored through n8n, and use it to read and write files on the n8n host and execute code with the privileges of the n8n process.”
  - CVSS 4.0 **8.7 High** (같은 벡터) · 제보 NumberOreo1, 0xNasu
  - Workaround: **`NODES_EXCLUDE`에 `n8n-nodes-base.editImage`** · 권한 회수
  - Patches 원문은 “fixed in n8n versions **1.123.112 and 2.50.19**” 이고 영향 버전 표에도 3.x가 없습니다(노드 v1·v1.1 한정).

### 나머지 4건 원문 요지

- **GHSA-35pc-7m6h-6c56** (High 7.1, `AV:N/AC:L/AT:N/PR:L/UI:N/VC:H/VI:N/VA:N`): “When an expression, or a Merge node query in Combine by SQL Query mode, read a small binary value, n8n copied the whole shared memory buffer behind that value into the sandbox … could hold data from other work of the n8n process, including the instance encryption key, decrypted credentials and session data of other users … use the encryption key to sign in as the instance owner.” · 제보 Masofgon · Workaround는 신뢰 사용자 제한·권한 회수 뿐(NODES_EXCLUDE 완화 없음)
- **GHSA-p92p-r46p-g8gw** (High 7.5, `AV:N/AC:L/AT:P/PR:H/UI:N/VC:H/VI:H/VA:H`): “n8n did not apply the `N8N_COMMUNITY_PACKAGES_ENABLED=false` setting to package installation, package updates or the loading of installed packages at startup … An attacker with an owner or admin session could install an npm package of their choice and run its code … Exploitation required the installation of unverified packages to be allowed (the default in n8n 1.x and 2.x).” · 제보 Agus Ramufhit · 완화: `N8N_UNVERIFIED_PACKAGES_ENABLED=false`, `N8N_COMMUNITY_PACKAGES_PREVENT_LOADING=true`, 불필요한 설치 패키지 제거
- **GHSA-w8hp-vwfm-fppx** (Moderate 5.8, `AV:N/AC:L/AT:P/PR:L/UI:N/VC:N/VI:N/VA:N/SC:H/SI:H/SA:H`): “The MySQL node wrote query values, including the Query Parameters of the Execute Query operation, into the SQL text with backslash escaping. When the MySQL server ran with `NO_BACKSLASH_ESCAPES` in its `sql_mode`, a quote in a value ended the string … Exploitation required the MySQL or MariaDB server to have `NO_BACKSLASH_ESCAPES` enabled.” · 완화: sql_mode에서 `NO_BACKSLASH_ESCAPES` 제거, MySQL 노드 워크플로의 외부 입력 점검, 웹훅 엔드포인트 제한
- **GHSA-73vr-6rfj-jg48** (Moderate 6.0, `AV:N/AC:L/AT:P/PR:L/UI:N/VC:H/VI:N/VA:N`): “n8n did not apply the project restrictions of external secrets providers on every path that resolves credential expressions … Exploitation required at least one external secrets provider to be limited to specific projects.” · 제보 nlgbao1340 · 완화: 자격증명 생성·편집 권한 회수, 모든 프로젝트 멤버가 읽어도 되는 provider만 연결

## 2. 왜 발생했나 — 공통 원인 “값을 검증하지 않고 그대로 넘김”

세 노드 모두 **노드가 받은 파라미터 값을 허용 목록·형식으로 확인하지 않고, 서버 내부의 옵션·외부 도구 인자로 그대로 넘긴다**는 같은 모양의 결함입니다. 그래서 일상 비유로는 이렇게 정리됩니다.

> 주방 칼(`Execute Command`)만 서랍에 잠가 뒀는데, 옆에 있던 믹서기(`Code`)·사진 액자(`Edit Image`)·배달 앱(`Onfleet`) 버튼도 전부 가스밸브로 이어져 있었던 셈입니다.

| 노드 | 검증 없이 넘어간 값 | 어디로 갔나 | 결과 |
| --- | --- | --- | --- |
| **Code** | HTTP 요청의 `agent` 옵션 | 하위 HTTP·TLS 에이전트 옵션 | 호출자가 지정한 파일 경로에서 네이티브 라이브러리 로드 → 코드 실행 |
| **Onfleet** | `Resource` 파라미터 값 | 노드 내부 로직(허용 목록 미검증) | 워크플로 내부 객체 반환 → 인스턴스 암호화 키 읽기·코드 실행 |
| **Edit Image** (v1·v1.1) | 색상·composite 연산자 파라미터 | GraphicsMagick 명령행 인자 | `@`로 시작하는 값을 옵션 파일로 해석 → 파일 읽기·쓰기·코드 실행 |

모두 워크플로를 **만들고 실행할 수 있는 멤버**(`PR:L`, Low privileges)가 출발점이고, `UI:N`(사용자 상호작용 없음), `AV:N`(네트워크)입니다. **인증 없이 누구나 치는 취약점은 아닙니다.** 다만 n8n을 팀 단위로 쓰면 일반 멤버가 워크플로를 작성할 수 있고, 업그레이드 전까지는 그 권한이 곧 서버 코드 실행 권한과 같아집니다.

## 3. 누가 영향 받나 — 발동 조건과 예외

| 구분 | 영향 받음 | 해당 없음 · 패치됨 |
| --- | --- | --- |
| **배포 방식** | 셀프 호스팅 Docker·npm | **n8n Cloud는 자동 패치** — “your instance is patched automatically, and no action is required” |
| **버전** | v1 `< 1.123.112` · v2 `< 2.50.19` · v3 `< 3.7.5` (3.8.x beta `< 3.8.1`) | `1.123.112` · `2.50.19` · `3.7.5` · `3.8.1` 이상 |
| **권한** | 워크플로 생성·수정·실행 권한 멤버 (`PR:L`) | 무인증 아님 · `UI:N` |
| **Execute Command** | 꺼 둬도 Onfleet·Code·Edit Image로 우회 가능 | 세 노드를 `NODES_EXCLUDE`로 차단하면 회피 |
| **Edit Image 노드** | 노드 v1·v1.1 한정, GHSA 영향 버전에 3.x 없음 | v1 `< 1.123.112` · v2 `< 2.50.19` (npm·Docker) |
| **커뮤니티 패키지(5번)** | owner·admin 세션 + 무검증 패키지 설치 허용(1.x·2.x 기본) | `N8N_COMMUNITY_PACKAGES_ENABLED=false`만으로는 불충분 → 패치·`N8N_UNVERIFIED_PACKAGES_ENABLED=false` |
| **MySQL(6번)** | MySQL·MariaDB에 `NO_BACKSLASH_ESCAPES`가 켜져 있을 때 | 기본 `sql_mode`에는 보통 없음 |
| **External Secrets(7번)** | 프로젝트 제한을 건 external secrets provider가 1개 이상 있을 때 | v1(npm)은 영향 버전에 없음 |

- 세 RCE(1~3번)는 Docker 기준 4개 브랜치(`<1.123.112 · <2.50.19 · <3.7.5 · <3.8.1`)가 모두 영향이고, npm `n8n` 패키지는 1.x·2.x만 배포됩니다(3.x는 Docker·GitHub 릴리스).
- n8n Cloud 사용자는 이 업데이트에 대해 별도 조치가 없습니다.

## 4. 패치 버전과 업그레이드

| 브랜치 | 패치 버전 | 배포 | 2026-12-23 릴리스(UTC) |
| --- | --- | --- | --- |
| v1 | **`1.123.112`** | npm · Docker | `n8n@1.123.112` 09:57Z · npm `rc` 태그 |
| v2 | **`2.50.19`** | npm · Docker | `n8n@2.50.19` 09:27Z · npm `latest` 태그 |
| v3 stable | **`3.7.5`** | Docker · GitHub | `n8n@3.7.5` 09:36Z (GitHub `stable` 릴리스가 `release/3.7.5`) |
| v3 beta | **`3.8.1`** | Docker · GitHub | `n8n@3.8.1` 09:24Z (prerelease) |

```bash
# Docker (예: v3 stable 라인)
docker pull n8nio/n8n:3.7.5
# 이미지 태그를 compose/Dockerfile에 고정해 뒀다면 태그를 교체한 뒤 재시작
docker compose up -d

# npm (v1·v2만 npm 배포)
npm install -g n8n@2.50.19     # v2 라인
npm install -g n8n@1.123.112   # v1 라인
```

- n8n Cloud는 자동 패치입니다. 셀프 호스팅이면서 위 고정 버전 **미만**이면 지금 올리세요.
- 업그레이드가 바로 안 되면 5장의 `NODES_EXCLUDE`와 권한 회수를 먼저 하세요. GHSA 원문은 완화책에 대해 “These workarounds do not fully remediate the risk and should only be used as short-term mitigation measures.” 라고 적고 있습니다.
- 이번 업데이트와 별개로 3.8.0부터 Git 노드는 기본 소프트 차단됩니다(워크플로가 쓰면 계속 동작). 필요하면 `N8N_OVERRIDE_SOFT_EXCLUDE`로 켭니다(n8n Docs).

## 5. 임시 완화 — `NODES_EXCLUDE`

```bash
# 예: 3건 RCE 관련 노드 4개를 차단 (기본 차단 목록 유지 포함)
NODES_EXCLUDE='["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]'
```

- GHSA별 권고: Code → `n8n-nodes-base.code` · Onfleet → `n8n-nodes-base.onfleet` **및** `n8n-nodes-base.notion` · Edit Image → `n8n-nodes-base.editImage`.
- **함정**: n8n Docs에 따르면 `NODES_EXCLUDE`의 **기본값은 `executeCommand`·`localFileTrigger` 차단**이고, 이 환경변수를 설정하면 **기본 목록을 대체**합니다. 3개 노드만 넣으면 기본 차단이 풀리므로 위처럼 함께 넣으세요.
- `NODES_EXCLUDE`는 n8n이 노드를 아예 로드하지 않게 하는 설정입니다. 임시 완화이므로 업그레이드 후에는 제거를 검토하세요.
- 업그레이드 전 공통 권고: ① 인스턴스 접근을 완전 신뢰 사용자로 제한 ② **비신뢰 사용자의 워크플로 생성·편집 권한 회수** ③ 필요 없는 노드는 차단.
- 4번(Binary Data)·5번(커뮤니티 패키지)은 `NODES_EXCLUDE` 계열 완화가 없습니다. 4번은 신뢰 사용자 제한·권한 회수, 5번은 `N8N_UNVERIFIED_PACKAGES_ENABLED=false`·`N8N_COMMUNITY_PACKAGES_PREVENT_LOADING=true`가 GHSA에 적힌 완화입니다.

## 6. 3분 점검

| 순서 | 할 일 | 확인 |
| --- | --- | --- |
| ① 대상 확인 | 셀프 호스팅 버전이 고정 미만인지 | `n8n --version` · `docker exec <n8n-container> n8n --version` · `docker compose exec n8n n8n --version` |
| ② 업그레이드 | Docker 태그 교체 또는 npm 버전 교체 후 재시작 | 위 4장 명령 |
| ③ 차단 노드 확인 | `NODES_EXCLUDE`에 code·onfleet·notion·editImage, 기본 차단 유지 | `docker compose exec n8n printenv NODES_EXCLUDE` |
| ④ 권한 정리 | 업그레이드 전까지 비신뢰 사용자는 워크플로 생성·편집 불가 | n8n 멤버·프로젝트 권한 화면 |
| ⑤ 접근 범위 정리 | 외부에 열린 n8n 에디터·관리 콘솔의 접근 경로와 멤버 목록 확인 | n8n 에디터·멤버·프로젝트 권한 화면 |

```bash
# compose 파일에서 n8n 이미지 태그와 NODES_EXCLUDE 찾기
grep -rnE 'n8nio/n8n' docker-compose*.yml compose*.yml 2>/dev/null
grep -rn 'NODES_EXCLUDE' docker-compose*.yml .env* 2>/dev/null
```

## 7. 점검 스크립트 — `check_n8n_exposure.sh`

로컬의 **docker-compose·Dockerfile·package.json·.env·YAML(k8s 등)** 파일과 프로세스 환경변수 `NODES_EXCLUDE`를 **읽기만 해서** n8n 버전과 차단 노드 설정을 확인합니다. Docker 데몬·외부 네트워크를 호출하지 않고 아무것도 실행·수정·전송하지 않습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/100_n8n_node_rce_dec2026/check_n8n_exposure.sh
bash check_n8n_exposure.sh --self-test        # 자체 점검 57건
bash check_n8n_exposure.sh --dir . --json     # 현재 디렉터리 재귀 스캔
```

| 구분 | 내용 |
| --- | --- |
| 찾는 위치 | `docker-compose*.yml/yaml`, `compose*.yml/yaml`, `Dockerfile*`, `package.json`, `.env*`, `*.yml/*.yaml` (`.git`·`node_modules` 등 제외, 최대 깊이 6) + 프로세스 환경변수 `NODES_EXCLUDE` |
| 버전 판정 | 이미지 태그 `n8nio/n8n:<x>` · `docker.n8n.io/n8nio/n8n:<x>` · `package.json` `"n8n": "…"` · `n8n@<x>`(npm 설치 줄) · `N8N_VERSION` → v1 `< 1.123.112` · v2 `< 2.50.19` · v3 `< 3.7.5`(3.8.x는 `< 3.8.1`) |
| 차단 판정 | `NODES_EXCLUDE` 없음 → WARN · `code`·`onfleet`·`notion`·`editImage` 중 빠진 노드 → WARN · 기본 차단(`executeCommand`·`localFileTrigger`)이 함께 없으면 WARN |
| 출력 | `[WARN]`/`[INFO]` 텍스트 또는 `--json` · `--quiet`는 INFO 숨김 · 종료 코드 0(WARN 없음)/1(WARN)/2(사용법 오류) |
| 한계 | 파일에 적힌 설정만 봅니다. 실행 중 컨테이너의 실제 버전·`NODES_EXCLUDE`·클라우드 콘솔 상태는 `n8n --version`·`printenv`로 직접 확인하세요. `latest` 등 롤링 태그는 INFO로 표시만 합니다. |

## 8. 확인 / 미확인

- **확인 (2026-12-24 KST 직접 조회)**: GHSA 7건 원문(제목·영향 버전·Patches·Workarounds·CVSS 4.0·CVE 없음·제보자) · GitHub Advisories 목록(12-23 게시 7건) · n8n Community “Security update — 23 December 2026”(v1 1.123.112 · v2 2.50.19 · beta 3.8.1 · stable 3.7.5 · Cloud 자동 패치) · GitHub release 태그 4개(12-23 09:24~09:57Z) · npm dist-tags(`latest` 2.50.19 · `rc` 1.123.112, npm `n8n`은 1.x·2.x만) · Docker Hub 태그 4개(HTTP 200) · n8n Docs `NODES_EXCLUDE` 기본값·대체 동작 · CISA KEV 2026.12.23(1,867건) 미등재(기존 n8n `CVE-2025-68613` 2026-03-11 등재분만 있음).
- **미확인**: 야생 악용 사례 · 공개 PoC(세 GHSA ID로 GitHub 저장소 검색 0건) · 실제 공격 페이로드/값(비공개) · CVE 번호(7건 모두 “No known CVE”, CISA SSVC 없음) · 국내 노출 인스턴스 규모.
- 이 문서는 공개 권고 기준으로 정리했습니다. 패치 적용과 운영 판단은 소속 조직의 보안 정책을 따르세요.

## 9. 출처

- GitHub Advisory (n8n-io/n8n, 2026-12-23)
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-2mww-g3mx-q2gq
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-74cg-w924-5fhq
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-grmv-q83v-hvpr
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-35pc-7m6h-6c56
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-p92p-r46p-g8gw
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-w8hp-vwfm-fppx
  - https://github.com/n8n-io/n8n/security/advisories/GHSA-73vr-6rfj-jg48
- n8n Community — “Security update — 23 December 2026”: https://community.n8n.io/t/security-update-23-december-2026/339735
- n8n Docs — Block specific nodes (`NODES_EXCLUDE`): https://docs.n8n.io/hosting/securing/blocking-nodes/
- n8n Releases: https://github.com/n8n-io/n8n/releases (n8n@1.123.112 · n8n@2.50.19 · n8n@3.7.5 · n8n@3.8.1)
- CISA KEV catalog 2026.12.23: https://www.cisa.gov/known-exploited-vulnerabilities-catalog
