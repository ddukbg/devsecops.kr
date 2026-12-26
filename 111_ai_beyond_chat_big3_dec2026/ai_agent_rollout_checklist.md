# AI 에이전트 도입 실무 체크리스트 — "채팅창 나온 AI" 12월 빅3 기준

> 2026-12-26 기준 · 근거는 각 항목 옆의 공식 문서. 체크박스는 그대로 복사해 팀 위키·이슈 템플릿에 붙여 쓰세요.
> 참고 카드뉴스 111편: `slides/` · 공식 링크: `README.md` 6절

## 1. 원격 에이전트 승인 권한 — Google Antigravity Mobile

근거: [Antigravity Mobile overview](https://antigravity.google/docs/mobile/overview/) · [Remote Control](https://antigravity.google/docs/remote-control/) · [Mobile workflows](https://antigravity.google/docs/mobile/workflows/) · [Blog 2026-12-21](https://antigravity.google/blog/antigravity-mobile/)

- [ ] **계정 유형 확인** — 개인 Google 계정 또는 자격 있는 Gemini Team / Google Workspace pay-as-you-go 계정인가? **Gemini Enterprise 계정은 모바일 미지원**(데스크톱 Antigravity App · CLI · IDE 확장만).
- [ ] **관리자 콘솔 정책** — Workspace·Gemini Team 계정은 Gemini Admin Console(`Developer tools > Antigravity > Remote Control`)에서 원격 기능을 **관리자가 켜야 함(기본 꺼짐)**. 조직 정책으로 끄면 리버스 터널이 차단되고 핸드오프 옵션이 비활성화된다.
- [ ] **호스트 최소 버전(업무 계정)** — 데스크톱 Antigravity App **2.40.0+** 또는 Antigravity CLI **1.5.28+**.
- [ ] **기기·OS 요건** — Android 14 (API 34)+ · iOS/iPadOS 26+. 기기 등록·MDM 정책과 충돌 없는지.
- [ ] **지역 제한** — EEA(모든 EU 회원국·아이슬란드·리히텐슈타인·노르웨이)·영국·스위스는 모바일 앱 미제공(데스크톱·웹·IDE·CLI만). 현지 법인·출장자 기기 정책 확인.
- [ ] **생체인증·화면 잠금 유지** — Remote Control의 `Require authentication`(Android: Settings > Connected machines, iOS/iPadOS: Settings > Connected Machines)이 **기본 켜짐**인지 확인. 끄면 생체인증·패스코드·화면 잠금을 한 번 더 요구한다.
- [ ] **잠금 화면 알림** — 알림은 에이전트가 막혔거나 끝났을 때만 오고, 잠금 화면에서는 민감 내용이 가려진다. 화면 녹화·알림 미리보기 정책도 함께 확인.
- [ ] **페어링 경로** — QR 스캐너 또는 `antigravity.google.com`의 `/r/`·`/remote/` 링크. 페어링 링크를 사내 채널에 공유하지 않는다.
- [ ] **승인 범위 정의** — 폰에서 무엇까지 승인할 수 있게 할지 정한다: 터미널 명령 승인·거부, 브라우저 서브에이전트 `Take control`/`Hand back`, 코드 diff·테스트 결과 확인, 확인 질문 답변.
- [ ] **저장소·작업 경계** — Remote Control로 열 수 있는 로컬 저장소·브랜치·worktree와 Remote Agents에 연결할 GitHub 저장소를 한정.
- [ ] **Remote Agents 자격** — Free·Google AI Plus·Pro·Ultra 개인 플랜. 업무 계정은 Hosted remote agents 활성화 시. **GitHub 저장소 연결·OAuth 마켓플레이스 플러그인은 개인 Google 계정 필요** — 회사 데이터와 개인 계정 연결을 허용할지 결정.
- [ ] **배포 권한** — Antigravity Apps로 Google Cloud Run에 배포(Google AI Pro·Ultra 개인 계정, Google Cloud Starter Tier 프로젝트당 무료 앱 최대 10개, `.cloud.run` 도메인)를 허용할지 정한다.
- [ ] **모바일 제외 기능 인지** — 파일 트리·터미널·Git UI는 데스크톱 전용, 라이브 음성 모드는 모바일 미제공.
- [ ] **보도와 문서의 차이 확인** — iOS Workspace 지원: 공식 문서는 지원으로 적었으나 출시 당일 보도(9to5Google·Android Headlines)는 "coming soon". 실제 기기에서 계정 유형·플랜 자격을 확인. (Android Authority의 "iPhone Remote Agents는 AI Pro/Ultra 필요" 보도는 공식 문서와 상충.)

## 2. 초청형 모델 데이터 경계 — OpenAI Voyager · GPT-Ada

근거: [Introducing OpenAI Voyager (2026-12-21)](https://openai.com/index/voyager/) · [OpenAI Help Center — Requesting access to Voyager](https://help.openai.com/en/articles/20001760-requesting-access-to-voyager-for-your-organization)

- [ ] **초청 자격 확인** — Voyager는 **초청 전용**. **ChatGPT Plus·Pro·Business에 포함되지 않음**, 플랜 업그레이드·크레딧 구매로 접근 불가. ChatGPT·Codex 접근은 **승인된 Enterprise 워크스페이스**로 제한, 개인 지원 경로 없음.
- [ ] **초대 범위 확인** — 우리 조직 초대가 Codex·OpenAI API·파트너 플랫폼 중 무엇을 포함하는지 OpenAI 계정 팀·영업에 확인. 관심 등록은 초대를 보장하지 않음.
- [ ] **계약·데이터 처리 조건 검토** — 일반 사용약관보다 엄격한 조건, 적격성 심사·지역 요건이 적용. 데이터 보존·학습 사용·보안 통제 조항을 법무·보안이 검토.
- [ ] **승인된 사용 사례** — OpenAI는 파트너가 해결하려는 문제에 맞춰 특정 사용 사례에만 접근을 부여한다고 밝힘. 사내에서 허용할 작업·저장소·데이터 등급을 먼저 적는다.
- [ ] **아직 개발 중인 모델의 실험 형태** — 경우에 따라 OpenAI 연구진이 개발 중인 모델로 파트너 실험을 대신 수행. 이때 무엇이 우리 시스템 밖으로 나가는지 기록.
- [ ] **고위험 역량 통제** — OpenAI는 GPT-Ada가 Preparedness Framework에서 **사이버 보안 '심각(Critical)'**, **생물·화학 및 AI 자기 개선 '높음(High)'** 기준에 도달했다고 밝힘. 해당 영역 작업은 별도 승인·로그를 남긴다.
- [ ] **수치의 성격 표기** — 파트너 후기(AMD·Shopify 등)와 벤치마크(RISC-V 90%·5.0배, GDPx 37.1 vs 15.6, SemiAnalysis 검증 수치)는 발표문의 초기 수치. **가격·공개 출시일·독립 재현은 미공개**이므로 의사결정 근거로 쓸 때 그대로 표기.
- [ ] **대체·이전 계획** — 발표문은 "앞으로 새 모델·기능을 Voyager 파트너에게 계속 제공하고, 상당수를 널리 제공되는 모델에도 도입할 계획"이라고 밝힘. 벤더 종속·비용 변동을 대비.

## 3. AI 가설 검증 — Anthropic Claude Conjectures (및 일반 원칙)

근거: [Introducing Claude Conjectures (2026-12-17, 12-18 수정)](https://www.anthropic.com/conjectures)

- [ ] **표기 원칙** — **conjecture는 증거는 강하지만 실험으로 아직 확인되지 않은 주장**이다. 사내 보고·문서·발표에서 "사실"로 쓰지 말고 "실험 전 가설"로 표기. 발표문도 "일부는 틀릴 것, 일부는 이미 알려진 것일 수도 있다"고 명시.
- [ ] **증거 확인** — 각 가설의 주장·증거·중요성·후속 연구 아이디어를 원문 카탈로그에서 확인하고, 인용 문헌을 직접 읽는다.
- [ ] **자체 실험과의 구분** — Anthropic 연구실이 자체 시험한 4건(FRIDGE 등)은 **예비 증거**이자 같은 날 공개한 프리프린트 단계. 동료 검토 전 문헌으로 인용하지 않는다.
- [ ] **재현·반증 계획** — 반증 가능성과 null 결과 공개를 설계에 포함. 분석 재현(도구·데이터·프롬프트)을 기록.
- [ ] **그랜트 자격** — 학계·비영리 기관 소속 + 기관 승인, **Claude Enterprise 또는 Team 플랜**(과학자용 Claude Team 플랜 포함) 보유.
- [ ] **그랜트 조건** — 과제당 **현금 $120,000**(간접비 최대 $20,000 포함) + **Claude 크레딧 $100,000** 별도, **과제당 1건**, **마감 없음**, **1월 첫째 주부터 심사 시작**. 6개월 내 공개 논문·프리프린트·데이터셋으로 추가 지원 신청 가능.
- [ ] **결과 소유·출판** — 연구실이 실험을 설계·수행하고 **결과는 연구실 소유**. Anthropic은 출판에 관여하지 않지만 6개월 내 공개(실패·null 결과 포함)를 요청.
- [ ] **데이터 경계** — 공개 유전체 데이터·공개 데이터베이스(mgdb 공개 커넥터) 사용 여부 확인, 비공개 환자·기관 데이터는 별도 승인 없이 넣지 않는다.

## 4. 한눈에 보는 승인 게이트 (요약)

| 게이트 | 질문 | 통과 기준 |
| --- | --- | --- |
| 계정·플랜 | 누가 어떤 계정으로 쓰나 | Enterprise 미지원(Antigravity) · Voyager는 초청 Enterprise 워크스페이스만 |
| 권한 | 폰에서 무엇을 승인할 수 있나 | 터미널 승인·브라우저 제어는 지정 저장소·브랜치에 한정, 생체인증 기본 ON 유지 |
| 데이터 | 무엇이 밖으로 나가나 | Remote Agents 연결 저장소·플러그인·개인 계정 사용 여부 사전 결정, 초청형 모델 계약 검토 |
| 검증 | 주장을 어떻게 다루나 | 실험 전 가설로 표기, 증거·프리프린트·반증 계획 확인 |
| 기록 | 흔적이 남나 | 승인·실험·결과 공개를 기록(출판·null 결과 포함) |

*출처 링크와 확인/미확인 사항은 `README.md` 5~6절. 2026-12-26 기준.*
