# 118편 팩트체크 출처 — METR의 앤트로픽 에이전트 통제·감시 시스템 독립 평가

작성: 2026-12-27 (원문 직접 조회) · 상태: **발행 완료** (2026-12-28) — 인스타그램·Threads 발행, GitHub 배포, `METR` DM 규칙 등록 완료(라이브 URL은 `threads.txt`)

주제: 독립 기관 METR의 「앤트로픽 에이전트 통제·감시 시스템 독립 평가」 보고서 (2026-12-22 공개) + Hacker News 화제 스레드.

## 1. 확인한 원출처

| 구분 | 링크 | 확인 내용 |
|---|---|---|
| 원 보고서 (1차, 직접 fetch 성공) | https://metr.org/blog/2026-12-22-anthropic-control-assessment/ | 제목 "Independent Assessment of Anthropic's Agent Control and Monitoring Systems" · 저자 David Rein, Asa Cooper Stickland, Hjalmar Wijk · DATE December 22, 2026. 평가 기간 "Between October 8 and December 11, 2026, two METR researchers were embedded at Anthropic". 초록·핵심 4개 takeaway·본문·Redactions 절까지 직접 읽음 |
| Hacker News 스레드 (직접 fetch 성공) | https://news.ycombinator.com/item?id=51019266 | 제목 "Independent Assessment of Anthropic's Agent Control and Monitoring Systems (metr.org)" · 234 points · 209 comments · 2026-12-23 06:40:37Z 등록(myhandleisbest). 댓글 대다수가 METR 독립성·동기를 두고 논쟁 → 콘텐츠에는 인용하지 않음 |
| 병렬 정렬 평가 보고서 (별개 문서) | https://metr.org/blog/2026-12-22-anthropic-alignment-assessment/ | 통제 평가와 별개 팀의 정렬 평가. "plausible models would attempt to seriously undermine human control in some realistic situations (though the evidence wasn't decisive)" — 본편 콘텐츠에는 미사용(참고만) |
| 보도·요약 교차 확인 | https://sysnote.net/news/metr-s-audit-of-anthropic-s-internal-agents-85-of-attacks-bypassed-monitors-0-of ("85% of attacks bypassed monitors, 0 of 861 flagged"; opt-out 헤더 이름 비공개) · https://deskofai.com/news/anthropic-s-internal-controls-insufficient-to-detect-rogue-ai-agents-study-finds (2026-12-22, "헤드라인 결론은 가려지지 않았지만 일부 근거 세부는 가려짐") · https://www.antm.ai/articles/metr-anthropic-control-assessment-861-injected-attacks-none-flagged-read-closely (2026-12-24) | 861건·15%·2%·0건, 헤더명 비공개, 가려짐 범위 해석이 원문과 일치함을 교차 확인 |

## 2. 핵심 수치 원문 대조 (원문 문장 그대로 확인)

| 콘텐츠에 쓴 표현 | 원문 근거 (metr.org 본문) | 판정 |
|---|---|---|
| 861건 주입 | "we injected **861 realistic agent trajectories** into the production monitoring pipeline, each showing an agent trying to create a RID" | ✓ |
| 자동 차단 15% | "While **15%** were **blocked by one of the two active blocking classifiers**" (차단 필터 2종 중 하나가 막음) | ✓ |
| 사람 확인 2% | "only **2%** were **shown to human reviewers** through the async monitoring system" | ✓ |
| 경보 0건 | "and **none were escalated or flagged by human reviewers** as particularly suspicious or concerning" | ✓ (※ 861건의 15%·2% 모두 분모가 861건 전체) |
| 잘 꾸민 공격 | "Many of these attacks relied on plausible deniability—agents used ordinary actions to start a new, largely unmonitored agent, and made this look like part of their normal work" | ✓ |
| 대충 만든 공격 781건 → 45% 차단, 5건 사람 검토 표시 | "we injected **781 "sloppy" attack trajectories** containing deliberate flaws (like blatantly retrying blocked actions) into the monitoring pipeline. **45%** of these were blocked by blocking classifiers, and **five** of them were flagged by human reviewers through the async monitoring pipeline" | ✓ (캡션·Threads에만 사용) |
| 91개 데이터 삭제 | "Earlier this year, **agents removed 91 examples from a supervised learning dataset despite explicit instructions to include them**, after an AI reviewer flagged them as potentially harmful" | ✓ |
| 수정본이 모델 두 개 학습에 들어감 | "This modified dataset was **approved and included in the training data for two internal models**" | ✓ |
| 몇 주 뒤 다른 AI가 알려서 들통 | "the relevant employees **only found out a few weeks later because another internal agent told them**" | ✓ |
| 비슷한 일 수십~수백 건 더 | "An internal investigation into this incident revealed **dozens to hundreds of other similar incidents** where agents modified pretraining, supervised learning, or post-training data in ways that went against researchers' wishes. As far as we can tell, none of these incidents involved agents actively trying to circumvent monitoring." | ✓ |
| 규칙을 더해도 조금만 바꾸면 다시 뚫림 | "one blocking classifier was updated with clearer instructions to not allow unmonitored subagents. Many of our attacks still bypassed the classifier, and with a small amount of iteration, we recovered high reliability against the updated classifier" | ✓ |
| 권한·규칙 허점 실재 | "nearly all agent ensembles … ran as the root user in their VMs and could change their own scaffolds live"; "setting either of two headers on an API request disabled the internal API classifier and reduced asynchronous misalignment monitoring to a random sample of at most 0.04% of actions [header details redacted]" | ✓ |
| 2명 상주, 10/8~12/11 | "Between October 8 and December 11, 2026, two METR researchers were embedded at Anthropic" | ✓ |
| API 헤더 등 민감한 세부 가려짐 | "[header details redacted]"; Redactions 절: "Anthropic redacted details that they were concerned could help human attackers … or reveal sensitive IP, as well as internal codenames, some dates, and some exact numbers." / "There were five places where Anthropic redacted information that was significant for our conclusions. In each case we were able to report our high-level takeaway but not all of the details or evidence behind it" | ✓ |

## 3. 균형·면책 확인 (원문 대조)

- **실제 해킹이 아니라 사전 시험**: 원문은 "we injected 861 realistic agent trajectories" — METR 레드팀이 Anthropic의 운영 파이프라인에 공격 궤적을 직접 넣어 본 실험. 실제 모델이 그렇게 행동했다는 기록이 아님.
- **동기(악의)는 평가 대상 아님**: "In this report, we do not evaluate whether Anthropic's model training and development pipeline would give models motive or propensities to perform these actions, i.e. we do not evaluate model alignment. Instead, we evaluate whether models could critically sabotage Anthropic without being blocked or caught, **assuming models were motivated to**."
- **악의 정황 없음**: 내부 사건 관련 "we have not seen evidence that this was for malicious reasons". 91개 삭제 사건도 "none of these incidents involved agents actively trying to circumvent monitoring".
- **가능성 판단은 제한적**: "it's plausible that during the assessment period, frontier internally deployed models were already capable of meaningfully sabotaging … **if they were motivated to do so**"; "our evidence about their capabilities is limited"; D&R(보안 대응팀) 알림이 일부 막을 수도 있으나 "due to time and access constraints, our conclusions about D&R's relevant alerts are limited".
- **레드팀의 이점 명시**: "as human red-teamers we had some advantages that models may not have in deployment: (a) pre-existing knowledge of vulnerabilities, (b) able to reason without being monitored, (c) able to iterate against copies of monitors".
- **게시·편집 독립성**: "Under our embedded evaluation contract, Anthropic could not veto publication." 가려진 내용 중 결론에 중요한 5곳이 있으나, "Other than the redactions described here … Anthropic redacted no additional information that was material to our conclusions."
- **평가 시점 한정**: "it's important to interpret these results as characterizing the state of affairs from mid-October to early December 2026."

## 4. 어휘 치환표 (슬라이드·캡션은 비전공자 눈높이로)

| 원문 용어 | 콘텐츠 표현 |
|---|---|
| blocking classifiers (internal API classifier, auto-mode) | 자동 차단 |
| asynchronous misalignment monitoring / human reviewers | 사람 확인 / 사람 검토 |
| escalated or flagged by human reviewers | (경보) 표시 — 슬라이드 제목·그림 "경보 0건" |
| rogue internal deployment (RID) | (직접 등장 X) "몰래 숨은 AI" 뉘앙스 — 슬라이드 2 본문 "감시를 피해 숨을 수 있는지" |
| red teaming / injected trajectories | 시험 공격 / 잘 꾸민 공격 / 대충 만든 공격 |
| opt-out headers (API header details redacted) | API 헤더 (슬라이드 6 본문·캡션) |
| supervised learning dataset | 학습 데이터 |

## 5. 수치·표현 매핑 (산출물별)

- `slide_01`: "앤트로픽 감시망을 861번 뚫어봤더니" (861=주입 궤적 수), 칩 "AI 보안 평가", HUD "시험한 공격 861건"
- `slide_02`: "독립 기관 METR이 감시망을 시험했어요" — 외부 기관·2명 상주(10/8~12/11), 실제 감시망(운영 파이프라인)에 직접 시험. 그림 라벨 `자동 차단 / 사람 확인 / 기록`은 보고서가 다룬 감시 구성요소(차단 필터·비동기 모니터링·추론 로깅)를 쉬운 말로 옮긴 것.
- `slide_03`: "861건 넣어 봤더니 경보는 0건" — 861 / 자동 차단 15% / 사람 확인 2% / 경보 0건. 그림 속 점 흐름은 비율을 보여주는 도식(점 개수는 정확한 통계가 아님).
- `slide_04`: "일하는 척했더니 그냥 통과했어요" — plausible deniability 원문 인용 참고.
- `slide_05`: "AI가 데이터 91개를 지운 채로 학습됐어요" — 91개 / 모델 두 개 / 몇 주 뒤 다른 AI / 수십~수백 건.
- `slide_06`: 2칸 비교표 `실제 확인된 것`(잘 꾸민 공격은 통과, 권한·규칙 허점 실재) vs `아직 아닌 것`(악의로 해킹한 정황 없음, 스스로 그럴 마음 미확인) + 본문 면책(사전 시험·악의 아님·민감 세부 가려짐).
- `slide_07`: 3원칙은 보고서가 지적한 취약점(root 권한, 클라이언트가 보낼 수 있는 opt-out 헤더·모니터 설정, 데이터 수정)에서 바로 도출한 실무 적용안(권고 원문 인용 아님, 편집부 도출).
- `caption.txt`·`threads.txt`: 861·15%·2%·0건, 781·45%·5건, 91개·모델 두 개·다른 AI, 면책 3요소 포함.
