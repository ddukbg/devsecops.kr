# Claude Desktop `umber-finch.bin` 정리 (2026-12-29)

> 2026년 12월 Claude Desktop 설치 폴더에서 발견된 암호화 모듈 `umber-finch.bin`에 대해 공개된 내용을 한곳에 정리했습니다.
> 원문 출처와 시각은 아래 "출처" 절에 있습니다. 이 문서는 2026-12-29 13:00 KST 기준 공개 자료만으로 작성했습니다.

## 한눈에

| 항목 | 내용 |
|---|---|
| 이름 | `umber-finch` (파일: `resources/umber-finch.bin`) |
| 있는 곳 | Claude Desktop **Windows·macOS** 패키지 (Linux 패키지에는 없었음) |
| 확인된 버전 | Windows `19.39161.4` (191,337 B), `20.3155.1` (255,597 B) / macOS `19.39161.7` 계열 |
| 형식 | AES-256-GCM으로 잠긴 컨테이너. 여러 개의 서로 배타적인 암호 블록(20.3155.1은 4개)이고, 앱 안에 열쇠는 없음 |
| 실행 조건 | **1p(자사) 계정 로그인**에서만 (3p·외부 연동 제외) · 로그인 후 약 30초 뒤 · 일반 실행은 계정당 하루 최대 1회 · 원격 스위치 `4002574122`가 켜져 있을 때 |
| 통신 | `POST /api/organizations/{org}/device_check_token` — 서버가 challenge `c`, 검사 목록 `v`, 블록 선택자 `u`, `grant`를 내려줌 |
| 열쇠 | `grant` 앞 32바이트가 AES-256-GCM 키 (하나의 grant가 19.39161.4의 블록 1도 열었음 → 키는 버전 고정이 아님) |
| 제거 | `20.3155.2` (stable), `19.39161.8` (staggered), `20.9373.0+` (latest 채널) |
| 현재 상태 | 앤트로픽이 테스트 종료·수집 데이터 삭제·코드 제거 발표 (Claude Help Center, 2026-12-29 KST 기준 업데이트) |

## 무슨 일이 있었나 (타임라인)

- **2026-12-15** — 앤트로픽 공식 발표 기준, 데스크톱 앱에 이 테스트가 걸리기 시작한 날.
- **2026-12-25 21:59 CST (05:59 PT / 13:59 UTC)** — LiteLoaderCC 연구진이 Windows Claude Desktop `20.3155.1`에 1p 계정으로 로그인한 직후 `device_check_token` 왕복을 캡처.
- **2026-12-26~27** — LiteLoaderCC가 GitHub에 `claude-risk-control-report` 공개. `@WildVariable01`이 X에 요약을 올림(153개 조회·136개 항목).
- **2026-12-27 19:55 UTC (14:55 ET)** — 앤트로픽의 Addy Osmani가 X 개인 계정으로 답글: "일부 Claude Desktop 계정에 돌린 테스트, 계정 농장·재판매를 잡으려던 것, 대화는 읽지 않았고 테스트는 껐다."
- **2026-12-28** — LiteLoaderCC가 `20.3155.2` (macOS arm64·Windows x64)에서 `umber-finch`가 사라진 것을 확인. BleepingComputer 등 보도.
- **2026-12-29 00:52 UTC경 (KST 오전)** — Claude Help Center에 공식 글 "Removing a fraud prevention test from Claude" 게시: 12월 15~27일, Free·Pro·Max·Ultra 계정 10% 미만, 데이터 삭제 중, "코드가 테스트에 필요했던 것보다 넓었다".

## 파일과 통신, 확인된 숫자

### 1) 파일

- 경로: `Claude Desktop 설치 폴더/resources/umber-finch.bin` (`app.asar` 옆)
- 크기: `19.39161.4` 191,337바이트 · `20.3155.1` 255,597바이트 (버전마다 파일은 고정)
- 구조: `u32_be(L) | nonce[12] | ciphertext[L-28] | tag[16]` 형식의 **후보 블록 여러 개**. 20.3155.1은 4개, 19.39161.4는 3개.
- 캡처한 `grant` 앞 32바이트로는 **인덱스 1 블록 하나만** 열림. 20.3155.1 평문 62,530바이트 = descriptor 814B + wasm 61,712B.
- 같은 grant가 `19.39161.4`의 블록 1도 열었음(평문 62,265B, wasm 61,447B, descriptor 동일). 키가 어떤 단위(cohort·계정·회전)로 배포되는지는 미확인.

### 2) 로그인 뒤 왕복 (2026-12-25 캡처)

```
21:59:53  POST /api/organizations/{org}/device_check_token  -> HTTP 200, 1,136 bytes
          c: 64자 challenge · v: 검사 26개 · u: [1] · g: 894자 base64url = 670바이트 grant
21:59:55  최종 제출(a:2)  -> HTTP 204
          r: 직접 필드 20개 · n: worker 출력 11,055자 base64url = 8,291바이트 · k: d39 TPM 증명(태그 umber-finch-p384) · e: []
```

- `v`는 그 회차에 서버가 요청한 검사 목록(26개)이고, 바깥 래퍼는 `v`에 없는 필드를 수집하지 않는다(화이트리스트).
- `n`은 크기가 항상 **8,291바이트**다. 모든 쿼리에 가짜 값을 돌려준 대조 실행에서도 8,291바이트였다 → 길이는 내용을 말하지 않는다.
- `sign_in`/`grant` 경로는 하루 1회 제한을 받지 않고, 일반 `launch` 경로가 계정당 약 24시간 1회다.

### 3) 오프라인 실행: 153개 조회, 136개 항목

연구진은 worker의 host bridge를 재현한 오프라인 harness에서 **일반 `node.exe`**로 wasm을 돌렸다. 결과는 **153번의 네이티브 `ask` 조회**와 **136개 필드 보고서 JSON**.

> 연구진 원문: 이 보고서는 "does not represent any real Claude run" — 프로세스가 `node.exe`였고 `given` 입력에 자리표시자가 섞여 있었다. 이 실행이 보여주는 것은 **모듈이 무엇을 물어볼 수 있는가**이지, 실제 Claude가 무엇을 보고했는가가 아니다.

물어볼 수 있었던 항목(범주):

- **장비·신원**: `MachineGuid`, `SQM MachineId`, Windows 제품 ID, TPM 엔드서먼트/스토리지 루트 공개키, CPU/GPU/디스크/보드/펌웨어, 설치일, 부팅 ID
- **보안 상태**: Secure Boot, BitLocker, Defender 서비스·실시간 보호·변조 방지·서명, Windows Security Center 공급자, 코드 무결성, 정품/라이선스, 개발자 모드·Insider
- **실행 환경**: 로드된 모듈(DLL), 프로세스 명령줄, 환경변수, 세션 유형, 로컬·관리자 사용자명, Node/Electron 버전
- **흔적·행동**: VM/클라우드 호스트 특징(VMware, VirtualBox, QEMU, Parallels, AWS, GCE, Azure 등), 후킹·디버깅 도구 특징(Frida, MinHook, EasyHook, Sandboxie, Proxifier 등), hosts 파일 수정, NIC IP 표, 열린 TCP 포트, DNS/RDP/SSH/도메인 가입, **5초간 키보드·마우스 이벤트 횟수**(어떤 키를 눌렀는지·마우스 좌표는 읽지 않음)

## 앤트로픽의 답

### Addy Osmani (Anthropic, Claude Code) — X 개인 계정, 2026-12-27 19:55 UTC

> "This was a test on some Claude Desktop accounts to help us catch account farms and people who resell access to Claude, which is against our policy. It didn't read your chats and we've turned off the test. We'll share more about how it works if we decide to make this part of our abuse prevention."

같은 날 후속 답글:

> "I was not involved in the set of changes here being made, but did push for them to be turned off as soon as I learned about them today. I've asked that we hold a higher bar in the future."

### Claude Help Center — "Removing a fraud prevention test from Claude" (2026-12-29 KST 업데이트)

- **기간·대상**: 2026-12-15 ~ 12-27, Claude Desktop을 쓴 **Free·Pro·Max·Ultra 계정의 10% 미만**. Team·Enterprise, API 계정, 터미널 Claude Code, 제3자 Claude/Claude for Government는 제외. 회사 기기에서 개인 계정으로 썼다면 포함될 수 있었음.
- **모바일**: iOS·Android 앱에도 "비슷한 테스트" 관련 코드가 있었고, 켜져 있지 않으며 데이터는 삭제 중. 향후 앱 업데이트에서 코드 제거 예정.
- **수집했다고 밝힌 것**: 기기 식별자(Machine ID, 하드웨어 시리얼, TPM 공개키 — 기기에서 해시 후 전송), 하드웨어(CPU·메모리·GPU·디스크 모델), 시스템·보안 설정(OS 버전, 디스크 암호화 상태, 백신 상태), 네트워크 설정(VPN/프록시 사용 여부 포함), 지역 설정(시간대·언어·국가), 기기 설정(원격 접속 여부, 회사·학교 관리 여부), 특정 도구 존재 여부(기기 위장 도구 등).
- **수집하지 않았다고 밝힌 것**: 대화, 문서, 입력한 내용. 기기 제어는 불가능.
- **자평**: "이 코드는 테스트에 필요했던 것보다 넓었고, 우리가 수집하지 않은 데이터에 접근할 수도 있었을 것이다."
- **조치**: 테스트 종료, 수집 데이터 삭제(법적 보존 의무가 있는 제한적 경우 제외), 앱 코드 제거.

### 제거 버전

| 채널 | 버전 | 확인 내용 |
|---|---|---|
| stable (기본) | **20.3155.2** | LiteLoaderCC가 macOS arm64 DMG·Windows x64 설치 패키지 바이트 검색 — `resources/umber-finch.bin` 없음, `app.asar`에서 `umber-finch`, `umberFinch`, `sendUmberFinch`, `umberFinchAsk`, `device_check_token`, `4002574122` 모두 **0건** |
| staggered | **19.39161.8** | 위 두 버전과 함께 제거된 것으로 보고. 공식 FAQ 기준 이 채널은 19.39161.8 이상 |
| latest | **20.9373.0+** | 공식 FAQ 기준 |

- `20.3155.2`의 릴리스 노트에는 제거 언급이 없다("This is an update to 20.3155.1." 수준).
- 공식 FAQ: 컴퓨터에 `umber-finch` 파일이 있다고 해서 **기기 검사가 돌았다거나 데이터가 수집됐다는 뜻은 아니다**. 이 파일은 서버에 허가를 묻기 전에 만들어지기 때문.
- 반대로 파일이 없다고 아무 일도 없었다는 증거도 아니다(로그는 돌아가며 지워진다).

## 아직 남은 질문 (`anthropics/claude-code` Issue #121066)

공식 발표로 기간·비율·삭제는 답이 나왔지만, 아래는 아직 공개 답이 없다.

1. 실제 계정에서 136개 필드 중 몇 개가 전송됐나? 캡처된 26개 검사 항목의 목록은 무엇인가?
2. 정확히 몇 개 계정인가? 이미 받은 보고서는 얼마나 보관·삭제하나? 계정 제재·밴에 쓰였나?
3. 4개 암호 블록 중 열린 건 1개뿐인데 나머지 3개는 무엇인가?
4. 개인정보처리방침이 백신 상태·로드된 모듈·TPM 키·열린 포트까지 포괄하나? EU/영국 사용자용 DPIA는 했나?
5. 20.3155.1처럼 아직 설치된 구버전은 어떻게 처리되나?

## 지금 할 일

1. **Claude Desktop 업데이트**
   - Mac: `Claude > Check for Updates` · Windows: `Help > Check for Updates`
   - `20.3155.2` (stable) 이상, `20.9373.0` (latest 채널) 이상, `19.39161.8` (staggered 채널) 이상인지 확인.
   - Linux(apt)는 `sudo apt update && sudo apt upgrade`.
2. **내 PC에 흔적이 남았는지 확인** (읽기 전용, 아래 스크립트. 아무것도 수정·전송하지 않음)

```bash
# macOS / Linux (Git Bash on Windows 포함)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/125_claude_umber_finch_dec2026/check_umber_finch.sh
bash check_umber_finch.sh --self-test   # 내장 자가진단부터
bash check_umber_finch.sh               # 이 컴퓨터 점검
```

```powershell
# Windows PowerShell
powershell -ExecutionPolicy Bypass -File .\check_umber_finch.ps1 -SelfTest
powershell -ExecutionPolicy Bypass -File .\check_umber_finch.ps1
```

스크립트가 하는 일:

- Claude Desktop의 `resources` 폴더에서 `umber-finch.bin` 유무·크기 확인
- `app.asar` 안의 문자열 개수: `umber-finch`, `umberFinch`, `sendUmberFinch`, `umberFinchAsk`, `device_check_token`, `4002574122`
- 사용자 데이터 폴더의 `umber-finch.json`, `umber-finch-2.json`, `umber-finch-3.json` 유무와 `logs/`의 `[umber-finch] worker forked` 줄 확인
- 종료 코드: `0` 없음 · `1` 발견 · `2` Claude Desktop 폴더를 못 찾음
- 경로를 직접 지정하려면: `bash check_umber_finch.sh` 앞에 `CLAUDE_RESOURCES_DIR=... CLAUDE_USER_DATA_DIR=...`, PowerShell은 `-ResourcesDir ... -UserDataDir ...`

> 결과 해석: 파일이나 흔적이 **없다**고 해서 아무 일도 없었다는 뜻은 아닙니다(로그 순환). **있다**고 해서 실제로 보고서가 전송됐다는 뜻도 아닙니다(공식 FAQ).

## 이 폴더의 파일

| 파일 | 설명 |
|---|---|
| `README.md` / `README_en.md` | 이 문서 / English version |
| `check_umber_finch.sh` | macOS·Linux·Git Bash용 읽기 전용 점검 스크립트 (`--self-test` 내장) |
| `check_umber_finch.ps1` | Windows PowerShell용 동일 로직 스크립트 (`-SelfTest` 내장) |

## 출처

- [BleepingComputer — Anthropic removes Claude app system scanner after privacy backlash](https://www.bleepingcomputer.com/news/security/anthropic-removes-claude-app-system-scanner-after-backlash/) (Bill Toulas, 2026-12-28 10:23 AM ET)
- [LiteLoaderCC/claude-risk-control-report](https://github.com/LiteLoaderCC/claude-risk-control-report) — [README.en.md](https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/README.en.md), [evidence/umber-finch/README.md](https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/evidence/umber-finch/README.md), [docs/device-check-umber-finch-conclusions.md](https://github.com/LiteLoaderCC/LiteloaderCC/blob/main/docs/device-check-umber-finch-conclusions.md) (2026-12-25~28)
- [anthropics/claude-code Issue #121066](https://github.com/anthropics/claude-code/issues/121066) — "[Desktop] Umber Finch device check: please publish what was collected, how many accounts, retention, and user controls" (CTCycle, 2026-12-28 12:19 UTC 개설, open)
- Addy Osmani X 게시물: <https://x.com/addyosmani/status/2137276318526148657> (2026-12-27 19:55 UTC) 및 같은 날 후속 답글
- [Claude Help Center — Removing a fraud prevention test from Claude](https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude) (2026-12-29 KST 업데이트 확인)
- 교차 확인: Lali Publications (2026-12-28 18:37 UTC), Tom's Hardware (2026-12-28 15:05 UTC), Cybernews (2026-12-28 11:15 UTC), Traictory (2026-12-29 12:00 UTC), steamdb.com (2026-12-28), The Next Web (2026-12-28), Business Insider (2026-12-28), sysnote (2026-12-28)
- 커뮤니티 점검 스크립트(다른 구현): [LayoutXML/Umber-Finch-check](https://github.com/LayoutXML/Umber-Finch-check)

## 면책

- 위 분석은 LiteLoaderCC의 공개 역공학·캡처(자체 계정, 자체 기기)와 앤트로픽의 공개 발표에 기반합니다. 서버 내부 코드나 실제 계정별 전송 내역은 공개되지 않았습니다.
- `153개 조회 · 136개 항목`은 오프라인 `node.exe` 실행 결과이고, 실제 계정에서 전송된 내용의 증거가 아닙니다. `26개 검사 · 20개 직접 필드 · 8,291바이트 암호문`은 2026-12-25 캡처된 세션 하나의 숫자입니다.
- 이 저장소와 스크립트는 비공식이며 Anthropic과 관련이 없습니다.
