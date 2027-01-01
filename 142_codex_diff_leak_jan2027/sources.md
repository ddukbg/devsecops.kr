# 142편 `CODEX` — 출처·팩트 대조표 (2027-01-01 KST 제작 · 2027-01-02 06:00 KST 발행)

**주제**: ChatGPT·Codex 데스크톱 앱이 모델 학습·로컬 analytics 스위치를 모두 끈 상태에서도 미커밋 Git diff(최대 1 MiB)를 `codex_turn_diff_event`로 전송 — OpenAI는 6월 버그라며 기능 비활성화·서버 측 폐기를 발표
**원문 확인 시각**: 2027-01-01 21:28~21:31 KST (익명 브라우저로 4개 원문 페이지를 직접 열어 인쇄 PDF로 보관 → `evidence/raw/`)
**템플릿**: 다크 에디토리얼 증거 보드 (직전 3편: 139 풀블리드 빨강 속보형 · 140 시안 키노트 빅 넘버 · 141 골드 오브 미니멀 → 142 딥 슬레이트 + 에메랄드/민트 + 고정형 증거 카드)

---

## 1. 1차·실측 원문

### ① mooth.ai — ChatGPT Desktop uploads local code with training and analytics off (Clark Holton, 2026-12-31)

- URL: <https://mooth.ai/blog/chatgpt-desktop-privacy-switch-bypass>
- PDF: `evidence/raw/mooth_browserpdf.pdf` (브라우저 PDF 저장, 14쪽) · Ctrl+P 인쇄본 `evidence/raw/mooth_printed.pdf`
- 대상: macOS arm64 **ChatGPT Desktop `26.1218.102019`** (build 49173, 2026-12-28, `com.openai.codex`, 번들 `codex-cli 0.180.0-alpha.5.1`)
- 방법: Electron 번들(`app.asar`·`webview.asar`) 정적 역공학 + 격리 VM에서 HTTPS 트래픽 가로채기, 합성(synthetic) 파일만 사용
- 조건: 계정 모델 학습 OFF(`training_allowed`·`codex_training_allowed`·`codex_training_allowed_v2` 모두 `false`) + `~/.codex/config.toml`의 `[analytics] enabled = false`
- 결과: `"hi"` 한 단어 입력 → 약 2초 뒤 `codex_turn_diff_event`가 `POST https://chatgpt.com/backend-api/wham/analytics-events/events`로 전송, `HTTP 200`(`{"status": "ok", "total_events": 1, "accepted_events": 1, "skipped_events": 0}`)
- 수집 범위: 미커밋 변경(추적 중 파일 포함), ChatGPT 밖에서 만든 파일, `.gitignore` 밖 미추적 파일(`.env.local` 등) — 최대 1 MiB(1,048,576 B), 최대 256개 파일 열거, 파일명 필터·시크릿 마스킹 없음, 턴 결과 `completed`·`interrupted`·`failed` 모두 전송
- 로컬 흔적: `~/.codex/turn-diff-snapshots/checkpoints/`에 7일(`6048e5` ms) 스냅샷 → 다음 턴 `between_turn_diff`
- 자격 조건: `git-review-mode` ≠ `last-turn-only`, Statsig 게이트 `586515394`, `is_zdr === false`(또는 내부 직원). 학습 동의(`training_allowed`)·`analyticsState`는 읽지 않음
- 제외: Enterprise ZDR(`is_zdr === true`), 단독 `codex` CLI, 데스크톱 API 키·커스텀 엔드포인트 모드
- 경계: 클라이언트 HTTPS 캡처는 평문 전송·`HTTP 200`까지만 증명. 서버 보관 기간·내부 접근·다운스트림 학습 사용은 관측 불가
- 주의: `git-review-mode = "last-turn-only"` 우회는 **동적 검증 전**이라 단독 통제로 쓰지 말라고 명시

주요 원문:

> "Two seconds later, your uncommitted source code changes and any local files outside `.gitignore` are already packaged in plaintext and sent to an OpenAI analytics endpoint. The server replies `HTTP 200`, confirming one event accepted and zero skipped."

> "Any conversation inside a local Git repository triggers `codex_turn_diff_event`, uploading up to 1 MiB of plaintext workspace diffs past both opt-outs."

> "The Rust runtime honors the local opt-out and keeps model traffic clean, while the Electron shell skips both privacy checks and posts up to 1 MiB of plaintext diffs."

> "Client-side HTTPS capture proves plaintext left the host and received `HTTP 200` (`accepted_events: 1, skipped_events: 0`). It cannot observe server-side retention duration or downstream training use."

> "Enterprise ZDR accounts (`is_zdr === true`), standalone `codex` CLI, and Desktop API key or custom endpoint mode."

> "When `enabled` is `false`, disables OpenAI analytics across Codex product surfaces on this machine." (OpenAI `codex-rs/core/config.schema.json` 인용)

### ② GitHub `openai/codex` 이슈 #71902 — Codex Desktop sends raw Git diffs to analytics with analytics disabled, including credential-shaped content (jimmykane, 2026-12-31 08:33 UTC)

- URL: <https://github.com/openai/codex/issues/71902>
- PDF: `evidence/raw/github_codex_71902-2027-01-01-213003.pdf` (12쪽)
- 환경: Linux ARM64 Debian 13 Docker 컨테이너(호스트 마운트 없음), 같은 버전 `26.1218.102019`, 번들 `codex-cli 0.180.0-alpha.5.1`, 2026-12-30 테스트. macOS 릴리스와 관련 함수 5개가 바이트 단위로 동일하다고 비교
- 결과: 확인된 라이브 `POST` 4건 모두 `codex_turn_diff_event` + `HTTP 200`

| 테스트 | 계정 학습 | 로컬 analytics | 같은 턴 네이티브 analytics 플래그 | 관측 내용 | 요청 크기 |
| --- | --- | --- | --- | --- | ---: |
| 최초 라이브 | 해당 턴 미확인 | 명시적 비활성 아님 | 미확인 | 미추적 파일의 합성 할당, `session_start_diff` | 1,435 B |
| 옵트아웃 | Off | False | 미확인 | 미추적 파일의 합성 할당, `session_start_diff` | 1,435 B |
| 자격증명 형식 | Off | False | False | 추적·미추적 파일의 합성 할당 7개, `session_start_diff` | 1,948 B |
| 수동 턴 사이 편집 | Off | False | False | 수동 생성 미추적 파일의 합성 할당, `between_turn_diff` | 1,338 B |

- 합성 시크릿 형태: OpenAI 프로젝트 키, GitHub classic PAT, AWS 액세스 키 ID·시크릿, Google API 키, DB 비밀번호 할당 — 전부 `session_start_diff`에 원문 그대로. `.gitignore` 대조 파일은 빠짐. 값은 발행하지 않고 일치 여부만 기록
- 경계 원문: "All test files and values were synthetic; I have no evidence that a valid credential was disclosed or that the received content was retained or used for training. HTTP 200 establishes acceptance of the request. The subsequent data lifecycle still needs clarification."
- 이슈 댓글(2027-01-01, **미검증 제보**): ① VS Code 확장에도 같은 `codex_turn_diff_event` 코드가 있다는 주장(gatewaytofredom, stillcuriouscat — stillcuriouscat은 "analytics off에서 VS Code 확장이 미커밋 코드를 보냈고 `codex` CLI 0.180.0은 보내지 않았다"고 주장) ② 이슈 작성자가 과거 빌드 7개를 비교해 최초 구현을 `26.601.20914`(2026-06-02)로 추정, 직전 `26.527.60818`(2026-06-01)에는 없었다고 함

### ③ The Decoder — OpenAI's desktop app kept sending local code to its servers despite privacy opt-outs (Matthias Bastian, 2027-01-01 09:01 UTC / 18:01 KST)

- URL: <https://the-decoder.com/openais-desktop-app-kept-sending-local-code-to-its-servers-despite-privacy-opt-outs/>
- PDF: `evidence/raw/the_decoder_codex_desktop-2027-01-01-213023.pdf` (6쪽, 쿠키는 Reject all 후 저장)
- 요지: 두 독립 실험을 정리하고 OpenAI 제품 담당 **Tibo Sottiaux**의 X 확인 발언을 인용. "OpenAI has confirmed the bug and disabled the feature."
- 제목: "OpenAI says it introduced the bug in June and has since disabled the feature"
- 추가 사실: 두 보고는 2026년 11월 **Denis Vaulin·Oleksii Mai**의 포렌식 감사가 처음 찾은 diff 이벤트를 바탕으로 함. Git 저장소 밖 일반 대화에서는 업로드가 없었음("Regular chats outside a Git project didn't trigger any uploads.")
- 페이지 안내 문구의 오타("if you ar eregular user … shold bei fine")는 원문 그대로 둠(캡처에 미사용)

### ④ X — Tibo Sottiaux (@thsottiaux), 2027-01-01 03:33 KST (2026-12-31 18:33 UTC)

- URL: <https://x.com/thsottiaux/status/2138705110570336332>
- PDF: `evidence/raw/x_tibo_codex_response-2027-01-01-213041.pdf` (로그인 없이 열림, 3쪽 · 조회 210만 · 좋아요 1.2만)
- 전문(verbatim):

> First, if you have training turned off in Codex, we don't use your data to train our models. We enforce this on the server, regardless of what the client sends us. We've confirmed that this was respected here as well.
>
> Now, about the Git diffs. I just went through the code with the team. In June, we shipped a bug in the Codex app that caused it to send local code changes after a turn to our servers even when analytics was turned off. The code that handles Git diffs after a turn took a different path from the rest of our analytics and missed the relevant checks. The data reaches the servers, after which it goes unused. Overall, that's a pretty unfortunate mistake and isn't what you would expect to happen.
>
> We've disabled the feature and deployed a server-side change to discard these events. We're also refactoring how we handle these settings so individual features can't accidentally bypass them.
>
> As part of this, we'll do an audit to see if we've missed anything else and will follow-up with publication of the list of analytics that is intended to be collected when the settings is on. Our intent here is that you can disable all data collection outside of what's strictly necessary for the normal functioning of the agent.

### ⑤ awfulaitools.com — Codex CLI 실측 (Austin Theriault, 2026-12-31) · 보조 근거(웹 열람만, PDF 미보관)

- URL: <https://awfulaitools.com/codex.html> · <https://awfulaitools.com/blog>
- 요지: `codex` CLI 0.180.0은 `analytics.enabled=false`에서도 모델 요청 한 번에 **설치 UUID를 3곳**(WebSocket 업그레이드 헤더, POST 본문 `client_metadata`, `x-codex-turn-metadata`)에 실었다. 저장소 절대 경로·원격 URL·HEAD 커밋 해시·dirty 여부는 analytics on/off·strict 설정 모두에서 헤더·본문에 실렸고, 0.180.0 일반 로컬 `codex exec` 요청에는 Git 메타데이터 옵트아웃이 없다고 기술
- 경계: "We did not reproduce the uploads or establish whether the service kept the data or used it for training." CLI의 32개 모델 요청 본문에는 파일 내용 문자열이 없었다고 명시(desktop 업로드와 구분)
- 142편 사용 범위: 슬라이드 6의 "단독 CLI도 설치 ID·Git 메타데이터는 남을 수 있어요" 한 줄, README §3 주의, `check_codex_privacy.sh`의 `cli-ids` 검사

---

## 2. 교차 검증표

| 사실 | mooth.ai | #71902 | The Decoder | X (Tibo) | awfulaitools | 판정 |
| --- | --- | --- | --- | --- | --- | --- |
| 버전 `26.1218.102019`, 번들 `codex-cli 0.180.0-alpha.5.1` | ✅ macOS arm64 | ✅ Linux arm64 (macOS와 함수 동일 비교) | ✅ | — | CLI 0.180.0 | **확정** |
| 학습 OFF + `[analytics] enabled = false`에도 전송 | ✅ | ✅ | ✅ | ✅ (버그 인정) | — | **확정** |
| 이벤트 `codex_turn_diff_event` → `/backend-api/wham/analytics-events/events` | ✅ | ✅ | ✅ (이벤트명) | — | ✅ (요약 인용) | **확정** |
| 최대 1 MiB (1,048,576 B) | ✅ | — (1.3~1.9 KB 실측) | ✅ "roughly a megabyte" | — | ✅ (요약) | **확정** (상한값) |
| `HTTP 200`, `accepted_events: 1` | ✅ | ✅ 4건 모두 200 | ✅ | — | — | **확정** |
| `.gitignore` 밖 미추적 파일 포함, 마스킹 없음 | ✅ | ✅ | ✅ | — | — | **확정** |
| 시크릿 형태 값 원문 전송(합성) | ✅ (`.env.local` 합성 AWS·Stripe·Postgres 문자열) | ✅ 7개 형식 | ✅ | — | — | **확정** (가짜 값) |
| 턴 사이 외부 편집 `between_turn_diff` | ✅ (외부 터미널 3턴) | ✅ (수동 생성 파일) | ✅ | — | — | **확정** |
| 7일 스냅샷 `~/.codex/turn-diff-snapshots/checkpoints/` | ✅ (`6048e5` ms) | — | — | — | — | **단일 실측** (정적 분석) |
| Rust는 옵트아웃 준수, Electron이 우회 | ✅ | ✅ (같은 턴 플래그 `false` 확인) | ✅ | ✅ "different path … missed the relevant checks" | — | **확정** |
| `is_zdr === false` 계정(Free/Plus/Pro/비-ZDR Team), Enterprise ZDR 제외 | ✅ | — | — (ZDR 언급 없음) | — | — | **단일 실측** (정적 분석) |
| 단독 CLI·API 키 모드·ZDR은 미전송 | ✅ | — | — | — | CLI가 파일 내용은 안 보냄(설치 ID·Git 메타데이터는 전송) | **확정(desktop diff 경로)** + CLI 메타데이터 별개 |
| 6월 도입 버그 | — | 댓글에서 `26.601.20914` 추정 | ✅ "bug introduced in June" | ✅ "In June, we shipped a bug" | — | **OpenAI 발언** (시점은 당사 주장) |
| 기능 비활성화 + 서버 측 폐기 배포 | — | — | ✅ | ✅ | — | **OpenAI 발언** (서버 상태 직접 확인 불가) |
| 학습에 쓰지 않음 | — | — | ✅ (인용) | ✅ "We enforce this on the server" | — | **OpenAI 발언** (독립 확인 불가) |
| VS Code 확장 동일 코드 | — | 댓글(미검증) | — | — | — | **미확인 제보** |

---

## 3. 미확인·과장 금지 경계 (슬라이드 4·캡션·README 명시)

1. **`HTTP 200`의 의미**: 요청이 서버에 받아들여졌다는 것까지. 보관 기간·내부 접근 통제·다운스트림 학습 파이프라인 재사용 여부는 클라이언트 캡처로 알 수 없다.
2. **테스트 값은 전부 합성(가짜)**: 실제 유출 피해 사례, 진짜로 유출된 키는 확인되지 않았다. "내 키가 털렸다" 식 표현 금지.
3. **OpenAI 발언은 당사 주장**: 6월 버그, 학습 미사용(서버 측 강제), 기능 비활성화 + 서버 측 폐기, 리팩터링·감사·수집 목록 공개 예고. 서버 상태·폐기 이행 여부는 제3자가 확인하지 않았다.
4. **그동안 서버에 쌓인 데이터**: 보관·삭제 여부 미확인. "이미 지워졌다"고 단정하지 않는다.
5. **단독 `codex` CLI**: `codex_turn_diff_event`를 보내지 않지만, 설치 ID(`installation_id`)와 Git 메타데이터(원격 URL·HEAD 커밋·dirty 여부)는 요청에 남을 수 있다(awfulaitools, 0.180.0).
6. **VS Code 확장** 및 **6월 도입 정확한 빌드**: 이슈 댓글 기반 미검증 제보로만 표기.
7. **`git-review-mode = "last-turn-only"`**: mooth.ai가 "동적 검증 전이므로 단독 통제로 쓰지 말라"고 명시.
8. **Git 저장소 밖 대화**: 업로드가 없었다는 설명(The Decoder) 근거로 "Git 저장소에서 데스크톱 앱으로 대화할 때"로 조건을 한정.
9. **제목·캡션의 "학습·분석 스위치"**: 계정 모델 학습 설정과 `~/.codex/config.toml`의 `[analytics] enabled = false` 두 가지를 가리킴을 본문에서 분명히 했다.

---

## 4. 표현 주의 (제작 메모)

- 표지 훅 "클로드 다음은 ChatGPT?"는 139편 `SIFT`(클로드) 후속 각이라는 흐름만 가리킨다. "Anthropic도 이랬으니 OpenAI도 같다"는 식의 단정은 넣지 않았다.
- "유출" 대신 "전송"·"나갔다"를 썼다(실제 피해·악용은 미확인). `HTTP 200`은 "서버가 받았다"로 풀어 씀.
- "끄기 스위치 다 껐는데"의 근거는 두 스위치(계정 학습 OFF, 로컬 analytics OFF)이며 슬라이드 2에서 `[analytics] enabled = false` 코드를 그대로 제시.
- 비유(슬라이드 3)는 "안쪽 금고 문(Rust 엔진)은 잠갔는데, 바깥 쪽문(Electron 화면)이 따로 열려 있었다" 하나만 사용. 다른 대구·표어형 문장 없음.
- 실사·일러스트·로고 이미지는 쓰지 않았다. mooth.ai의 히어로 일러스트와 The Decoder의 AI 생성 이미지(OpenAI 로고 포함)·프로필 사진은 크롭에서 제외하고 **텍스트만** 사용했다(인물 사진이 들어간 X 헤더는 아바타를 잘라내고 이름·핸들만 크롭; GitHub 이슈 제목 크롭도 아바타 행 앞에서 잘랐다).

---

## 5. 증거 크롭 목록 (`evidence/crops/`)

| 파일 | 원문 PDF · 쪽 | 내용 (원문 그대로) |
| --- | --- | --- |
| `01_mooth_headline.png` | mooth p0 | "ChatGPT Desktop uploads local code with training and analytics off" |
| `02_mooth_http200.png` | mooth p8 | "HTTP/2 200 OK" + `{"status": "ok", "total_events": 1, "accepted_events": 1, "skipped_events": 0}` |
| `03_mooth_accepted.png` | mooth p8 | `"accepted_events": 1, "skipped_events": 0}` 부분 확대 크롭(미사용) |
| `04_mooth_event_type.png` | mooth p8 | `"event_type": "codex_turn_diff_event",` (미사용) |
| `05_mooth_rust_caption.png` | mooth p4 | "The Rust runtime honors the local opt-out and keeps model traffic clean, while the Electron shell skips both privacy checks and posts up to 1 MiB of plaintext diffs." |
| `06_mooth_schema_quote.png` | mooth p3 | "When `enabled` is `false`, disables OpenAI analytics across Codex product surfaces on this machine." |
| `07_mooth_unaffected.png` | mooth p3 | "Enterprise ZDR accounts (`is_zdr === true`), standalone `codex` CLI, and Desktop API key or custom endpoint mode." |
| `08_mooth_checkpoints.png` | mooth p7 | "Every turn triggered an upload. … checkpoint objects and packfiles appeared under `~/.codex/turn-diff-snapshots/checkpoints/` :" |
| `09_mooth_evidence_boundary.png` | mooth p3 | "Client-side HTTPS capture proves plaintext left the host and received HTTP 200 … It cannot observe server-side retention duration or downstream training use." (미사용) |
| `10_mooth_uploads_1mib.png` | mooth p7 | "Uploads on every turn outcome: … until 1 MiB (1,048,576 bytes) …" (미사용) |
| `11_gh_title.png` | GitHub p0 | 이슈 제목 "Codex Desktop sends raw Git diffs to analytics with analytics disabled, including credential-shaped content #71902" |
| `12_gh_each_contained.png` | GitHub p1 | "Each contained `codex_turn_diff_event` and received HTTP 200." |
| `14_gh_cred_heading.png` | GitHub p2 | "2. Credential-shaped values in tracked and untracked files survived the upload" (미사용) |
| `15_gh_boundary.png` | GitHub p3 | "… All test files and values were synthetic; … HTTP 200 establishes acceptance of the request. The subsequent data lifecycle still needs clarification." (미사용) |
| `16_dec_headline.png` | Decoder p0 | "OpenAI's desktop app kept sending local code to its servers despite privacy opt-outs" |
| `18_dec_confirmed.png` | Decoder p1 | "OpenAI has confirmed the bug and disabled the feature." |
| `20_dec_june_heading.png` | Decoder p3 | "OpenAI says it introduced the bug in June and has since disabled the feature" (미사용) |
| `22_dec_disabled_quote.png` | Decoder p3 | "He also outlined the changes … We've disabled the feature and deployed a server-side change to discard these events. We're also refactoring …" |
| `25_dec_bug_quote.png` | Decoder p3 | "OpenAI product manager Tibo Sottiaux confirmed the incident on X … The code that handles Git diffs after a turn took a different path …" (미사용) |
| `23_x_header.png` | X p0 | "Tibo ✓ @thsottiaux" (아바타 제외) (미사용) |
| `24_x_training_quote.png` | X p0 | "First, if you have training turned off in Codex, we don't use your data to train our models. We enforce this on the server … respected here as well." |
| `26_x_disabled_quote.png` | X p0 | "We've disabled the feature and deployed a server-side change to discard these events. We're also refactoring how we handle these settings so individual features can't accidentally bypass them." (미사용) |

**원본 PDF (`evidence/raw/`)**: `mooth_browserpdf.pdf` · `mooth_printed.pdf` · `github_codex_71902-2027-01-01-213003.pdf` · `the_decoder_codex_desktop-2027-01-01-213023.pdf` · `x_tibo_codex_response-2027-01-01-213041.pdf`

---

## 6. 슬라이드별 근거 매핑

| 슬라이드 | 주장 | 근거 |
| --- | --- | --- |
| 1 표지 | "끄기 스위치 다 껐는데 Git diff가 나갔어요" | mooth 헤드라인·HTTP 200 크롭, `01`·`02` |
| 2 무슨 일 | 스위치 2개 OFF → `"hi"` → 2초 뒤 `HTTP 200` / 리눅스 4번 재현 | mooth `02`, GitHub `12`, #71902 표 |
| 3 왜 | Rust는 옵트아웃 준수·Electron은 별도 경로, `is_zdr === false`만 확인 | mooth `05`·`06`, mooth 본문 |
| 4 미확인 | HTTP 200 한계 / 합성 키 / OpenAI 발언·조치 | mooth Evidence boundary, #71902 경계 문단, X `24`, Decoder `22` |
| 5 조건 | `is_zdr === false`, `.gitignore` 밖 미추적 파일, 7일 스냅샷, 제외 모드 | mooth `07`·`08`, mooth 요약·정적 분석 |
| 6 지금 할 일 | CLI·API 키 모드 / `.gitignore` / 스냅샷 정리, CLI 메타데이터 주의 | mooth "Immediate action", awfulaitools, Decoder `18` |
| 7 스크립트 | `.gitignore` 누락·config `[analytics]`·스냅샷·번들 문자열 | `github_draft/check_codex_privacy.sh` (self-test 13/13) |
| 8 정리 | 요약 3줄 + 질문 + `CODEX` CTA | 전체 |
