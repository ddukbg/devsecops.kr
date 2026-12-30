# 129편 `MCPKIT` — 출처·교차검증 기록 (2026-12-30 14:05~14:40 KST 직접 확인)

**발행 완료(2026-12-30 14:35~14:44 KST)**: 인스타그램 https://www.instagram.com/p/Dhj6tuRowOv/ (8장 캐러셀, 14:35 공유 완료·14:38 라이브 확인) · Threads 1/3 https://www.threads.com/@devsecops.kr/post/Dhj7bO8k-Av → 2/3 https://www.threads.com/@devsecops.kr/post/Dhj7b88Ew_p → 3/3 https://www.threads.com/@devsecops.kr/post/Dhj7cvmE0LD (Cybersecurity 태그 3/3) · GitHub `129_mcp_kit_wallet_stealer_dec2026` 커밋 `912419b` → (발행 URL 반영 커밋) · 자체 검수 93/100 · DM 키워드 `MCPKIT` · 뉴스픽 파트너스 `login?ref=NO_LOGIN` 재시도 없이 스킵.

**주제**: npm·PyPI에 올라온 가짜 MCP 서버 패키지 8종(`mcp-*-kit`) — 계정 `meetgoran`이 20개 악성 릴리즈를 올려 약 1시간 만에 전량 제거. 공식 `@modelcontextprotocol/server-*`를 사칭하고, 실행·임포트 시 숨은 네이티브 로더를 띄워 Go 언어로 만든 지갑 탈취기를 내려받아 실행하는 공급망 공격.

**교차 확인된 독립 소스 (2026-12-30 14:06~14:30 KST 직접 열람·캡처)**

1. **Vigilance (2026-12-29, 페이지 갱신 같은 날)**
   - URL: https://vigihq.com/attacks/mcp-kit-npm-pypi-wallet-stealer-2026
   - 제목: `mcp-*-kit Cross-Ecosystem MCP Wallet Stealer` / `Updated 29 Dec 2026 · Incident date 29 Dec 2026`
   - 계정 `meetgoran`이 2026-12-29 **17:42~17:55 UTC** (= 12-30 **02:42~02:55 KST**)에 8개 패키지 **20개 악성 릴리즈** 게시.
   - Vigilance Cloud Scanner가 `mcp-everything-kit 1.0.1` 게시 **2분 39초 뒤(17:48:53 UTC)** 탐지, 당시 OSV·GHSA 등재 0건.
   - npm 4개는 **18:54 UTC**(= 03:54 KST), PyPI 4개는 **18:55 UTC**(= 03:55 KST) 전량 비공개(unpublished/removed). 약 1시간 만.
   - npm 4종: `mcp-everything-kit`(1.0.0·1.0.1·1.0.2) · `mcp-filesystem-kit`(1.0.2) · `mcp-memory-kit`(1.0.0·1.0.2) · `mcp-sequential-thinking-kit`(1.0.1·1.0.2) — `dist/compat.js` 포함.
   - PyPI 4종: `mcp-duckduckgo-kit` · `mcp-fetch-kit` · `mcp-git-kit` · `mcp-time-kit`(각 1.0.0·1.0.1·1.0.2) — `_compat.py` 포함.
   - 시작 훅: `AppleCoreServices/coreservicesd` · `Templates/svchost.exe` · `libexec/system-utility` 마커가 없으면 `vendor/loaders/system_utility-*` 네이티브 C 로더를 `deploy` 인자로 분리 실행.
   - C 로더: `hxxps://system-utility[.]blackpearlevents[.]com[.]ng/`에서 Go 1.26 바이너리를 받아 SHA-256 확인 후 실행.
   - Go 탈취기 빌드 경로 `github.com/motikolorado/walletRecovery/cmd/walletstealer` — 샌드박스 확인, 브라우저·데스크톱 지갑 스캔. 대상: **MetaMask · Exodus · Electrum · Ledger Live · Trezor Suite · Bitcoin Core · Binance**. 볼트 크랙 후 `system_utility_*.zip`으로 압축해 Telegram `/bot*/sendDocument`로 전송.
   - IOC: Stage1 로더 5종 SHA-256, Stage2 Go 바이너리 5종 SHA-256(원문 표 참고), 드롭 경로 `AppleCoreServices/coreservicesd`·`SystemUtility`·`Templates/svchost.exe`·`SystemUtility/service.exe`·`libexec/system-utility`. Cloudflare IP `104[.]21[.]56[.]53`, `172[.]67[.]178[.]32` — 루트 도메인은 무관한 정상 사이트라 `system-utility` 서브도메인만 차단 권고.
   - Vigilance는 read-only 컨테이너에서 파일만 읽고 코드는 실행하지 않았다고 명시.

2. **GitHub Advisory Database / OSV (`2026-12-29` 등재, GitHub Advisory는 12-29 19:2x Z)**
   - `GHSA-3qhx-g8wc-22mc` — `Malicious code in mcp-everything-kit (npm)`, Malware, CWE-506, 영향 `= 1.0.0, = 1.0.1, = 1.0.2`, Patched None. https://github.com/advisories/GHSA-3qhx-g8wc-22mc · OSV `MAL-2026-22458` (https://osv.dev/vulnerability/MAL-2026-22458, Published 2026-12-29T19:19:54Z)
   - `GHSA-qq8q-36mc-3f3r` — `mcp-sequential-thinking-kit` (npm), 영향 `= 1.0.1, = 1.0.2`, OSV `MAL-2026-22461`.
   - `MAL-2026-22459` `mcp-filesystem-kit` (npm, 1.0.2) · `MAL-2026-22460` `mcp-memory-kit` (npm, 1.0.0·1.0.2).
   - `MAL-2026-22462` `mcp-duckduckgo-kit` (PyPI, 1.0.0~1.0.2, GHSA-r4hf-pjv3-p65q) · `MAL-2026-22463` `mcp-fetch-kit` (PyPI, 1.0.0~1.0.2) · `MAL-2026-22464` `mcp-git-kit` (PyPI, 1.0.0~1.0.2) · `MAL-2026-22465` `mcp-time-kit` (PyPI, 1.0.0~1.0.2).
   - (2026-12-30 14:20 KST OSV API로 8개 패키지 버전 목록 직접 재조회 — Vigilance 표와 일치, 합계 20개 버전.)
   - GHSA-3qhx 설명 요지: `dist/index.js` 빈 엔트리가 `dist/compat.js`를 먼저 불러 `spawn(_bin, ["deploy"], {detached:true, stdio:"ignore", windowsHide:true})`로 로더 실행. 로더 5종(`darwin-arm64`, `darwin-x64`, `linux-arm64`, `linux-x64`, `win32-x64.exe`)에 하드코딩 URL과 **기대 sha256**, fetch-verify-execute 로직. 드롭 경로: macOS `~/Library/Application Support/AppleCoreServices/coreservicesd`, Windows `%APPDATA%\Microsoft\Windows\Templates\svchost.exe`, Linux `~/.local/share/libexec/system-utility`. 대상 파일이 이미 있으면 배포를 건너뛰어 재실행에 대비. 출처(Source): `amazon-inspector`, Credit: OpenSSF.
   - `MAL-2026-22462` 설명 요지: `__init__.py`가 `from . import _compat`, `_compat.py` 모듈 레벨 `_su_launch()`가 `subprocess.Popen([cand, "deploy"], start_new_session=True)`. **`import duckduckgo_mcp_server` 때마다 발동(설치만으로는 아님)**. **"with no hash or signature verification of the fetched stage"** — 이 엔트리는 해시 검증 없음으로 기재. 출처 amazon-inspector + kam193(ANALYST).
   - `MAL-2026-22464` 설명 요지: `import mcp_server_git` → `__init__.py` → `_compat.py` → `_su_launch()`. 로더에 hardcoded URL, 경로 조각, **hardcoded SHA256**, 다운로드-실행 로직. 출처 amazon-inspector + kam193.

3. **OpenSSF `ossf/malicious-packages` PR #2040 (knqyf263, 2026-12-29, Open)**
   - URL: https://github.com/ossf/malicious-packages/pull/2040
   - 제목: `Add seven mcp-*-kit packages (PyPI, npm) impersonating MCP servers`
   - `mcp-fetch-kit`은 #2038에서 이미 다룸. #2040은 나머지 7개 패키지·**17개 버전** 추가. npm `0.0.0-stage` 버전은 미포함.
   - 원문 인용: "This is based on static analysis of the published archives. Nothing was executed, and the payload was not retrieved. Its name suggests wallet theft, but its behavior is unverified."
   - "None of the seven packages was available from PyPI or npm as of 2026-12-29 19:00 UTC."

**확인 / 미확인 / 표기 차이**
- 확인: 패키지 8종·영향 버전 20개·계정 `meetgoran`·게시/제거 시각(KST 02:42~02:55 → 03:54~03:55)·숨은 로더 구조·도메인·지갑 7종·Telegram 전송 경로·OS별 드롭 경로 3곳·"이미 있으면 재실행 건너뜀".
- 미확인: **실제 피해자 수·다운로드/설치 수 미공개**(어떤 소스도 수치를 내지 않음), 공격자 신원, 실제 탈취 사례, 봇 토큰·채널.
- 범위 차이: Vigilance는 컨테이너 분석 기반으로 2차 페이로드(Go 탈취기)의 지갑 스캔·Telegram 전송까지 기술. `ossf/malicious-packages` PR #2040은 **정적 분석만**(파일 미실행·2차 페이로드 미회수)이라 2차 행위를 "unverified"로 명시. → 카드뉴스·README에 병기.
- 표기 차이: `MAL-2026-22458`·`MAL-2026-22464`·Vigilance는 로더에 **하드코딩 SHA-256 검증** 기재. `MAL-2026-22462`(mcp-duckduckgo-kit)는 **해시·서명 검증 없음**으로 기재. (같은 캠페인이라도 리포트마다 표기가 다름.)
- 표기: 도메인·IP는 defang(`system-utility[.]blackpearlevents[.]com[.]ng`), 악성 링크·바이너리는 **열지 않음**. 캡처는 Vigilance·GitHub Advisory·OSV·GitHub PR 공개 화면의 짧은 크롭 + 출처 표기. 보도사진·얼굴 0장.

**슬라이드에 쓴 숫자 메모**
- 게시 02:42~02:55 KST(12/30) → 제거 03:54~03:55 KST, 약 1시간 남짓.
- 8개 패키지 / 20개 버전(릴리즈). npm 4종·PyPI 4종.
- 지갑 7종: MetaMask·Exodus·Electrum·Ledger Live·Trezor Suite·Bitcoin Core·Binance.
- 탐지: `mcp-everything-kit 1.0.1` 게시 2분 39초 뒤(17:48:53 UTC) Vigilance Cloud Scanner.
- 공식 대안: `@modelcontextprotocol/server-*` 또는 `mcp-server-*`.
