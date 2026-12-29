# 125편 `FINCH` — Claude Desktop `umber-finch.bin` 출처·검증 노트

- 작성·캡처 시각: 2026-12-29 13:04~13:30 KST (Asia/Seoul)
- 상태: **발행 완료 (2026-12-29 19:30 정규 슬롯)** — 인스타그램 `https://www.instagram.com/p/Dhh3r5ZI92Z/` · Threads 1/3 `https://www.threads.com/@devsecops.kr/post/Dhh39oyH6T0` → 2/3 `https://www.threads.com/@devsecops.kr/post/Dhh4Eq-Hy0D` → 3/3 `https://www.threads.com/@devsecops.kr/post/Dhh4MdMn0K2` · GitHub `125_claude_umber_finch_dec2026` 커밋 `757f8c5` · `FINCH` DM 규칙 등록
- 검수 기준 시점의 최신 사실: 2026-12-29 00:52 UTC경(= KST 09:52경) Claude Help Center 공식 글이 게시됨. 브리프("Dec 28 기준 공식 발표 없음")보다 하루 뒤 늦게 나온 공식 입장이므로, 슬라이드 7과 캡션·Threads에 **공식 글을 반영**했다(아래 "브리프와 달라진 점" 참고).

---

## 1. 1차 출처 (URL · 게시/확인 시각 · 이 편에서 쓴 내용)

### ① BleepingComputer — 기사
- URL: https://www.bleepingcomputer.com/news/security/anthropic-removes-claude-app-system-scanner-after-backlash/
- 작성: Bill Toulas · 게시 2026-12-28 10:23 AM ET (검색 인덱스 2026-12-28 15:23 UTC)
- 원문 화면 캡처: 2026-12-29 13:05 KST (`sources_captures/raw/01_bleepingcomputer_article_20261228.png`) — 제목·바이라인·날짜 줄만 크롭(`crops/headline_01_bleepingcomputer.png`)
- 이 편이 쓴 내용: 제목("Anthropic removes Claude app system scanner after privacy backlash"), "researcher captured a live exchange on December 25, confirming that the client submitted 20 information fields in an 8,291-byte encrypted report", "153 native system queries / 136 data fields", "kbd/mouse activity counts, no evidence of actual keystrokes", "20.3155.2 removed, Linux had none".

### ② LiteLoaderCC — 역공학 보고서 (GitHub)
- 저장소: https://github.com/LiteLoaderCC/claude-risk-control-report
- 영문 README: https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/README.en.md
- 증거 README: https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/evidence/umber-finch/README.md
- 상세 분석: https://github.com/LiteLoaderCC/LiteloaderCC/blob/main/docs/device-check-umber-finch-conclusions.md (정리 2026-12-25, 12-25·12-28 갱신)
- 원문 화면 캡처: 2026-12-29 13:06 KST (`raw/03_liteloadercc_repo_20261229.png`) — README 제목·부제만 크롭(`crops/headline_03_liteloadercc_readme.png`). 슬라이드에는 쓰지 않음(표지 캡처 3장은 BleepingComputer·GitHub #121066·Claude Help Center).
- 이 편이 쓴 내용(핵심 수치):
  - `resources/umber-finch.bin`: `19.39161.4` 191,337 B, `20.3155.1` 255,597 B. 버전별 고정.
  - 컨테이너: `u32_be(L) | nonce[12] | ciphertext[L-28] | tag[16]`, 서로 배타적인 후보 블록 4개(20.3155.1)·3개(19.39161.4). grant[0:32]로 블록 1만 인증. 평문 62,530 B = descriptor 814 B + wasm 61,712 B (20.3155.1); 62,265 B / wasm 61,447 B (19.39161.4), descriptor 동일.
  - 같은 grant가 19.39161.4 블록 1도 열음 → 키는 버전 고정이 아니라 cohort/계정/회전 배포로 추정.
  - 실행 조건: 1p(자사) 계정만, 3p 제외, 원격 gate `4002574122`, 로그인 후 30초 타이머(OAuth 후 ~45초), 일반 launch는 계정당 ~24시간 1회, sign_in/grant 경로는 제한 없음.
  - 2026-12-25 21:59:53 CST(05:59 PT / 13:59 UTC) 캡처: 첫 `POST /api/organizations/{org}/device_check_token` → HTTP 200, 1,136 B JSON(`c` 64자 · `v` 26개 · `u` [1] · `g` 894자 base64url = 670 B grant). 21:59:55 최종 `a:2` 제출 → HTTP 204(`r` 20 facts · `n` 11,055자 base64url = 8,291 B · `k` d39 TPM 증명, 태그 `umber-finch-p384` · `e` []).
  - 오프라인 harness(node.exe, 일부 given=자리표시자): 153회 네이티브 ask → 136필드 보고서 JSON. **"does not represent any real Claude run."**
  - 8,291 B는 고정 길이(모든 질의를 가짜 값으로 돌려도 8,291 B).
  - 5초 키보드·마우스 **횟수**만, 키 내용·마우스 좌표는 안 읽음.
  - 20.3155.2 (macOS arm64 DMG 279,048,383 B · Windows x64 Squirrel 283,837,600 B) 바이트 검색: `umber-finch.bin` 없음, `app.asar`에서 `umber-finch`·`umberFinch`·`sendUmberFinch`·`umberFinchAsk`·`device_check_token`·`4002574122` 0건, `heavy-work-worker`에 `umberFinchAsk` 없음. `ion-dist.asar`엔 `device_check_token` 1건(session_report 관련, 무관). `app.asar`에 `device_check_unavailable` 문자열 1건은 남음.
  - Linux에는 없었음.

### ③ anthropics/claude-code Issue #121066
- URL: https://github.com/anthropics/claude-code/issues/121066
- 개설: CTCycle, 2026-12-28 12:19 UTC · 상태 open (2026-12-29 13:07 KST 확인, 업데이트 2026-12-28 23:38 UTC) · 라벨 question / area:security / area:desktop
- 원문 화면 캡처: 2026-12-29 13:05 KST (`raw/02_github_issue_121066_20261229.png`) — 제목·Backlog 배지만 크롭(`crops/headline_02_github_issue.png`), 본문은 캡처하지 않음(슬라이드 4의 도해는 자체 제작).
- 이 편이 쓴 내용: 이슈 제목 문구, 남은 질문 3개(136필드 중 실제 전송분·26개 검사 목록 / 보관·삭제·제재 연계 / 4개 중 열린 1개·나머지 3개·DPIA).
- 코멘트(참고, 슬라이드 미사용): kevinmerz33-ctrl(2026-12-28 19:12 UTC) — 독일 소규모 회사 Windows PC 점검. 19.9903.1엔 없음, 19.28495.1~20.3155.1엔 있음, 20.3155.2엔 없음. sign-in/launch 경로에서 첫 요청 전에 user data 폴더에 `umber-finch.json`을 쓴다고 보고. mp9hp2yb47-droid(19:17 UTC) — macOS 코드 분석(사람/소프트웨어 입력 구분 가능, 별도 소형 연결), rentry.co/3qr35776. gfx(23:38 UTC) — 모바일 앱 여부 질문.

### ④ Addy Osmani X 게시물 (개인 계정)
- URL: https://x.com/addyosmani/status/2137276318526148657
- 시각: 2026-12-27 19:55 UTC = 같은 날 14:55 ET(미국 동부) = KST 2026-12-28 04:55
- 원문:
  > "This was a test on some Claude Desktop accounts to help us catch account farms and people who resell access to Claude, which is against our policy. It didn't read your chats and we've turned off the test. We'll share more about how it works if we decide to make this part of our abuse prevention."
- 후속 답글(같은 날, 약 7시간 뒤 2026-12-28 02:38 UTC):
  > "I was not involved in the set of changes here being made, but did push for them to be turned off as soon as I learned about them today. I've asked that we hold a higher bar in the future."
- 캡처: X 본문 페이지는 로그인 오버레이로 글자가 흐려져 슬라이드에 못 씀(`raw/05b_x_post_loginwall_20261229.png`). 공식 임베드(Tweet.html)는 "…make this part of our" 뒤가 잘려 전체 문장이 안 나옴(`raw/05_x_addyosmani_embed_20261227.png`). → **슬라이드 6은 자체 제작 인용 카드**로 전체 원문·한국어 요약을 싣고, 출처를 "Addy Osmani @addyosmani · X 개인 계정 · 2026-12-27 19:55 UTC"로 명시.
- 개인 계정 글이라는 점: 기사들(Business Insider·Lali Publications 등)이 모두 "personal post, not an official Anthropic statement"로 명기. 공식 공지는 ⑤의 Help Center 글.

### ⑤ Claude Help Center — 공식 글 (신규 확인)
- URL: https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude
- 제목: "Removing a fraud prevention test from Claude" · 화면 표시 "Updated today" (캡처 2026-12-29 13:06 KST). 검색 인덱스 타임스탬프 2026-12-29 00:52 UTC.
- 원문 화면 캡처: `raw/04_claude_help_center_20261229.png` — 제목·"Updated today" 줄만 크롭(`crops/headline_04_claude_help.png`). **표지 카드 3번 + 슬라이드 7 상단에 사용.**
- 이 편이 쓴 내용:
  - "updated Claude Desktop to remove a recent fraud prevention test we ran across fewer than 10% of Free, Pro, Max, and Ultra accounts. We did not run this test on Team or Enterprise accounts. The test did not read your chats, documents, or anything you typed… deleting the information collected"
  - "The test ran in Claude Desktop from December 15 to 27 and reached fewer than 10% of Free, Pro, Max and Ultra accounts… never ran on Team or Enterprise plans, API accounts, or Claude Code in the terminal."
  - "this code was broader than the test required, and could have allowed for access to data that we did not collect."
  - 수집 목록: device identifiers(Machine IDs, serial numbers, TPM public keys — hashed on device), hardware, system & security settings(OS version, disk encryption status, antivirus status), network settings(VPN/proxy), region settings, device setup(remote access/managed), specific tools(device disguise). "couldn't control your device."
  - 모바일: "Our iOS and Android apps also included code related to a similar test. Those are also turned off and no longer collecting data… deleting… Upcoming iOS and Android app updates will remove the related code."
  - 버전 FAQ: stable **20.3155.2**; latest **20.9373.0+**; staggered **19.39161.8+**. Linux apt: `sudo apt update && sudo apt upgrade`.
  - "If I see a file named Umber Finch, is that a sign that my data has been collected? No… Claude Desktop created it when it asked our servers for permission to run the check, before collecting anything."

### ⑥ Lali Publications (교차 확인)
- URL: https://lalipublications.hashnode.dev/claude-desktop-s-hidden-umber-finch-device-check-what-an-anthropic-engineer-said-on-x
- 게시: 2026-12-28 18:37 UTC
- 확인 내용: Osmani는 개인 계정 글(프로필 "Claude Code @anthropicai"), 2026-12-27 기준 anthropic.com/news·@AnthropicAI 공식 발표 없음(그날 9:59 AM PT), 후속 답글 원문, "does not represent any real Claude run" 인용.

### ⑦ 2차 교차 확인 (슬라이드 문구에는 미인용, 사실 확인용)
- Tom's Hardware — https://www.tomshardware.com/tech-industry/artificial-intelligence/anthropic-disables-hidden-claude-desktop-device-inspection-test-following-spyware-accusations-umber-finch-component-could-tally-keypresses-check-open-ports-and-scan-hardware-to-detect-misuse (2026-12-28 15:05 UTC) — 153 queries, 19.39161.4 static, 19.39161.8 rollback.
- Cybernews — https://cybernews.com/security/anthropic-claude-desktop-umber-finch-tracking/ (2026-12-28 11:15 UTC) — "It didn't read your chats, and we've turned off the test."
- Traictory — https://traictory.com/news/2026-12-29-claude-desktop-umber-finch-scanner (2026-12-29 12:00 UTC) — 1,136 B JSON, 64자 challenge, 26 checks, 670 B grant, 814 B descriptor, 61,712 B wasm, "Static code shows capability; a capture shows one run…".
- steamdb.com — https://steamdb.com/en/ai/claude-desktop-umber-finch-device-check (2026-12-28) — 버전표(19.28495.0~20.3155.1엔 있고 19.39161.8·20.3155.2엔 없음), 타임라인(12-15 첫 등장, 12-25 13:59 UTC 캡처, 12-27 19:55 Osmani 확인, 12-28 03:03 20.3155.2 게시), 후속 트윗 원문.
- sysnote — https://sysnote.net/news/claude-desktop-s-hidden-umber-finch-device-check-anthropic-s-addy-osmani-says-th (2026-12-28 05:06 UTC) — 153/136은 오프라인 결과(자리표시자 입력), 2차 답글 02:38 UTC.
- Business Insider — https://www.businessinsider.com/anthropic-claude-desktop-app-test-privacy-backlash-2026-12 (2026-12-28 16:55 UTC) — "I've asked that we hold a higher bar in the future."
- The Next Web — https://thenextweb.com/news/claude-desktop-hidden-device-check-umber-finch-anthropic (2026-12-28 15:48 UTC) — 20.3155.2·19.39161.8 제거, 20.3155.1(12-24)엔 남음.
- LayoutXML/Umber-Finch-check (커뮤니티 점검 스크립트) — https://github.com/LayoutXML/Umber-Finch-check — 영향 버전 범위(19.28495.x, 19.39161.0~.7, 19.56994.x, 20.3155.0~.1에서 제거는 19.39161.8·20.3155.2), `umber-finch.json`·`umber-finch-2.json`·`umber-finch-3.json`, 로그 줄 `[umber-finch] worker forked`. 우리 `check_umber_finch.sh`의 추적 파일·로그 패턴은 이 공개 스크립트와 Issue #121066 코멘트에서 확인한 이름을 사용(코드는 독자 작성).

---

## 2. 브리프와 달라진 점 (반드시 확인)

| 항목 | 브리프 | 확인된 사실 (2026-12-29 13:xx KST) | 이 편의 처리 |
|---|---|---|---|
| 공식 발표 | "Dec 28 기준 공식 발표 없음, Osmani 개인 글만" | **2026-12-29 00:52 UTC경 Claude Help Center 공식 글 게시** | 슬라이드 7에서 공식 글 반영(10% 미만·12/15~27·삭제 중·채널별 버전). 슬라이드 6은 Osmani 개인 글 그대로 유지하고 "개인 계정 트윗" 명시 |
| HTTP 코드 | "returning HTTP 204" | 첫 `device_check_token` 응답은 **HTTP 200**(1,136 B JSON: c·v·u·g), 2초 뒤 최종 `a:2` 제출이 **HTTP 204** | 슬라이드 3은 서버 응답(200) → 전송(204)으로 나눠 표기, 슬라이드 5 터미널에 200/204 모두 표기 |
| "계정 수" 미답 | "How many accounts were hit? 미답" | 공식 글: Free·Pro·Max·Ultra 계정 **10% 미만**, 12/15~27, Team/Enterprise/API/CLI 제외. 정확한 수치는 여전히 미공개 | 슬라이드 7·캡션·Threads 반영, 슬라이드 8 질문은 "정확한 계정 수·136개 중 실제 전송분"으로 유지 |
| 19.39161.8 | 제거 버전으로 기재 | LiteLoaderCC 바이트 검증은 20.3155.2에 대해 수행. 19.39161.8은 공식 FAQ(staggered 채널 ≥19.39161.8)와 다수 매체·steamdb·LayoutXML 보고 | 슬라이드 7 버전 스트립에 stable/latest/staggered 3채널로 표기, 0건 검증은 20.3155.2로 한정 |
| 크기 표기 | 255,597 bytes | 일치. 19.39161.4는 191,337 bytes, 평문 62,530 B(wasm 61,712 B + descriptor 814 B) | 슬라이드 2에 반영 |
| "153 native queries / 136 fields" | 오프라인 구분 강조 | 일치(연구진 "does not represent any real Claude run") | 슬라이드 4 하단 앰버 박스 + 출처·캡션·README에 명시 |
| 5초 키보드·마우스 | "counts only" | 일치(키 내용·마우스 좌표 안 읽음) | 슬라이드 4에 "횟수만 — 키 내용은 안 읽음" |

---

## 3. 슬라이드 ↔ 출처 대조표

| # | 슬라이드 핵심 문구 | 근거 |
|---|---|---|
| 1 | 표지: "클로드가 만든 스파이웨어?? / 파일 하나 뜯어봤더니 153개 조회 · 136개 항목 / 앤트로픽: 개인 계정 10% 미만 테스트 · 지금은 삭제 중" | ①②③⑤ (사용자 요청 문구를 훅으로 사용, 물음표 2개로 질문 형태 유지) |
| 2 | "설치 폴더에 잠긴 파일 하나" — 20.3155.1·19.39161.4, 191,337→255,597 B, macOS 동일 모듈, Linux 없음, AES-256-GCM, wasm 61,712 + descriptor 814 | ② |
| 3 | "로그인 30초 뒤, 서버가 열쇠를 보낸다" — 1p, 3p 안 돎, 하루 한 번, 원격 스위치 4002574122, 검사 v 26개, grant 670 B, 8,291 B · HTTP 204 | ② (2026-12-25 캡처) |
| 4 | "153개 조회 · 136개 항목 뭘 묻나" — MachineGuid·SQM MachineId·TPM 공개키 / Secure Boot·BitLocker·Defender / 로드된 모듈·열린 TCP 포트·RDP/SSH·도메인 가입·사용자명·환경변수·hosts / VM·후킹 도구 / 5초 키보드·마우스 횟수만 / "does not represent any real Claude run" | ②③ |
| 5 | "12월 25일, 실제로 잡힌 세션 하나" — 21:59:53 → 200 · 1,136 B · c 64 · v 26 · grant 670 B / 21:59:55 → 204 · r 20 · n 8,291 B · d39 TPM attest / 8,291 B 고정 길이 | ②④ (Bleeping·Traictory 교차) |
| 6 | "앤트로픽 엔지니어가 X에 답했다" — Osmani 원문·한국어 요약, 후속 트윗, "개인 계정 트윗이었다" | ④⑥ |
| 7 | "공식 입장: 계정 10% 미만, 삭제 중" — Help Center 헤드라인 캡처, 12/15~27·10% 미만·CLI 제외·iOS/Android·"코드가 필요했던 범위보다 넓었다"·데이터 삭제 중·채널별 버전(20.3155.2 / 20.9373.0+ / 19.39161.8+)·app.asar 0건·"파일 있다고 수집된 건 아니다" | ⑤② |
| 8 | "136개 중 실제로 뭐가 나갔나" — Issue #121066 질문 3개, 업데이트 안내(≥20.3155.2), FINCH CTA, umber-finch.json 질문, 정리본 폴더명 | ③⑤⑦ |

---

## 4. 사실 표기 메모(혼동 주의)

- **HTTP 200 vs 204**: 위 표 참고. "204"만 쓰면 첫 응답(1,136 B JSON)을 놓친다.
- **"26 checks"의 성격**: 서버가 이번 회차에 요청한 목록(`v`)이다. 26개 검사의 개별 이름은 LiteLoaderCC도 공개하지 않았다(steamdb 정리). 136개 필드와의 대응 관계도 미공개.
- **"20 information fields"**: `r`의 20개 facts. BleepingComputer는 "20 information fields in an 8,291-byte encrypted report"로 조금 뭉개 썼지만, 원 보고서는 `r` 20 facts와 `n` 8,291 B worker 출력을 별개로 적는다. 우리 슬라이드는 "facts 20개 · 암호문 8,291 B"로 분리 표기.
- **8,291 B 고정**: 모든 질의에 가짜 값을 돌려도 8,291 B → 길이로 내용을 추정할 수 없음.
- **"153 queries / 136 fields"**: 오프라인 `node.exe` 실행, `given`에 자리표시자. "연구진이 실제 Claude가 보낸 내용이 아니다라고 명시".
- **macOS**: LiteLoaderCC가 macOS는 `19.39161.7`을 정적 분석했고, steamdb·@WildVariable01에 따르면 macOS 19.28495.1·19.39161.7·19.56994.1·20.3155.1 패키지에 Windows와 같은 크기·체크섬의 파일이 있었고 19.39161.8·20.3155.2엔 없다. Apple DeviceCheck/App Attest를 쓰는 Mac 빌드 관련 주장(WildVariable)은 별도 검증 데이터가 없어 슬라이드에 쓰지 않음.
- **Linux**: LiteLoaderCC "not found in the Linux version". 단 NextWeb은 12-15 Linux 릴리스에서 처음 파일을 찾았다고 보도 → 표기 충돌이 있어 슬라이드는 "Linux에는 없었다"(Bleeping·LiteLoaderCC 기준, 20.3155.2에서 0건 확인)로 씀. README에는 "Linux 패키지에는 없었음"으로 같은 톤.
- **"spyware"**: 사용자의 훅. 앤트로픽·연구진 모두 스파이웨어라 부르지 않고, 대화·문서·입력 내용은 안 읽었다고 밝힘. 표지는 물음표로만 두고 본문에서 사실을 분리.
- **"AI 티" 회피**: 표지 "클로드가 만든 / 스파이웨어??"는 사용자 문구 그대로. 본문은 쉼표 호흡·대구법·"결론부터" 류 표현 없이 사실 위주로 작성.

---

## 5. 원문 캡처 범위·저작권

- 캡처 도구: 이 환경의 Chrome 브라우저(뷰포트 1920×945), 2026-12-29 13:05~13:07 KST.
- `raw/` 5장 + 로그인벽 1장:
  - `01_bleepingcomputer_article_20261228.png` → `crops/headline_01_bleepingcomputer.png` (제목 2줄 + By Bill Toulas + 날짜·시각 줄)
  - `02_github_issue_121066_20261229.png` → `crops/headline_02_github_issue.png` (이슈 제목 3줄 + #121066 + Backlog 배지)
  - `03_liteloadercc_repo_20261229.png` → `crops/headline_03_liteloadercc_readme.png` (README 제목 "他们到底在看你什么？" + 부제) — 슬라이드 미사용
  - `04_claude_help_center_20261229.png` → `crops/headline_04_claude_help.png` (브레드크럼 + 제목 + "Updated today")
  - `05_x_addyosmani_embed_20261227.png` / `05b_x_post_loginwall_20261229.png` — 참고용(슬라이드 미사용)
- 원칙: **헤드라인·제목 줄만** 크롭. 본문 문단, 보도사진, 기자 얼굴, 아바타 이미지, 로고 이미지 0건. "Copy for LLM" 버튼은 헤드라인 캡처 우하단에 일부 들어감(UI 버튼, 제거하지 않음).
- 표지 배경: `images`로 생성한 텍스트 없는 어두운 노트북 사진(`assets/bg_cover_dark.png`, 864×1152 → 4:5 크롭·감광). 사람·글자·로고 없음. 실제 사진·보도사진 아님.
- 슬라이드 2·3·4·5의 터미널·도해·인용 카드는 전부 자체 제작(코드 렌더).
- 슬라이드 6 인용 카드는 X 임베드가 전체 문장을 잘라 실을 수 없어 **자체 제작**(전체 원문 + 출처·계정·시각 표기).

---

## 6. 미확인·한계

- 정확한 대상 계정 수(비율만 "10% 미만"), 26개 검사의 항목별 이름, 136개 필드와 153개 조회의 1:1 대응은 공개되지 않음.
- 나머지 암호 블록 3개(20.3155.1 기준)의 내용 미확인.
- 수집 데이터의 정확한 삭제 완료 시점·보존 기간(법적 보존 예외) 미공개.
- iOS·Android의 "비슷한 테스트" 코드 내용·기간·대상은 공식 글이 "비슷한 테스트"라고만 밝힘.
- 중국어·영어 외 커뮤니티 주장(예: macOS DeviceCheck/App Attest claim, LiteLoaderCC 탐지 여부)은 1차 확인 부족으로 슬라이드에 미사용.
- 20.3155.2의 릴리스 노트에는 제거 언급이 없음(steamdb: "This is an update to 20.3155.1.").
- 본 편은 2026-12-29 19:30 정규 슬롯에 발행 완료했다(`FINCH` DM 규칙 등록·GitHub 폴더 `125_claude_umber_finch_dec2026` 푸시 완료).

---

## 7. v3 추가 캡처·문구 메모 (2026-12-29 13:50~14:10 KST)

- 사용자 피드백: `"너무 반말이고 뒤에 내용에도 실제 사진자료나 영상자료 있으면 넣어줘"` → 슬라이드 2~8을 해요체로 다시 쓰고, 뒤 슬라이드에 실제 화면 캡처를 넣었다. 표지(1번)는 v1 그대로.
- 추가 캡처 상세(파일·크롭 좌표·캡처 시각): `sources_captures/v3_raw/CAPTURE_NOTES_v3.md`
  - 2번: LiteLoaderCC 저장소 헤더·파일 트리(`evidence/umber-finch` 폴더 행) — 같은 저장소 1차 출처 ②의 화면.
  - 4번: BleepingComputer "Extensive data collection" 단락의 문장 1개(153 native queries → 136 data fields) — 1차 출처 ①.
  - 5번: LiteLoaderCC `docs/images/intro-evidence.en.svg` 영문 공개 도해(26 checks requested | offline 153 → 136 fields) — 1차 출처 ②. 슬라이드에는 "연구진이 공개한 그림 그대로 — 실제 계정 기록은 아니에요" 문구로 실험실 결과임을 명시.
  - 6번: X @addyosmani 게시물 원문 전체(2026-12-27 19:55 UTC 글) — 1차 출처 ④. v1 임베드 잘림 문제를 페이지 직접 캡처로 해소. 아바타(프로필 사진)는 게시물 작성자 본인 것이며 보도사진·기자 얼굴 아님.
  - 7번: Claude Help Center 제목 줄 캡처 — v1/v2 그대로(1차 출처 ⑤).
  - 8번: anthropics/claude-code Issue #121066 헤더(브레드크럼+제목+#121066+Backlog) — 1차 출처 ③.
- 문구는 사실 관계를 바꾸지 않고 종결만 해요체로 바꿨다(예: "있었다→있었어요", "돌았다→돌았어요", "없다→없어요", "아니에요"). 5번 26개 표기는 "26가지 검사" 그대로, 136개는 "최대 136가지" 그대로 유지.
- 검수 결과·대조표는 `qa/qa_v3.md`.
