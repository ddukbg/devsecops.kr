# 137편 AB1609 v2 — 출처·원문 대조·범위 주의사항 (AI 챗 UI 목업형)

- 제작: 2027-01-01 KST
- 상태: **2027-01-01 06:00 KST 정규 슬롯 발행 완료** (인스타그램 06:13 공유 완료 · Threads 3타래 06:20~06:22 완료 · GitHub `ddukbg/devsecops.kr/137_ab1609_human_cs_jan2027` 커밋 `1a21775` → 라이브 URL 반영 커밋)
  - 인스타그램: https://www.instagram.com/p/DhoKqYMI2jV/ (8장 캐러셀 — 1·3·5번 MP4, 2·4·6·7·8번 PNG, 게시물 216→217, 팔로워 358)
  - Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhoLT3qE6lg → 2/3 https://www.threads.com/@devsecops.kr/post/DhoLfDjE84A → 3/3 https://www.threads.com/@devsecops.kr/post/DhoLsnrk74b (`AI Threads` 태그 3곳)
  - GitHub: https://github.com/ddukbg/devsecops.kr/tree/main/137_ab1609_human_cs_jan2027
  - 뉴스픽 파트너스: `partners.newspic.kr/search/searchWord?word=AB1609` → `login?ref=NO_LOGIN` 리다이렉트 — 재시도 없이 스킵(뉴스픽 문구·Threads 꼬리 답글 없음)
  - DM 키워드 `AB1609` → `137_ab1609_human_cs_jan2027` 등록 완료(`scheduled-actions/💬-인스타-댓글-확인-및-dm-발송/action.md`)
- 이 폴더는 v1(`downloads/post_137_ab1609_human_cs_20270101/`, 오브 미니멀 지그재그)을 그대로 보존한 채 **새 템플릿(AI 챗 UI 목업형)**으로 다시 만든 로컬 미리보기 v2다. 팩트·출처 범위는 v1과 동일하며, 아래 0·4·5절에 v2에서 달라진 점만 적었다.
- 주제: 미국 캘리포니아 **AB 1609 — Customer service chatbots (상업·직업법 §§ 22625–22628, "Right to Human Customer Service Act")**, **2027-01-01 시행**
- 법령 상태: Stats. 2026, Ch. 733, Sec. 1. **Approved by Governor September 28, 2026 / Filed with Secretary of State September 28, 2026 / Effective January 1, 2027**
- 검증 방법: 2027-01-01 00:37~00:41 KST, 브라우저(Chrome 원격 세션)로 아래 1·2차 1차 출처를 **직접 열어** 조문·보도자료 문구를 확인하고, 화면을 캡처(`evidence/raw/`)한 뒤 **조문·헤드라인 텍스트 영역만** 크롭(`evidence/crops/`)했다. 보도사진·인물사진·로고·기관 문장(seal)은 캡처·사용 **0건**.
- 배경: AI 생성 이미지 0장. v2는 배경 이미지 없이 자체 코드(`build_chatui_137_v2.py`)로 다크 메신저 앱 화면(헤더·상태 배지·말풍선·첨부 카드·입력창)을 전부 렌더했다.
- v2 원문 크롭 보강: 같은 날 03:59~04:00 KST에 leginfo 공식 페이지(BPC § 22627, § 22628)를 브라우저로 다시 열어 **공식 인쇄(PDF)를 `evidence/raw/`에 보관**하고, 그 PDF 텍스트를 720dpi로 렌더해 인용 문구만 잘라 **390px 폰에서 읽히는 크기**의 인용 크롭 3종을 새로 만들었다(`make_quote_crops_v2.py`). 문구는 원문 그대로이며 줄바꿈만 재배치했다.

---

## 0. v2 슬라이드 ↔ 팩트·원문 대조 (8장)

| 장 | 챗 UI 상태 배지 | 핵심 내용 | 근거 |
|---|---|---|---|
| 01 표지 (MP4) | `AI BOT` · ONLINE | AB 1609 / 2027.01.01 캘리포니아 시행 / AI 챗봇 루프 → **사람 상담원 연결** 버튼 / "사람 안 바꿔 주면 최대 $10,000" | leginfo AB-1609, § 22628(b) |
| 02 ROOT CAUSE | `AI BOT` · ONLINE | "결제가 안 돼요"→"사람 바꿔 주세요"→"처음으로 돌아갈게요" 반복 / 금지법이 아니라 사람 연결 문을 열라는 법 | Zbur 보도자료(2026-09-29) 헤드라인 크롭 `04_zbur_headline.png` |
| 03 의무 ①② (MP4) | `AI BOT` → `WAIT 15:00` (타이머 00:00→15:00) | § 22626 AI 고지("사람인 척 속이지 말고 AI라고 밝혀요") + § 22627(b)(1)(c) 15분 내 연결 또는 1영업일 콜백 예약 · 연결 후 1회 15분·누적 1시간, 모두 good faith 의무 | §§ 22626(a)(b), 22627(b)(1), 22627(c) |
| 04 적용 대상·예외 | `AI BOT` · CHECK § 22625 | 미국 전역 연매출 $500M(약 7천억 원) 초과 + 캘리포니아 거주 고객(계정 주소) / 이메일·웹 문의 폼·음성사서함은 15분 의무 없음 | § 22625(b)(g), § 22627(e)(1) + 원문 인용 크롭 `10_quote_22627_e1.png` |
| 05 과태료·집행 (MP4) | `PENALTY` · § 22628 | 첫 위반 최대 $5,000, 이후 위반마다 최대 $10,000 민사 과징금 / 공공 검사만 집행, 개인 소송권 없음 / 합리적 기준으로 지켰다면 성실 이행 충족 | § 22628(a)(b)(c)(d) + 원문 인용 크롭 `11_quote_22628_b.png`, `12_quote_22628_d.png` |
| 06 DevOps 체크 3 | `AI BOT` · SLA 15:00 | ① 챗봇 첫 줄 AI 고지 배지(§ 22626) ② '상담원' 입력 → 큐 라우팅·15분 SLA 알림(§ 22627(a)) ③ 대기 시간 메트릭 로깅(§ 22627(b)(c)) + 요청·대기 기록은 성실 이행 근거(§ 22628(c)) | README §5 체크리스트 |
| 07 Q&A 2턴 | `AI BOT` · Q & A | 한국 도입은 아직 정해진 게 없음(확인된 건 캘리포니아 시행뿐) / "무조건 15분"이 아니라 good faith 의무 — 15분 내 연결 또는 1영업일 내 콜백 예약 | Zbur 보도자료, § 22627(b)(1) · 한국 법령은 별도 확인 필요 |
| 08 엔딩 CTA | `HUMAN CONNECTED` · 상담원 연결됨 | 한 줄 정리 3개 + 댓글 `AB1609` DM 안내 + 질문("국내에도 이 법이 생기면 어떤 곳부터 적용됐으면 좋겠나요?") | §§ 22625–22628 · 법률 자문 아님 표기 |

---

## 1. 1차 출처 (원문 직접 확인)

| # | 출처 | 제목 / 항목 | URL |
|---|---|---|---|
| A | California Legislative Information (leginfo.legislature.ca.gov) | **AB-1609 Customer service chatbots. (2025-2026)** — Bill Text, 09/28/26 - Chaptered (Date Published 09/29/2026 02:00 PM) | https://leginfo.legislature.ca.gov/faces/billTextClient.xhtml?bill_id=202520260AB1609 |
| B | California Legislative Information — Business & Professions Code § 22627 | **22627.** (연결 요청 기능·15분 연결·대기 상한·전화번호 게시·면제) | https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22627. |
| C | California Legislative Information — Business & Professions Code § 22628 | **22628.** (공공 검사 집행·과태료·사적 소송 불가·예외) | https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22628. |
| D | California Legislative Information — Business & Professions Code § 22625 | **22625.** (정의: 고객·거주지·대기업·정규 업무시간 등) | https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22625. |
| E | Assemblymember Rick Chavez Zbur 공식 홈페이지 (zbur.asmdc.org) | **Californians Gain Right to Human Customer Service Under New Zbur Law** — For immediate release: Tuesday, September 29, 2026 | https://zbur.asmdc.org/press-releases/20260929-californians-gain-right-human-customer-service-under-new-zbur-law |

> 참고: A(leginfo)는 `curl` 을 막는 403 봇 차단이 있어 브라우저 세션으로 직접 열어 확인·캡처했다. E(zbur.asmdc.org)는 브라우저·curl 모두 정상 응답(200)했고, 브라우저 화면을 캡처해 사용했다.

## 2. 조문별 팩트 대조표 (슬라이드에 쓴 문구 ↔ 원문)

> 아래 표는 v1(오브 미니멀 지그재그) 제작 시의 대조표이며 문구·원문은 v2도 그대로 승계했다. v1 ↔ v2 슬라이드 번호 대응은 0절 표를 본다. (v2에서 카드뉴스에 싣지 않은 항목: 정규 업무시간 정의·전화번호 게시·§ 22628(e)(f)(g) 일부 예외 → GitHub README에 유지)

### ① 적용 대상 — § 22625 (슬라이드 6·캡션·스레드)
- **§ 22625(g)** 원문: “Large private business” means a business with **more than five hundred million dollars ($500,000,000) in gross annual revenue nationally** that provides goods and services to customers.
  → 슬라이드 6: “미국 전역 연매출 / 5억 달러($500M) 초과 / 대기업”
- **§ 22625(b)(1)–(2)** 원문: “Customer” means a natural person **residing in California**. “residence” refers to the **customer’s account address**.
  → 슬라이드 6: “캘리포니아 거주 고객 / 고객 계정 주소가 기준 · 고객 = 캘리포니아에 사는 자연인”
- **§ 22625(i)** 원문: “Regular business hours” includes a **10-hour period per day over a five-day week or 8 hours per day for a full seven-day week**.
  → 슬라이드 3: “정규 업무시간은 하루 10시간·주 5일, 또는 하루 8시간·주 7일이 기준이에요. § 22625(i)”

### ② AI 챗봇 고지 — § 22626 (슬라이드 4·캡션·스레드)
- **§ 22626(a)** 원문: “A large private business **shall not represent that a customer service chatbot is a human**.”
- **§ 22626(b)** 원문: “…shall provide a **clear and conspicuous disclosure that the customer service chatbot is artificially generated and not human** if a reasonable person interacting with the customer service chatbot is likely to be misled to believe that the person is interacting with a human.”
- **§ 22626(c)** 원문: 고지는 clear and conspicuous 해야 하고 챗봇이 상호작용하는 매체(medium)로 제공.
  → 슬라이드 4: “AI라고 먼저 밝히기 — 사람인 척 속이면 안 돼요. 오해할 만한 상황이면 AI가 만든 챗봇이라고 분명히 알려야 해요. (§ 22626)”

### ③ 사람 연결·대기 상한 — § 22627 (슬라이드 3·4·캡션·스레드)
- **§ 22627(a)** 원문: 정규 업무시간 동안 모든 고객 서비스 플랫폼(온라인 챗봇·전화 포함)에 **simple customer service feature**로 상담원 연결을 요청할 수 있게 해야 하고, **commonly understood commands, prompts, menu selections, or verbal requests** 로 요청 가능해야 함.
  → 슬라이드 7 체크리스트 “에스컬레이션 버튼”, 스레드 2.
- **§ 22627(b)(1)** 원문: “A large private business shall make a **good faith effort** to provide a customer who requests to connect to a customer service agent … with **one of the following**: (A) **Connection to a customer service agent within 15 minutes of the request.** (B) A **specific appointment time within one business day** of the request at which a customer service agent will call or connect with the customer.”
  → 슬라이드 3: “① 15분 안에 상담원 연결 ② 1영업일 안에 예약 제시 — 둘 중 하나를 성실히 이행”. 공식 원문 스트립 `02_leginfo_22627_15min.png` = (A) 문장 원문 크롭.
- **§ 22627(b)(2)** 원문: CCR Title 16 § 1707.2 대상 기업은 **1영업시간(one business hour) 내 전화 회신**으로 갈음 가능. → 카드뉴스 미수록, GitHub 정리본에만 기재.
- **§ 22627(c)** 원문: “A large private business shall make a good faith effort to ensure a customer is **not placed on hold or made to wait for more than 15 minutes at any time after connection** with a customer service agent, and that **cumulative hold or wait times or escalation queues do not exceed more than one hour total**.”
  → 슬라이드 4 ②: “연결된 뒤 한 번에 15분 넘게 기다리게 두지 않고, 전체 대기·이관은 1시간을 넘지 않게 성실히 노력해요.”
- **§ 22627(d)** 원문: “…shall **post their telephonic customer service telephone number clearly and conspicuously on their internet website**.”
  → 슬라이드 4 ③: “전화 상담이 있는 온라인 기업은 홈페이지에 전화번호를 눈에 띄게 올려야 해요.”
- **§ 22627(e)(1)–(2)** 원문: (1) **electronic mail, web-based contact form, or voicemail message** 로 요청·연결된 경우 15분 내 연결·응답 의무 없음. (2) **2027-01-01 기준** 기업이 제공하지 않았던 소통 플랫폼으로까지 고객 서비스를 제공할 의무 없음.
  → 슬라이드 6 예외: “이메일·웹 문의·음성사서함 — 15분 연결 의무 없어요”.

### ④ 집행·과태료·예외 — § 22628 (슬라이드 5·6·캡션·스레드)
- **§ 22628(a)** 원문: “An action to enforce this chapter may be brought by a **public prosecutor**.”
- **§ 22628(b)** 원문: “…liable for a civil penalty **not exceeding five thousand dollars ($5,000) for an initial violation, and ten thousand dollars ($10,000) for each subsequent violation**.”
  → 슬라이드 5: “첫 위반은 최대 $5,000, 이후 위반마다 최대 $10,000”. 공식 원문 스트립 `03_leginfo_22628_penalty.png`.
- **§ 22628(c)** 원문: “the use of **commercially reasonable and practicable standards** that are designed and intended to achieve compliance shall satisfy the ‘**good faith effort**’ requirements of Section 22627.”
  → 슬라이드 5 하단: “합리적인 기준을 세워 지키려 했다면, 성실 이행(good faith) 요건을 충족해요. § 22628(c)”
- **§ 22628(d)** 원문: “This chapter **does not establish a private right of action**.”
  → 슬라이드 5: “개인 소송은 안 돼요 … 소비자가 직접 소송할 권리는 없어요”. 공식 원문 스트립 `03b_leginfo_22628_private.png`.
- **§ 22628(e)** 원문: 2027-01-01 기준 **전화 고객 서비스를 이용하지 않는** 대기업은 전화 서비스를 제공할 의무 없음(단, 고객이 상담원에게 promptly connect 될 수 있는 방법을 제공하는 경우).
  → 슬라이드 6 예외: “원래 전화 상담 없던 기업 — 2027.1.1 기준”.
- **§ 22628(f)** 원문: (1) **Unforeseen circumstances beyond its reasonable control**, (2) **Extraordinary or emergency situations** — local/statewide emergencies, **grid emergencies or public safety power shutoff events**, **information technology or telecommunications outages** → 위반 아님.
  → 슬라이드 6 예외: “정전·통신 장애 등 비상 상황 — 예측 못 한 사정 포함”.
- **§ 22628(g)** 원문 예외: (1) CPUC **General Order 133**(통신) 또는 **General Order 103-A**(수도) 적용·준수 서비스, (2) **exclusive business lines**, (3) **hospital**(진료·예약·수가·결제 등 healthcare communications), (4) **consumer reporting agency**(FCRA, 15 U.S.C. § 1681 et seq.).
  → 슬라이드 6 예외: “병원 진료 관련 연락”, “통신·수도, 신용평가사 — CPUC 규정 준수·FCRA 대상”.

### ⑤ 법의 취지 — Zbur 보도자료 (슬라이드 2·커버리지·캡션)
- 헤드라인(원문 그대로, `04_zbur_headline.png`): **“Californians Gain Right to Human Customer Service Under New Zbur Law”**
- 부제(원문 그대로, `05_zbur_subhead.png`): “Governor signs AB 1609, giving consumers a path to reach a real person instead of getting stuck in endless hold times and AI loops”
- 본문 인용(확인): “**AB 1609 does not prohibit businesses from using AI or automated customer service.** Instead, the new law ensures those technologies do not become a barrier between consumers and meaningful human assistance.”
  → 슬라이드 2: “AB 1609는 AI 챗봇을 금지하는 법이 아니에요. 정규 업무시간에는 사람에게 연결되는 문 하나를 열어 두라는 법이에요.”
- 본문 인용(확인): “…requires large businesses serving California consumers to provide access to human customer service during normal business hours and make a good-faith effort to connect consumers with a human representative **within 15 minutes of a request** … The new law also requires businesses to **disclose when consumers are interacting with artificial intelligence** rather than a human representative.”
- “AB 1609 will take effect **January 1, 2027**.”
- 발의: Assemblymember Rick Chavez Zbur (D-Hollywood), 후원: Communications Workers of America District 9, 서명: Governor Gavin Newsom.

## 3. 슬라이드·캡션에 반영한 범위 주의사항 (과장 방지)
1. **금지법 아님**: AB 1609는 AI 챗봇을 **금지하지 않는다** — 고지 의무와 사람 연결 경로를 요구한다(§ 22626, Zbur 보도자료 명시). v2 표지 훅 "AI 챗봇만 돌리다가 사람 안 바꿔 주면 최대 $10,000"은 § 22628(b) 재범 상한을 인용한 결과 문장이고, 2번 슬라이드에서 "AI 챗봇 금지법이 아니에요"로 바로 짚는다. 첫 위반 상한($5,000)과 집행 주체는 5번 슬라이드에 명시.
2. **캘리포니아 한정**: 적용 대상은 캘리포니아에 거주(계정 주소 기준)하는 고객에게 서비스하는 대기업(§ 22625(b)(g)). **한국 고객·한국 사업자에게는 적용되지 않는다.** 다만 본사가 미국 밖이어도 캘리포니아 고객이 있고 미국 전역 연매출이 $500M을 넘으면 대상이 될 수 있다는 점은 v2 카드뉴스 지면상 생략하고 README §6·스레드 3에 “될 수 있어요”로 유지(법문이 본사 소재를 제한하지 않음 — 해석 여지 있음).
3. **의무 수준은 ‘good faith effort’**: 15분 연결·1영업일 예약·대기 상한은 “성실히 노력할 의무(good faith effort)”이며, § 22628(c)에 따라 상업적으로 합리적·실행 가능한 기준을 두고 준수하려 했다면 충족. v2 슬라이드 3(카드 푸터)·5(성실 이행 필)·7(Q&A 답변)에 명시.
4. **집행 주체**: 공공 검사(public prosecutor)만 집행 가능, 사적 소송권 없음(§ 22628(a),(d)). “소비자가 고소·소송한다”는 식 표현 금지.
5. **전화번호 게시는 조건부**: 온라인 플랫폼으로 서비스하면서 **전화 고객 서비스 플랫폼을 가진** 대기업만(§ 22627(d)). v2 카드뉴스(8장) 지면상 생략하고 README §2-5에 유지.
6. **한국 법령**: 한국에 동일 내용의 시행 법령이 있는지는 이번 확인 범위 밖 → v2 슬라이드 7 답변·시스템 필·풋터와 스레드 3에 “한국 도입은 아직 정해진 게 없음 · 한국 적용 법령은 별도 확인 필요”로 명시. (근거 없이 “한국엔 없다”고 단정하지 않음)
7. **날짜 표기**: 시행일 2027-01-01, 서명·주지사 승인 2026-09-28(leginfo), 보도자료 배포 2026-09-29(Zbur). v2 표지 “CALIFORNIA · 2027.01.01 시행”, 2번 첨부 “Zbur 의원실 보도자료 (2026.09.29)”.

## 4. 실제 원문 캡처 현황 (성공/실패)
| 대상 | 방법 | 결과 | 산출물 |
|---|---|---|---|
| leginfo AB-1609 Bill Text (Chaptered) | 브라우저 직접 열기 → 150%/200% 확대 → 화면 캡처 → 텍스트 영역 크롭 | **성공** (curl 403 → 브라우저로 확인) | `evidence/raw/header3_*.png`, `s22627_*.png`, `s22628_*.png`, `top_*.png` → 크롭 11종 |
| zbur.asmdc.org 보도자료 | 브라우저 직접 열기 → 120px 스크롤(마우스 커서가 본문 문단 위로 이동) → 캡처 | **성공** | `evidence/raw/zbur_*.png` → 크롭 `04_zbur_headline.png`, `05_zbur_subhead.png` |
| 원문 스트립 클린 처리 | 캡처 내 마우스 포인터 자국은 공백 영역에 한해 흰색으로 제거(글자 훼손 0) | 성공 | `make_crops.py` 참조 |
| v2 인용 크롭 3종 (2027-01-01 03:59~04:00 KST) | leginfo BPC § 22627·§ 22628 공식 페이지를 브라우저로 직접 열어 `browser_pdf`로 인쇄 PDF 저장(`evidence/raw/leginfo_22627-*.pdf`, `leginfo_22628-*.pdf`) → 720dpi 렌더 → 인용 문구만 잘라 재배치 | **성공** | `10_quote_22627_e1.png`, `11_quote_22628_b.png`, `12_quote_22628_d.png` (`make_quote_crops_v2.py`) |
| 보도사진·인물사진·로고 | — | **사용 안 함(0건)** | — |

## 5. 기타 (v2)
- 템플릿: **AI 챗 UI 목업형 (신규)** — 슬라이드 전체가 다크 모드 고객센터 메신저 화면(헤더 상태 배지 `AI BOT` → `WAIT 15:00` → `HUMAN CONNECTED` / `PENALTY`, 봇/사용자 말풍선, 시스템 알림 필, 첨부된 원문 근거 카드, 하단 입력창). v1의 오브 미니멀 지그재그(둥근 그라데이션 오브)는 **사용하지 않음**.
- 모션(v2): `slide_01.mp4`(표지 — AB 1609·훅·$10,000 등장 → 챗봇 루프 말풍선 → '사람 상담원 연결' 버튼 펄스·탭 리플), `slide_03.mp4`('사람 상담원 연결' 버튼 탭 → 헤더 배지 `AI BOT`→`WAIT 15:00` 전환 → 우측 타이머·진행바 `00:00`→`15:00` → 알림 말풍선 2개 순차 등장), `slide_05.mp4`(경고 필 → 과징금 카드 `$5,000`·`$10,000` 카운트업 + 글로우 → 집행 말풍선 → 원문 발췌 카드 → § 22628(c) 필). 모두 5.0초 무음·1080×1350·30fps·150프레임·H.264 High·yuv420p·+faststart.
- 댓글 키워드 CTA: **`AB1609`** (원문 조항 링크·요약본 DM 약속 — 발행 시 댓글→DM 자동화 규칙 `scheduled-actions/💬-인스타-댓글-확인-및-dm-발송/action.md`에 `AB1609` → `137_ab1609_human_cs_jan2027` 등록 완료).
- GitHub 정리본 폴더명(초안): `137_ab1609_human_cs_jan2027`
- v1 → v2 폴더명: v1 `downloads/post_137_ab1609_human_cs_20270101/`(변경 없음) / v2 `downloads/post_137_ab1609_human_cs_20270101_v2/`
