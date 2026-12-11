# OpenCLI — 로그인된 크롬을 그대로 쓰는 AI 에이전트 CLI (2026-12-12)

[English](README_en.md)

`jackwener/OpenCLI`는 **이미 로그인해 둔 크롬 세션을 그대로 이용해** 웹사이트를 CLI 명령으로 바꾸는 오픈소스 도구입니다. 쿠키 파일을 내보내지 않고, 로컬 데몬(`127.0.0.1:19825`)과 `Browser Bridge` 크롬 확장을 통해 페이지를 읽고 클릭합니다. GitHub **33.2k★**, Apache-2.0, v2.1.0(2026-12-10 KST 배포). 확인 기준일 **2026-12-12 06:05~06:20 KST**, 공식 저장소·문서·`package.json`·`manifest.json`·`src/daemon.ts`를 직접 조회했습니다.

> **한 줄 요약: 쿠키를 내보내지 않는 대신, 확장이 `debugger`·`cookies`·`<all_urls>` 권한으로 내가 로그인한 브라우저를 대신 조작합니다. MCP 서버가 아니라 CLI+스킬이고, 자체 LLM은 없습니다.**

## 한눈에 보기

| 항목 | 값 |
| --- | --- |
| 저장소 | [`jackwener/OpenCLI`](https://github.com/jackwener/OpenCLI) |
| 버전 | `v2.1.0` (npm publish 2026-12-09 17:47 UTC = 12-10 02:47 KST) |
| 라이선스 | Apache-2.0 (`LICENSE`·npm 메타데이터 확인) |
| 규모 | GitHub 33,159★ · fork 3,330 · contributors 295 · releases 118 |
| 배포 | npm `@jackwener/opencli` 주간 29,852 / 30일 177,911 다운로드 · Chrome 웹스토어 1.0.28 (사용자 10만, 평점 5.0/16) |
| 런타임 | Node.js `>= 20.18.1` |
| 구성 | `opencli` CLI(Node) + micro-daemon(`127.0.0.1:19825`) + `Browser Bridge` 확장(MV3, 1.0.28) |
| 사이트 어댑터 | 내장 170+ (`clis/` 디렉터리 174개) |

## 구조

```
Agent (Claude Code · Cursor · 셸)
   │  opencli <site> <command>  /  opencli browser <verb> --session <name>
   ▼
opencli CLI (Node.js)
   │  HTTP 127.0.0.1:19825  ──  GET /ping, GET /status, POST /command
   ▼
micro-daemon (자동 기동, 상주)
   │  WebSocket  ws://127.0.0.1:19825/ext
   ▼
Browser Bridge 확장 (MV3 1.0.28)
   │  Chrome debugger / tabs / cookies API
   ▼
내 크롬 (로그인 상태 그대로, 격리 탭 그룹 "OpenCLI Browser")
```

- 요청·응답은 JSON 봉투입니다: 성공 `{ "ok": true, "data": ... }`, 실패 `{ "ok": false, "error": { code, message, hint } }`.
- 브라우저 명령은 `--session <name>` 단위로 탭 리스를 잡고, 유휴 10분이면 정리됩니다. 명시적으로 끝내려면 `opencli browser close --session <name>`.
- 데몬은 루프백에만 바인딩됩니다(`127.0.0.1` + 레거시 클라이언트용 `[::1]`). 원격에서 쓰려면 SSH 역터널을 쓰는 문서(`docs/guide/remote-orchestration.md`)가 따로 있습니다.

## 쓰는 방법 세 가지

| 방식 | 명령 | 용도 |
| --- | --- | --- |
| 내장 어댑터 | `opencli twitter search "ai" -f json` | 사이트별로 이미 만들어진 명령. 결정적 JSON 출력 |
| 범용 브라우저 | `opencli browser open <url> --session work`<br>`opencli browser state / click / type / extract / screenshot / eval` | 어댑터 없이 어떤 페이지든 조작 |
| 직접 작성 | `opencli adapter init <site>/<command>`<br>`opencli adapter check/test` | 새 사이트를 명령으로 만듦. `opencli-adapter-author` 스킬이 보조 |

스킬 설치: `npx skills add jackwener/opencli` (개별 지정은 `--skill opencli-browser` / `opencli-adapter-author` / `opencli-autofix` / `opencli-usage`).

## MCP 서버가 아닙니다

태그라인과 토픽에 `mcp`가 들어 있고 저장소 설명에도 “(Claude Code, Cursor, MCP)”가 붙지만, **구현은 CLI와 에이전트 스킬**입니다. `src/`와 `cli-manifest.json`에 MCP 서버 엔드포인트가 없고, 공식 FAQ도 이렇게 적습니다.

> “Run `npx skills add jackwener/opencli` to install the opencli-browser, opencli-adapter-author, opencli-autofix, and opencli-usage skills. Claude Code, Cursor, and other coding agents invoke `opencli` directly through their bash/shell tool and receive compact `{ "ok": true, "data": ... }` JSON envelopes **without MCP server setup overhead**.”

즉 에이전트가 셸 도구로 `opencli`를 호출하는 구조이지, MCP 클라이언트에 툴을 노출하는 서버가 아닙니다. 같은 FAQ에서 “자체 LLM 추론은 0”(`zero built-in LLM inference`)이라고 밝히므로, 명령 실행 자체에는 모델 토큰이 들지 않습니다. 연결된 서비스(Claude·Midjourney 등)를 조작할 때는 그 서비스의 내 계정 플랜·한도를 그대로 씁니다.

## 확장이 받는 권한

`extension/manifest.json` (MV3, version 1.0.28, 2026-12-10 배포):

```json
"permissions": ["debugger", "tabs", "cookies", "activeTab",
                "alarms", "storage", "tabGroups", "downloads"],
"host_permissions": ["<all_urls>"]
```

| 권한 | 의미 |
| --- | --- |
| `debugger` | Chrome DevTools Protocol로 페이지 JS 실행·DOM·스크린샷·네트워크 열람 |
| `cookies` | 대상 도메인 쿠키를 **읽어** 로그인 상태를 재사용 (수정·외부 전송은 하지 않는다고 `PRIVACY.md`에 명시) |
| `tabs` · `tabGroups` · `activeTab` | 격리 탭 그룹 생성·관리, 현재 탭 식별 |
| `downloads` | 페이지에서 파일 내려받기 |
| `<all_urls>` | **모든 사이트**가 대상 |

`PRIVACY.md`는 “모든 통신은 `localhost` WebSocket”, “분석·텔레메트리 없음”, “쿠키는 요청 시 해당 도메인만 읽고 외부로 보내지 않음”이라고 적습니다. 전송 경로는 실제로 로컬입니다. 남는 것은 **권한의 범위**입니다. 이 조합이면 내가 로그인한 어떤 사이트든 읽고, 클릭하고, 글을 쓸 수 있습니다.

## 왜 이 구조가 나왔나

1. **공식 API가 없거나 유료·제한적**입니다. X·LinkedIn·Notion·Midjourney 같은 곳은 자동화용 API가 막혀 있거나 비쌉니다.
2. **쿠키 내보내기는 잘 깨집니다.** 세션을 파일로 빼두면 만료·바인딩에 걸려 다시 로그인해야 하고, 사이트마다 형식이 다릅니다.
3. **동작마다 LLM을 부르는 방식은 비쌉니다.** browser-use·Playwright MCP 계열은 클릭 한 번에도 추론이 붙습니다. OpenCLI는 사이트별 명령을 결정적으로 실행해 이 비용을 없앱니다(공식 비교 문서의 주장).

## 실무 리스크

| # | 리스크 | 확인한 근거 |
| --- | --- | --- |
| 1 | **내 계정 전권으로 실행** — 글 작성·DM·팔로우까지 가능. 잘못된 프롬프트 한 줄이 곧 발송 | README의 사이트별 명령 목록(Instagram `follow/like/comment`, X `post`, LinkedIn 등), `opencli-browser` 스킬 설명 |
| 2 | **플랫폼 약관 충돌** — X·Instagram·LinkedIn 등은 자동화를 약관으로 금지. 계정 제재·차단 위험은 도구가 아니라 내 계정에 남음 | 같은 명령 목록 + 각 플랫폼 약관(도구 문서에 면책 없음) |
| 3 | **로컬 데몬에 인증 비밀값이 없음** — WS `/ext`는 `Origin`이 없거나 `chrome-extension://`로 시작하면 통과(`src/daemon.ts` `verifyClient`). HTTP API는 `X-OpenCLI` 헤더를 요구하지만 그 헤더는 비밀이 아님 | `src/daemon.ts` 620~660행, 300~340행 |
| 4 | **어댑터가 자주 깨짐** — v2.1.0 체인지로그도 Twitter 페이지네이션, Instagram 검색, Reddit 차단 우회, Xiaohongshu 파싱 등 사이트별 수정이 대부분 | `CHANGELOG.md` 2.1.0 (2026-12-10) |
| 5 | **프로필 단위 노출** — 확장은 설치된 크롬 프로필의 로그인 상태를 씁니다. 그 프로필에 로그인된 계정 전부가 범위 | `PRIVACY.md`·`docs/guide/browser-bridge.md` (“reuse your Chrome login session”) |

주의해서 읽을 부분: 공식 사이트 기능 표는 “Account Safe — Your credentials never leave the browser — zero security risk”라고 소개합니다. 자격증명이 밖으로 나가지 않는 것은 맞지만, **권한이 브라우저 안에 그대로 있다는 것**과 **그 권한으로 무엇이든 할 수 있다는 것**은 다른 이야기입니다.

## 안전하게 쓰는 세 가지

1. **전용 크롬 프로필에서만 로그인하십시오.** 업무·개인 계정이 섞인 프로필에 확장을 깔면 그 계정 전부가 자동화 범위에 들어갑니다. 프로필을 나누고 `--profile`로 고르는 편이 낫습니다. (`opencli profile list` / `opencli profile use <name>`)
2. **세션은 쓰고 나서 닫으십시오.** `opencli browser --session <name> open ...` → 작업 → `opencli browser close --session <name>`. 유휴 10분 만료에 기대지 말고 명시적으로 닫습니다.
3. **읽기부터 시작하십시오.** 처음에는 `state`·`extract`·`get`처럼 읽는 명령만 쓰고, 쓰기(게시·DM·삭제)는 결과를 확인한 뒤 승인하는 흐름으로 붙입니다. `--yes`·`-f json`으로 출력 형태를 고정해 두면 오작동을 빨리 알아챕니다.

추가로: 데몬 포트(19825)를 외부에 열지 마십시오. 원격 실행이 필요하면 공식 문서의 SSH 역터널 방식을 쓰고, `OPENCLI_DAEMON_PORT`를 바꿨다면 방화벽에서 로컬만 허용하십시오.

## 점검 스크립트

`check_opencli_safety.sh` — 읽기 전용입니다. 아무것도 설치·변경하지 않고 아래를 확인합니다.

```bash
bash check_opencli_safety.sh            # 사람이 읽는 출력
bash check_opencli_safety.sh --json     # 기계용
bash check_opencli_safety.sh --self-test
```

확인 항목:

- `opencli` 바이너리와 전역 npm 패키지 설치 여부, Node 버전(`>= 20.18.1`)
- 데몬 리스닝 여부와 **바인딩 주소**(`127.0.0.1`인지 `0.0.0.0`인지), `/ping` 응답
- 크롬 계열 프로필 목록과 OpenCLI 확장 설치 여부(`Extensions/*/*/manifest.json`)
- 프로필이 1개뿐인지(전용 프로필 미분리 신호), 사용자 어댑터 디렉터리(`~/.opencli/clis`) 개수
- 셸에 남은 `OPENCLI_*` 환경변수

종료 코드: `0` 발견 사항 없음, `1` 점검 필요 항목 있음, `2` 점검 불가(크롬·CLI 없음).

`--self-test`는 임시 디렉터리에 가짜 프로필·확장 manifest를 만들어 검사 로직만 검증합니다(9케이스).

## 확인하지 못한 것

- **실제 사고 사례**: 이 도구로 인한 공개된 침해·계정 제재 사례는 확인하지 못했습니다. 위 리스크는 코드·매니페스트·약관 구조에서 도출한 것입니다.
- **데몬 명령의 권한 경계 실측**: 같은 사용자 권한의 로컬 프로세스가 어디까지 명령을 넣을 수 있는지 실제로 시험하지 않았습니다(코드상 비밀값 없음).
- **확장 심사·업데이트 정책**: Chrome 웹스토어의 `debugger` 권한 확장 심사 기준과 향후 정책은 확인하지 않았습니다.
- **각 어댑터의 약관 준수 여부**: 사이트별 어댑터가 해당 서비스의 자동화 정책을 어떻게 해석하는지는 도구가 문서로 밝히지 않습니다.

## 출처

- GitHub 저장소 `jackwener/OpenCLI` — README, `CHANGELOG.md`(2.1.0, 2026-12-10), `package.json`, `extension/manifest.json`, `PRIVACY.md`, `src/constants.ts`, `src/daemon.ts`, `docs/guide/browser-bridge.md`, `docs/comparison.md` (2026-12-12 조회)
- <https://opencli.info/> — 제품 페이지·FAQ (2026-12-12 조회)
- Chrome 웹스토어 OpenCLI 목록(1.0.28, 사용자 10만, 2026-12-12 조회)
- npm registry `@jackwener/opencli` 2.1.0 및 다운로드 통계 API
- GitHub REST API `repos/jackwener/OpenCLI` (stars 33,159 / forks 3,330 / Apache-2.0 / pushed 2026-12-09)
