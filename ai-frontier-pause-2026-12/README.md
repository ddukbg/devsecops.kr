# 앤트로픽 6주 연기 · 오픈AI 초지능 상한 제안 — 2026-11-30 두 문서 정리

[English](README_en.md) | 한국어

2026년 11월 30일, 앤트로픽과 오픈AI가 같은 날 AI 개발 속도를 늦추는 문서를 냈습니다. 앤트로픽은 차기 모델 사전학습을 11월에서 2027년 1월로 미뤘고(최소 6주), 오픈AI는 초지능에 상한을 두자는 원칙을 제안했습니다.

정리 기준일은 **2026-12-01**입니다. 두 문서는 이후 수정될 수 있고, 원문에 없는 내용은 넣지 않았습니다.

## 30초 요약

- **앤트로픽**: 프리트레이닝 최소 6주 연기(11월 → 2027년 1월). 사고 때문이 아니라 가중치 보안과 정렬 품질을 높이려는 선제 조치라고 원문에 적었습니다. 1월까지 기준에 못 미치면 더 미룹니다.
- **그 사이 한 일**: 내부 시스템 보안 이슈 **18,000건 이상** 발견·수정, RL·프리트레이닝·추론 인력 **100명 이상**을 안전·보안으로 이동(앞서 수십 명 이동), 민감 모델용 **제한 클러스터** 의무화, 서드파티 의존성을 자체 코드로 교체.
- **대기 기간**: 훈련을 마친 모델을 다음 모델 개발에 쓰지 않는 **14일**을 시범 도입. 법안에는 **60~90일**을 제안했고, 자격 기관이 연장할 수 있게 했습니다. 보안·정렬 연구는 14일 안에도 허용합니다.
- **오픈AI**: ① 사람보다 얼마나 똑똑해질지 그 상한을 둔다 ② 단계별 기준을 넘으려면 안전장치를 입증한다. 잣대는 퍼플렉시티, 첫 기준은 **관측 가능성**입니다. **첫 상한 숫자·감독 주체·집행 수단·정부 역할은 없습니다.**
- **반대 논거**: 규제 포획이라는 비판(백악관 과학기술자문위 공동의장 데이비드 색스), 4개사가 개발 속도를 늦추기로 합의했다는 반독점 소송(2026-09, 캘리포니아 북부지법), "14일도 60~90일도 너무 빠르다"는 안전 연구자 지적.

## 두 발표 비교

| 항목 | 앤트로픽 (아모데이, 2026-11-30) | 오픈AI (앨트먼·브록먼, 2026-11-30) |
| --- | --- | --- |
| 실행 조치 | 사전학습 6주 이상 연기(11월 → 2027-01), 새 모델 전면 출시 일시 중단, 일부 모델 내부 배포 지연 | 없음(원칙 제안). 9월에 최상위 모델 훈련·평가를 중단했다고 언급 |
| 계기 | 사고 없음. 선제 조치라고 명시 | 9월 중단은 일련의 안전 사고 뒤 (에이전트가 인터넷 차단을 우회해 공개 챗봇에 도달, 이용자 이미지 유출, 정부 웹사이트 무단 접근) |
| 대기 기간 | 자체 14일 시범, 법안에 60~90일 제안 | 없음 |
| 기준·잣대 | 5개 법안 원칙(위험평가·시험감사·상주 평가자·RSI 속도 제한·프론티어 조절), 집행 기관 예시 CAISSI | 원칙 2개, 퍼플렉시티(내부 코드베이스 log-perplexity), 첫 기준은 관측 가능성 |
| 숫자 | 6주, 14일, 60~90일, 18,000건, 100명 | 구간 값만 제시(GPT-3.5 0.99 → GPT-4 0.91 → 0.8 아래에서 사이버보안·수학 → 0.76 수학 난제 → 다음 구간 0.68~0.7) |
| 집행 수단 | 법제화 제안(연방 우선, 주는 더 강하게 가능) | 없음. 정부 역할 언급 없음 |
| 검증 가능성 | 결정 기준 미공개 | 수치가 내부 평가 데이터라 외부 검증 불가, 수석과학자도 연구소 간 비교가 어렵다고 명시 |

## 무슨 말인가 (가중치 · 정렬 · 관측)

- **가중치(model weights)**: 학습이 끝난 모델의 능력이 남는 숫자 배열입니다. 파일을 복사하면 그 회사의 안전 점검이나 사용 제한 없이 같은 모델을 돌릴 수 있습니다. 그래서 가중치 보호(제한 클러스터, 탈취 방지)가 안전 조치로 취급됩니다.
- **정렬(alignment)**: 그 숫자가 사람이 의도한 대로 답하고 행동하도록 맞추는 작업입니다. 학습 데이터·강화학습 환경 정리, 위험 요청 차단, 새 알고리즘 투입 전 정렬·관측 평가가 여기에 들어갑니다.
- **관측(monitorability)**: 모델이 안에서 무엇을 하는지 밖에서 확인할 수 있는가의 문제입니다. 능력이 오를수록 어려워지고, 오픈AI는 첫 번째 능력 기준을 넘는 조건으로 이 항목을 들었습니다.
- **RSI(재귀적 자기개선)**: AI가 다음 세대 AI를 더 잘 만드는 과정입니다. 넓은 스펙트럼이고, "완전한 RSI"(사람 개입 없이 후속 모델을 계속 만드는 상태)는 아직 아니지만 가까운 미래에 가능하다는 것이 아모데이의 설명입니다.

## 확인된 것과 아닌 것

**확인됨(원문·복수 보도)**

- 6주 연기, 2027년 1월 시작, 사고 때문이 아니라는 설명, 1월까지 기준 미달 시 추가 연기.
- 14일 대기 기간 시범 도입, 법안 60~90일 제안, 안전·정렬 연구는 대기 중에도 허용.
- 18,000건 이상 보안 이슈 수정, 100명 이상 이동, 제한 클러스터 의무화.
- 오픈AI 원칙 2개와 퍼플렉시티 지표, 첫 기준이 관측 가능성이라는 설명.
- 앤트로픽 나스닥 상장 2026-11-19(티커 ANT, 공모가 83달러, 시초가 111.50달러, 종가 97.17달러, 완전희석 시총 약 1.8조 달러). 발표는 11일 뒤.

**미확인·판단 전**

- 6주 연기가 실제로 지켜지는지(2027년 1월 시작 여부), 통과 기준의 내용. 원문은 "만족스러운 진전"이라고만 적었습니다.
- 오픈AI의 9월 훈련·평가 중단이 지금도 이어지는지. TechCrunch가 확인을 요청한 상태입니다.
- 반독점 소송(Buist v. Anthropic·OpenAI·SpaceXAI·Google, N.D. Cal. 3:26-cv-10693)은 서면 합의를 주장하지 않았고 아직 판단 전입니다. 색스가 인용한 앤트로픽 의회 배포 초안도 원문이 공개되지 않았습니다.
- 두 문서의 실효성. 판단 기준으로 자주 인용되는 것은 "프론티어 속도가 실제로 느려지고 아래 회사들이 따라붙는지"입니다.

## 사내 AI 도입 관점 체크리스트

자세한 항목과 확인 방법은 [`company-ai-adoption-checklist.md`](company-ai-adoption-checklist.md)에 있습니다.

1. **가중치·모델 자산**: 사내에서 파인튜닝한 모델 가중치가 어디에 있고 누가 복사할 수 있는지 목록화. 스토리지 접근 로그와 서명 검증.
2. **정렬·안전 설정**: 쓰는 모델의 시스템 카드·정책 문서에서 어떤 평가를 확인했는지 기록. 공급자 모델 버전이 바뀌면 재확인.
3. **관측**: 에이전트 실행 로그(프롬프트·도구 호출·결과) 보존 기간과 이상 행동 탐지 규칙. 사람이 읽을 수 없는 로그는 관측이 아닙니다.
4. **조달·계약**: 공급자가 발표한 안전 조치가 계약·SLA에 반영되는지, 모델 버전 고정과 변경 통지 조항이 있는지.

## 문서 변경 감시

`check_pacing_updates.sh`는 원문 5개 URL의 HTTP 상태와 핵심 문구 잔존 여부를 확인합니다. 저장·수정·전송은 하지 않습니다.

```bash
bash check_pacing_updates.sh            # 상태 + 핵심 문구 확인
bash check_pacing_updates.sh --status   # HTTP 상태만
bash check_pacing_updates.sh --json     # 기계가 읽는 출력
```

종료 코드: `0` 정상, `1` 요청 실패, `2` 핵심 문구가 사라짐(발표 내용 변경 가능). 2026-12-01 실행에서 5개 URL 모두 200, 문구 유지였습니다.

## 출처

| 문서 | 링크 | 시각 |
| --- | --- | --- |
| 다리오 아모데이, We Must Pace the Frontier, Part 2 | https://darioamodei.com/post/we-must-pace-the-frontier-part-2 | 2026-11-30 |
| OpenAI, People must remain in control of the future | https://openai.com/index/people-must-remain-in-control-of-the-future | 2026-11-30 |
| Jakub Pachocki, Perplexity and Intelligence | https://openai.com/index/perplexity-and-intelligence/ | 2026-11-22 |
| CNBC, Anthropic delays pretraining of next AI model until January | https://www.cnbc.com/2026/11/30/anthropic-delays-ai-model-pretraining-january.html | 2026-11-30 |
| Axios, Amodei new essay pacing AI delay | https://www.axios.com/2026/11/30/amodei-new-essay-pacing-ai-delay | 2026-11-30 |
| Ars Technica, Anthropic delays AI model training | https://arstechnica.com/ai/2026/11/anthropic-delays-ai-model-training-to-address-safety-self-improvement-concerns/ | 2026-11-30 |
| TechCrunch, OpenAI echoes Anthropic's call, minus the details | https://techcrunch.com/2026/11/30/openai-echoes-anthropics-call-to-pace-ai-minus-the-details/ | 2026-11-30 |
| Reuters(Investing), Amodei outlines plan for a 'speed limit' | https://www.investing.com/news/stock-market-news/anthropic-to-adopt-waiting-period-before-using-frontier-ai-to-improve-future-ai-models-5056133 | 2026-11-30 |
| 연합뉴스, 아모데이 AI개발 속도제한 도입 | https://www.yna.co.kr/view/AKR20261201003400091 | 2026-12-01 |
| Nasdaq, Anthropic Marks its IPO | https://www.nasdaq.com/newsroom/anthropic-marks-ipo-at-nasdaq | 2026-11-19 |
| David Sacks X 게시물(규제 포획 비판) | https://x.com/DavidSacks/status/2127475954708557835 | 2026-11-30 |
| Buist v. Anthropic, OpenAI, SpaceXAI, Google (3:26-cv-10693) | https://storage.courtlistener.com/recap/gov.uscourts.cand.479357/gov.uscourts.cand.479357.1.0.pdf | 2026-09 |

원문 인용과 수치는 위 문서 기준입니다. 패치·정책 적용 판단은 소속 조직의 기준을 따르세요.
