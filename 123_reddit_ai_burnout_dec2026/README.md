# "Claude가 하라던데요" · 10년 차 IT도 지칩니다 — 레딧 r/sysadmin "AI burnout" 글과 댓글 (2026-12-28)

[한국어](README.md) | [English](README_en.md)

레딧 **r/sysadmin**에 올라온 **"AI burnout"** 글을 정리했습니다. IT 경력 10년 차 작성자(u/saltyschnauzer27)가 "AI를 매일 쓰고 도움도 많이 받지만, 이제는 선을 넘었다"며 쓴 글에 추천 **1.5천**·댓글 **315개**가 달렸습니다. 글과 댓글을 실제 화면으로 캡처해 카드뉴스 7장에 담았습니다.

> 한 줄 요약: **이건 한 사람의 커뮤니티 경험담이지 통계가 아닙니다. 다만 "Claude가 하라던데요" 하면서 검증 없이 속도만 밀어붙이는 요구 — 2명 쓰는 앱과 1,000명 쓰는 시스템을 같은 속도로 올리라는 압박은 실무에서 실제로 벌어지는 일이고, 댓글에서 가장 많은 공감을 받은 대응은 '운영에 올리려면 책임자 이름부터 받자'였습니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 원문 | Reddit r/sysadmin — **"AI burnout"**, u/saltyschnauzer27, 플레어 `Rant` |
| 원문 URL | https://www.reddit.com/r/sysadmin/comments/1ypfyoy/ai_burnout/ |
| 캡처 시점 | 2026-12-28 14:37~14:52 KST (비로그인 데스크톱 화면) |
| 추천·댓글 | 캡처 시점 **1.5천**·**315** (Reddit 반올림 표시) / 12-27 오전 교차 확인 1,463·313 |
| 작성자 | IT 경력 약 10년 차 ("I've been in IT for about 10 years now.") |
| 핵심 주장 | AI를 매일 쓰고 도움이 되지만, "Claude가 하라던데"라는 검증 없는 요구는 선을 넘었다 |
| 인용한 댓글 | kerubi 751표 · Festernd 111표 · akishore 56표 (Radiant_Fondant_4097 190표는 슬라이드 미사용) |
| 성격 | **개인 경험담(커뮤니티 글) · 통계 아님** |
| DM 키워드 | `AIBURNOUT` |

## 무슨 일이 있었나 — 5줄 요약

1. **10년 차 IT가 레딧에 쓴 글** — r/sysadmin에 "AI burnout"이라는 제목으로 올라왔습니다. 추천 1.5천, 댓글 315개가 달렸어요.
2. **"AI slop code"를 당장 운영에 올려달라고 합니다** — AI가 뱉은 코드를 "당장 조직에 적용해달라"고 하고, 컨설턴트는 "회사 전체에 엔터프라이즈 Claude가 없어서 우리가 뭘 아냐"고 하더랍니다.
3. **"웨비나 봤다"며 ERP를 바꾸라 하고, "온프레미스는 왜 쓰냐"고 묻습니다** — 클라우드·SAP 웨비나 하나 보고 ERP를 옮기라 하고, 중요한 운영 시스템에 온프레미스를 쓰는 이유를 묻는다고 해요.
4. **작성자도 AI를 매일 씁니다** — 싫은 건 AI가 아니에요. "Claude가 하라던데, 오늘까지"라는 검증 없는 속도 압박이 문제라고 했습니다.
5. **댓글도 비슷한 하소연** — "Everybody is an IT expert now"(751표), 은행·카드사가 이번 주에만 경고 메일 5통을 보냈다는 댓글(111표), "운영 책임자 서명제" 제안(56표)이 올라왔습니다.

## 원문에서 그대로 확인한 것

| 항목 | 원문 (영문 그대로) | 슬라이드 |
| --- | --- | --- |
| 경력 | "I've been in IT for about 10 years now." | S2 "10년 차 IT가 레딧에 올린 글" |
| AI slop code | "We've got people sending us **AI slop code** asking us to **implement it to the org immediately**" | S3 제목·본문 |
| ERP·온프레미스 | "users telling us we need to **migrate to another ERP system bc they watched a webinar on cloud computing and SAP**, users asking us **why we run an on prem server**" | S4 제목·본문 |
| 작성자의 입장 | "**I use AI daily and find it very helpful**, but I do not walk in engineers office claiming they need to make a new product work in engineering today **bc Claude told me**." | S5 제목·본문 |
| 2명 vs 1,000명 | "**You can implement your little AI app vibe coded for your team of 2 people, but theres a difference when you try to implement it for 1,000 users in an organization.**" | S6 제목·본문 |
| 은행·카드사 경고 (Festernd · 111표) | "This week alone I've gotten 5 mass emails warning against letting AI access credit card/ banking account, from the credit card/ bank." | S4 캡처·본문 |
| 운영 책임자 서명제 (akishore · 56표) | "whoever wants a vibe-coded tool in prod has to sign their name as the on-call owner for patching, backups and access reviews. **Half the requests evaporate before the form even gets submitted.**" | S6 체크포인트 ①·③ |
| 모두가 IT 전문가 (kerubi · 751표) | "**Everybody is an IT expert now.** The fallout is going to be spectacular. Some people that 'I let AI into my email and banking' are going to learn a very painful lesson." | S7 캡처 |
| "다음 주까지" (Radiant_Fondant_4097 · 190표) | "'You only need to do these things Claude says, btw it needs to be done before next week'." | S1 말풍선 3 (캡처는 욕설 포함이라 슬라이드 미사용) |

자세한 원문↔슬라이드 대조표·캡처 파일 목록·한계는 [sources.md](sources.md)에 있습니다.

## 레딧 댓글에서 나온 기준 3줄

- [ ] **① 운영에 올리려면 패치·백업·권한 검토 책임자 이름부터 받기** — akishore 댓글의 아이디어를 한 줄로 옮긴 것. "운영에 올릴 거면 패치·백업·권한 검토 책임자로 서명하게 하라"는 제안에 56표가 붙었습니다.
- [ ] **② "Claude가 된다"와 "검증됐다"는 다른 얘기** — 작성자 글의 논지(검증 없이 속도만 밀어붙인다)를 한 줄로 정리.
- [ ] **③ 이 서명 하나로 요청 절반이 스스로 사라져요** — akishore 원문 "Half the requests evaporate before the form even gets submitted."

## 이 글에서 조심할 점 (사실 검증의 한계)

- **개인 경험담이지 통계가 아닙니다.** 한 사람이 자기 회사·주변에서 겪은 일을 적은 커뮤니티 글입니다. 설문·조사·연구 결과가 아니고, 국내 IT 전체를 대표하지도 않습니다.
- **추천·댓글 수는 화면 표시값입니다.** Reddit은 추천 수를 "1.5천"으로 반올림해 보여줍니다. 12-27 오전 교차 확인값은 1,463·313, 12-28 캡처 시점은 1.5천·315입니다. 시간이 지나면 변합니다.
- **댓글 투표 수도 캡처 시점 값입니다.** kerubi 751 · Festernd 111 · akishore 56 · Radiant_Fondant_4097 190은 "댓글 검색" 결과 화면에 표시된 값 그대로입니다.
- **댓글 315개를 전부 훑은 것은 아닙니다.** "댓글 검색"으로 키워드(bank, intake rule, before next week)에 걸린 댓글과 100% 화면의 상위 댓글만 확인했습니다.
- **원문에 없는 말·수치는 지어내지 않았습니다.** 슬라이드의 한국어 문장은 위 대조표 안의 표현을 풀어 쓴 것입니다.

## 출처

- **원문**: Reddit r/sysadmin, *AI burnout*, u/saltyschnauzer27 — https://www.reddit.com/r/sysadmin/comments/1ypfyoy/ai_burnout/ (2026-12-28 캡처)
- **출발점·교차 확인**: 용데브 〈2026년 12월 27일 주간 레딧 베스트 5선〉 — https://yongdev.dev/post/reddit-weekly-best-2026-12-27 (12-27 오전 기준 추천 1,463 · 댓글 313)
- 캡처 방법·대체 경로 시도·원문↔슬라이드 대조표 전체는 [sources.md](sources.md)

## 이 폴더의 파일

- `README.md` · `README_en.md` — 레딧 글·댓글 요약, 체크리스트 3줄, 한계 (이 문서)
- `sources.md` — 원문 URL·캡처 방법·원문↔슬라이드 대조표·한계
- `caption.txt` — 인스타그램 캡션 (350자, `AIBURNOUT` CTA)
- `threads.txt` — Threads 3타래 발행본 (`AI Threads` 주제 태그, 라이브 URL)
- `slides/` — 카드뉴스 7장 (`slide_01.mp4`, `slide_02.png`, `slide_03.mp4`, `slide_04.png`, `slide_05.mp4`, `slide_06.png`, `slide_07.png`) + 정지 PNG (`slide_01.png`, `slide_03.png`, `slide_05.png`)
