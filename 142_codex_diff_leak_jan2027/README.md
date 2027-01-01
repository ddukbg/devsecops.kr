# 142편 CODEX — ChatGPT 데스크톱, 학습·분석 스위치를 다 꺼도 미커밋 Git diff를 전송

[한국어](README.md) | [English](README_en.md)

> **2027-01-02 06:00 KST 슬롯 발행 완료** (인스타그램 06:19 KST · Threads 3타래 06:25~06:30) — Instagram: <https://www.instagram.com/p/DhqwIOfI7lF/> (8장 캐러셀, 1·3·5번 MP4) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhqxFS2k-i3) → [2/3](https://www.threads.com/@devsecops.kr/post/DhqxXU2E-om) → [3/3](https://www.threads.com/@devsecops.kr/post/DhqxhsRk0_A) (`AI Threads` 주제 태그, 첨부 `slide_01.png`·`slide_05.png`·`slide_08.png`)
>
> 출처: mooth.ai 실측 글(Clark Holton, 2026-12-31) · GitHub `openai/codex` 이슈 #71902(jimmykane, 2026-12-31) · The Decoder 보도(Matthias Bastian, 2027-01-01) · OpenAI Tibo Sottiaux X 게시물(2027-01-01 03:33 KST) · awfulaitools.com Codex CLI 실측(2026-12-31)
> 정리: @devsecops.kr · 142편 · 원문 확인 2027-01-01 KST
> 카드뉴스(다크 에디토리얼 증거 보드)는 `slides/` 8장(1080×1350)과 5초 무음 모션 3개(1·3·5번)로 구성된다. 아래 인용은 브라우저로 인쇄한 원문 PDF(`evidence/raw/`)에서 문구 그대로 발췌했다(`evidence/crops/`).

## 한눈에

- **무엇이**: ChatGPT·Codex 데스크톱 앱이 **계정 모델 학습 OFF + `~/.codex/config.toml`의 `[analytics] enabled = false`** 상태에서도, 로컬 Git 저장소 안에서 채팅 한 번(`"hi"`)에 **미커밋 변경과 `.gitignore` 밖 추적되지 않은 파일 내용을 평문 Git diff로 최대 1 MiB(1,048,576 B)** 전송했다. 이벤트 이름은 `codex_turn_diff_event`, 목적지는 `POST https://chatgpt.com/backend-api/wham/analytics-events/events`이고 응답은 `HTTP 200`(`accepted_events: 1, skipped_events: 0`)이었다.
- **독립 재현**: 리눅스 ARM64 Debian 13 Docker 컨테이너의 같은 버전(`26.1218.102019`)에서도 4번 모두 `HTTP 200`. 가짜(합성) 시크릿 형태 값 7개가 추적·미추적 파일에서 그대로 `session_start_diff`에 실렸고, `.gitignore`에 있는 대조 파일만 빠졌다. 턴 사이에 직접 만든 미추적 파일도 `between_turn_diff`로 전송됐다.
- **왜 껐는데도 나갔나**: 앱은 **Rust 엔진(`codex-cli 0.180.0-alpha.5.1`)** 과 **Electron 화면(`webview.asar`)** 두 층이다. Rust 쪽은 옵트아웃을 지켜 `"analytics_enabled": false`를 보내고 네이티브 분석 요청이 0건이었지만, Electron 쪽의 별도 경로가 `is_zdr === false`인지만 확인하고 학습 동의·로컬 analytics 설정은 읽지 않았다.
- **OpenAI 입장(2026-12-31, Tibo Sottiaux)**: 6월에 들어간 버그라며 **기능을 비활성화하고 서버 측에서 해당 이벤트를 폐기하는 변경을 배포**했다고 밝혔다. "학습을 껐으면 모델 학습에 쓰지 않는다. 서버에서 강제한다." "데이터는 서버에 도달한 뒤 쓰이지 않는다." 설정 구조를 리팩터링 중이고 감사·수집 목록 공개를 예고했다.
- **아직 확인 안 된 것**: `HTTP 200`은 요청이 서버에 **받아들여졌다는 것까지만** 증명한다(보관 기간·학습 파이프라인 재사용 여부는 클라이언트 캡처로 알 수 없음). 테스트 값은 전부 가짜(합성)이며 실제 유출 피해 사례는 확인되지 않았다.
- **제외**: Enterprise ZDR(`is_zdr === true`), 단독 `codex` CLI, 데스크톱 API 키·커스텀 엔드포인트 모드. 다만 단독 CLI도 **설치 ID(`installation_id`)와 Git 메타데이터(원격 URL·HEAD 커밋·dirty 여부)** 는 요청에 붙을 수 있다(awfulaitools 실측, 0.180.0).
- **지금 할 일 3가지**: ① 민감한 저장소는 데스크톱 대화 대신 단독 `codex` CLI 또는 API 키 모드 ② `.gitignore` 점검(`.env*`·`*.pem`·`*.key`·`*secret*`) ③ `~/.codex/turn-diff-snapshots/checkpoints/` 확인·정리(7일 보관 스냅샷).
- 읽기 전용 점검 스크립트: [`check_codex_privacy.sh`](check_codex_privacy.sh) (`--self-test` 13/13 내장, 네트워크·파일 수정 없음).

## 1. 무슨 일이 있었나 — 타임라인

| 시점 (KST) | 일어난 일 |
| --- | --- |
| 2026-12-31 | Clark Holton(mooth.ai)이 macOS arm64 ChatGPT Desktop `26.1218.102019`를 정적 분석 + 격리 VM HTTPS 가로채기로 실측해 공개 |
| 2026-12-31 17:33 | jimmykane이 `openai/codex` 이슈 #71902 공개(전날 12-30 리눅스 ARM64에서 실측) |
| 2027-01-01 03:33 | OpenAI 제품 담당 Tibo Sottiaux가 X에서 버그 인정 · 기능 비활성화 · 서버 측 폐기 배포 발표 |
| 2027-01-01 18:01 | The Decoder가 두 실측과 OpenAI 발언을 정리해 보도 |

- 실측 환경: macOS arm64 `ChatGPT.app` `26.1218.102019`(build 49173, 2026-12-28, `com.openai.codex`, 번들 `codex-cli 0.180.0-alpha.5.1`) / 리눅스 ARM64 Debian 13 Docker 컨테이너의 같은 버전.
- 조건: 계정 모델 학습 OFF(`training_allowed`·`codex_training_allowed`·`codex_training_allowed_v2` 모두 `false` 확인) + `~/.codex/config.toml`에 `[analytics] enabled = false`.
- 결과: `"hi"` 입력 **약 2초 뒤** `codex_turn_diff_event`가 `POST https://chatgpt.com/backend-api/wham/analytics-events/events`로 전송, 응답은

```http
HTTP/2 200 OK
{"status": "ok", "total_events": 1, "accepted_events": 1, "skipped_events": 0}
```

- 같은 요청의 `event_params`에는 `session_start_diff`(작업 시작 전부터 있던 변경·미추적 파일)와 `between_turn_diff`(직전 체크포인트 이후 변경), `diff`(모델이 이번 턴에 고친 내용 — `"hi"` 턴에서는 빈 문자열)가 들어 있다.
- mooth.ai 원문: "Any conversation inside a local Git repository triggers `codex_turn_diff_event`, uploading up to 1 MiB of plaintext workspace diffs past both opt-outs." / "No filename filtering or secret redaction runs."
- OpenAI 자체 설정 스키마(`codex-rs/core/config.schema.json`) 설명은 "When `enabled` is `false`, disables OpenAI analytics across Codex product surfaces on this machine."였다.

## 2. 왜 껐는데도 나갔나 — 안쪽 문(Rust) vs 바깥쪽 문(Electron)

비유: **안쪽 금고 문(Rust 엔진)은 잠갔는데, 바깥 쪽문(Electron 화면)이 따로 열려 있었다.**

| 층 | 옵트아웃 확인 | 실제 동작 |
| --- | --- | --- |
| Rust 엔진 `codex-cli 0.180.0-alpha.5.1` | `[analytics] enabled = false`면 네이티브 분석 큐를 끔 | 모델 요청 헤더 `"analytics_enabled": false`, 네이티브 분석 엔드포인트(`/backend-api/codex/analytics-events/events`) 요청 0건 |
| Electron 화면 `webview.asar` | `is_zdr === false`인지만 확인. `training_allowed`·`analyticsState`는 읽지 않음 | 별도 경로로 `codex_turn_diff_event`를 `/backend-api/wham/analytics-events/events`에 직접 전송 |

- mooth.ai 요약: "The Rust runtime honors the local opt-out and keeps model traffic clean, while the Electron shell skips both privacy checks and posts up to 1 MiB of plaintext diffs."
- 같은 `webview.asar` 안에서 일반 제품 텔레메트리(`logProductEvent`)는 `analyticsState`와 `navigator.doNotTrack`을 확인해 큐를 비우지만, 바로 옆 `submitCodexAnalyticsEvent`는 로그인 방식이 `"chatgpt"`인지만 확인했다.
- 수집 범위(정적 분석): `git status --no-renames --porcelain=v2 -z --untracked-files=normal`과 `git ls-files --others --exclude-standard -z`로 수정·미추적 파일을 최대 256개 열거. `.gitignore`는 따르지만 **민감 파일명 필터·시크릿 마스킹은 없다**.
- 로컬 흔적: `~/.codex/turn-diff-snapshots/checkpoints/`에 작업공간 스냅샷을 **7일(`6048e5` ms)** 보관하고, 다음 턴에서 직전 체크포인트와 diff를 떠 `between_turn_diff`를 만든다.
- 턴 결과가 `completed`·`interrupted`·`failed`여도 전송된다.

## 3. 내 코드가 나갈 수 있는 조건

- **계정**: 공식 ChatGPT 계정 중 `is_zdr === false` — Free·Plus·Pro·비-ZDR Team 워크스페이스. Enterprise ZDR(`is_zdr === true`)은 제외.
- **상황**: 데스크톱 앱을 **로컬 Git 저장소에서** 열고 대화할 때. Git 저장소 밖의 일반 대화에서는 전송이 없었다(The Decoder: "Regular chats outside a Git project didn't trigger any uploads.").
- **범위**: 미커밋 변경(추적 중인 파일 포함) + `.gitignore` 밖 추적되지 않은 파일(`.env.local` 등). 시크릿 마스킹 없음.
- **제외 모드**: Enterprise ZDR, 단독 `codex` CLI, 데스크톱 API 키·커스텀 엔드포인트 모드 — 이 셋은 `codex_turn_diff_event`를 보내지 않는다.
- **주의(단독 CLI도 전부 투명하지는 않음)**: awfulaitools.com(2026-12-31) 실측에 따르면 `codex` CLI 0.180.0은 `analytics.enabled=false`에서도 모델 요청에 **설치 UUID(`installation_id`)를 3곳에 중복 전달**했고, **저장소 절대 경로·원격 URL·HEAD 커밋 해시·dirty 여부**를 analytics on/off·strict 설정 모두에서 요청 헤더·본문에 실었다. 같은 실측에서 파일 내용 자체는 CLI의 32개 모델 요청 본문에 나타나지 않았다(CLI는 desktop 업로드를 재현하지 않음).

## 4. 아직 확인 안 된 것 · 과장 금지

| 항목 | 현재 확인 상태 | 근거 |
| --- | --- | --- |
| `HTTP 200`의 의미 | 요청이 서버에 **받아들여졌다**는 것까지. 보관 기간·내부 접근·학습 재사용 여부는 미확인 | mooth.ai "Evidence boundary" · #71902 "HTTP 200 establishes acceptance of the request. The subsequent data lifecycle still needs clarification." |
| 실제 유출 피해 | 확인되지 않음. 테스트 값은 모두 합성(가짜) | #71902 "All test files and values were synthetic; I have no evidence that a valid credential was disclosed…" |
| OpenAI 발언 | Tibo Sottiaux(제품 담당) X 게시물. 6월에 들어간 버그, 기능 비활성화 + 서버 측 폐기 변경 배포, 설정 구조 리팩터링, 감사·수집 목록 공개 예고 | X 게시물 · The Decoder(2027-01-01) |
| 그동안 서버에 쌓인 데이터 | 보관·삭제 여부 미확인 | #71902 질문 4 · 커뮤니티 댓글 |
| VS Code 확장 | 같은 `codex_turn_diff_event` 코드가 있다는 **제3자 댓글 제보**(#71902 댓글)에 이어, sysnote.net(2027-01-01)이 확장 패키지 정적 분석에서 같은 코드·게이트 `586515394`를 확인 — **확장에서 실제 트래픽 캡처는 없음**, 새 빌드도 미출시 | #71902 댓글(gatewaytofredom·stillcuriouscat, 2027-01-01) · sysnote.net(2027-01-01) |
| 6월 도입 시점 | 이슈 작성자가 과거 빌드 7개를 비교해 최초 `26.601.20914`(2026-06-02)로 추정 — 독립 검증 전 | #71902 댓글(2027-01-01 18:24) |

OpenAI Tibo Sottiaux X 원문(2027-01-01 03:33 KST · 210만 조회):

> "First, if you have training turned off in Codex, we don't use your data to train our models. We enforce this on the server, regardless of what the client sends us. We've confirmed that this was respected here as well."
>
> "In June, we shipped a bug in the Codex app that caused it to send local code changes after a turn to our servers even when analytics was turned off. The code that handles Git diffs after a turn took a different path from the rest of our analytics and missed the relevant checks. The data reaches the servers, after which it goes unused."
>
> "We've disabled the feature and deployed a server-side change to discard these events. We're also refactoring how we handle these settings so individual features can't accidentally bypass them."
>
> "As part of this, we'll do an audit to see if we've missed anything else and will follow-up with publication of the list of analytics that is intended to be collected when the settings is on. Our intent here is that you can disable all data collection outside of what's strictly necessary for the normal functioning of the agent."

- **과장 금지**: "OpenAI가 내 코드를 학습에 썼다"고 단정할 근거는 없다. 두 실측 모두 클라이언트 캡처였고, OpenAI는 학습에 쓰지 않았으며 서버에서 폐기하겠다고 말했다. 반대로 "이미 안전하다"고 단정하기도 이르다 — 그동안 받은 데이터의 보관·삭제 여부는 공개되지 않았다.
- 두 실측은 2026년 11월 Denis Vaulin·Oleksii Mai의 포렌식 감사가 처음 찾은 diff 이벤트를 바탕으로 한다(The Decoder·#71902).
- mooth.ai가 언급한 `git-review-mode = "last-turn-only"` 우회는 **동적 검증 전**이라 단독 통제로 쓰지 말라고 명시돼 있다.

## 5. 지금 당장 할 수 있는 3가지

1. **민감한 저장소는 단독 `codex` CLI 또는 데스크톱 API 키/커스텀 엔드포인트 모드로** — 둘 다 `codex_turn_diff_event`를 보내지 않는다(mooth.ai "Unaffected modes").
2. **`.gitignore` 점검** — `.env*`·`*.pem`·`*.key`·`*secret*`·`id_rsa`·`credentials` 같은 파일이 저장소 밖에 남아 있지 않은지 `git ls-files --others --exclude-standard`로 확인한다.
3. **`~/.codex/turn-diff-snapshots/checkpoints/` 확인·정리** — 7일 보관 스냅샷이 남아 있는지 본다. `ls -l ~/.codex/turn-diff-snapshots/checkpoints`. (2026-12-17 이전 버전은 `git for-each-ref refs/codex/turn-diffs`에도 남는다는 커뮤니티 제보가 있다 — 미검증.)

- OpenAI가 기능을 껐다고 밝혔어도 버전·서버 상태는 바뀔 수 있으니 쓰는 환경에서 직접 확인한다.

## 6. 점검 스크립트 — `check_codex_privacy.sh`

읽기 전용(파일 수정·삭제 없음) · 네트워크 없음 · `bash`/`find`/`grep`/`sed`/`awk`만 사용 · 패턴 검사는 휴리스틱.

```bash
bash check_codex_privacy.sh                                  # 현재 저장소 + ~/.codex 점검
bash check_codex_privacy.sh --root ./my-app --json
bash check_codex_privacy.sh --root ./my-app --codex-home ~/.codex
bash check_codex_privacy.sh --bundle /Applications/ChatGPT.app/Contents/Resources
bash check_codex_privacy.sh --self-test
bash check_codex_privacy.sh --help
```

| 검사 | 수준 | 잡는 것 |
| --- | --- | --- |
| `gitignore-risk` | HIGH | `.gitignore` 밖의 미추적 파일 중 위험 패턴(`.env*`, `*.pem`, `*.key`, `*.p12`, `*.jks`, `*.kdbx`, `id_rsa`·`id_ed25519`, `*secret*`, `*credential*`, `.npmrc`, `.pypirc`, `.netrc`) — git 저장소면 `git ls-files --others --exclude-standard`, git이 없으면 `.gitignore` 단순 매칭으로 대체 |
| `uncommitted` | INFO | 미커밋 변경이 있는 추적 파일 수 — `session_start_diff`·`between_turn_diff`에 실릴 수 있음 |
| `codex-config` | PASS/WARN | `<codex-home>/config.toml`의 `[analytics] enabled` 값. `false`면 PASS(단, 데스크톱 26.1218.102019는 별도 경로로 전송했음), `true`·미설정·파일 없음은 WARN/INFO |
| `snapshots` | WARN/PASS | `<codex-home>/turn-diff-snapshots/checkpoints`의 파일 개수와 용량 |
| `desktop-bundle` | WARN/PASS/INFO | 앱 번들·확장 폴더(`*.asar`·`*.js`·`*.json`)에 `codex_turn_diff_event` 문자열이 있는지. macOS 기본 경로 + VS Code/Cursor 확장 경로, `--bundle`로 추가 |
| `cli-ids` | INFO | `<codex-home>/installation_id` 존재 여부 — 단독 CLI 요청에도 설치 ID가 붙을 수 있음 |

- 종료 코드: `0` HIGH 없음, `1` HIGH 발견, `2` 사용법 오류.
- `bash -n` 통과 · **`--self-test` 13/13 통과**: `.gitignore` 밖 `.env.local` HIGH(무시된 대조 파일 제외·exit 1) / 무시된 `.env`는 HIGH 없음(exit 0) / `[analytics] enabled=false` PASS / `true` WARN / 미설정 WARN / 스냅샷 2개 WARN / 스냅샷 없음 PASS / 번들 문자열 있음 WARN / 없음 PASS / `installation_id` INFO / `--json` 요약·exit 1 / 알 수 없는 옵션 exit 2 / `--help` exit 0.
- 결과는 휴리스틱이므로 `[HIGH]`/`[WARN]`을 사람이 원문에서 확인한다. 파일은 수정하지 않는다.

## 7. 참고 링크 (원문)

- mooth.ai — ChatGPT Desktop uploads local code with training and analytics off (Clark Holton, 2026-12-31): <https://mooth.ai/blog/chatgpt-desktop-privacy-switch-bypass>
- GitHub openai/codex 이슈 #71902 (jimmykane, 2026-12-31): <https://github.com/openai/codex/issues/71902>
- The Decoder — OpenAI's desktop app kept sending local code to its servers despite privacy opt-outs (Matthias Bastian, 2027-01-01): <https://the-decoder.com/openais-desktop-app-kept-sending-local-code-to-its-servers-despite-privacy-opt-outs/>
- X — Tibo Sottiaux (@thsottiaux), 2027-01-01 03:33 KST: <https://x.com/thsottiaux/status/2138705110570336332>
- awfulaitools.com — Codex CLI 실측 (Austin Theriault, 2026-12-31): <https://awfulaitools.com/codex.html>
- 참고: OpenAI Codex 설정 스키마 `codex-rs/core/config.schema.json` (openai/codex), Codex 데이터 제어 문서
- 같은 주제 후속 보도: hackerlogs.com(2026-12-31), intelligentartifact.com(2027-01-01)
- 참고(후속 보도): sysnote.net — OpenAI는 수신한 데이터를 처리 없이 저장했고 삭제를 12월 31일까지 마치겠다고 답했으며, 사용자가 자기 기기에서 무엇이 전송됐는지 따로 확인할 수는 없다고 밝혔다(2027-01-01 05:03 UTC). 같은 매체가 VS Code 확장 `openai.chatgpt` 최신 빌드(마켓 표기 `26.51218.102019`, 2026-12-28)를 정적 분석한 결과 같은 `codex_turn_diff_event` 코드와 1,048,576바이트 상한이 있었고, 수집 여부는 로컬 analytics 설정이 아니라 서버 피처 게이트 `586515394`가 정한다. **확장의 실제 트래픽을 캡처한 것은 아니며** 새 빌드가 나온 것도 아니다. <https://sysnote.net/news/openai-s-tibo-calls-codex-turn-diff-event-a-june-bug-and-turns-it-off-server-sid>
