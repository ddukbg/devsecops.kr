# 릴스 37 v3 — 실제 자료 출처·권리·검증 기록 (수집일 2026-12-27 KST · 발행 2026-12-28 KST)

> **발행 기록.** 이 문서는 2026-12-28 19:30 KST `@devsecops.kr` 인스타그램 릴스(정규 슬롯)·Threads 3타래로 공개 발행된 **릴스 37 v3**(실제 공개 자료 교체판)의 프레임 출처 기록이다. 라이브 링크는 [threads.txt](threads.txt)에 있다.
> 이 문서는 v3 프레임(912×810 둥근 프레임) 안에 넣은 **실제 공개 자료**의 출처·수집일·원문 인용·권리 상태를 기록한다.
> v1·v2 파일과 `sources.md`(사실 검증)는 제작 폴더에 그대로 보존했고, v3에서 새로 추가된 자료만 여기에 적는다.
> 원칙: **유출 개인정보·실제 피해자 얼굴/신원(비식별화 전)·허위 스크린샷(지어낸 채팅/로그) 없음.** 모든 프레임 이미지는 ① 공식 문서(PDF) 직접 렌더, ② 공개 웹페이지의 브라우저 화면 캡처, ③ 공개 보안업체 보고서의 공개 이미지 파일 중 하나이며, 자체 도형은 컷2의 실측 바 카드 하나뿐이다(수치는 WSJ 보도 인용, 화면에도 "WSJ 보도 수치 재구성" 표기).

## 0. 수집 방법·환경

- 수집일: **2026-12-27 (Asia/Seoul)**, 모두 오늘 직접 내려받거나 캡처함.
- 원문 텍스트 확인: `web_fetch`(WSJ·TOVIMA·TNW·전자신문·DOJ·Silicon Report·Cryptopolitan·Arctic Wolf·JUMPSEC·FBI·IC3).
- 화면 캡처: 원격 브라우저(Chrome, Windows) — 기본 뷰포트 1920×945, TOVIMA 페이지는 브라우저 확대 125%(1536×756)로 캡처 → 캡처 파일명에 크기 표기.
- PDF: `curl`로 내려받아 PyMuPDF로 200 dpi 렌더(IC3 FLASH), 원문 그대로 보관.
- 캡처 원본은 `v3_src/screens/`, 내려받은 원본(PDF·보고서 이미지)은 `v3_src/raw/`에 있음. (`browser/`는 48시간 후 정리되는 임시 폴더라 사용한 캡처는 모두 `v3_src/screens/`로 복사해 둠)

## 1. 컷별 사용 자료 표

| 컷 | 프레임 내용(화면에 실제로 보이는 것) | 자료 유형 | 출처 | 원문 URL | 로컬 수집 파일 | 권리·공개 상태 | 크롭·처리 |
|---|---|---|---|---|---|---|---|
| **컷1 (표지)** | WSJ 기사 헤드라인 클립: `THE WALL STREET JOURNAL.` 라벨 · `North Korea’s Hackers Used American AI to Steal Faces, Files and Crypto` · 부제 `A trove of the operatives’ own data shows them using chatbots at nearly every step of a scheme that hit more than 1,400 victims and, the FBI says, stole $400 million` · `26.12.2026 15:39` · `By Sam Kessler and Emma Scott, The Wall Street Journal` · 기사 상단 사진(조선로동당 중앙위원회 제9기 제3차전원회의, 2026-12-21 촬영·12-22 배포, KCNA via REUTERS) | 보도 화면 캡처(WSJ 전문 재수록 페이지) | WSJ 원문(Sam Kessler·Emma Scott, 2026-12-25) → **TOVIMA(그리스) 재수록 페이지** 화면 | 원문: https://www.wsj.com/tech/cybersecurity/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto-64824c5b · 재수록: https://www.tovima.com/wsj/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto/ | `v3_src/screens/wsj_tovima_top_zoom125_1536x756.png` (라벨·헤드라인·날짜·필자·사진) · `v3_src/screens/wsj_tovima_subhead_1920x945.png` (부제) | © Dow Jones & Company(WSJ) / TOVIMA 전재 기사. **보도 인용 목적의 짧은 화면 캡처 + 출처 표기** — 미리보기 전용, 발행 전 사용자 판단 필요. 사진 © KCNA via REUTERS(기사에 실린 그대로, 별도 표기: `사진 KCNA/REUTERS`) | 원본 픽셀을 그대로 잘라 재배치: 라벨 1.65×, 헤드라인 1.12×, 부제 1.20×, 필자 1.46×, 사진 1.10×(상단 부분). 글자 재입력·합성 없음 |
| **컷2 (① WSJ 1년 기록)** | 가로 바 카드: `1년간 AI 서비스 접속 일수` · `2025.11 ~ 2026.11 · 해커 서버 웹 기록 30,000건 분석` · Gemini **121일** / ChatGPT **107일** / Google AI Mode **64일** / Claude **49일** / Grok **39일** · 각주 `※ 하루에 여러 서비스를 써도 각각 1일로 집계 · WSJ 보도 수치 재구성` | **실측 차트(자체 제작)** — WSJ 공개 수치 사용 | 수치 출처: WSJ(2026-12-25) 인용 보도 4곳 교차 확인 — TNW(2026-12-26)·Silicon Report(2026-12-26)·Cryptopolitan(2026-12-26)·Seoul Economic Daily English(2026-12-26) | https://thenextweb.com/news/north-korean-hackers-facestealer-us-ai-chatbots-wsj · https://www.siliconreport.com/north-korean-hackers-used-chatgpt-gemini-to-steal-crypto-wsj-reports · https://www.cryptopolitan.com/gemini-tops-north-korean-hackers-ai-logs/ · https://en.sedaily.com/business/2026/12/26/north-korean-hackers-used-chatgpt-gemini-to-steal-crypto · 원문 https://www.wsj.com/tech/cybersecurity/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto-64824c5b | `build_v3_frames.py`의 `build_cut2()` (그래픽 자체 제작) | 숫자는 사실 정보(저작권 대상 아님). **차트 원본 이미지(WSJ이 만든 도표·그래픽)는 확보하지 못함** → 화면에 "WSJ 보도 수치 재구성"이라고 명시 | 2× 초해상도(1824×1620)로 직접 드로잉 — Pretendard ExtraBold/SemiBold/Medium, 테마 색(크림 `#F4F0E4`·시안 `#56E0F5`) |
| **컷3 (② 사람을 속일 때)** | 가짜 화상회의 화면 캡처: 상단 참가자 타일 3개(얼굴은 **원문 게시자가 픽셀화**), 큰 타일도 픽셀 얼굴, 하단 줌 툴바 `Participants 4 · Chat · Reactions · Share · Security · More`, 참가자 이름표는 검게 가려진 원본 그대로 | 보안업체 보고서 공개 이미지(실제 캠페인 화면) | **Arctic Wolf Labs**, “BlueNoroff Uses ClickFix, Fileless PowerShell, and AI-Generated Fake Zoom Meetings to Target Web3 Sector” (2026-04-27 게시, 2026-09-03 수정) — **Figure 9** | 글: https://arcticwolf.com/resources/blog/bluenoroff-uses-clickfix-fileless-powershell-and-ai-generated-zoom-meetings-to-target-web3-sector/ · 이미지: https://arcticwolf.com/wp-content/uploads/2026/04/bluenoroff-fig07b.png (1500×714, 348 KB) | `v3_src/raw/arcticwolf/bluenoroff-fig07b.png` | © Arctic Wolf Networks, Inc. 공개 위협 인텔리전스 블로그의 공개 그림. **피해자 얼굴 픽셀화는 Arctic Wolf가 원문에서 한 처리**(캡션: “Faces have been pixelated to protect victim identities.”) — 우리는 추가 노출/복원 없음 | 원본 가로 중앙 859px × 높이 714 전체를 912×758로 리사이즈(1.06×). 픽셀 얼굴·타일·툴바 모두 그대로 |
| **컷4 (③ 악성코드 만들 때)** | 가짜 Microsoft Teams 회의 화면 + ClickFix 프롬프트: `Teams tab / Teams bot / Azure Function` 목록 · `Upgrade to latest SDK version if you’re using the TeamsFx SDK in the browser environment.` · `Run this command on Terminal.` · `Bash` · `Copy` 버튼 · `set TeamsFx_API_KEY="BOtlweWKewotkWQKEWODNXCSK"` 등 환경변수 줄 · `Make sure no other app is using your camera and mic.` | 보안업체 보고서 공개 이미지(실제 캠페인 화면) | 같은 Arctic Wolf Labs 보고서 — **Figure 8** | 이미지: https://arcticwolf.com/wp-content/uploads/2026/04/bluenoroff-fig06b.png (975×513, 197 KB) | `v3_src/raw/arcticwolf/bluenoroff-fig06b.png` | © Arctic Wolf Networks, Inc. 공개 그림. 화면 속 `TeamsFx_API_KEY` 등은 공격자가 심어 둔 **미끼용 환경변수 이름/값**으로 보이며 실제 피해자 개인정보가 아님(보고서 설명: “benign-looking decoy commands mixed with the injected PowerShell cradle”) | 원본 (315,154)–(735,503) 420×349 크롭 → 912×758(≈2.17× 확대). 상단 파란 공지 배너·우측 스크롤바 제외 |
| **컷5 (④ 훔친 자료 정리할 때)** | FBI IC3 FLASH 문서 첫 페이지: 헤더(`FBI FLASH`, `TLP:CLEAR`, `ACTIONABLE CYBER INTELLIGENCE`, `12 NOVEMBER 2026`, `FLASH Number AC-111226-MS`) · 제목 `North Korean Hackers Use Secretly Recorded Webcam Library of 900+ Tech Workers in $400M “FaceStealer” Crypto Theft Scheme` · **Figure 1**(FBI가 가리고 흐리게 처리한 900개 피해자 웹캠 영상 썸네일 16열×8행) · 캡션 `Figure 1 - FBI redacted and blurred examples of the 900 victim videos secretly recorded by North Korean hackers.` | 미국 정부 공식 문서(PDF) | **FBI IC3 FLASH AC-111226-MS** (2026-11-12, 7쪽) | https://www.ic3.gov/CSA/2026/261112.pdf | `v3_src/raw/ic3_261112.pdf` (745,635 B, sha256 `f12a76dc2460cf75…`) → `v3_src/raw/ic3_p1_200.png` (200 dpi, 1700×2200) | **미국 연방정부(FBI) 저작물 = 공개 문서, 배포 등급 TLP:CLEAR**. Figure 1의 얼굴은 **FBI가 직접 redacted/blurred 처리**한 공개용 이미지 | PDF 1쪽 (20,0)–(1680,1262) 크롭 → 912px 폭(0.55×). 헤더·제목·Figure 1·캡션까지 |
| **컷6 (⑤ 이제 해킹도 AI 속도예요)** | WSJ 본문 문단 캡처: `Anthropic and OpenAI said they had shut down accounts tied to FaceStealer earlier this year. A spokesman for Alphabet’s Google said the company prohibits the use of its AI services to facilitate cyberattacks. xAI, the maker of Grok, didn’t respond to a request for comment.` + 이어지는 문단(`The hacks run alongside…`, `The FBI said in November… more than 50 new victims.`) — 첫 문장 2줄에 시안 하이라이트 오버레이 | 보도 화면 캡처(WSJ 전문 재수록 페이지) | WSJ(2026-12-25) “Fooling safeguards” 절 → TOVIMA 재수록 페이지 화면 | https://www.tovima.com/wsj/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto/ | `v3_src/screens/wsj_tovima_anthropic_1536x756.png` (브라우저 125% 확대 캡처) | © Dow Jones & Company(WSJ) / TOVIMA 전재. 인용 목적의 짧은 캡처 + 출처 표기 | 원문 단락 경계 (417,250)–(1004,738) 587×488 크롭 → 912×758(1.55×). 하이라이트는 우리가 그린 반투명 시안 박스(원문 변형 없음) |

### 화면 하단 1줄 출처 스트립(프레임 안, 52px)

| 컷 | 스트립 문구 |
|---|---|
| 컷1 | `출처: WSJ 2026.12.25 (원문 유료 · tovima.com 재수록 화면) · 사진 KCNA/REUTERS` |
| 컷2 | `출처: WSJ 2026.12.25 · Silicon Report·Cryptopolitan 재인용` |
| 컷3 | `출처: Arctic Wolf Labs 2026.04.27 · 실제 캠페인 가짜 회의 화면 (원문 모자이크)` |
| 컷4 | `출처: Arctic Wolf Labs 2026.04.27 · 가짜 회의의 'SDK 업데이트'·터미널 명령 유도` |
| 컷5 | `출처: FBI IC3 FLASH AC-111226-MS (2026.11.12) · FBI가 모자이크한 피해자 웹캠 영상` |
| 컷6 | `출처: WSJ 2026.12.25 (원문 유료 · tovima.com 재수록 화면)` |

## 2. 확보한 실제 자료 vs 대체·자체제작 (정직 구분)

| 컷 | 브리프가 요청한 후보 | 결과 | 상태 |
|---|---|---|---|
| 컷1 | WSJ 원문 또는 Tovima/TNW/전자신문 실제 기사 헤드라인·보도 스크린샷 | **확보·사용**: WSJ 전문 재수록 TOVIMA 페이지 스크린샷(헤드라인·부제·필자·날짜·기사 사진). **WSJ 원문 wsj.com은 자동화 접근 차단(캡차)·유료 페이월로 직접 캡처 불가**(브라우저에서 봇 확인 화면만 표시됨). 원문 제목·부제·첫 단락은 web_fetch로 일치 확인 | 확보(재수록 화면) — 원문 직접 캡처는 불가 |
| 컷2 | AI 서비스별 접속 일수 실제 데이터(121/107/64/49/39) 실측 바 카드 또는 원문 발췌 캡처 | **수치는 확보**(TNW·Silicon Report·Cryptopolitan·서울경제 영문 4곳 일치, WSJ 인용) → **실측 바 카드 자체 제작**. WSJ 원문 안 도표/차트 이미지·원문 발췌 캡처는 확보 못 함(유료·봇 차단 / 2차 보도에도 차트 이미지 없음) | 수치 확보 · 차트는 자체 제작(대체) |
| 컷3 | 보안업체/공식 보도가 공개한 북한 해킹조직의 가짜 화상회의/Calendly/Zoom 피싱 미팅 화면·캠페인 다이어그램 | **확보·사용**: Arctic Wolf Labs가 실제 캠페인 인프라에서 확보한 가짜 회의 화면(Figure 9, 2026-04-27). 피해자 얼굴은 게시자가 픽셀화. **참고 후보(미사용)**: FBI IC3 FaceStealer 공격 사이클 다이어그램(ic3_p2_img27.jpeg), JUMPSEC “Inside a DPRK BlueNoroff ClickFix Kit”의 가짜 Zoom 데모 화면(자사 데모 재현·“DEMO NOTE” 표기 — 실제 캡처가 아니라 데모라서 제외) | 확보(실제 캠페인 캡처) |
| 컷4 | Symantec/DOJ/WSJ에 언급된 FaceStealer·정보탈취 악성코드 관련 공식 발표문/분석 리포트 캡처 | **확보·사용**: Arctic Wolf Labs Figure 8(가짜 Teams 회의 + ClickFix “Run this command on Terminal” 프롬프트, 실제 캠페인 화면). **확보했지만 프레임에 미사용**: Symantec “Machine Speed: AI-Assisted Attacks in the Wild”(2026-12, security.com PDF — UNC1069/Gemini/Zoom SDK/Bigmacho 언급), FBI IC3 Stage 5 문구, WSJ “They used AI to build malware…” 문단(TOVIMA 캡처 `wsj_tovima_ai_heists_1536x756.png`), Arctic Wolf Figure 7(Zoom “SDK deprecated” 배너 `bluenoroff-fig05b.png`), JUMPSEC Figure 9/10 데모 캡처 | 확보(사용) + 대안 보유 |
| 컷5 | 미 법무부(justice.gov) 2026-11-12 보도자료 공식 화면(웹캠 900개 압수 등) 또는 WSJ/전자신문 본문 하이라이트 | **확보·사용**: 같은 2026-11-12 발표 때 FBI가 공개한 **IC3 FLASH AC-111226-MS 첫 페이지**(제목 “900+ Tech Workers…”, Figure 1 900개 모자이크 썸네일, 캡션). **교차 확인용으로 justice.gov 페이지도 캡처해 보유**(`v3_src/screens/doj_top_1920x945.png`, `doj_900_1920x945.png`; 문구 “Pursuant to a federal warrant, the FBI seized over 900 webcam videos of FaceStealer victims.”) | 확보(공식 문서) — 프레임은 IC3 FLASH 사용 |
| 컷6 | 오픈AI·앤스로픽 차단 관련 실제 공식/보도 인용 캡처 | **확보·사용**: WSJ 본문(TOVIMA 재수록 화면) “Anthropic and OpenAI said they had shut down accounts tied to FaceStealer earlier this year…” 문단 캡처 + 하이라이트. **회사 자체 공식 성명 페이지는 찾지 못함** — 보도 인용 수준. TNW 문장(“Anthropic and OpenAI told the Journal that they had closed accounts linked to FaceStealer earlier this year…”)도 교차 확인 | 확보(보도 인용 캡처) |

## 3. 프레임 속 문구 ↔ 검증 근거

| 컷 | 화면 문구(영문 원문) | 확인 상태 | 근거 |
|---|---|---|---|
| 컷1 | `North Korea’s Hackers Used American AI to Steal Faces, Files and Crypto` / 부제 `…more than 1,400 victims… stole $400 million` / `By Sam Kessler and Emma Scott, The Wall Street Journal` | **확인** | WSJ 원문 페이지 제목·부제·필자(web_fetch), TOVIMA 재수록 화면, TNW·Silicon Report 인용 |
| 컷1 | 사진: 조선로동당 중앙위원회 제9기 제3차전원회의(2026-12-21 촬영, 12-22 KCNA 배포) | **확인** | 기사 사진 캡션 그대로(“KCNA via REUTERS … December 21, 2026 … released … December 22, 2026”) |
| 컷2 | Gemini 121일 · ChatGPT 107일 · Google AI Mode 64일 · Claude 49일 · Grok 39일 · 웹 기록 30,000건+ · 2025.11~2026.11 | **확인** | TNW(121/107/49/39) · Silicon Report(5개 전부+30,000) · Cryptopolitan(5개 전부) · 서울경제 영문(5개 전부) |
| 컷3 | 가짜 회의 화면(참가자 4명 표시, 툴바) — “실제 캠페인에서 확보한 가짜 회의 화면, 원문 모자이크” | **확인** | Arctic Wolf 보고서 Figure 9 및 캡션·본문(“stolen exfiltrated webcam video of other victims, AI-generated avatars, or a mixture of both”) |
| 컷4 | `Upgrade to latest SDK version…` / `Run this command on Terminal.` / Copy / 환경변수 명령 | **확인** | Arctic Wolf 보고서 Figure 8 및 본문(“Eight seconds after the victim enters the fake meeting, a persistent overlay … announces that the victim’s ‘SDK is deprecated’…”) |
| 컷5 | `900+ Tech Workers` / `$400M “FaceStealer”` / `900 victim videos` / `12 NOVEMBER 2026 · FLASH Number AC-111226-MS` | **확인** | FBI IC3 FLASH AC-111226-MS 본문(“over 900 victim webcam videos”, “more than $400 million”), DOJ 보도자료(2026-11-12) 동일 수치 |
| 컷6 | `Anthropic and OpenAI said they had shut down accounts tied to FaceStealer earlier this year.` 외 | **확인** | WSJ 원문(TOVIMA 재수록) 문단 그대로; TNW·Silicon Report·Cryptopolitan 동일 내용 |

## 4. 수집·가공 파일 목록 (v3 전용)

| 파일 | 내용 | sha256(앞 16자) |
|---|---|---|
| `v3_src/screens/wsj_tovima_top_zoom125_1536x756.png` | Tovima(WSJ 재수록) 기사 상단 — 라벨·헤드라인·날짜·필자·사진 | `0064547b74c1e9bc` |
| `v3_src/screens/wsj_tovima_subhead_1920x945.png` | 같은 기사 부제(3줄) | `1a2b6b6c1c2ebe7c` |
| `v3_src/screens/wsj_tovima_anthropic_1536x756.png` | WSJ “Fooling safeguards” 문단(컷6 원본) | `f4a58303a4959362` |
| `v3_src/screens/wsj_tovima_ai_heists_1536x756.png` | WSJ “They used AI to build malware…” 문단(대안, 미사용) | `135cd246fa3e8dae` |
| `v3_src/screens/wsj_tovima_sift_1536x756.png` | WSJ “Once installed… AI-built tools sifted…” 문단(대안, 미사용) | `7f3cea46abeca02d` |
| `v3_src/screens/doj_top_1920x945.png` / `doj_900_1920x945.png` | justice.gov 보도자료 상단 / “900 webcam videos” 문단(교차 확인, 프레임 미사용) | `0ac742d63e0ba448` / `46184f609c8e1a20` |
| `v3_src/raw/ic3_261112.pdf` | FBI IC3 FLASH AC-111226-MS (2026-11-12, 7쪽) | `f12a76dc2460cf75` |
| `v3_src/raw/ic3_p1_200.png` (등) | 위 PDF 200dpi 렌더(쪽별 `ic3_pN_200.png`, 110dpi 미리보기 `ic3_pN.png`) | — |
| `v3_src/raw/arcticwolf/bluenoroff-fig07b.png` | Arctic Wolf Figure 9 (컷3 원본, 1500×714) | `874bcbf8ced79a39` |
| `v3_src/raw/arcticwolf/bluenoroff-fig06b.png` | Arctic Wolf Figure 8 (컷4 원본, 975×513) | `2f70306f3e571f3e` |
| `v3_src/raw/arcticwolf/bluenoroff-fig05b.png` (등) | Arctic Wolf Figure 7 Zoom 배너·Figure 6 흐름도 등(대안, 미사용) | — |
| `v3_src/raw/jumpsec/` | JUMPSEC ClickFix 키트 데모 캡처 12장(대안, 미사용 — 자사 데모 재현) | — |
| `v3_src/raw/symantec_ai_assisted_attacks.pdf` | Symantec “Machine Speed: AI-Assisted Attacks in the Wild”(2026-12, 52쪽, 대안·미사용) | — |
| `assets_v3/cut1~6_base.png` | 프레임 합성본 1824×1620 (2×) | cut1 `8a98e633…`, cut2 `92545b2b…`, cut3 `58976f05…`, cut4 `3edf3737…`, cut5 `ffa43bfc…`, cut6 `f37ee76c…` |
| `qa/static_v3_src/cut1~6_912.png` | 프레임 합성본 912×810 미리보기 | — |

## 5. 발견했으나 프레임에 쓰지 않은 후보

| 후보 | URL / 파일 | 쓰지 않은 이유 |
|---|---|---|
| FBI IC3 “The North Korean FaceStealer Exploit Cycle” 다이어그램(2쪽) | `v3_src/raw/ic3_p2_img27.jpeg` (986×633) | 공식 다이어그램이지만 글자가 작아 폰에서 안 읽힘(확대 시 일부만 보임). 컷3에 실제 화면 캡처를 우선 |
| DOJ justice.gov 보도자료 화면 | `v3_src/screens/doj_900_1920x945.png` | 같은 발표의 FBI IC3 FLASH 문서(Figure 1 포함)가 시각적으로 더 직접적. 교차 확인용 보관 |
| Symantec whitepaper PDF | `v3_src/raw/symantec_ai_assisted_attacks.pdf` | UNC1069·Gemini·Zoom SDK·Bigmacho 언급은 확인했으나, 컷4는 실제 캠페인 화면(Arctic Wolf Figure 8)을 우선 |
| JUMPSEC 가짜 Zoom 데모 캡처(Screenshot_263~269) | `v3_src/raw/jumpsec/` | JUMPSEC이 **자사 데모로 재현한 화면**(“DEMO NOTE”, `127.0.0.1`)이라 “실제 캠페인 화면”으로 오인될 수 있어 제외 |
| Arctic Wolf Figure 7 Zoom “SDK deprecated” 배너 | `v3_src/raw/arcticwolf/bluenoroff-fig05b.png` (961×79) | 얇은 배너라 912×810 프레임을 채우려면 글자가 너무 작아짐 |
| Arctic Wolf Figure 6 실행 흐름도 | `v3_src/raw/arcticwolf/bluenoroff-fig04b.png` | 기술 다이어그램(영문)이라 대중용 아님 |
| PCMag·BBC·TechCrunch 대표 이미지 | — | 스톡 일러스트/일반 사진이어서 “실제 자료”로 부적합 |
| TNW·Silicon Report·Cryptopolitan·전자신문 기사 | — | 텍스트 확인용(교차 검증). 화면 캡처는 WSJ 재수록/공식 문서로 대체 |

## 6. 주의·한계

1. **WSJ 원문 직접 캡처 불가**: wsj.com은 자동화 접근 감지(캡차)와 유료 페이월로 브라우저 캡처가 막혀, **WSJ 전문을 표제·필자·문단 그대로 전재한 tovima.com 페이지 화면**을 사용했다. 프레임 하단 스트립에 `(원문 유료 · tovima.com 재수록 화면)`이라고 명시했다.
2. **컷2 차트는 자체 제작**: WSJ이 게시한 원 도표 이미지는 확보하지 못해, 기사에 인용된 5개 숫자만으로 바 카드를 다시 그렸고 화면에도 “WSJ 보도 수치 재구성”이라고 적었다. 수치는 4개 매체 교차 일치.
3. **피해자 이미지**: 컷3·컷5의 얼굴은 각각 Arctic Wolf·FBI가 **공개용으로 직접 픽셀화/블러 처리한 것**이며, 우리는 추가 처리·복원·확대 없이 원본 그대로 사용했다. 그 밖의 유출 개인정보(이메일·전화번호·실명 등)는 프레임에 없다. 컷3의 이름표 검은 막대, 컷5 썸네일의 검은 막대도 원문 그대로다.
4. **권리**: WSJ(© Dow Jones)·Arctic Wolf(© Arctic Wolf Networks) 자료는 **보도·비평 인용 목적의 짧은 화면 캡처 + 출처 표기**로 미리보기에만 넣었다. 미리보기 전용이며 업로드하지 않았다. 공개 발행 전에는 사용자 판단(인용 범위·출처 표기 확인)이 필요하다. FBI IC3·DOJ 문서는 미 정부 저작물(공개).
5. **AI Mode 64일**: TNW 기사에는 없고 Silicon Report·Cryptopolitan·서울경제 영문에 있음(모두 WSJ 인용). 5개 숫자 모두 화면에 넣었고 출처 스트립은 WSJ 명의로 표기.
6. **컷6 회사 성명**: 오픈AI·앤스로픽의 자체 공식 성명 페이지는 찾지 못해 WSJ 보도 문장(“said they had shut down accounts…”)을 인용했다.
