# 123편 소스·검증 노트 — reddit r/sysadmin "AI burnout" (레딧 캡처)

- 상태: **발행 완료** (2026-12-29 10:00 KST 정규 슬롯) — 인스타그램·Threads 3타래 발행, GitHub 배포, `AIBURNOUT` DM 규칙 등록 완료(라이브 URL은 `threads.txt`).

- 수집·캡처 시각: 2026-12-28 14:37~14:52 KST (브라우저: 원격 Chrome, 뷰포트 1920×945)
- 원문 URL: **https://www.reddit.com/r/sysadmin/comments/1ypfyoy/ai_burnout/**
- 작성자: **u/saltyschnauzer27** · 플레어 `Rant` · 게시 시점 표시 "8일 전"(캡처 시점 기준)
- 출발점 단서: 용데브 〈2026년 12월 27일 주간 레딧 베스트 5선〉 — https://yongdev.dev/post/reddit-weekly-best-2026-12-27
  (12/27 오전 수집 기준 r/sysadmin "AI burnout" · 추천 1,463 · 댓글 313)
- **캡처 시점 라이브 표시: 추천 1.5천(≈1,500) · 댓글 315** — Reddit이 "1.5천"으로 반올림 표시

## 1. 캡처 방법 / 대체 여부 (솔직 기록)

- **실제 reddit.com 화면 캡처 성공.** 로그인 없이 `www.reddit.com` 데스크톱 페이지가 열렸고, 글·댓글을 그대로 캡처했다.
- 시도했다가 막힌 경로:
  - `old.reddit.com/r/sysadmin/comments/1ypfyoy/ai_burnout/` → 로그인 페이지로 리다이렉트(사용 불가)
  - `www.reddit.com/.../ai_burnout.json` (web_fetch) → HTTP 403
  - 대체 미러·yongdev 요약은 캡처 대체로 쓰지 않음 (yongdev는 출발점·수치 교차 확인용)
- 캡처 품질을 위해 쓴 브라우저 조작(전부 실제 페이지에서 수행):
  1. 배율 100%(1920×945)에서 본문 6문단이 한 화면에 들어오는 것을 확인 → `01_reddit_post_100pct_144530.png`
  2. 배율 250%(768×378 CSS px)로 확대해 본문·댓글 글자가 커진 화면을 캡처(카드용 크롭 소스)
  3. 250%에서는 본문이 접혀(`max-height` 클램프) "더 읽기" 버튼이 떠 있어, **"더 읽기"를 클릭해 본문 전체를 펼친 뒤** p3~p6를 캡처 (접히기 전 화면도 보관: `03_...clamped...`)
  4. 댓글은 페이지 내 **"댓글 검색"**으로 특정 댓글을 띄워 캡처 → 댓글 카드에 **투표 수**가 함께 표시됨
  5. 캡처에는 Reddit UI 일부(뒤로가기 화살표, `…`, 뒤로가기 등)와 한국어 UI 라벨("8일 전", "투표 111개")이 원본 그대로 들어 있음
- 캡처 이미지에는 로그인 계정 정보가 없음(비로그인 상태). 공개 포럼의 작성자·댓글러 핸들은 원문 그대로 노출.

## 2. 캡처 파일 목록

### `sources_captures/raw/` — 브라우저 원본 스크린샷

| 파일 | 내용 |
|---|---|
| `01_reddit_post_100pct_144530.png` (1920×945) | 100% 배율. 글 헤더·제목 "AI burnout"·Rant·본문 6문단·추천/댓글 수(1.5천 / 315) 한 화면 |
| `02_reddit_post_top_250pct_144246.png` (768×378) | 250% 배율. r/sysadmin·u/saltyschnauzer27·"AI burnout"·Rant·p1·p2 |
| `03_reddit_post_clamped_before_expand_250pct_144308.png` | 참고: "더 읽기" 클릭 전, 본문이 접혀 있던 화면 (p3 3줄까지 + 1.5천/315) |
| `04_reddit_post_p3p4_expanded_250pct_145112.png` | "더 읽기" 후. p3 전체(AI slop code~ERP~온프레미스)·p4 |
| `05_reddit_post_p5p6_stats_250pct_145123.png` | p5(2명 vs 1,000명)·p6·추천/댓글/공유 바(1.5천 · 315) |
| `06_comment_Festernd_111_250pct_144728.png` | 댓글 검색 "bank" 결과 — **Festernd, 투표 111개** (은행·카드사 경고 메일) |
| `07_comment_kerubi_751_250pct_144743.png` | 댓글 검색 "bank" 결과 — **kerubi, 투표 751개** ("Everybody is an IT expert now…") |
| `08_comment_akishore_56_250pct_144820.png` | 댓글 검색 "intake rule" 결과 — **akishore, 투표 56개** (온콜 책임자 서명제) |
| `09_comment_Radiant_190_250pct_144850.png` | 댓글 검색 "before next week" 결과 — **Radiant_Fondant_4097, 투표 190개** (슬라이드 미사용·보관) |
| `10_search_bank_100pct_143920.png`, `11_search_bank_100pct_scrolled_143931.png` | 100% 배율 댓글 검색 화면(Festernd 111·kerubi 751·Botto71 9 확인) |

### `sources_captures/crops/` — 카드에 넣은 크롭 (raw에서 잘라냄, 리사이즈 전)

| 크롭 | 원본 | 쓰인 곳 |
|---|---|---|
| `post_header.png` (404×110) | 02 | S2 카드 (r/sysadmin · 8일 전 · u/saltyschnauzer27 · AI burnout · Rant) |
| `stats_bar.png` (247×36) | 05 | S1 커버·S2 카드 (⇧ 1.5천 ⇩ · 💬 315 · 공유) |
| `post_p1.png` (404×90) | 02 | S5 카드 |
| `post_p2.png` (404×90) | 02 | S5 카드 |
| `post_p3.png` (404×162) | 04 | S3 카드 (AI slop code ~ ERP ~ on-prem) |
| `post_p4.png` (404×42) | 04 | 보관 (슬라이드 미사용) |
| `post_p5.png` (404×62) | 05 | S6 카드 (2명 vs 1,000명) |
| `post_p6.png` (404×102) | 05 | 보관 (슬라이드 미사용) |
| `comment_festernd.png` (389×214) | 06 | S4 카드 |
| `comment_kerubi.png` (389×181) | 07 | S7 카드 |
| `comment_akishore.png` (389×277) | 08 | 보관 (S6 체크포인트 문구의 원출처) |
| `comment_radiant.png` (389×311) | 09 | 보관 (커버 말풍선 3 "다음 주까지요"의 원출처) |

## 3. 원문 → 슬라이드 대조 (원문에 있는 표현만 번역·요약)

| 원문 (그대로) | 슬라이드 |
|---|---|
| "I've been in IT for about 10 years now." | S2 제목 "10년 차 IT가 레딧에 올린 글" / "IT 경력 10년 차" |
| "But now, it's gotten out of hand with AI. Don't get me wrong, **I use AI daily and find it very helpful**, but I do not walk in engineers office claiming they need to make a new product work in engineering today **bc Claude told me**." | S5 캡처+본문 "작성자도 AI를 매일 씁니다 / 싫은 건 AI가 아니에요 / 'Claude가 하라던데, 오늘까지'라는 검증 없는 속도 압박이 문제죠" |
| "We've got people sending us **AI slop code** asking us to **implement it to the org immediately**, consultants coming in claiming we do not know what we are doing bc we don't have enterprise Claude for the whole company…" | S3 캡처(옐로 하이라이트 2곳)+본문 "'AI slop code'라는 말 그대로, AI가 뱉은 코드를 당장 적용해달라고 합니다. 컨설턴트도 와서 '우리가 뭘 아냐'고 하네요." |
| "…users telling us we need to **migrate to another ERP system bc they watched a webinar on cloud computing and SAP**, users asking us **why we run an on prem server** for a critical production sensitive system, the list goes on." | S1 말풍선 1·2 / S4 제목 "웨비나 하나 보고 ERP를 바꾸재요" + 본문 "'웨비나 봤다'며 ERP를 바꾸라 하고, '온프레미스는 왜 쓰냐'고 묻는 요청." |
| Festernd (투표 111): "**This week alone I've gotten 5 mass emails warning against letting AI access credit card/ banking account, from the credit card/ bank.** Apparently quite a few idiots will be learning painful lessons soon." | S4 캡처 + 본문 "은행·카드사에서 'AI에 계좌 접근을 주지 말라'고 이번 주에만 경고 메일 5통을 받았대요." |
| "**You can implement your little AI app vibe coded for your team of 2 people, but theres a difference when you try to implement it for 1,000 users in an organization.**" | S6 캡처 + 제목 "2명 쓰는 앱과 1,000명 쓰는 시스템" / 본문 "2명이 쓸 앱이면 그냥 만들어도 돼요. 문제는 1,000명이 쓰는 조직에 올릴 때죠." |
| akishore (투표 56): "…a simple intake rule: **whoever wants a vibe-coded tool in prod has to sign their name as the on-call owner for patching, backups and access reviews. Half the requests evaporate before the form even gets submitted.**" | S6 체크포인트 ① "운영에 올리려면 패치·백업·권한 검토 책임자 이름부터 받기" ③ "이 서명 하나로 요청 절반이 스스로 사라져요" |
| Radiant_Fondant_4097 (투표 190): "…'You only need to do these things Claude says, **btw it needs to be done before next week**'." | S1 말풍선 3 "Claude가 하라던데, 다음 주까지요" (코멘트 캡처 자체는 욕설 포함이라 슬라이드에 넣지 않고 보관) |
| kerubi (투표 751): "**Everybody is an IT expert now.** The fallout is going to be spectacular. Some people that 'I let AI into my email and banking' are going to learn a very painful lesson." | S7 캡처 |

작성자·댓글러의 원문에 없는 말·수치는 지어내지 않았다. 슬라이드에서 우리 말로 붙인 문장은 위 대조표 안의 표현을 풀어 쓴 것에 한정했다.
(S6 ② "'Claude가 된다'와 '검증됐다'는 다른 얘기"는 p2·p5의 '검증 없이 속도만 밀어붙인다'는 논지를 한 줄로 정리한 것.)

## 4. 사실 검증의 한계

- **개인 경험담(커뮤니티 글)이지 통계가 아니다.** 추천·댓글 수는 Reddit 화면 표시값이며 시간이 지나면 변한다: 12/27 오전 1,463·313 → 12/28 14:38 **1.5천·315**.
- Reddit은 추천 수를 반올림해 "1.5천"으로 표시한다 → 정확한 수치 표기는 yongdev 12/27 기준 1,463을 교차 참고.
- 각 댓글의 투표 수(111·751·56·190)는 캡처 시점 "댓글 검색" 결과에 표시된 값 그대로.
- yongdev 요약의 "은행·카드사가 AI에 계좌 접근을 맡기지 말라는 메일"은 **본문이 아니라 Festernd 댓글(투표 111)**에서 확인됨.
- 댓글 검색은 검색어("bank", "intake rule", "before next week")가 포함된 댓글만 보여 주므로, 그 외 댓글 전체를 훑은 것은 아니다. (페이지 기본 정렬 화면의 상위 댓글 k0rbiz·wellmaybe_·themastermatt·thaneliness·kerubi·Radiant·akishore 등은 100% 배율 스냅샷에서 확인)
- "더 읽기" 클릭 전후로 캡처가 나뉘어 있어, p1·p2 크롭(02)은 클릭 전 화면, p3~p6 크롭(04·05)은 클릭 후 화면에서 잘랐다(동일 페이지·동일 세션).
- 제목·본문·댓글의 영문 원문은 슬라이드 카드 안에 그대로 들어가 있고, 한국어 요약은 그 옆·아래에 병기했다.

## 5. 기타

- 발행 후속 완료: GitHub 정리본 폴더 `123_reddit_ai_burnout_dec2026` 생성·푸시, `AIBURNOUT` 키워드 DM 등록, Threads 3/3에 GitHub 링크 추가.
- 뉴스픽 파트너스: 이 소재는 레딧 커뮤니티 글이라 연결할 제휴 기사 링크 없음 → 패스.
- 캡처에 포함된 한국어 UI 라벨("8일 전", "투표 111개")은 브라우저 로케일(KR) 때문이며, 원문 그대로 두었다.
