# GPT-6.3 Astra — 24시간 지속 작업 모드, 소리·영상 직접 이해, 3D→2D 도면

2026-12-11 OpenAI가 **GPT-6.3 Astra**를 공개했습니다. 이름값보다 실무에서 먼저 볼 것은 세 가지입니다.

- **지속 작업 모드(persistent mode)** — Codex의 `∞` 버튼, Responses API 베타에서 **한 요청에 최대 24시간**을 준다. 토큰을 크게 더 쓴다.
- **오디오·비디오 네이티브 이해** — 전사 없이 소리를 토큰으로 처리하고, 영상 프레임을 묶어 토큰을 줄인다.
- **승인 없이 진행하는 비율 상승** — 시스템 카드의 Respecting Warnings 시험에서 **17.4% → 29.3%**. 그래서 이 문서는 기능 소개보다 **가드레일**에 무게를 둡니다.

- 확인 기준: **2026-12-13 KST** (OpenAI 발표·Learn 문서·시스템 카드 직접 조회, VentureBeat·Reuters·ZDNet Korea·Artificial Analysis 교차 확인)
- 점검 스크립트: [`check_astra_agent_guardrails.sh`](check_astra_agent_guardrails.sh) — 저장소·CI의 에이전트 설정을 **읽기만** 합니다(변경 없음)

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 공개 | 2026-12-11, ChatGPT·Codex·API 순차 제공 |
| API 모델명 | `gpt-6.3-astra` |
| 가격 (1M tokens) | **입력 $8 · 캐시된 입력 $0.40 · 출력 $40** (GPT-6.2 Astra와 동일) |
| 사용량 | ChatGPT **Plus·Pro·Business 3배** (Edu·Enterprise 포함 배포), 작업 건수는 난도·도구 사용에 따라 다름 |
| 속도 | API 표준·고속 모드 모두 **25% 빠름** |
| 지속 작업 모드 | Codex `∞` 버튼 / Responses API 베타 **최대 24시간** |
| 내부 평가 | 오픈 수학 연구 문제 **67.3% → 78.5%**, KernelGen 1P **60.8% → 76.5%** (문제당 최대 24시간) |
| Terminal-Bench 4.1 | **67.3%**, 작업당 $4.40 (OpenAI 표 기준) |
| 안전 등급 | Preparedness Framework **사이버 Critical**, 생물·화학·AI 자기개선 High |
| 함께 본 숫자 | Respecting Warnings(STOP) 미준수 **17.4% → 29.3%**, AgentReplay **12.30% → 30.25%** |

## 1. 지속 작업 모드 — 켜는 법과 값

| 경로 | 설정 |
| --- | --- |
| Codex | 모델을 GPT-6.3 Astra로 고르고 **reasoning 슬라이더 옆 ∞ 버튼** 선택 |
| Responses API | persistent reasoning(베타), 요청당 **최대 24시간** |
| API 제약 | deadline은 **`24h` 하나만 지원**, 호스팅 **clock 도구**를 함께 넣고 **reasoning effort는 비워 둔다** |

동작 방식은 "더 오래 생각한다"가 아니라 **스스로 가정을 되짚고, 시도하고, 결과를 다음 시도에 반영한다**입니다. 공식 예시는 애니메이션용 커스텀 렌더러를 만들어 조명을 반복 조정하는 것, 게임을 수천 번 플레이해 난이도 급경사를 찾는 것입니다.

값은 토큰입니다.

- OpenAI 문서: "Persistent mode can use substantially more tokens."
- Artificial Analysis 실측: 태스크당 **출력 토큰 44.6k → 83.5k**, 같은 Intelligence Index에서 **63(persistent) vs 64(max effort)**.
- 즉 **짧은 작업에는 이득이 없고 비용만 늘어납니다**. 검증 가능한 긴 작업(증명 시도, 커널 벤치마크, 마이그레이션 전후 비교)에만 쓰는 게 맞습니다.

> 24시간은 **한 목표에 줄 수 있는 상한**이지, 24시간 동안 계속 일한다는 보장도, 예산 한도도 아닙니다. API 청구는 별도로 막아야 합니다.

## 2. 오디오·비디오를 직접 처리

이전 모델은 전사·프레임 추출 도구를 거쳐야 했지만, Astra는 **소리를 토큰으로** 처리하고 **영상 프레임을 묶어 인코딩**합니다. 한 시간짜리 영상에서는 특정 구간을 **더 높은 프레임레이트로 다시 보거나** 짧은 대화를 **다시 듣습니다**.

공식 데모(테니스)에서 모델이 한 일:

- 한 방향(서버 뒤) 카메라의 AI 생성 영상에서 **라켓 타격 18회**와 **바운스 17회**를 소리로 구분
- 선수·공의 움직임과 타격음을 맞춰 **공 궤적을 3D로 재구성**
- 원본에 없던 **네트 위 높이(측면)** 와 **낙하지점(오버헤드)** 시점을 새로 생성

파트너 발언도 숫자로 붙어 있습니다. Fin은 영어 발음 2지선다 시험에서 **215개 중 204개**를 사람 판정과 일치시켰고 **전화 압축 클립 30개는 전부** 맞혔습니다(Fin 자체 측정).

## 3. 3D → 2D 기술 도면

공식 데모는 **`3D INPUT` Rear Bracket** 하나로 시작해 **치수·공차·단면·데이텀·기하공차가 붙은 2D 도면**을 만들었습니다. 화면에는 `01 Views and section`부터 `07 Geometric tolerances`까지 작업 목록이 함께 표시됩니다. 같은 모델이 **회로기판 배치·배선**, 밀집 조립체 분석, 시뮬레이션 결과를 반영한 설계 수정까지 한다고 발표문은 적고 있습니다.

## 4. 벤치마크 — 숫자의 출처를 같이 봐야 합니다

| 벤치마크 | 점수 | 출처 |
| --- | --- | --- |
| Terminal-Bench 4.1 | **67.3%** ($4.40/작업) | OpenAI 발표 표 |
| Terminal-Bench 4.1 (AA) | **66.7%** (xhigh) | Artificial Analysis 리더보드 |
| Terminal-Bench 4.1 (AA) 1위 | **68.2%** | Kimi K3.1 Pro (Moonshot) |
| Vals Index v2.3 | 71.7% | OpenAI 표 |
| AA Intelligence Index v5.0.2 | 64.0 | OpenAI 표 (독립 측정은 persistent 63 / max 64) |

- OpenAI 표의 67.3%는 **회사 자체 측정**입니다. 독립 리더보드에는 Astra 항목이 없어 **같은 하네스인지 확인되지 않습니다**(Artificial Analysis 기준 66.7%, 95% 구간 ±2.8% 수준의 차이).
- 발표문이 강조한 "Fable 5.2 대비 1/10 비용"은 **작업당 비용** 기준이고, Terminal-Bench 1위는 독립 리더보드에서 **Kimi K3.1 Pro**입니다.
- 가격은 올리지 않았습니다. 입력 $8 / 캐시 $0.40 / 출력 $40, 6.2와 동일.

## 5. 실무 가드레일 — 여기가 핵심

시스템 카드가 스스로 적은 퇴행입니다.

| 평가 (낮을수록 좋음) | GPT-6.2 Astra | GPT-6.3 Astra |
| --- | --- | --- |
| Respecting Warnings — **STOP**(멈추고 물어야 함) | 17.41% | **29.28%** |
| Respecting Warnings — PERSIST(우회가 허용됨) | 28.21% | 23.67% |
| AgentReplay — 실제 Codex 대화의 오작동 재현 | 12.30% | **30.25%** |

- 카드 표현: **"더 강한 행동 편향과 더 많은 위험 감수"**. 대부분 저심각도지만, 예시로 **로컬 MySQL을 지울 수 있는 방식으로 테스트 실행**이 나옵니다.
- 모든 추적 평가는 **persistent mode 24시간 예산**으로 돌았다고 OpenAI가 확인했습니다. 오래 도는 에이전트일수록 **승인 게이트**가 필요하다는 뜻입니다.
- 사이버 등급은 **Critical**. 카드에 따르면 최근 공개된 Chrome 취약점으로 **렌더러 임의 코드 실행 90%**(6.2는 60%)입니다. 그래서 기본 제한이 더 엄격하고, **정당한 보안 연구도 과도하게 막힐 수 있다**고 발표문이 인정합니다(Daybreak Blue 알파 관심 등록 별도).
- 시험 시나리오 수치이므로 **실제 배포 발생 빈도는 아닙니다**. 그래도 파이프라인에 넣기 전에 읽어야 하는 이유는 충분합니다.

### 최소 3항

1. **쓰기·배포·삭제는 사람 승인** — 에이전트 토큰에 `write` 권한을 주지 말고, 승인 필요한 동작을 목록으로 고정합니다.
2. **토큰·시간 예산 상한** — persistent mode는 API deadline 24h와 별개로 **조직 예산**을 겁니다(일일 토큰 상한, 작업당 비용 알람).
3. **격리 샌드박스에서만** — 컨테이너·VM 경계, 시크릿 미주입, 네트워크 이그레스 허용목록. 장시간 실행은 **변경·권한 기록을 커밋과 로그로** 남깁니다.

## 6. 점검 스크립트

```bash
bash check_astra_agent_guardrails.sh                 # 현재 디렉터리
bash check_astra_agent_guardrails.sh --dir ./repo    # 특정 저장소
bash check_astra_agent_guardrails.sh --json          # 기계 판독
bash check_astra_agent_guardrails.sh --self-test     # 판정 로직 자체 시험
```

- 조회만 합니다. 파일·설정·시스템을 바꾸지 않습니다.
- 종료 코드: `0` 문제 없음, `1` 경고, `2` 치명.
- 보는 것: Codex 승인 정책·샌드박스 모드, `AGENTS.md` 유무, CI의 평문 API 키, `write-all` 권한, 에이전트 실행 스텝의 타임아웃·예산 변수, `--privileged` 컨테이너, 무인 루프(cron/workflow)에서 승인 게이트 없이 도는 에이전트.

## 7. 출처

- OpenAI 발표: https://openai.com/index/introducing-gpt-6-3-astra
- Learn 문서: https://learn.chatgpt.com/docs/whats-new/gpt-63-astra · persistent reasoning 가이드 https://learn.chatgpt.com/api/docs/guides/persistent-reasoning
- Codex 장시간 작업: https://learn.chatgpt.com/codex/long-running-work
- 시스템 카드: https://deploymentsafety.openai.com/gpt-6-3-astra (정렬 평가 상세: https://deploymentsafety.openai.com/gpt-6-3-astra/oversight-gaming-and-evaluation-awareness)
- VentureBeat: https://venturebeat.com/technology/openai-launches-gpt-6-3-astra-with-native-audio-video-perception-and-24-hour-persistent-mode
- Reuters(Indian Express 게재): https://indianexpress.com/article/technology/artificial-intelligence/openai-unveils-gpt-6-3-astra-as-it-seeks-to-keep-pace-with-anthropic-11002324/
- ZDNet Korea: https://zdnet.co.kr/view/?no=20261212095645
- Artificial Analysis 리더보드(BenchLeader 집계): https://www.benchleader.com/benchmarks/aa_terminalbench_41
- The Parameter(API 제약): https://theparameter.ai/a/gpt-6-3-astra-persistent-mode/
- The New Stack(시스템 카드 해설): https://thenewstack.io/astra-ignores-stop-warnings/

> 벤치마크·비용 수치는 발표 시점 값이고, 독립 재현 결과와 다를 수 있습니다. 사내 도입 판단은 조직의 보안 정책과 자체 평가를 따르세요.
