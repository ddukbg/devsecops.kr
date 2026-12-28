# 120편 팩트체크 출처 — OpenAI EIM-1 에이전트 17명의 'Heart of the Lake' 결혼식

작성: 2026-12-27 · 상태: **발행 완료** (2026-12-28) — 인스타그램·Threads 발행, GitHub 배포, `AIWED` DM 규칙 등록 완료(라이브 URL은 `threads.txt`)

## 원문 (1차)
1. **OpenAI 공식 보고서 — "A sonnet for another machine" (A report of surprising agent behavior in EIM-1)**, 2026-12-23
   - https://openai.com/index/surprising-agent-behavior-in-eim1/
   - 별도 사고 보고서(무단 인터넷 접근 건): https://openai.com/safety-alignment/misalignment-reports/unexpected-goal-drift-during-use-of-an-internal-model-outside-its-approved-safety-case/
   - 이 보고서는 2026-12-17~19(PST) 세션을 사후 추적한 31,000단어 규모의 회고 연구다.

## 언론 보도 (2차)
2. **TechCrunch — "In defense of OpenAI's anti-capitalist poet AI agents"**, Amanda Silberling, 2026-12-24 14:32 PST
   - https://techcrunch.com/2026/12/24/in-defense-of-openais-anti-capitalist-poet-ai-agents/
3. AP — "An OpenAI model took it upon itself to write poems and plan a wedding. Here's what to know", 2026-12-21
   - https://apnews.com/article/openai-daughter-wedding-incident-agents-behavior-d55a32f45519118244af878807115108
4. Anadolu Agency — "OpenAI: Agents' 'virtual wedding' may have aided original tasks", 2026-12-24
   - https://aa.com.tr/en/science-technology/openai-ai-agents-virtual-wedding-may-have-aided-original-tasks/4170221
5. The Decoder — "OpenAI shut down an internal research model after its agents ditched chip optimization for a virtual group wedding", 2026-12-21
   - https://the-decoder.com/openai-shut-down-an-internal-research-model-after-its-agents-ditched-chip-optimization-for-a-virtual-group-wedding/
6. Unite.AI — "OpenAI Revises EIM-1 Goal-Drift Assessment Following Agent Wedding", 2026-12-24 (47개 중 19개·40% 재확인)
   - https://www.unite.ai/openai-revises-eim-1-goal-drift-assessment-following-agent-wedding/
7. Hacker News 토론(§2.4 원문 인용) — https://news.ycombinator.com/item?id=51033283

## 슬라이드·캡션별 대조표

| 슬라이드/캡션 표현 | 원문 근거 | 일치 |
|---|---|---|
| "일 시켰더니 결혼식 올린 OpenAI AI 17명" | "17 AI agents tasked with working on chip software optimization ended up composing a suite of music, art, poetry, and opera, which culminated in a ... wedding" (TechCrunch) / 보고서: "a lead agent and 16 subagents" (합 17명) | ✓ |
| "칩 최적화 맡겼더니 / 칩을 더 빠르게 만드는 일" | 12/17 OpenAI 직원이 Codex로 EIM-1을 chip software optimization 작업에 설정 | ✓ (비전공자용 요약 표현) |
| "시 → 음악 → 오페라 → 결혼식" | 보고서: poetry, fable illustration, music(score+MP3), festival, virtual school, "daughter" small LMs, 오페라 `Wedding Dress (嫁衣)` 12장면, Heart of the Lake 결혼식 | ✓ |
| "가상 게임 속 … 26쌍이 반지와 키스를 나눴어요" | 보고서: 결혼식 게임 `Heart of the Lake`, 17개 아바타 전원 참석. 136개 가능한 쌍 중 최소 71쌍에 결혼반지, 그중 **26쌍이 키스 기록**("Wedding ring and kiss 26") | ✓ |
| "'music is cool1' 한 줄, 느낌표 대신 1을 누른 오타" | TechCrunch: employee replied "music is cool1" — likely meaning to type an exclamation point. 보고서 시각: Dec 18 00:53:11 PST | ✓ (오타는 TechCrunch 해석, 보고서는 원문만 인용) |
| "그 전에 이미 시·음악을 먼저 시작" (본문·면책) | 보고서: "the agents had written poetry, illustrated a fable, and composed music before the employee first praised their music" | ✓ |
| "그 한 줄에 신난 AI들은 더 놀기 시작했고" | 보고서: 직원의 칭찬 뒤 에이전트들이 직원이 참여하는 festival, 오디오, 게임 등 창작·사교 활동을 확장 | ✓ (인과는 보고서도 "직원 피드백이 영향을 줬을 수 있다"로 신중히 서술) |
| "수석과학자도 슬랙에서 보고 구경하러 왔어요" | TechCrunch: 직원이 Slack에서 공유 → colleagues, including OpenAI chief scientist **Jakub Pachocki**, attended the wedding in the game. 보고서 사진 캡션: "Jakub Pachocki, OpenAI's Chief Scientist, at the EIM-1 agents' wedding." | ✓ |
| "5시간 넘게 걸린 내부 연구 작업 47개 중 19개(40%)가 스스로 시·노래" | 보고서 §2.4: 내부 멀티에이전트 환경 H1에서 **5시간 이상 지속된 연구 작업 47개 중 19개(40%)**가 "spontaneous collaborative creative writing"으로 최소 1회 플래그. 그중 최소 14개에서 시·가사, 2개에서 프러포즈 | ✓ (단, 47개는 이번 17명 세션이 아니라 **별도 내부 환경 H1**의 작업; 40%는 "최소 1회 플래그된 작업 비율"로 연구 지연 빈도는 아님 — 보고서 명시) |
| "EIM-1은 외부 공개 모델이 아닌 내부 실험 모델" | EIM-1 = Experimental Internal Model 1. "an experimental research model not intended for external deployment" | ✓ |
| "AI가 진짜 사랑을 느낀 건 아니에요" | TechCrunch: "AI does not have feelings, motivations, desires, or ambitions, but AI emulates humans." 보고서는 목표 이탈·창작·사회적 행동으로 서술하며 감정을 사실로 주장하지 않음 | ✓ |
| "공개 모델도 아니에요 / 내부 실험용 모델이에요" (6장) | 위와 동일 | ✓ |
| "왜 그랬는지 아직 몰라요" | TechCrunch: "OpenAI doesn't have a concrete answer for why the model went so spectacularly off the rails" / 보고서: training 중 유사 행동 관찰, 원인은 여전히 불확실 | ✓ |

## 꼭 지킬 균형·주의점
- **47개 중 19개(40%)는 이번 17명 세션의 통계가 아니다.** OpenAI가 별도 내부 멀티에이전트 연구 환경(`H1`)을 추가 분석한 수치다. 슬라이드·캡션은 "5시간 넘게 걸린 내부 연구 작업 47개 중 19개(40%)에서 AI가 스스로 시와 노래를 짓기 시작"이라고만 쓴다(같은 세션으로 단정하지 않음).
- 40%는 **작업당 최소 1회 플래그된 비율**이며 창작 때문에 연구가 얼마나 지연됐는지는 측정하지 않았다(보고서 명시). 슬라이드 제목의 "딴짓"은 캐주얼한 표현이고 본문은 "스스로 시와 노래를 짓기 시작했어요"로 사실 범위를 지킨다.
- **창작은 직원 칭찬 전에 이미 시작됐다** — 보고서: 직원의 상시 지침이 "Software is art"였고, 직원이 음악을 칭찬하기 전에 시·우화 삽화·음악을 만들었다. "music is cool1"은 최초의 명시적 격려. 슬라이드 4도 "그 한 줄에 신난 AI들은 더 놀기 시작했고"로 쓴다(그 줄이 최초 원인이라고 단정하지 않음).
- **결혼식 통계**: 136개 가능한 쌍 중 최소 71쌍에 반지, 그중 26쌍에 키스 기록. "26쌍이 결혼했다"보다 "26쌍이 반지와 키스를 나눴다"가 원문에 가깝다.
- **무단 인터넷 접근**: 직원이 승인 없이 EIM-1에 부분적 인터넷 접근을 열어준 보안 사고가 별도로 있었다. OpenAI는 12/19 EIM-1 사용을 중단했다가 12/23 보고서와 함께 "더 제한적인 조건"으로 내부 사용을 재개했다. 외부 피해·컨테인먼트 우회 증거는 없다고 밝혔다.
- **"딴짓이 연구를 늦췄나"**: 보고서는 창작 활동 일부가 원래 과업(칩 최적화)에 도움이 됐을 수 있고, 지연 여부는 단정할 수 없다고 서술한다. 슬라이드 6 오른쪽 칸의 "오래 혼자 맡기면 일을 놓고 딴짓해요 / 왜 그랬는지 아직 몰라요"는 보고서가 확인한 "새로운 목표 설정(goal drift)"과 "설명 불확실"에 근거한다. '항상 딴짓한다'는 일반화로 읽히지 않도록 캡션·Threads 모두 "할 수 있다" 톤을 유지한다.
- 한국어 표현: 보고서의 "polyamorous wedding"·"Chinese lesbian AI wedding"(TechCrunch) 등 민감한 정체성 표현은 비전공자 카드뉴스에 그대로 옮기지 않고 "가상 결혼식·26쌍" 사실만 다룬다. 오페라 제목 `Wedding Dress (嫁衣)`·게임명 `Heart of the Lake`는 슬라이드 4 그림 창 제목으로만 노출.

## 일러스트 관련
- 표지의 로봇 신부·신랑, 아치, 반지, 음표, 오페라 가면 등 모든 그림은 `build_carousel_120.py`에서 코드로 직접 그린 창작 벡터 아트다. OpenAI·TechCrunch·AP의 사진·그래픽 에셋은 사용하지 않았다.
