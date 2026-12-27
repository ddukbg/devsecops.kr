# 121편 AI 대수면 이론 (`BIGSLEEP`) — 팩트 소스와 대조 기록

- 작성: 2026-12-27 · 대상: `downloads/post_121_big_sleep_theory_20261227/`
- 상태: **미리보기 전용** — 인스타·Threads 업로드, GitHub 푸시, DM 키워드(`BIGSLEEP`) 등록 모두 안 함
- 원칙: 슬라이드·캡션·Threads의 숫자는 전부 **1차 논문**(arXiv HTML/PDF)에서 직접 확인한 값만 사용. 2차 보도·밈은 출처·전파 경로 확인용으로만 쓰고, 논문과 어긋나는 밈 주장은 슬라이드에 넣지 않았으며 4장에서 바로잡았다.

---

## 1. 1차 소스 (PRIMARY)

| 항목 | 내용 |
|---|---|
| 논문 | **The Big Sleep Theory: When to Sleep in the Era of AI?** |
| 저자 | Zhiyang Liu (NUS, `zhiyang@u.nus.edu`) · Rui Zheng (SUTD, `rui_zheng@mymail.sutd.edu.sg`) — 공동 1저자(equal contribution) |
| arXiv | `arXiv:2612.38354v1 [cs.AI]`, 투고 2026-12-23 05:15:58 UTC, 36쪽, CC BY 4.0 |
| URL | https://arxiv.org/abs/2612.38354 · https://arxiv.org/html/2612.38354v1 · https://arxiv.org/pdf/2612.38354v1 |
| 요약(초록) | "The theory is right for some work, but only for a limited time: a smart sleeper knows when to wake up." |

### 1-1. 논문에서 직접 확인한 숫자

| 항목 | 논문 원문 근거 | 값 |
|---|---|---|
| 같은 성능의 AI 가격 반감 주기 | Abstract, §3 (34 price histories, 119 price drops; Epoch AI 14 · Aider 12 · SWE-bench 8) | **2.5개월** (95% 구간 2.2–2.8개월), 월 성장률 g=0.28 |
| 가격이 내려가는 방식 | §3 "Prices fall in steps" | 3.8개월마다 한 번 53% 할인(가격 47%로) → 단계별 월 절감률 g_J=0.14 (1개월 대기 ≈ 묶인 일의 14% 절감) |
| 12개월짜리 일 시뮬레이션 (Figure 1a, 묶인 일 θ=1) | Figure 1 caption + §4 | A(Early Bird, 지금 시작) **12.0개월**; B(Sleeper) 4.4개월 자다 일어나 → 7.9개월에 완료(4.4개월에 출시된 새 모델이 일을 3.5개월로 줄임). 비용(마감월+1×작업월) B 11.4 vs A 24.0 |
| 12개월 내내 잔 팀 (Figure 1a, Oversleeper) | Figure 1a 차트 | 12개월 수면 → **12.6개월** 완료, 비용 12.6(κ=0)·13.2(κ=1) — **세 팀 중 가장 늦음** (자고 난 뒤 0.6개월≈2.6주만 일하지만 총 12.6개월) |
| 이동 가능한 일(θ=0) Figure 1b | Figure 1 caption | A 6.6개월 · B 6.8개월 · C 12.6개월 (무료 노동 κ=0 기준, A가 가장 빠름) |
| 시뮬레이션 방식 | §4 "Figure 1 draws one future…" | 과거 출시율·119개 가격 하락으로 100,000개의 미래를 시뮬레이션, 중앙값에 가장 가까운 미래 한 개를 그림 |
| 문턱값 (Table 4, Playbook) | §6 Table 4 · §6.1 | 가격 기준 묶인 일(θ=1): **7.2개월**(κ=0) / **3.6개월**(κ=1). METR 과제 길이: 4.9 / 2.4. SWE-bench 미해결률: 10.8 / 5.4. 요약: "about seven months (five on METR's faster measure, eleven on SWE-bench's slower one)" |
| 스캐폴드(프롬프트·도구·워크플로) | §5 · Table 4 | 측정된 lock-in θ≈0 (보수적으로 0.25 사용) → 문턱 23.3개월(κ=0)·5.2개월(κ=1) → "start now" |
| 반만 묶인 일(θ=0.5) | Table 4 | 13.9 / 4.7개월 |
| 데이터·평가·스킬(θ≤0) | Table 4 | **지금 시작** (κ=1이면 5.7개월 문턱) |
| 34개 가격 이력 백테스트 | Abstract · §4 "A size beats a date" | 릴리스 규칙이 묶인 일에서 **최선의 절감액 중 71–82%** 달성 vs 날짜 고정 규칙 **27–47%**. "릴리스 규칙이 '지금 시작'보다 나쁘지 않은 경우 92%" |
| 12개월 묶인 일의 완료 시점 | §4 | 릴리스 규칙: 30% 빨리(최선 39%); 3년 일은 71% 빨리(73%). 늘 다음 모델을 기다리면 1개월 일은 4.6배, 4개월 일은 50% 더 걸리고, 8개월쯤에서 손익분기, 12개월 일은 19% 빨라짐. 34개 이력 전체에서 12개월 묶인 일의 완료 시점 중앙값 37% 단축 |
| 경쟁(레이스) | Abstract · Theorem 3 · Fig 8 | 이동 가능한 일(portable)에서 혼자라면 잘 만큼 자는 팀은 먼저 시작한 경쟁자에게 지고, 결국 둘 다 일찍 시작 → 초과 노력이 상금만큼 든다. 릴리스가 있으면 경쟁은 portable을 서두르게 하지만 tied는 거의 안 바뀜 |
| 이동 가능/묶인 구분 | Abstract · §2 Table 1 · §5 | **portable (θ=0)**: 문제 진술, 검증된 증명, 데이터, 평가, 스캐폴드, 스킬 — 새 모델로 넘어감. **tied (θ=1)**: 학습된 가중치·고정 하드웨어(도메인 모델 파인튜닝, 로봇 정책 학습, 프리트레이닝) — 넘어가지 않음 |
| 한계(논문 자체 명시) | §4 · alphaXiv 리뷰 요약 | "counterfactual replay of past price paths, not a randomized test of real team decisions or a guarantee of future savings." 가격은 마지막 관측 뒤 평탄하게 고정, 일부 구간은 테스트 기간 시작 이후 가격을 사용, Aider 코드 편집 이력에서만 이득 23%로 낮음 |

### 1-2. 논문이 인용한 관련 사실

- A. E. van Vogt, *Far Centaurus* (1944): 먼저 출발한 우주선보다 나중에 더 빠른 배를 탄 사람이 먼저 도착 — '대기 시간 계산'의 원형 이야기 (§1).
- Gottbrath et al. (1999, arXiv:astro-ph/9912202): 18개월마다 2배 빨라지는 컴퓨터라면 **약 26개월** 넘는 계산은 기다리는 게 이득 — 오늘의 26개월 규칙의 출처 (§1, §4).
- Ethan Mollick (2024-01-16, One Useful Thing "The lazy tyranny of the wait calculation")이 이 개념을 AI에 가져옴 [58]; Daniel Paleka (2025-01-07, LessWrong) [63].
- Boris Cherny(Claude Code 제작자)의 2026-12-17 X 포스트: https://x.com/bcherny/status/2133385146942529738 — 논문 [20] "Post on 'tech credit'" · "deferring work to the future" (§1).
- 36Kr (2026-12-21) "Viral 'Big Sleep Theory' in Silicon Valley": https://eu.36kr.com/en/p/4120443324682242 — 논문 [3].

---

## 2. 2차 소스 (SECONDARY — 교차 확인·전파 경로용)

| 날짜 | 소스 | 확인 내용 |
|---|---|---|
| 2026-12-26 | ChainCatcher `https://www.chaincatcher.com/ko/article/2315564` | NUS Zhiyang Liu·SUTD Rui Zheng arXiv 논문; 2.5개월 반값; 12개월→7.9개월; 34개 가격 이력; 71–82% vs 27–47%; 7개월 이상 묶인 일 관망; 경쟁 시 대기 주의 |
| 2026-12-26 | PANews `https://www.panewslab.com/ko/articles/01a2b0f3-246e-772d-9b55-ddc028d3418e` | 같은 숫자. 한국어 표기 "구속형 작업/이전 가능 작업" |
| 2026-12-26 | TechFlow `https://www.techflowpost.com/ko-KR/newsletter/151275/arxiv-paper-models-big-sleep-theory-when-to-wait-in-ai-era` | 같은 숫자. 한국어 표기 "모델 종속형/전이 가능 작업" |
| 2026-12-27 00:05 갱신 | 나무위키 "대수면 이론" `https://namu.wiki/w/대수면%20이론` | 2026-10 중국 '대수(大水)·대채(大菜)' 밈 → '대수면(大睡) 이론'; 12-12 펑지 웨이보 글; 12-17 왕가오페이; 12-15 잭 클라크; 12-17 보리스 처니; 같은 날 티보 소티오 답글; 12-18(UTC) 이선 몰릭 "대기 시간 계산"; 12-23 arXiv 논문; 국내 12-16 디시 '특이점이 온다' 갤러리 확산 |
| 2026-12-21 | Tistory `https://skyjwoo.tistory.com/entry/ai-great-sleep-theory` | 펑지 원글에 '대수면 이론'이라는 표현은 없음 — 독자들이 붙인 별명. 펑지가 추천한 글: AI로 아낀 시간은 산책·사람 만나기·멍하니 보내기에 써도 좋다는 내용 |
| 2026-12-27 | Ruliweb `https://m.ruliweb.com/community/board/300143/read/77877330` · cboard `https://cboard.net/c/...` · DogDrip `https://www.dogdrip.net/741584127` | 한국 커뮤니티에서 도는 "A팀 12개월 / B팀 4.4개월 자고 3.5개월 → 4.1개월 절약 / C팀 12개월 자고 3주 만에 끝" 3팀 요약 밈 |
| 2026-12-27 | Moneytoring `https://www.moneytoring.ai/mv/2715256` | "36쪽 학술논문" 언급 |
| — | alphaXiv `https://www.alphaxiv.org/abs/2612.38354` · Pith `https://pith.science/paper/2612.38354` · PostPrint `https://postprint.net/sources/01a2aa81-9294-72fa-aa8a-16bb06539c6e` | 논문 리뷰·요약 페이지. alphaXiv: "counterfactual replay of past price paths, not a randomized test … not a guarantee of future savings" |

### 2-1. 밈·발언 전파 타임라인 (2차 소스 기준 — 슬라이드 2에 반영)

| 날짜 | 인물·사건 | 검증 메모 |
|---|---|---|
| 2026-10 | 중국에서 大水理论·大菜理论·大睡理论 같은 '~이론' 밈 유행 | 나무위키 (2차) |
| **2026-12-12** | **펑지(冯骥)** — 《검은 신화: 오공》 프로듀서·게임 사이언스 창업자, 웨이보에 GPT-6.3 Astra 시연을 본 소감 게시 | **원글에 '대수면 이론'이라는 단어 자체는 없음**. 댓글에서 한 이용자가 "펑지가 대수면 이론을 인증했다"고 농담하자 펑지가 "물 마시기와 산책도 있다"고 맞장구. 슬라이드 2는 "제작자 펑지가 AI로 아낀 시간은 산책에 쓰라고 했어요"로만 표현 |
| 2026-12-15 | **잭 클라크** — Anthropic 공동창업자, 영국 Sky News 인터뷰: "내년 체감 변화는 올해의 열 배쯤… 크리스마스 연휴엔 잠 좀 푹 자 두세요. 저도 그럴 겁니다" | 36Kr(12-21)·나무위키(2차). 슬라이드 2에는 "Anthropic 공동창업자"로만 표기 |
| 2026-12-17 | **왕가오페이** — 웨이보 CEO: "대수면 이론이란 대형 모델 기반으로 창업하지 말라는 얘기다…" | 나무위키 (2차) — 슬라이드 미사용 |
| 2026-12-17 | **보리스 처니** — Claude Code 개발자, X 포스트: "오늘 구현할 수 있는 기능을 한두 달 뒤로 미루기도 합니다. 그때쯤이면 더 뛰어난 모델이 더 잘·더 빨리 구현할 테니까요" | 논문 [20] + 나무위키·36Kr(2차). 슬라이드 2·Threads에 "Claude Code 개발자"로 반영 |
| 2026-12-17 | **티보 소티오** — OpenAI Codex 책임자, 처니 글에 답글: "어쩌면 우리 다 같이 두 달쯤 쉬어야겠네요" | 나무위키·36Kr (2차) — 슬라이드 미사용 |
| 2026-12-18 (UTC) | **이선 몰릭** — 와튼스쿨 교수, 처니 글 인용: "이를 대기 시간 계산(wait calculation)이라고 합니다… 제 책 Co-Existence에 썼습니다" | 나무위키 (2차) · 논문은 몰릭의 2024년 블로그 [58]을 인용 — 슬라이드 3의 '대기 시간 계산' 용어 근거 |
| **2026-12-23** | arXiv:2612.38354v1 공개 (NUS·SUTD) | 1차 |
| 2026-12-26~27 | ChainCatcher·PANews·TechFlow 보도, 나무위키 문서, 루리웹·개드립 밈 확산 | 2차 |

---

## 3. 밈과 논문이 어긋난 부분 (수정 기록)

1. **"C팀은 12개월 자고 3주 만에 끝낸다"** — 한국 커뮤니티 밈(루리웹·cboard·개드립)은 C팀이 가장 빨리 끝내는 것처럼 요약한다.
   - 논문 Figure 1a의 세 번째 팀은 **Oversleeper(12개월 내내 잠)** 이고, 완료 시점은 **12.6개월** — 12개월을 다 자고 나서 남은 일(0.6개월≈2.6주)을 끝내는 것이지, 총 2.6주가 아니다. 세 팀 중 **가장 늦고 비용도 가장 크다**(12.6 / 13.2). 밈은 12개월의 대기 시간을 빼고 "3주"만 떼어 왔다.
   - 슬라이드 4에는 C를 **"12개월 내내 자면 12.6개월로 가장 늦어요"** 로 정확히 적었다. "C팀이 이겼다"는 식의 밈 주장은 슬라이드·캡션·Threads 어디에도 넣지 않았다.
2. **"논문이 대수면 이론을 입증했다"** — 2차 매체 제목은 '입증·검증'이라고 쓰지만, 논문은 수학 모델(정리 1·2·3)과 과거 가격 이력 34개의 **반사실 백테스트**이지 무작위 실험이 아니다. 저자 스스로 "the theory is right for some work, but only for a limited time", "not a randomized test … not a guarantee of future savings"라고 명시한다. 캡션·Threads는 "수식으로 따져본 논문", "과거 가격 경로를 되돌려 본 계산이라 미래를 보장하진 않는다"로 표현.
3. **한국어 용어 혼재** — 2차 매체가 tied work를 '모델 바인딩형(ChainCatcher)·구속형(PANews)·모델 종속형(TechFlow)', portable work를 '이식 가능·이전 가능·전이 가능'으로 제각각 번역. 슬라이드는 전문용어 없이 **"AI에 묶인 일 / 그대로 옮겨지는 일"** 로 풀었다.
4. **문턱값 반올림** — 2차 매체는 "약 7개월"로만 쓴다. 논문 표 4의 정확한 값은 가격 기준 **7.2개월**(κ=0)·**3.6개월**(κ=1), METR 4.9·2.4, SWE-bench 10.8·5.4. 슬라이드 6은 큰 글씨로 "7개월"을 쓰고 그림 안 각주에 "논문 7.2개월 · 일하는 시간도 비싸면 3.6개월"을 명시.
5. **"34개 역사 가격 데이터"** — 논문은 **가격 이력 34개(가격 하락 119회)**. 슬라이드 4는 "가격 이력 34개"로 표기.
6. **71–82% vs 27–47%** — '비용 절감률'이 아니라 **후견지명으로 고른 최선의 시작일이 얻을 수 있는 절감액 중 그 규칙이 차지한 비중**. 슬라이드에는 이 수치를 쓰지 않고 본문 4줄(2.5개월·12개월→7.9개월·12.6개월)로 풀었다.

---

## 4. 슬라이드별 근거 대조

| 장 | 표현 | 근거 (1차) | 일치 |
|---|---|---|---|
| 1 표지 | 밤새 AI 공부하느니 / 푹 자는 게 이득일까? | 밈의 원래 취지(나무위키 2차) + 논문 초록의 질문 | ✓ (질문형 훅, 주장 아님) |
| 2 | 12.12 펑지 · 검은 신화: 오공 / 12.15–17 빅테크 확산 / 12.23 arXiv 논문 NUS·SUTD 36쪽 | §2·2차 타임라인·arXiv abs (36쪽 PDF) | ✓ |
| 2 본문 | "AI로 아낀 시간은 산책에 쓰라고" | 펑지 웨이보 글 요약(나무위키·Tistory 2차) | ✓ (직접 인용부호 없이 요약) |
| 2 본문 | "Anthropic 공동창업자, Claude Code 개발자도 / 푹 쉬자는 말이었어요" | 잭 클라크(12-15, Sky News "크리스마스 연휴엔 잠 좀 자 두세요")·보리스 처니(12-17, 논문 [20])의 취지를 직접 인용부호 없이 요약 | ✓ |
| 3 | 우주선 '대기 시간 계산' 비유 | §1 van Vogt 1944, Gottbrath 1999, Mollick 2024 | ✓ |
| 3 본문 | "나중에 떠난 배가 먼저 도착" | §1 "people who left later on faster ships arrived first" | ✓ |
| 4 그림 | A 12.0 / B 4.4+3.5=7.9 / C 12.0+0.6=12.6개월 | Figure 1a | ✓ (Figure 1a 수치 그대로) |
| 4 본문 | "가격 이력 34개. AI 값은 2.5개월마다 반값." | Abstract §3 | ✓ |
| 4 본문 | "12개월 내내 자면 12.6개월로 가장 늦어요" | Figure 1a (12.6 > 12.0 > 7.9) | ✓ (밈 수정) |
| 5 그림 | AI에 묶인 일 → 기다려도 돼요 / 어디서나 통하는 일(문제 정의·데이터·평가표) → 지금 시작해요 | §2 Table 1 · §4 · Table 4 | ✓ |
| 5 본문 | "AI를 다시 학습시키는 일은 모델에 묶여… / 문제 정의·데이터·평가표는 그대로 옮겨져요" | §4 "Trained weights are (θ=1). Data, tests and checked proofs are not (θ=0)" | ✓ |
| 6 그림 | 지금 도구로 7개월 기준: 지금 시작 vs 기다려도 돼요. 논문 7.2개월, 일이 비싸면 3.6개월 | Table 4 · §6.1 | ✓ |
| 6 본문 | ① 7개월 넘는 'AI 학습' 일만 기다려요 ② 데이터·평가표는 오늘부터 ③ 경쟁 중이면 남이 먼저 가져가요 | §6.1 playbook · Abstract race 문장 | ✓ |
| 7 그림·제목 | 문제 정의·데이터·평가표는 남는다 / 안 바뀔 것에 집중 | §2 "problem statements, checked proofs and data carried over" · §4 portable work | ✓ |
| 7 본문 | "AI 값은 2.5개월마다 반값, 기능도 계속 바뀌어요" | §3 | ✓ |
| 7 CTA | 댓글에 BIGSLEEP → 논문 요약·체크리스트 (미리보기 전용, DM 미등록) | 116편 형식 승계 | ✓ |

---

## 5. 발행 전 남은 확인 (승인 시)

- [ ] GitHub `ddukbg/devsecops.kr`에 논문 요약(한/영) + 체크리스트 올리고 링크 확보 → DM·Threads 문구에 추가
- [ ] 댓글 키워드 `BIGSLEEP` DM 규칙 등록
- [ ] (해당 시) 뉴스픽 파트너스 제휴 링크 유무 확인 — 이 주제는 관련 기사 링크가 있으면 `[안내]` 문구와 함께 추가
- [ ] 인스타 카드뉴스 업로드 방식: 정지 PNG 7장 + 모션 3장(`slide_01/03/05.mp4`) 중 어느 것을 1·3·5번 자리에 쓸지 결정 (Post 116과 동일하게 미리보기 단계)
