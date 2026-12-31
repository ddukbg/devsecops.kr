# 미국 캘리포니아 AB 1609 — '사람 상담원 연결' 법 (2027.01.01 시행)

[한국어](README.md) | [English](README_en.md)

> **2027-01-01 06:00 KST 정규 슬롯 발행 완료 (06:13 공유)** — 인스타그램: <https://www.instagram.com/p/DhoKqYMI2jV/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhoLT3qE6lg) → [2/3](https://www.threads.com/@devsecops.kr/post/DhoLfDjE84A) → [3/3](https://www.threads.com/@devsecops.kr/post/DhoLsnrk74b) · GitHub: `137_ab1609_human_cs_jan2027` · DM 키워드 `AB1609`

> 캘리포니아 상업·직업법(Business & Professions Code) §§ 22625–22628 · Stats. 2026, Ch. 733 (AB 1609) · Gov. 승인 2026-09-28 · **시행 2027-01-01**
> 정리: @devsecops.kr · 137편 · 원문 확인 2027-01-01 KST
> 카드뉴스 v2(AI 챗 UI 목업형)는 `slides/` 8장과 5초 무음 모션 3개(1·3·5번)로 구성된다. 아래 원문 인용은 leginfo 공식 페이지 인쇄본(PDF)에서 문구 그대로 발췌했다.

## 한눈에

- 미국 **캘리포니아**에서만 적용되는 주(州)법. 연매출 **$5억 초과** 대기업이 캘리포니아 거주 고객에게 서비스할 때 적용된다.
- **AI 챗봇을 금지하는 법이 아니다.** 챗봇이면 AI라고 밝히고, 정규 업무시간에 사람에게 연결되는 길을 열어 두라는 법이다.
- 정규 업무시간 중 '상담원 연결' 요청이 오면 **15분 안에 연결**하거나 **1영업일 안에 예약 시간**을 제시하도록 **성실히 노력(good faith effort)**해야 한다.
- 어기면 공공 검사가 **첫 위반 최대 $5,000, 이후 위반마다 최대 $10,000** 과태료. **소비자 개인의 직접 소송(private right of action)은 불가.**

## 1. 누가 해당되나 (§ 22625)

| 항목 | 기준 | 조항 |
|---|---|---|
| 매출 | 미국 전역 연매출 **$500,000,000 초과** (gross annual revenue nationally) | § 22625(g) |
| 고객 | 캘리포니아에 거주하는 자연인, 거주지는 **고객 계정 주소** 기준 | § 22625(b)(1)–(2) |
| 정규 업무시간 | 하루 10시간·주 5일 또는 하루 8시간·주 7일을 포함 | § 22625(i) |
| 고객 서비스 챗봇 | 자연어 인터페이스로 적응형·인간 유사 응답을 제공하며 고객 응대·지원에 쓰는 AI 시스템 | § 22625(d) |

## 2. 핵심 의무

### 2-1. AI 챗봇 고지 (§ 22626)
- 챗봇을 **사람이라고 표시(represent)할 수 없다** — § 22626(a)
- 사람과 대화 중이라고 합리적인 사람이 오해할 가능성이 있으면, **AI가 생성한 것이고 사람이 아니라는 점을 명확하고 눈에 띄게(clear and conspicuous)** 알려야 한다 — § 22626(b)
- 고지는 챗봇이 상호작용하는 **매체(medium) 그대로** 제공해야 한다 — § 22626(c)

### 2-2. 사람 연결 요청 기능 (§ 22627(a))
- 정규 업무시간 동안 모든 고객 서비스 플랫폼(온라인 챗봇·전화 포함)에 상담원 연결을 요청할 수 있는 간단한 기능을 제공
- **흔히 쓰는 명령어(commands), 프롬프트, 메뉴 선택, 말로 하는 요청** 모두로 요청 가능해야 함

### 2-3. 15분 연결 또는 1영업일 예약 (§ 22627(b))
- 요청을 받으면 **성실히 노력(good faith effort)**해 둘 중 하나를 제공:
  - **(A)** 요청 시점부터 **15분 안에** 상담원에게 연결
  - **(B)** 요청 시점부터 **1영업일 안**에 상담원이 전화·연결할 **구체적인 예약 시간** 제시
- 예외: CCR Title 16 § 1707.2 적용 사업자는 **1영업시간 내 전화 회신**으로 갈음 가능 — § 22627(b)(2)

### 2-4. 연결 후 대기 상한 (§ 22627(c))
- 상담원과 연결된 뒤 **어느 시점에도 15분 넘게 대기·보류시키지 않도록** 성실히 노력
- **누적 대기·보류·에스컬레이션 큐 대기**가 총 **1시간을 넘지 않도록** 성실히 노력

### 2-5. 전화번호 게시 (§ 22627(d))
- 온라인 플랫폼으로 서비스하고 **전화 고객 서비스 플랫폼이 있는** 대기업은 홈페이지에 전화번호를 **명확하고 눈에 띄게** 게시

## 3. 집행·과태료 (§ 22628)

| 항목 | 내용 | 조항 |
|---|---|---|
| 집행 주체 | **공공 검사(public prosecutor)** 만 소 제기 가능 | § 22628(a) |
| 과태료 | 첫 위반 최대 **$5,000** / 이후 위반마다 최대 **$10,000** | § 22628(b) |
| 성실 이행 판단 | **상업적으로 합리적·실행 가능한 기준**을 만들어 준수하려 했다면 good faith 요건 충족 | § 22628(c) |
| 사적 소송 | **인정되지 않음**(no private right of action) | § 22628(d) |
| 전화 서비스 미제공 기업 | 2027-01-01 기준 전화 고객 서비스가 없으면 전화 서비스를 새로 제공할 의무 없음(고객이 상담원에게 promptly connect 될 방법을 제공하는 경우) | § 22628(e) |

## 4. 예외·면제

**§ 22627(e) — 15분 의무가 없는 경우**
- 이메일(electronic mail), 웹 문의 폼(web-based contact form), 음성사서함(voicemail)로 요청·연결된 경우
- 2027-01-01 기준 기업이 고객에게 제공하지 않았던 소통 플랫폼으로까지 서비스를 제공할 의무는 없음

**§ 22628(f) — 위반으로 보지 않는 경우**
- 통제를 벗어난 예측하지 못한 사정(unforeseen circumstances beyond reasonable control)
- 비상·특수 상황: 지역/주 전체 비상사태, 전력망 비상(grid emergencies), 공공안전 정전(PSPS), **IT·통신 장애(outages)**

**§ 22628(g) — 이 장(章)이 적용되지 않는 대상**
1. CPUC **General Order 133**(통신 서비스) 또는 **General Order 103-A**(수도 서비스)를 적용받아 준수 중인 서비스(시정 계획 준수 포함)
2. **전용 업무 회선(exclusive business lines)** — 임직원·B2B 전용
3. **병원** — 환자 진료, 임상, 예약, 접수·등록, 의뢰, 케어 코디네이션, 응급, 사전 승인, 퇴원 계획, 사후 관리, 청구·보험·환자 금융 등 의료 서비스 제공·조정·결제·운영과 직접 관련된 커뮤니케이션
4. **소비자 보고 기관(consumer reporting agency)** — FCRA(15 U.S.C. § 1681 et seq.) 정의 대상

## 5. 개발·운영 체크리스트 (실무 관점)

1. **에스컬레이션 버튼**: 챗봇 UI 어디서든 '상담원 연결' 메뉴 버튼 + 자유 텍스트/음성 명령 인식(§ 22627(a)). 요청 시각을 서버에 기록.
2. **AI 고지 배지**: 대화 시작 화면과 매 화면에 'AI 챗봇 · 사람 아님' 표시(§ 22626(b)(c)). 위젯 임베드·음성봇(TTS) 모두 해당 매체로 고지.
3. **대기시간 계측**: 요청→연결 15분, 연결 후 최대 보류 15분, 누적 대기·큐 1시간을 자동 계측하고 SLA 알림·라우팅 폴백을 붙인다(§ 22627(b)(c)).
4. **예약 콜백 모드**: 상담원이 즉시 없으면 영업일 기준 1일 안의 구체적 콜백 시간을 확정해 안내·기록(§ 22627(b)(1)(B)).
5. **전화번호 게시**: 전화 상담이 있는 온라인 서비스라면 홈페이지 푸터·고객지원 페이지에 전화번호를 눈에 띄게 게시(§ 22627(d)).
6. **컴플라이언스 기준 문서화**: 상업적으로 합리적인 수준의 기준과 운영 기록을 남겨 good faith 입증 근거 확보(§ 22628(c)).
7. **비상 모드**: 정전·통신 장애 등 비상 상황에서의 미준수는 위반 아님(§ 22628(f)) — 장애 기록·공지 절차를 남긴다.

## 6. 한국 기업·한국 고객 관점

- 이 법은 **미국 캘리포니아주 법**이며, 한국 고객에게 서비스하는 국내 사업자에게 직접 적용되지 않는다.
- 다만 **캘리포니아에 사는 고객(계정 주소)**에게 서비스하고 **미국 전역 연매출이 $5억을 넘는** 기업이면 본사가 미국 밖에 있어도 대상이 될 수 있다(법문상 본사 소재 제한 없음 — 적용 여부는 별도 법률 검토 필요).
- 한국에 같은 내용의 법령이 있는지는 이번 정리 범위에서 확인하지 않았다.

## 7. 원문·출처

- Bill Text (Chaptered, 09/28/26): https://leginfo.legislature.ca.gov/faces/billTextClient.xhtml?bill_id=202520260AB1609
- BPC § 22625: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22625.
- BPC § 22626: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22626.
- BPC § 22627: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22627.
- BPC § 22628: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22628.
- 보도자료 (2026-09-29): https://zbur.asmdc.org/press-releases/20260929-californians-gain-right-human-customer-service-under-new-zbur-law

### 핵심 원문 발췌

> **(b)(1)** A large private business shall make a good faith effort to provide a customer who requests to connect to a customer service agent through the feature described in subdivision (a) with one of the following:
> (A) Connection to a customer service agent within 15 minutes of the request.
> (B) A specific appointment time within one business day of the request at which a customer service agent will call or connect with the customer. — § 22627(b)(1)

> **(c)** A large private business shall make a good faith effort to ensure a customer is not placed on hold or made to wait for more than 15 minutes at any time after connection with a customer service agent, and that cumulative hold or wait times or escalation queues do not exceed more than one hour total. — § 22627(c)

> **(b)** A large private business that violates this chapter shall be liable for a civil penalty not exceeding five thousand dollars ($5,000) for an initial violation, and ten thousand dollars ($10,000) for each subsequent violation. — § 22628(b)

> **(d)** This chapter does not establish a private right of action. — § 22628(d)

> **AB 1609 does not prohibit businesses from using AI or automated customer service.** Instead, the new law ensures those technologies do not become a barrier between consumers and meaningful human assistance. — Zbur 의원실 보도자료(2026-09-29)

## 8. 이 폴더 구성

- `slides/slide_01.png`–`slide_08.png` (1080×1350 · AI 챗 UI 목업형)
- `slides/slide_01.mp4`, `slide_03.mp4`, `slide_05.mp4` (5.0s 무음 모션 · 1080×1350 · 30fps · H.264 High)
- `sources.md` — v2 슬라이드↔원문 대조표·범위 주의사항 (원문 인용 크롭은 leginfo 공식 인쇄 PDF에서 발췌)
- `caption.txt` · `threads.txt` · `bgm.txt` — 인스타그램 캡션(422자) · Threads 3타래 원고 · BGM 추천 2곡

> 본 문서는 법률 자문이 아니다. 실제 적용·컴플라이언스 판단은 변호사 검토를 거쳐야 한다.
