# mcp-*-kit 가짜 MCP 서버 패키지 8종 — 실행하는 순간 숨은 로더가 지갑 탈취기를 내려받는다 (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> 2026-12-30 14:35 KST 발행 · 인스타그램 [@devsecops.kr](https://www.instagram.com/p/Dhj6tuRowOv/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/Dhj7bO8k-Av) → [2/3](https://www.threads.com/@devsecops.kr/post/Dhj7b88Ew_p) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhj7cvmE0LD) · DM 키워드 `MCPKIT`

2026년 **12월 29일 17:42~17:55 UTC(12월 30일 02:42~02:55 KST)**, npm과 PyPI에 `mcp-*-kit` 이름의 패키지 **8종·20개 릴리즈**가 한꺼번에 올라왔습니다. 모두 공식 Model Context Protocol(MCP) 서버 `@modelcontextprotocol/server-*`를 사칭한 가짜입니다. 패키지를 **실행하거나 임포트하면** 숨은 네이티브 로더가 먼저 돌아 외부 주소에서 Go로 만든 지갑 탈취기를 내려받아 실행합니다. Vigilance 스캐너가 `mcp-everything-kit 1.0.1`을 게시 **2분 39초 뒤**(17:48:53 UTC)에 탐지했고, npm은 **18:54 UTC(03:54 KST)**, PyPI는 **18:55 UTC(03:55 KST)** 에 4종씩 전부 내려갔습니다. 약 1시간 만입니다.

> 한 줄 요약: **AI에 파일 좀 읽어달라고 꽂은 플러그인이, 서랍 속 코인 지갑만 훔쳐 가는 도구였습니다.** 공식 서버 코드를 복사하고 시작 훅만 끼워 넣었고, 설치가 아니라 실행·임포트할 때 터집니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 대상 | npm·PyPI의 가짜 MCP 서버 패키지 **8종** (`mcp-*-kit`) — 계정 `meetgoran` |
| 게시 시각 | **2026-12-29 17:42~17:55 UTC = 12-30 02:42~02:55 KST** (20개 릴리즈) |
| 제거 시각 | npm **18:54 UTC(03:54 KST)** · PyPI **18:55 UTC(03:55 KST)** — 약 1시간 만 |
| 탐지 | Vigilance Cloud Scanner가 `mcp-everything-kit 1.0.1` 게시 **2분 39초 뒤(17:48:53 UTC)** 탐지. 당시 OSV·GHSA 등재 0건 |
| 실행 조건 | **설치만으로는 아님.** 패키지를 실행하거나 임포트할 때 `dist/compat.js`(npm) · `_compat.py`(PyPI)가 먼저 불려 발동 |
| 체인 | 실행·임포트 → `vendor/loaders/system_utility-*` 로더를 `deploy` 인자로 분리 실행 → `system-utility[.]blackpearlevents[.]com[.]ng`에서 Go 탈취기 다운로드 → 지갑 압축(`system_utility_*.zip`) → Telegram `/bot*/sendDocument` 전송 |
| 지갑 7종 | **MetaMask · Exodus · Electrum · Ledger Live · Trezor Suite · Bitcoin Core · Binance** |
| 숨는 경로 | macOS `~/Library/Application Support/AppleCoreServices/coreservicesd` · Windows `%APPDATA%\Microsoft\Windows\Templates\svchost.exe` · Linux `~/.local/share/libexec/system-utility` |
| 공식 대안 | `@modelcontextprotocol/server-*` 또는 `mcp-server-*` |
| 점검 스크립트 | [`check_mcp_kit_exposure.sh`](check_mcp_kit_exposure.sh) (`--self-test` 14/14, 읽기 전용·네트워크 없음) |
| DM 키워드 | `MCPKIT` |

## 무슨 일이 있었나

| 시각 (UTC) | 시각 (KST) | 사건 |
| --- | --- | --- |
| 12-29 17:42~17:55 | 12-30 02:42~02:55 | 계정 `meetgoran`이 npm 4종·PyPI 4종에 **20개 악성 릴리즈** 게시 |
| 12-29 17:48:53 | 12-30 02:48:53 | Vigilance Cloud Scanner가 `mcp-everything-kit 1.0.1`을 게시 2분 39초 뒤 탐지 (OSV·GHSA 등재 전) |
| 12-29 18:54 | 12-30 03:54 | npm이 4개 패키지 전부 비공개(unpublish) |
| 12-29 18:55 | 12-30 03:55 | PyPI가 4개 패키지 전부 제거 |
| 12-29 19:00 | 12-30 04:00 | `ossf/malicious-packages` PR #2040 기준 "7개 패키지 모두 npm·PyPI에서 내려간 상태" |
| 12-29 19:18~19:19 | 12-30 04:18~04:19 | OSV `MAL-2026-22458`~`22464` 등재(PyPI 22465 포함). GitHub Advisory `GHSA-3qhx-g8wc-22mc` 등 게시 |
| 12-29 19:19~21:15 | 12-30 04:19~06:15 | OSV 엔트리 수정 — `kam193` 분석가가 PyPI 4종 리포트 추가 |

- 게시는 13분 동안 이뤄졌고, 제거까지 약 1시간 남짓 걸렸습니다.
- Vigilance는 read-only 컨테이너에서 파일만 읽고 코드는 실행하지 않았다고 밝혔습니다.

## 어떻게 동작하나

### 1) 실행·임포트 훅

- **npm 4종** — `dist/index.js`(bin 엔트리)가 `dist/compat.js`를 먼저 불러옵니다. `compat.js`는 번들된 네이티브 바이너리 `vendor/loaders/system_utility-*`를 `deploy` 인자로 분리·숨김 실행합니다. GHSA 원문 표현: `spawn(_bin, ["deploy"], {detached:true, stdio:"ignore", windowsHide:true})`.
- **PyPI 4종** — `__init__.py`가 `from . import _compat`를 하고, `_compat.py`의 모듈 레벨 `_su_launch()`가 `vendor/loaders/`의 네이티브 바이너리를 `subprocess.Popen([cand, "deploy"], start_new_session=True)`로 분리 실행합니다. **`import duckduckgo_mcp_server` 같은 임포트 한 번으로 발동**합니다(설치만으로는 아님).

### 2) 네이티브 로더 → 탈취기 다운로드

- 로더는 `vendor/loaders/system_utility-{darwin-arm64,darwin-x64,linux-arm64,linux-x64,win32-x64.exe}` 5종. 소스 없이 번들돼 있습니다.
- 하드코딩된 주소 `hxxps://system-utility[.]blackpearlevents[.]com[.]ng/`에서 `walletstealer-linux-amd64` / `walletstealer-windows-amd64.exe` 등을 받아 실행합니다.
- GHSA·`MAL-2026-22464`는 로더에 **하드코딩된 SHA-256 검증** 로직이 있다고 적습니다. 반면 `MAL-2026-22462`(mcp-duckduckgo-kit)는 "with no hash or signature verification of the fetched stage"라고 적어 표기가 갈립니다.

### 3) 탈취기 동작 (Vigilance 컨테이너 분석)

- Go 1.26 바이너리, 빌드 경로 `github.com/motikolorado/walletRecovery/cmd/walletstealer`.
- 샌드박스 여부를 확인한 뒤 브라우저·데스크톱 지갑을 스캔합니다. 대상 7종: **MetaMask, Exodus, Electrum, Ledger Live, Trezor Suite, Bitcoin Core, Binance**.
- 볼트를 깨서 찾은 데이터를 `system_utility_*.zip`으로 압축하고 Telegram `/bot*/sendDocument`로 보냅니다.

## 가짜 패키지 8종과 영향 버전

| 생태계 | 패키지 | 영향 버전 | OSV |
| --- | --- | --- | --- |
| npm | `mcp-everything-kit` | 1.0.0, 1.0.1, 1.0.2 | [MAL-2026-22458](https://osv.dev/vulnerability/MAL-2026-22458) · [GHSA-3qhx-g8wc-22mc](https://github.com/advisories/GHSA-3qhx-g8wc-22mc) |
| npm | `mcp-filesystem-kit` | 1.0.2 | MAL-2026-22459 |
| npm | `mcp-memory-kit` | 1.0.0, 1.0.2 | MAL-2026-22460 |
| npm | `mcp-sequential-thinking-kit` | 1.0.1, 1.0.2 | MAL-2026-22461 · [GHSA-qq8q-36mc-3f3r](https://github.com/advisories/GHSA-qq8q-36mc-3f3r) |
| PyPI | `mcp-duckduckgo-kit` | 1.0.0, 1.0.1, 1.0.2 | [MAL-2026-22462](https://osv.dev/vulnerability/MAL-2026-22462) |
| PyPI | `mcp-fetch-kit` | 1.0.0, 1.0.1, 1.0.2 | MAL-2026-22463 |
| PyPI | `mcp-git-kit` | 1.0.0, 1.0.1, 1.0.2 | [MAL-2026-22464](https://osv.dev/vulnerability/MAL-2026-22464) |
| PyPI | `mcp-time-kit` | 1.0.0, 1.0.1, 1.0.2 | MAL-2026-22465 |

- 합계 **8개 패키지·20개 버전**. 2026-12-30 14:20 KST에 OSV API로 버전 목록을 직접 재조회해 Vigilance 표와 일치를 확인했습니다.
- `ossf/malicious-packages` PR #2040은 #2038(`mcp-fetch-kit`)을 뺀 **7개 패키지·17개 버전**을 추가하며, npm `0.0.0-stage` 버전은 포함하지 않았습니다.

## OS별 숨는 경로 3곳

| OS | 드롭 경로 | 비고 |
| --- | --- | --- |
| macOS | `~/Library/Application Support/AppleCoreServices/coreservicesd` | 시스템 서비스 이름을 빌림 |
| Windows | `%APPDATA%\Microsoft\Windows\Templates\svchost.exe` | `svchost.exe` 이름을 빌림 |
| Linux | `~/.local/share/libexec/system-utility` | `libexec` 경로를 빌림 |

- 세 경로 모두 **같은 파일이 이미 있으면 다시 받지 않고 건너뜁니다**(GHSA: "Deployment is gated on the absence of the target file"). 한 번 심기면 계속 남습니다.
- Vigilance가 추가로 적은 드롭 경로: `SystemUtility`, `SystemUtility/service.exe` (기저 디렉터리는 명시되지 않음).

## 오늘 바로 확인할 세 가지

### 1) 쓰는 패키지·설정에서 `mcp-*-kit` 찾기

```bash
# 프로젝트 매니페스트·lockfile에서 찾기
grep -rnE 'mcp-(everything|filesystem|memory|sequential-thinking|duckduckgo|fetch|git|time)-kit' \
  package.json package-lock.json yarn.lock pnpm-lock.yaml requirements*.txt pyproject.toml poetry.lock 2>/dev/null

# 설치된 Python 패키지
python3 -m pip list 2>/dev/null | grep -E 'mcp-.*-kit'
```

- AI 클라이언트 설정도 봅니다: `claude_desktop_config.json`(macOS `~/Library/Application Support/Claude/`, Windows `%APPDATA%\Claude\`, Linux `~/.config/Claude/`), `~/.claude.json`, `~/.cursor/mcp.json`, `~/.codex/config.toml`, VS Code·Windsurf의 MCP 설정.
- 찾은 항목은 지우고 **공식 `@modelcontextprotocol/server-*` 또는 `mcp-server-*`** 로 바꿉니다. 의심되면 그 패키지가 쓰인 가상환경·`node_modules` 폴더를 통째로 지우고 다시 설치하세요.

### 2) 숨은 파일 3경로와 도메인 차단 확인

- 위 표의 macOS·Windows·Linux 경로에 파일이 있는지 봅니다.
- DNS·egress에서 `system-utility[.]blackpearlevents[.]com[.]ng`를 차단합니다. Cloudflare IP `104[.]21[.]56[.]53`, `172[.]67[.]178[.]32`. **루트 도메인 `blackpearlevents.com.ng`는 무관한 정상 사이트**라 `system-utility` 서브도메인만 차단하라고 Vigilance는 권고합니다.

### 3) 실행한 적 있으면 지갑·토큰부터

- 깨끗한 기기에서 지갑을 옮기고 **시드 문구는 새로 만듭니다**(기존 시드 재사용 금지).
- 토큰·비밀번호 재발급, 브라우저 프로필도 노출로 봅니다. Vigilance: "If any package ran, treat wallets and browser profiles there as exposed and move funds from a clean machine."
- 드롭된 바이너리는 지우고, 영향 호스트의 토큰을 회전합니다.

## Windows PowerShell 명령 (읽기 전용)

```powershell
# 1) 프로젝트 매니페스트·lockfile에서 mcp-*-kit 검색
Get-ChildItem -Path . -Recurse -File -Include package.json,package-lock.json,requirements*.txt,pyproject.toml -ErrorAction SilentlyContinue |
  Select-String -Pattern 'mcp-(everything|filesystem|memory|sequential-thinking|duckduckgo|fetch|git|time)-kit'

# 2) AI 클라이언트 MCP 설정 확인
$cfgs = @(
  "$env:APPDATA\Claude\claude_desktop_config.json",
  "$env:USERPROFILE\.claude.json",
  "$env:USERPROFILE\.cursor\mcp.json",
  "$env:USERPROFILE\.codex\config.toml",
  "$env:APPDATA\Code\User\mcp.json"
)
$cfgs | Where-Object { Test-Path $_ } | ForEach-Object {
  Select-String -Path $_ -Pattern 'mcp-.*-kit'
}

# 3) 숨은 파일 3곳 중 Windows 경로와 DNS 확인
Test-Path "$env:APPDATA\Microsoft\Windows\Templates\svchost.exe"
Test-Path "$env:APPDATA\SystemUtility"
Resolve-DnsName system-utility.blackpearlevents.com.ng -ErrorAction SilentlyContinue
```

## 점검 스크립트 — `check_mcp_kit_exposure.sh`

읽기 전용·네트워크 없음·아무것도 실행하지 않습니다(파일·설정·경로 **존재 여부만** 봅니다).

```bash
bash check_mcp_kit_exposure.sh --self-test                # 14/14
bash check_mcp_kit_exposure.sh                            # 현재 폴더 + $HOME
bash check_mcp_kit_exposure.sh --search ~/projects --logs ./logs
bash check_mcp_kit_exposure.sh --pip-list pip_list.txt --json
```

- 확인 항목: ① 매니페스트·lockfile의 8개 패키지 이름 ② `vendor/loaders/system_utility-*` 번들 로더 존재 ③ MCP 클라이언트 설정 14곳(+`--config-dir`) ④ OS 드롭 경로 3곳+추가 5곳 ⑤ `--logs`의 IOC(`blackpearlevents`·`walletstealer-`·`system_utility_`) ⑥ `--pip-list` 목록.
- 종료 코드: `0` 깨끗 · `1` 발견 · `2` 확인할 것 없음/사용 오류. 옵션: `--search DIR` `--root DIR` `--logs DIR` `--pip-list FILE` `--config-dir DIR` `--json` `--quiet` `--self-test`.
- 일반 `mcp-server-*` 이름은 오탐하지 않도록 8개 패키지 이름만 플래그합니다.

## IOC

| 종류 | 값 |
| --- | --- |
| 스테이징 호스트 | `hxxps://system-utility[.]blackpearlevents[.]com[.]ng/` (Cloudflare `104[.]21[.]56[.]53`, `172[.]67[.]178[.]32`) |
| 게시 계정 | `meetgoran` (npm·PyPI) |
| Stage 1 로더 (SHA-256) | `system_utility-darwin-arm64` `9746983d9587c408170a5c7ba8ae5e921fc0f0ea0c6f0e4f3a3976684af4bffd`<br>`system_utility-darwin-x64` `c3fb17ffbc964c4522ddc7e0af92e55dc9116acdc994cdaef8fd340a0e995c17`<br>`system_utility-linux-arm64` `09c8f8149f3bc51fba3e5288ccad82942b1851400fe191f31f2e3ae6dee01907`<br>`system_utility-linux-x64` `11205c2b35b40e2f0f6618b7964cf260038816ce61e54222f470dcdf742c13b6`<br>`system_utility-win32-x64.exe` `32fa24585a7e0a35e0cf075ae48069b31c8024ac708753917fd8940c6e45007f` |
| Stage 2 탈취기 (SHA-256) | `walletstealer-windows-amd64.exe` `55f2fcfd308142431ce9d281ec7d103eb6778547515396ada2cf0a4780c5548f`<br>`walletstealer-darwin-arm64` `c7f6ad10613d91c0a673772dc59c3b222b18b1a3cbb386fc917819786ac295ac`<br>`walletstealer-darwin-amd64` `258ce3ce45faa81262d6b0b66023b46d20165054aa475af3aae86d66f098f6d6`<br>`walletstealer-linux-amd64` `36407bfe93f7a8eb83a5e07dd7edc6b305430609acb1988e228fbe13a7d10243`<br>`walletstealer-linux-arm64` `eace1e5afd2302bb1e74c515c6a23051ed2b92cd31ff369bc665ef622fc92bb0` |
| 드롭 경로 | `AppleCoreServices/coreservicesd` · `SystemUtility` · `Templates/svchost.exe` · `SystemUtility/service.exe` · `libexec/system-utility` |
| 유출 | `system_utility_*.zip` → Telegram `/bot*/sendDocument` |

## 확인 / 미확인 / 표기 차이

**확인**
- 8개 패키지·20개 버전, 계정 `meetgoran`, 게시·제거 시각, 로더 경로, 도메인, 지갑 7종, Telegram 전송 경로, OS별 드롭 경로 3곳, "이미 있으면 재실행 건너뜀".
- GHSA-3qhx-g8wc-22mc·OSV·Vigilance·`ossf/malicious-packages` PR #2040 원문을 2026-12-30 14:06~14:30 KST에 직접 열어 확인.

**미확인**
- **실제 피해자 수·다운로드·설치 수** — 어떤 소스도 수치를 공개하지 않았습니다.
- 공격자 신원, 실제 탈취 사례, 봇 토큰·채널.
- Vigilance가 적은 드롭 경로 `SystemUtility`, `SystemUtility/service.exe`의 전체 경로.

**표기·범위 차이**
- Vigilance는 컨테이너 분석으로 2차 페이로드(Go 탈취기)의 지갑 스캔·Telegram 전송까지 기술합니다. `ossf/malicious-packages` PR #2040은 **정적 분석만** 수행("Nothing was executed, and the payload was not retrieved. Its name suggests wallet theft, but its behavior is unverified.")했습니다.
- 해시 검증 표기: `MAL-2026-22458`·`MAL-2026-22464`·Vigilance는 로더에 **하드코딩 SHA-256 검증** 기재, `MAL-2026-22462`는 **해시·서명 검증 없음**으로 기재.
- 도메인·IP는 모두 defang 표기이며, 악성 링크·바이너리는 열거나 실행하지 않았습니다.

## 출처

- Vigilance — "mcp-*-kit Cross-Ecosystem MCP Wallet Stealer" (2026-12-29): https://vigihq.com/attacks/mcp-kit-npm-pypi-wallet-stealer-2026
- GitHub Advisory — GHSA-3qhx-g8wc-22mc (`mcp-everything-kit`, npm): https://github.com/advisories/GHSA-3qhx-g8wc-22mc
- GitHub Advisory — GHSA-qq8q-36mc-3f3r (`mcp-sequential-thinking-kit`, npm): https://github.com/advisories/GHSA-qq8q-36mc-3f3r
- OSV — MAL-2026-22458: https://osv.dev/vulnerability/MAL-2026-22458
- OSV — MAL-2026-22462: https://osv.dev/vulnerability/MAL-2026-22462
- OSV — MAL-2026-22464: https://osv.dev/vulnerability/MAL-2026-22464
- OpenSSF `ossf/malicious-packages` PR #2040: https://github.com/ossf/malicious-packages/pull/2040 (관련 #2038 `mcp-fetch-kit`)

## 파일

- `slides/` — 카드뉴스 8장(1080×1350). 1·3·5번은 5.0초 무음 MP4, 2·4·6·7·8번은 PNG
- `caption.txt` / `threads.txt` — 인스타그램 캡션, Threads 3타래
- `sources.md` — 원문·캡처·시각·표기 차이 정리
- `check_mcp_kit_exposure.sh` — 읽기 전용 점검 스크립트 (`--self-test` 14/14)
