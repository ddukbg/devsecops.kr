# 132편 PSAI — 출처·팩트 대조표 (제작 2026-12-30 · 2026-12-31 10:00 KST 슬롯 발행)

- 제작: 2026-12-30 22:05~22:30 KST (사전 제작)
- 대상 슬롯: 2026-12-31(목) 10:00 KST `📰-오전-데브섹옵스-카드뉴스-제작-발행`
- 상태: **2026-12-31 10:00 KST 정규 슬롯 발행 완료** (인스타그램 10:45 공유 완료 · Threads 3타래 10:55 완료 · GitHub `ddukbg/devsecops.kr/132_playstation_ai_policy_dec2026` 푸시 완료 · DM 규칙 `PSAI` 등록)
  - 인스타그램: https://www.instagram.com/p/DhmE-kTI2sd/ (8장 캐러셀, 게시물 212→213, 팔로워 326)
  - Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhmFp2zn2p7 → 2/3 https://www.threads.com/@devsecops.kr/post/DhmFx9xnwui → 3/3 https://www.threads.com/@devsecops.kr/post/DhmF-MvH5MY
  - GitHub: https://github.com/ddukbg/devsecops.kr/tree/main/132_playstation_ai_policy_dec2026 (커밋 `01c19ff` → `e3ef9fc` 라이브 URL 반영)
  - 뉴스픽 파트너스: `partners.newspic.kr/search/searchWord?word=PlayStation` → `login?ref=NO_LOGIN` 리다이렉트 — 재시도 없이 스킵(뉴스픽 문구·Threads 꼬리 답글 없음).
- 아래 캡처는 2026-12-30 22:19~22:22 KST에 브라우저로 직접 촬영한 화면입니다.

## 1. 원문 소스

| # | 매체 / 문서 | 제목 | 저자 | 게재 | URL |
|---|---|---|---|---|---|
| S1 | The Verge | PlayStation has been training AI on your personal data for months | Jess Weatherbed | 2026-12-29 13:57 UTC (본문 캡처 12-30 KST) | https://www.theverge.com/games/1063188/sony-playstation-policy-update-ai-training |
| S2 | The Record (Recorded Future News) | Sony notifies players their data may be used for AI training, months after changing privacy policy | Suzanne Smalley | 2026-12-29 (미국 기준, KST 화면에는 December 30th로 표시) | https://therecord.media/playstation-privacy-policy-ai |
| S3 | PlayStation 공식 | Privacy Policy (US) — Version 10 (08.2026) | Sony Interactive Entertainment | 2026-12-30 22:19 KST 조회 | https://www.playstation.com/en-us/legal/privacy-policy/ |
| S4 | Inven Global | AI-powered tools and capabilities: PlayStation privacy policy says personal data may train AI | — | 2026-12-24 (S1·S2가 인용) | https://www.invenglobal.com/articles/30477/ai-powered-tools-and-capabilities-playstation-privacy-policy-says-personal-data-may-train-ai |
| S5 | PlayStation Support | How to manage privacy settings on PlayStation | Sony | 2026-12-30 조회 | https://www.playstation.com/en-us/support/account/privacy-settings/ |
| S6 | Gaming Route (보조 확인) | PS5 Privacy Policy and AI Training: How to Limit Your Data | Nadia | 2026-12-28 | https://gamingroute.com/ps5-privacy-policy-ai-training/ |

## 2. 팩트 대조표 (슬라이드 ↔ 근거)

| 팩트 | 슬라이드 | 근거 | 상태 |
|---|---|---|---|
| 소니가 글로벌 개인정보 처리방침을 개정해 "developing and training artificial intelligence and machine learning models" 문구를 넣음 | 1·2·3·8 | S3 원문: "…we may use PI to develop and optimise user interfaces, game performance, or new technologies, including developing and training artificial intelligence and machine learning models." / S1·S2 동일 인용 | 확인 |
| 효력 발생일 2026-09-29 | 1·2·4·8 | S1: "with the changes effective from September 29th, 2026" / S2: "revised … on September 29" / 소니 메일 원문(2항): "effective from 29 September 2026" | 확인 |
| 이전(3월) 약관에는 AI 관련 문구 없음 | 2 | S2: "The previous privacy policy, dating to March, reportedly did not feature any language about AI." (S2도 "reportedly"로 표기) | 확인(보도 기준·간접) |
| 12월 24일 Inven Global이 처음 보도 | 2 | S2: "Inven Global reported the policy change on December 24." | 확인(2차 보도) |
| 이용자 메일 통보 12월 26일(12/27 판본도 확인됨) | 1·2·4·8 | S1: "notification sent to PlayStation owners … as of December 26th" / S2: "in the days after Christmas", "a December 27 version of the email obtained by Recorded Future News" | 확인(26~27일 사이 발송) |
| 9/29 → 12/26 = 88일 | 2 | 날짜 계산: date(2026,12,26) − date(2026,9,29) = 88일 (Python 검산) | 확인 |
| 메일 문구 "No action is needed from you for these changes to take effect." | 4·8 | S1 전문 인용 / S2: "'No action is needed from you for these changes to take effect,' the company added." | 확인 |
| 약관상 수집 항목: 이름·유저명·비밀번호·이메일·실제 주소·생년월일·결제정보 등 | 3 | S1: "names, usernames, passwords, email addresses, physical addresses, date of birth, billing information, and more" / S3 "Personal Information You Provide to Us" | 확인 |
| 옵트아웃(모델 학습 거부) 방법 없음 | 1·5·8 | S2: "The revision does not give consumers the ability to opt out of having their data used for model training." / S1: "Sony hasn't provided a clear way for anyone to keep their personal information out of AI training datasets." | 확인 |
| 어떤 데이터가 학습에 쓰이는지·실제 학습 중인지 약관에 미공개 | 4·5 | S2: "The new policy does not include key details, including what data Sony can use for model training and whether it is actually deploying the data for training at this point." | 확인 |
| 소니에 질의했지만 보도 시점 무응답 | 4·5 | S1: "We've asked Sony if it's allowing PlayStation users to opt out of the AI training policy, and will update if we hear back." / S2: "A spokesperson for Sony did not immediately respond to a request for comment." | 확인(보도 시점) |
| 월간 이용자 약 1억 2,700만 명 | 1 | S2: "In September, Sony reported that about 127 million people use PlayStation monthly." | 확인(소니 9월 발표 인용) |
| 완화 조치 3가지: 기기 데이터 최소 수집 / 맞춤형 광고 끄기 / 음성 녹취 수집 거부 | 6 | S2: "limit their exposure by allowing the gaming company to only collect the data it needs to operate its services, disable targeted ads and disallow collection of voice transcripts." / S3 "Your Choices and Rights": Device data collection(Limited/Full), Personalized Advertisements, Voice data collection | 확인 |
| PS5 경로: 설정 > 사용자 및 계정 > 개인정보 / 기기 데이터는 'About Device Data'에서 선택 / 웹: Account Management > Privacy settings | 6 | S5(플레이스테이션 지원): "Settings > Users and Accounts > Privacy" / S3: "Please see About Device Data from your console" / S5: "Account Management → Privacy settings" | 확인(기기 데이터 메뉴 위치는 소니 안내 문구 기준) |

## 3. 캡처 파일 (sources_captures/)

| 파일 | 내용 | 원본 촬영 |
|---|---|---|
| `crop_verge_headline.png` | The Verge 헤드라인 ("PlayStation has been training AI on your personal data for months") | 2026-12-30 22:19 KST, verge_132_top |
| `crop_verge_email_notice.png` | The Verge 본문에 실린 소니 발송 메일 전문 (3문단) | 22:20 KST, verge_132_email |
| `crop_record_headline.png` | The Record 헤드라인 | 22:19 KST, record_132_top |
| `crop_record_optout_para.png` | The Record 본문 — "The revision does not give consumers the ability to opt out…" 문단 | 22:21 KST, record_132_body |
| `crop_ps_policy_ai_bullet.png` | playstation.com Privacy Policy — Services 4번째 항목 전체 문장 | 22:19 KST, ps_policy_132_ai |
| `crop_ps_policy_clause_zoom.png` | 같은 문장에서 "including developing and training artificial intelligence and machine learning models." 부분 확대 (2×) | 동일 캡처 크롭 |
| `crop_ps_policy_services.png` | 같은 페이지 Services 섹션 넓은 크롭 | 동일 캡처 크롭 |

- 원본(풀페이지) 브라우저 스크린샷 사본: `sources_captures/originals/` — `verge_132_top.png`, `verge_132_email.png`, `record_132_top.png`, `record_132_body.png`, `ps_policy_132_ai.png` (browser/ 는 48시간 후 정리되므로 여기에 보존. 게시·공개용 아님, 로컬 증거 보관용).
- 저작권: 기사 스크린샷은 헤드라인/본문 문장 인용 목적의 짧은 크롭만 사용(보도사진·PlayStation 로고·제품 사진 미사용). 배경 씬은 전부 자체 제작(PIL 그라데이션·실루엣·보케·그레인). AI 생성 이미지 0건.

## 4. 미확인·주의 사항

- **실제 학습 수행 여부**: 소니가 실제로 이미 수집 데이터를 AI 학습에 투입했는지 공개된 바 없음(The Record: "whether it is actually deploying the data for training at this point" 미공개). 슬라이드에는 "쓰일 수 있는", "약관에 없음"으로만 표기.
- **학습 대상 데이터의 구체 범위**: 약관은 "PI" 전체를 포괄하는 문구로 읽히지만, 어느 항목이 실제 학습에 들어가는지 명시 없음.
- **소니 공식 입장**: The Verge·The Record 질의에 보도 시점까지 무응답. 12-30 밤 추가 응답 여부는 재확인하지 않음.
- **12/26~27 통보 시점**: The Verge는 12월 26일 기준 수신 메일, The Record는 "12월 27일 판본"을 취득했다고 표기 → 슬라이드는 "12월 26일"로 통일하되 26~27일 사이 발송으로 understanding.
- **약관 버전 표기**: US 페이지 하단 "Version 10 (08.2026)" — 8월 문서 버전이 9월 29일자로 효력 발생. (Gaming Route가 UK 판본도 Version 10 (2026.08)로 보도) → "8월에 만들어진 문서가 9월 29일 효력"이라는 해석은 간접 근거(문서 버전 표기)뿐이므로 슬라이드 주장에는 사용하지 않음.
- **이전 3월 약관에 AI 문구 없음**: The Record가 "reportedly"로 전함(1차 아카이브 대조는 본 제작에서 직접 재확인하지 않음). 슬라이드 2에서 단정하지 않고 "이전 약관엔 AI 문구가 없었어요"로 기재.
- **완화 설정의 효력**: The Record는 "노출을 줄일 수 있다"고만 표현. 세 설정이 AI 학습 자체를 막는지 소니가 확인하지 않음 → 슬라이드 6에 "소니가 밝히지 않았어요"로 명시.
- **한국 계정 적용 범위**: 한국 거주자는 Sony Interactive Entertainment Inc.가 컨트롤러이며 "South Korea addendum"이 별도 존재(정책 원문). 본 편은 글로벌 정책 기준으로 정리했고 한국 부록의 별도 조항은 확인하지 않음.
- **소니 서포트 페이지 메뉴명**: PS5 "Settings > Users and Accounts > Privacy"는 Sony Support 기준. 기기 데이터(Limited/Full) 실제 메뉴 깊이는 소니 문서가 "About Device Data"라고만 안내(오픈소스 추적 사이트도 미검증 경로로 표기) → 슬라이드에는 "'About Device Data'에서 선택"으로만 적음.
