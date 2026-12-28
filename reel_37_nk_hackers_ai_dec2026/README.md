# 북한 해커가 챗GPT를 쓴 방법 — WSJ "1년 기록" 분석 · 가짜 화상통화 · AI가 만든 악성코드 · 훔친 자료 선별 (릴스 37 v3 · 2026-12-28)

[한국어](README.md) | [English](README_en.md)

2026년 12월 25일(현지) 월스트리트저널(WSJ)이 **북한 해킹 조직과 연계된 서버에서 확보한 자료**를 분석해, 해커들이 미국 빅테크 AI 서비스(제미나이·챗GPT·클로드·Grok)를 **사람을 속이는 단계부터 악성코드 제작·탈취 자료 정리까지** 범행 전반에 썼다고 보도했습니다. 국내에서는 전자신문(2026-12-27 11:32)이 이 보도를 인용했습니다. 확보한 자료에는 **피해자 1,400여 명의 파일**, 해커들 자신의 **1년 치 인터넷 기록**, **수백 건의 AI 대화 제목**이 들어 있었고, 1년 중 접속한 날은 **제미나이 121일 · 챗GPT 107일 · 구글 AI 모드 64일 · 클로드 49일 · Grok 39일**이었습니다.

> 한 줄 요약: **AI로 가짜 화상통화 링크와 비밀번호를 빼는 코드를 만들고, 훔친 파일 중 돈이 될 것만 골라냈습니다. AI가 거절하자 '회사 보안 담당자'를 사칭해 우회를 시도했고, 앤스로픽과 오픈AI는 관련 계정을 차단했다고 밝혔습니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 보도 | WSJ, "North Korea's Hackers Used American AI to Steal Faces, Files and Crypto" — Sam Kessler · Emma Scott, 2026-12-25(현지). 국내 인용: 전자신문 2026-12-27 11:32 |
| 확보 자료 | 북한 해킹 조직과 연계된 서버 — **피해자 1,400여 명**의 파일, 해커들의 **1년 치 인터넷 기록**(2025.11~2026.11, 웹 기록 30,000건 이상), **수백 건의 AI 대화 제목**(일부는 내용도 포함) |
| AI 접속 일수 | 제미나이 **121일** · 챗GPT **107일** · 구글 AI 모드 **64일** · 클로드 **49일** · Grok **39일** (하루에 여러 서비스를 써도 각각 1일로 집계, 유료 결제 포함) |
| 쓰임새 ① | **사람을 속일 때** — 가짜 화상통화 링크 준비. 피해자 심리 프로필을 만들어 누구를 사칭할지 고르는 도구도 만들었습니다(Symantec 분석을 WSJ가 인용) |
| 쓰임새 ② | **악성코드 만들 때** — 비밀번호·키를 빼는 코드를 AI로 제작. 백신에 걸리는지 AI에 직접 물어봤습니다 |
| 쓰임새 ③ | **훔친 자료 정리할 때** — 피해자 1,400여 명의 파일 중 돈이 될 정보만 골라냈습니다 |
| 안전장치 우회 | AI가 일부 요청을 거절하자 해커들은 **회사 보안 담당자(CTO)**를 사칭해 우회를 시도했습니다 |
| 기업 대응 | 앤스로픽·오픈AI: 올해 초 **FaceStealer 연계 계정 차단**. 구글 대변인: 사이버 공격 촉진 금지. xAI: 논평 요청에 응하지 않음 |
| FBI 공식 문서 | FBI IC3 FLASH **AC-111226-MS**(2026-11-12, TLP:CLEAR) — "900+ Tech Workers · $400M FaceStealer": FBI가 압수한 **900개 이상** 피해자 웹캠 영상(공개본은 FBI가 모자이크 처리) |
| 보안업체 자료 | Arctic Wolf Labs(2026-04-27, 09-03 수정) — BlueNoroff가 쓰는 **가짜 Zoom 회의** · **가짜 Teams SDK 업데이트(ClickFix)** 화면 |
| 미확인 | 구체적 프롬프트 원문(WSJ가 본 것은 대화 제목과 일부 내용), 한국인 피해자 수·국내 피해와의 직접 연관, FBI 추정 4억 달러와 이 데이터 집계의 직접 관계 |
| 확인 기준일 | 2026-12-27 KST (WSJ 원문·전재 화면·교차 보도·공식 문서 직접 확인) |

## 비전공자용 4단계 — 무슨 일이 있었나

1. **해커 서버에서 1년 치 기록이 나왔어요** — WSJ가 북한 해킹 조직과 연계된 서버에서 확보한 자료에는 피해자 1,400여 명의 파일, 해커들 자신의 1년 치 인터넷 기록, 수백 건의 AI 대화 제목이 들어 있었습니다. 1년 중 제미나이에 접속한 날은 121일, 챗GPT 107일, 구글 AI 모드 64일, 클로드 49일, Grok 39일이었습니다. 하루에 여러 서비스를 써도 각각 1일로 세는 방식입니다.
2. **AI를 세 군데에 썼어요** — ① 사람을 속일 때: 가짜 화상통화 링크를 준비하고, 피해자 성향을 분석해 누구를 사칭할지 골랐습니다. ② 악성코드를 만들 때: 비밀번호를 빼는 코드를 AI로 만들고 "이거 백신에 걸릴까?"라고 직접 물었습니다. ③ 훔친 자료를 정리할 때: 방대한 파일 중 돈이 될 만한 것만 골라냈습니다.
3. **AI가 거절하자 사람인 척했어요** — AI 안전장치가 일부 요청(악성코드 같은 코드 등)을 거절하자, 해커들은 법무·경영진 검토를 받은 회사 보안 담당자(CTO)라는 식으로 우회를 시도했습니다.
4. **회사들은 계정을 막았어요** — 앤스로픽과 오픈AI는 올해 초 FaceStealer와 연계된 계정을 차단했다고 밝혔습니다. 구글 대변인은 사이버 공격 촉진을 금지한다고 했고, xAI는 논평 요청에 응하지 않았습니다. FBI는 11월에 FaceStealer 인프라를 단속했다고 밝혔지만, WSJ가 본 서버는 12월 12일까지 온라인이었고 마지막 한 주에 50명 이상의 새 피해자를 확보했습니다.

## 화면에 쓴 실제 자료 6컷 (릴스 37 v3)

릴스는 1080×1920 · 30fps · **29.2초**, 6컷(각 4.8초, 마지막 5.2초)으로 구성했습니다. 프레임 안 그림은 전부 **실제 공개 자료**이고, 프레임 안 오버레이는 하단의 아주 작은 1줄 출처 스트립 하나뿐입니다. 정지 프레임은 `slides/`에 있습니다.

| 컷 | 화면에 보이는 것 | 자료 | 처리·비고 |
| --- | --- | --- | --- |
| 1 표지 (`slides/01_cover.png`) | `AI SECURITY` · **북한 해커가 / 챗GPT를 쓴 방법** + WSJ 기사 헤드라인 클립(라벨·제목·부제·날짜·필자·기사 사진) | WSJ 2026-12-25 → **tovima.com 재수록 화면** 캡처 (사진 KCNA/REUTERS) | wsj.com은 자동화 접근 차단·유료 페이월로 직접 캡처 불가. 스트립에 `원문 유료 · tovima.com 재수록 화면` 명시 |
| 2 ① WSJ가 1년 기록을 분석했어요 (`slides/02_ai_days_bars.png`) | 실측 바 카드: 제미나이 121일 · 챗GPT 107일 · 구글 AI 모드 64일 · 클로드 49일 · Grok 39일 (`2025.11~2026.11 · 웹 기록 30,000건 분석`, 각주 `WSJ 보도 수치 재구성`) | **자체 제작** — 수치는 TNW·Silicon Report·Cryptopolitan·서울경제 영문 4곳 교차 일치(모두 WSJ 인용) | WSJ 원 도표 이미지는 확보하지 못해 숫자로 바 카드를 재구성하고 화면에 명시 |
| 3 ② 사람을 속일 때 (`slides/03_fake_meeting.png`) | 실제 캠페인의 **가짜 화상회의 화면**(참가자 타일, 툴바 `Participants 4 · Chat · Reactions · Share · Security · More`) | Arctic Wolf Labs, "BlueNoroff Uses ClickFix, Fileless PowerShell, and AI-Generated Fake Zoom Meetings…" (2026-04-27, 09-03 수정) **Figure 9** | 얼굴은 **원문 게시자가 픽셀화**한 그대로. 우리는 추가 처리·복원 없음 |
| 4 ③ 악성코드 만들 때 (`slides/04_fake_sdk_clickfix.png`) | 가짜 Microsoft Teams 회의 + ClickFix 프롬프트(`Upgrade to latest SDK version if you're using the TeamsFx SDK…` · `Run this command on Terminal.` · `Bash` · `Copy`) | 같은 Arctic Wolf Labs 보고서 **Figure 8** | 원본 420×349 크롭을 912×758로 확대. 화면 속 `TeamsFx_API_KEY` 등은 공격자가 심은 미끼용 환경변수(보고서 설명) |
| 5 ④ 훔친 자료 정리할 때 (`slides/05_fbi_ic3_webcam.png`) | FBI IC3 FLASH 문서 1쪽 — 헤더(`TLP:CLEAR` · `12 NOVEMBER 2026` · `FLASH Number AC-111226-MS`) · 제목 `…Webcam Library of 900+ Tech Workers in $400M "FaceStealer" Crypto Theft Scheme` · **Figure 1**(900개 피해자 웹캠 썸네일) | FBI IC3 FLASH **AC-111226-MS** (2026-11-12, 7쪽) PDF 1쪽 렌더 | 미 연방정부 저작물(배포 등급 **TLP:CLEAR**). 얼굴은 **FBI가 직접 가리고 흐리게 처리**한 공개용 이미지 |
| 6 ⑤ 이제 해킹도 AI 속도예요 (`slides/06_shutdown_and_check.png`) | WSJ 본문 문단 캡처 + 시안 하이라이트 — `Anthropic and OpenAI said they had shut down accounts tied to FaceStealer earlier this year…` | WSJ → tovima.com 재수록 화면 캡처 | 짧은 인용 + 출처 표기. 하이라이트는 우리가 그린 반투명 박스(원문 변형 없음) |

### 화면 문구 ↔ 근거

| 컷 | 화면 문구 | 근거 |
| --- | --- | --- |
| 1 | 북한 해커가 / 챗GPT를 쓴 방법 · WSJ 헤드라인·부제(1,400여 명·4억 달러)·필자·날짜 | WSJ 원문 제목·부제·필자, TOVIMA 재수록, TNW·Silicon Report 인용 |
| 2 | 해커 서버에서 확보한 흔적이에요 · 제미나이 121일·챗GPT 107일 접속이 남았어요 | WSJ 인용 보도 4곳 교차(121/107/64/49/39, 웹 기록 30,000건+) |
| 3 | AI로 가짜 화상통화 링크를 준비했어요 · 피해자 심리를 분석하는 도구까지 나왔어요 | WSJ(Symantec 분석 인용) — Calendly로 잡은 미팅을 가짜 링크로 바꿈, 피해자 심리 프로필 도구. Arctic Wolf Figure 9 화면 |
| 4 | 비밀번호 빼는 코드를 AI로 만들었어요 · 백신에 걸리는지도 직접 물어봤어요 | WSJ — 키로깅 관련 Claude 대화 제목, Google AI 모드에 "이 악성코드가 백신에 걸릴까?" 질문. Arctic Wolf Figure 8 화면 |
| 5 | 피해자 1,400여 명의 파일 속에서 돈 되는 정보만 AI로 골라냈어요 | WSJ — AI로 만든 도구가 지갑·금전적 가치가 있는 정보만 선별. FBI IC3 문서(900+ 웹캠, $400M) |
| 6 | 오픈AI와 앤스로픽은 계정을 차단했어요 · 우리 회사는 AI 속도만큼 막고 있나요? | WSJ 문단 + TNW 교차. 마지막 줄은 해석·질문 |

## 직접 확인한 숫자

| 항목 | 값 | 비고 |
| --- | --- | --- |
| 피해자 파일 | **1,400여 명** | WSJ 부제·본문(TNW·Silicon Report 교차) |
| 웹 기록 | **30,000건 이상**, 2025.11~2026.11 | Silicon Report (WSJ 인용) |
| AI 대화 제목 | **수백 건** | 일부는 내용도 포함(WSJ) |
| 제미나이 | **121일** | TNW·Silicon Report·Cryptopolitan·서울경제 영문 일치 |
| 챗GPT | **107일** | 위 4곳 일치 |
| 구글 AI 모드 | **64일** | Silicon Report·Cryptopolitan·서울경제 영문(모두 WSJ 인용) |
| 클로드 | **49일** | 4곳 일치 |
| Grok | **39일** | 4곳 일치 |
| FBI FaceStealer | 18개월간 **4억 달러 이상** 탈취 추정 · 웹캠 영상 **900개 이상** 압수 | DOJ 보도자료(2026-11-12)·FBI IC3 FLASH. FBI 추정치이며 WSJ 확보 데이터의 자체 집계가 아님 |
| FBI 단속 후 | 11월 단속 뒤에도 서버가 12월 12일까지 온라인, 마지막 한 주에 **50명 이상** 새 피해자 | WSJ·TNW |

## 실무 체크리스트 — 우리 회사 점검

- [ ] **① AI에 무엇을 붙여 넣는지 통제해요** — 직원이 챗봇·코딩 어시스턴트에 비밀번호·API 키·고객 정보를 붙여 넣지 않도록 DLP·브라우저 정책·사내 AI 게이트웨이로 점검합니다.
- [ ] **② AI 서비스 계정과 사용 로그를 파악해요** — 업무용 계정과 개인 계정을 구분하고, 미승인 AI 서비스 사용 현황과 로그 보존(대화 제목·접속 기록 포함)을 확인합니다.
- [ ] **③ 가짜 화상통화·미팅 링크를 의심해요** — 외부에서 받은 미팅 링크(Calendly·Zoom·Teams)는 공식 캘린더·도메인으로 한 번 더 확인하고, "SDK 업데이트"·"터미널에 이 명령을 붙여 넣으세요" 요구는 실행 전에 보안팀에 신고합니다.
- [ ] **④ AI가 만든 악성코드를 가정하고 탐지를 최신화해요** — EDR·백신 정의·스크립트 실행 정책(PowerShell·매크로)을 최신 상태로 유지하고, 비정상 스크립트 실행 알림을 확인합니다.
- [ ] **⑤ AI가 분류·요약한 결과는 사람이 원본과 대조해요** — AI가 "돈이 되는 것만 골라냈다"면, 우리 쪽에서도 AI 자동 분류·요약 결과를 그대로 신뢰하지 않고 원본과 대조합니다.
- [ ] **⑥ AI 서비스의 계정 차단·약관 대응 절차를 확인해요** — AI 제공자가 관련 계정을 차단했을 때 사내 프로세스가 어떻게 이어지는지 미리 정해 둡니다.

> 이 체크리스트는 보도·공식 문서를 바탕으로 한 일반적인 점검 항목입니다. 실제 조치의 우선순위와 기준은 소속 조직의 보안 정책을 따르세요.

## 확인 · 미확인

**보도·문서에서 확인**
- WSJ(2026-12-25, Sam Kessler·Emma Scott) 제목·부제·필자·본문 문단 — TOVIMA에 전문 전재된 화면으로 확인.
- 접속 일수 121/107/64/49/39일, 웹 기록 30,000건 이상(2025.11~2026.11), 피해자 1,400여 명 — TNW·Silicon Report·Cryptopolitan·서울경제 영문 교차.
- AI 활용 3단계(가짜 화상통화 링크·비밀번호 빼는 코드·훔친 자료 선별), CTO 사칭 우회 시도, 앤스로픽·오픈AI 계정 차단, 구글·xAI 응답 — WSJ·TNW.
- FBI IC3 FLASH AC-111226-MS(2026-11-12, TLP:CLEAR) 제목·수치·Figure 1 — PDF 원문. DOJ 보도자료(2026-11-12) 교차.
- Arctic Wolf Labs Figure 8·9 — 보고서 본문·캡션.

**미확인·주의**
- **구체적 프롬프트 원문은 공개되지 않았습니다.** WSJ가 본 것은 대화 제목과 일부 내용·번역문 인용입니다. 영상·캡션에서 프롬프트를 지어내지 않았습니다.
- **한국인 피해자 수·국내 피해와의 직접 연관**은 보도에 없습니다.
- **4억 달러**는 FBI가 18개월간 탈취됐다고 추정한 수치이며, WSJ가 확보한 데이터 자체의 집계가 아닙니다.
- FaceStealer와 10월 바이낸스 사건의 연관성은 WSJ가 "연관 증거 없음"이라고 썼습니다.
- **컷1·컷6은 WSJ 원문 사이트가 아니라 tovima.com 재수록 화면**입니다(wsj.com은 자동화 접근 차단·유료 페이월). 화면 스트립에 명시했습니다.
- **컷2 차트는 자체 제작**입니다. WSJ 원 도표 이미지를 확보하지 못해 보도된 숫자로 바 카드를 다시 그렸고, 화면에 "WSJ 보도 수치 재구성"이라고 적었습니다.
- **컷3·컷4는 Arctic Wolf Labs의 2026-04-27 보고서**(FaceStealer와 같은 BlueNoroff 캠페인) 자료입니다. 컷5의 FBI IC3 문서(2026-11-12)와 발표 시점이 다릅니다.
- 컷3·컷5의 얼굴은 각각 **Arctic Wolf·FBI가 공개용으로 직접 픽셀화/블러 처리한 원본 그대로**입니다. 추가 처리·복원·확대는 하지 않았습니다. 그 밖의 유출 개인정보(이메일·전화번호·실명 등)는 화면에 없습니다.
- **권리**: WSJ·Arctic Wolf 캡처는 **보도·비평 인용 목적의 짧은 화면 캡처 + 출처 표기**입니다. FBI IC3·DOJ 문서는 미 연방정부 저작물(공개)입니다. 캡처 원본·권리 상태 전체는 [sources_v3.md](sources_v3.md)에 기록했습니다.

## 출처

- **WSJ 원문** (2026-12-25, Sam Kessler·Emma Scott): <https://www.wsj.com/tech/cybersecurity/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto-64824c5b>
- **WSJ 전문 재수록(TOVIMA)**: <https://www.tovima.com/wsj/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto/>
- **전자신문** (2026-12-27 11:32): <https://www.etnews.com/20261227000066>
- **The Next Web** (2026-12-26): <https://thenextweb.com/news/north-korean-hackers-facestealer-us-ai-chatbots-wsj>
- **Silicon Report** (2026-12-26): <https://www.siliconreport.com/north-korean-hackers-used-chatgpt-gemini-to-steal-crypto-wsj-reports>
- **Cryptopolitan** (2026-12-26): <https://www.cryptopolitan.com/gemini-tops-north-korean-hackers-ai-logs/>
- **서울경제 영문** (2026-12-26): <https://en.sedaily.com/business/2026/12/26/north-korean-hackers-used-chatgpt-gemini-to-steal-crypto>
- **FBI IC3 FLASH AC-111226-MS** (2026-11-12, TLP:CLEAR): <https://www.ic3.gov/CSA/2026/261112.pdf>
- **미 법무부 보도자료** (2026-11-12): <https://www.justice.gov/opa/pr/justice-department-announces-actions-disrupt-north-koreas-massive-theft-cryptocurrency>
- **Arctic Wolf Labs** (2026-04-27, 09-03 수정): <https://arcticwolf.com/resources/blog/bluenoroff-uses-clickfix-fileless-powershell-and-ai-generated-fake-zoom-meetings-to-target-web3-sector/>
- **컷별 원문 URL·수집일·해시·권리 기록**: [sources_v3.md](sources_v3.md)

## 이 폴더의 파일

- `README.md` · `README_en.md` — 요약과 실무 체크리스트 (이 문서)
- `sources_v3.md` — 컷별 실제 자료의 출처·수집일·원문 인용·권리·해시 기록
- `caption.txt` — 인스타그램 릴스 캡션 (해요체, 출처 WSJ·전자신문, 해시태그 5개)
- `threads.txt` — Threads 3타래 발행본 (`Cybersecurity` 주제 태그, 라이브 URL)
- `cover.png` — 릴스 표지 (1080×1920, 4:5 그리드 크롭 검증)
- `slides/` — 릴스 6컷 정지 프레임 (1080×1920): `01_cover.png` · `02_ai_days_bars.png` · `03_fake_meeting.png` · `04_fake_sdk_clickfix.png` · `05_fbi_ic3_webcam.png` · `06_shutdown_and_check.png`
