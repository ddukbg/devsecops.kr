# "채팅창 나온 AI" 2026년 12월 빅3 — 폰 승인 · 칩 설계 · 실험실 가설

[한국어](README.md) | [English](README_en.md)

2026년 12월 17일~21일 같은 주에 나온 AI 발표 세 건을 한 편으로 묶었습니다. 세 건 모두 **AI가 채팅창 안에서 답만 하던 데서 나와 밖에서 일한다**는 방향을 가리킵니다. Google은 폰에서 에이전트를 승인하게 했고(Antigravity Mobile), OpenAI는 초청받은 기업에 칩을 설계하는 모델(GPT-Ada)을 열었고, Anthropic은 유전체 데이터에서 뽑은 가설 수백 건과 검증 그랜트(Claude Conjectures)를 내놨습니다.

> 한 줄 요약: 세 발표 모두 **사람의 승인·검증 자리를 남겨 뒀습니다**. 무엇을 누가 승인할 수 있고, 어떤 데이터가 어디까지 가고, 실험 전 주장을 사실처럼 쓰지 않는지가 이번 주의 실무 포인트입니다.

## 한눈에 보기

| 항목 | Google Antigravity Mobile | OpenAI Voyager · GPT-Ada | Anthropic Claude Conjectures |
| --- | --- | --- | --- |
| 발표일 | 2026-12-21 | 2026-12-21 | 2026-12-17 (12-18 수정) |
| 한 줄 | 폰에서 원격·클라우드 에이전트를 보고 승인 | 초청받은 기업·연구기관 전용 첫 모델 | 공개 유전체 데이터에서 뽑은 가설 카탈로그 + 최대 $1억 그랜트 |
| 접근 자격 | 개인 Google 계정 전 플랜(Remote Agents: Free·AI Plus·Pro·Ultra) · 자격 있는 Gemini Team·Workspace 계정(관리자 콘솔에서 원격 기능 opt-in, 기본 꺼짐) · **Gemini Enterprise 미지원** | **초청 전용** — ChatGPT Plus·Pro·Business 불포함, 승인된 Enterprise 워크스페이스만, 개인 지원 없음 | 공개 카탈로그 누구나 열람. 그랜트는 대학·비영리 소속(기관 승인) + Claude Enterprise/Team 보유 연구자 |
| 기기·지역 | Android 14+ · iOS/iPadOS 26+ · EEA(모든 EU)·영국·스위스 앱 미제공 | — | — |
| 핵심 수치 | 암호화 WebRTC · QR 페어링 · 생체인증·화면 잠금 기본 ON | 64비트 RISC-V 코어 90% 기준 통과 · 평균 5.0배 · GDPx 37.1 vs 15.6 | 후보 수만 건 → 수백 건 공개 · 과제당 현금 $120,000 + 크레딧 $100,000 |
| 상태·주의 | 12-21 출시(앱 스토어 배포) | 가격·공개 출시일·독립 재현 미공개, 파트너 후기는 발표문 초기 사례 | 가설은 **실험 전 주장** — 일부는 틀리거나 이미 알려진 것일 수 있음 |
| 실무 문서 | [`ai_agent_rollout_checklist.md`](ai_agent_rollout_checklist.md) | 같은 문서 2절 | 같은 문서 3절 |
| DM 키워드 | `AIBIG3` | `AIBIG3` | `AIBIG3` |

- 카드뉴스: `slides/` (9장, 1080×1350, 1·3번 무음 MP4)
- 캡션: `caption.txt` · Threads 원고/라이브 링크: `threads.txt` · BGM 추천: `bgm.txt`

---

## 1. Google Antigravity Mobile — 폰에서 에이전트를 승인한다 (2026-12-21)

- 공식 블로그: <https://antigravity.google/blog/antigravity-mobile/>
- 공식 문서: [Antigravity Mobile overview](https://antigravity.google/docs/mobile/overview/) · [Remote Control](https://antigravity.google/docs/remote-control/) · [Mobile workflows and UI](https://antigravity.google/docs/mobile/workflows/) · [Get started](https://antigravity.google/docs/mobile/getting-started/) · [제품 페이지](https://antigravity.google/product/antigravity-mobile/)
- 2026-12-26 20:14~20:17 KST 직접 조회·캡처 (`raw/ag_*.png`, `shots/ag_hero.png`)

### 무엇이 나왔나
- Android·iOS·iPadOS 네이티브 앱. 데스크톱 Antigravity App·Antigravity CLI·웹 대시보드와 **같은 계정 상태·대화 기록·에이전트 하네스**를 공유합니다.
- 앱을 열면 상태별(Pinned·Unread·Running·Idle) 또는 프로젝트별 대시보드가 먼저 뜨고, `Needs you`(확인 필요)·`Archived` 필터로 승인 대기 작업을 모읍니다.
- 두 가지 실행 모드:
  - **Remote Agents** — 격리된 Google 관리 클라우드 샌드박스에서 자율 작업. GitHub 저장소·브랜치 연결, 라이브 도구 호출·테스트·`localhost` 미리보기·브라우저 서브에이전트 프레임 확인. 노트북을 깨워 둘 필요가 없습니다.
  - **Remote Control** — 내 워크스테이션의 Antigravity 데스크톱 앱·Googlebook·CLI 호스트에 **암호화 WebRTC**로 직접 연결. QR 스캐너 또는 `antigravity.google.com` `/r/`·`/remote/` 링크로 페어링합니다.
- 폰에서 할 수 있는 일: 터미널 명령 **승인·거부**(데스크톱·원격 세션 모두), 브라우저 서브에이전트 카드의 `Watch live` → `Take control`/`Hand back`으로 화면 보기·직접 조작, 파일 diff·테스트 결과 확인, 확인 질문 답변, 작업 중 후속 지시.

### 요금·계정·기기 제약 (문서 기준)
| 구분 | 내용 |
| --- | --- |
| Android | Android 14 (API 34)+ (폰·폴더블·태블릿) |
| iOS / iPadOS | iOS·iPadOS 26+ (iPhone·iPhone Duo·iPad) |
| 계정 | 개인 Google 계정 + 자격 있는 **Gemini Team·Google Workspace pay-as-you-go** 계정. 단 원격 기능은 **Gemini Admin Console에서 관리자가 켜야 함(기본 꺼짐)**. **Gemini Enterprise 계정은 모바일 미지원**(데스크톱 앱·CLI·IDE 확장만). |
| Remote Control | 개인 전 플랜. 업무 계정은 관리자 활성화 + 호스트 Antigravity App **2.40.0+** 또는 CLI **1.5.28+** |
| Remote Agents | Free · Google AI Plus · Pro · Ultra (Pro·Ultra는 한도·모델 확대). 업무 계정은 Hosted remote agents 활성화 시. **GitHub 저장소 연결·OAuth 마켓플레이스 플러그인은 개인 Google 계정 필요** |
| 지역 | Antigravity 지원 국가와 같되 **EEA(모든 EU 회원국·아이슬란드·리히텐슈타인·노르웨이)·영국·스위스 제외**. 해당 지역은 데스크톱·웹·IDE·CLI만 |
| 모바일 미지원 기능 | 파일 트리·터미널·Git UI는 데스크톱 전용, 라이브 음성 모드 모바일 미제공 |

### 보안 기본값 (문서 기준)
- Remote Control 세션은 **생체인증 또는 기기 화면 잠금이 기본으로 켜져 있음**(Android: Settings > Connected machines, iOS/iPadOS: Settings > Connected Machines의 `Require authentication`). 끄려면 생체인증·패스코드·화면 잠금을 한 번 더 요구합니다.
- 페어링은 내장 QR 스캐너 또는 `/r/`·`/remote/` 링크. 호스트가 잠김·오프라인·재연결 상태면 목록에 배지로 표시됩니다.
- 알림은 에이전트가 **막혔거나 끝났을 때만** 오고, **잠금 화면에서는 민감한 내용이 가려집니다**.
- 조직 정책으로 Remote Control을 끄면 리버스 터널이 차단되고 원격 핸드오프 옵션이 비활성화됩니다.
- 옵션: Antigravity Apps는 Google AI Pro·Ultra 개인 계정에서 Google Cloud Run으로 바로 배포(Google Cloud Starter Tier 프로젝트당 무료 앱 최대 10개, `.cloud.run` 도메인).

### 출시일 보도와 공식 문서가 엇갈리는 부분 (미확인)
- 9to5Google(12-21)·Android Headlines(12-21)는 **iOS Workspace 지원을 "coming soon"**으로 적었고, 공식 문서는 Workspace 계정을 Android·iOS·iPadOS 모두 지원으로 적습니다(관리자 콘솔에서 원격 기능 opt-in 전제).
- Android Authority(12-21)는 "iPhone 사용자는 Remote Agents에 Google AI Pro/Ultra가 필요"라고 썼지만, 공식 문서는 Remote Agents를 **모든 개인 플랜(Free 포함)**에 열려 있다고 명시합니다.
- → 위 표는 **공식 문서 우선**으로 정리했습니다. App Store 실제 배포·계정 자격은 기기에서 한 번 더 확인하세요.

---

## 2. OpenAI Voyager · GPT-Ada — 초청받은 기업만 쓰는 모델 (2026-12-21)

- 공식 발표문: <https://openai.com/index/voyager/> (한국어판: `openai.com/ko-KR/index/voyager/`)
- OpenAI Help Center: [Requesting access to Voyager for your organization](https://help.openai.com/en/articles/20001760-requesting-access-to-voyager-for-your-organization)
- 2026-12-26 20:17 KST 직접 조회·캡처 (`raw/openai_voyager_*.png`)

### 프로그램과 접근 조건
- **OpenAI Voyager**는 기업·연구기관이 "프런티어 AI 역량"에 먼저 닿도록 돕는 새 프로그램입니다. 파트너마다 문제에 맞는 역량을 붙이고, 경우에 따라 OpenAI 연구진이 **아직 개발 중인 모델로 파트너 실험을 대신** 진행합니다.
- 첫 모델은 **GPT-Ada**(19세기 수학자 에이다 러브레이스에서 이름). 이름은 "산술용 기계가 음악을 작곡할 수도 있다"고 상상한 그녀의 발견 정신을 따른다고 밝혔습니다.
- 이용 안내(Help Center): **초청 전용(invitation-only)**. "ChatGPT Plus, Pro, Business 플랜에 Voyager가 포함되나요? **아니요**. 플랜 업그레이드·크레딧 구매로는 접근할 수 없습니다." ChatGPT·Codex 접근은 **승인된 Enterprise 워크스페이스**로 제한. 개인 자격 지원 경로는 없고, 관심 등록은 초대를 보장하지 않습니다. 관심 있는 조직은 영업·계정 팀 또는 관심 폼으로 문의.
- 공식 발표문: "소수의 기업·연구기관과 시작합니다." 고객은 **Codex, OpenAI API, 파트너 플랫폼**을 통해 GPT-Ada를 사용. 앞으로 새 모델·기능을 Voyager 파트너에게 계속 제공하고, 상당수는 널리 제공되는 모델에도 도입할 계획이라고 합니다.
- 외부 보도: The Next Web(12-21) — "일반 대중과 ChatGPT 구독자는 이 모델을 쓰지 못한다." Axios는 OpenAI·Anthropic이 미공개 프런티어 모델 접근을 파트너에게 판매하는 방안을 논의했고 일부 기업은 이를 압박적으로 본다고 보도했습니다(별개 맥락).

### 파트너와 초기 결과 (발표문·파트너 인용, 벤더 제공 수치)
| 영역 | 발표문이 밝힌 초기 결과 |
| --- | --- |
| 반도체 설계 | 사양서만 주고 **64비트 비순차 실행 RISC-V(RV64GC) CPU 코어**를 처음부터 설계 — 칩 면적 제한 안에서 레퍼런스 코어 성능 초과 목표. 최대 추론 노력에서 **설계의 90%가 세 기준 모두 충족**, 평가용 워크로드 전부에서 레퍼런스보다 우수. 평균 **추정 처리량 5.0배**(GPT-6.3 Astra 통과 설계 2.1배, GPT-6.2 Astra 1.6배). 시뮬레이션에서 Linux 부팅·메모리 테스트 통과. |
| 칩 설계 벤치마크 | SemiAnalysis **GDPx** 칩 설계 부문 **37.1점**(지속 모드) vs Claude Fable 5.2 15.6점(Max 추론). |
| 커널 최적화 | Kimi K3.1-Pro를 NVIDIA GB300 NVL72(랙당 GPU 72개)·AMD Instinct MI355X(서버당 8개)에서 최적화. SemiAnalysis 검증 벤치마크로 **$1억 하드웨어 비용 → 최소 $2,800만**. 다음 세대 AMD MI455X·Nvidia Vera Rubin용 커널 학습 중. |
| 애니메이션·게임 | Blender로 젖은 숲길 랠리카 3D 장면(타이어 아래 노면 초당 480회 확인, 12개 오디오 트랙 코드 생성). CRITTERZ Island를 Unreal Engine에서 플레이 가능한 게임으로. Higgsfield 코드 기반 영상 생성 벤치마크 최고 기록. |
| 로보틱스 | 실제·시뮬레이션 50개 작업. 3D 프린터에서 꽃병 꺼내기(약 73분, 58초 영상). 피아노 '사탕 요정의 춤' 59음 중 처음 12음 오답 → 20분 안에 59음 모두 정확. |
| 물리적 제품 | Mazda 협업: 시뮬레이션상 CX-5 **항력 9.3% 감소** 설계. Diode의 **PCB Gym**(회로 기판 배치·배선) 최고 점수 — 경쟁 프런티어 모델의 2배 이상. 노트북을 처음부터 3D 설계. |
| 예측 | ForecastBench 824문항 백테스트에서 시장·커뮤니티 합의 예측 대비 **오차 14.5% 감소**. |
| 소프트웨어 | 엔지니어 1명이 이틀 만에 JavaScript 엔진(jillclimb) 구축 — 코드·테스트 375,000줄+(빈 줄 제외), 테스트 99,162개, 엔지니어 메시지 88개·2,130단어(전체 178메시지·4,157단어), 한 번에 약 70개 에이전트·누적 3,000 에이전트 시간·12,000 vCPU-시간. |

### 안전성·주의
- 발표문: GPT-Ada는 외부 기관 평가를 포함한 안전성·보안·정렬 테스트를 거쳤고, OpenAI **Preparedness Framework에서 사이버 보안 '심각(Critical)' 기준, 생물·화학 역량과 AI 자기 개선 '높음(High)' 기준**에 도달했다고 밝혔습니다. 파트너가 해결하려는 문제에 따라 특정 사용 사례에만 접근을 부여합니다.
- **미확인·미공개**: 가격, 공개 출시일, 독립 기관의 재현 벤치마크. 위 수치는 발표문과 "SemiAnalysis 검증" 수치이며, 파트너 후기(AMD Alex Starr, Shopify Tom Pritchard 등)는 발표문에 실린 초기 후기입니다.

---

## 3. Anthropic Claude Conjectures — 유전체에서 가설 수백 건 (2026-12-17, 12-18 수정)

- 공식 발표문: <https://www.anthropic.com/conjectures>
- 2026-12-26 20:18~20:20 KST 직접 조회·캡처 (`raw/anthropic_*.png`)

### 무엇이 공개됐나
- 지난 **2달** 동안 분자생물학 팀이 **Claude 에이전트 팀**과 함께 **공개 유전체 데이터**를 분석해 **후보 발견 수만 건**을 냈고, 그중 **엄선한 수백 건**을 **Claude Conjectures** 공개 카탈로그로 공개했습니다. 함께 **최대 $1억** 규모의 그랜트 프로그램을 시작합니다.
- 카탈로그 예시: 3글자 대신 **8글자씩 읽는 유전암호**, 인간 뇌에서 활성인 **그동안 놓친 유전자**, 의약 도구가 될 수 있는 **자연 유전자 편집기**, 바이러스 감염 뒤 자가면역질환과 관련될 수 있는 **인간 세포의 RNA 스플라이싱**, 상어 후각 수용체의 새 가족.
- **'conjecture(가설)'의 뜻**: 증거는 강하지만 **실험으로 아직 확인되지 않은 주장**. 일상적 의미의 가설보다 더 발전된 형태이고, Anthropic 과학자들이 각각을 다듬었습니다. 각 항목은 주장·증거·중요성·후속 연구 아이디어로 구성됩니다.
- 발표문도 한계를 명시합니다: "**일부는 틀릴 것이고, 일부는 이미 과학자들에게 알려진 것일 수도 있습니다.**"
- 자체 실험: 연구실에서 일부를 시험해 **4건의 예비 증거**를 확보했다고 하며(새 RNA 유도 DNA 절단 효소 **FRIDGE**, 50년간 수수께끼였던 박테리아 효소, 산호의 DNA 절단 효소, 동물 최초의 '자가 스플라이싱' 단백질 추정), 같은 날 **프리프린트**로 공개했습니다.

### 방법
- 수천 개의 Claude 에이전트 팀에 "새롭거나 특이하거나 전례 없는 것"을 찾으라는 고수준 지시만 주고, 에이전트들이 스스로 역할을 나눠 분석했습니다.
- **게놈 응시(genome gazing)**: 공개 데이터베이스의 **원본 DNA 최대 64,000자**를 전문 소프트웨어 없이 통째로 읽혀 패턴을 찾는 방식.
- Anthropic의 단백질·DNA 데이터베이스 **mgdb**(공개 버전을 Claude 커넥터로 제공), 단백질 모양 비교 오픈소스 도구 **VIA-align** 공개.
- 검증 루프: 다른 에이전트가 비판 → 문헌 인용으로 새로움·증거 평가 → 분석 재현 시도 → 중요도 채점 → 포럼 게시 → Anthropic 과학자가 질문·반박·추가 분석을 요청.

### 그랜트 조건 (발표문 기준)
| 항목 | 내용 |
| --- | --- |
| 규모 | 최대 $1억. **과제(conjecture)당 1건** |
| 1차 지원 | 현금 **$120,000**(간접비 최대 $20,000 포함) + AI for Science 프로그램을 통한 **Claude 크레딧 $100,000**(12-18 수정: 현금에 크레딧이 **추가**된다고 명확화) |
| 자격 | 학계·비영리 기관 소속 + 기관 승인. **Claude Enterprise 또는 Team 플랜**(과학자용 Claude Team 플랜 포함) 보유 |
| 신청 | 각 가설 페이지의 양식. **마감일 없음**. 1월 첫째 주부터 심사 시작 |
| 추가 지원 | 6개월 안에 성과(논문·프리프린트·공개 데이터셋)를 공개하면 추가 지원 신청 가능. 간접비가 적게 드는 기관은 잔액을 연구비로 전용 가능 |
| 결과 소유 | 연구실이 설계·수행하고 **결과는 연구실 소유**. Anthropic은 출판에 관여하지 않지만 6개월 내 공개(실패·null 결과 포함)를 요청 |

---

## 4. 실무·보안 체크포인트

세 발표를 우리 팀에 적용하기 전 확인할 항목은 별도 문서로 정리했습니다 → **[`ai_agent_rollout_checklist.md`](ai_agent_rollout_checklist.md)**

1. **원격 에이전트 승인 권한** — Antigravity Mobile을 쓸 계정 유형(Enterprise 미지원), Workspace 관리자 콘솔 정책(기본 꺼짐), 호스트 앱 2.40.0+/CLI 1.5.28+, 생체인증·화면 잠금 유지, 잠금화면 알림 가림, 터미널 승인·브라우저 제어권 인계 범위.
2. **초청형 모델 데이터 경계** — Voyager 초청 자격(Plus·Pro·Business 불포함, Enterprise 워크스페이스), 계약·사용 조건(일반 정책보다 엄격), 승인된 사용 사례, 고위험 역량 관련 기록·통제.
3. **AI 가설 검증** — conjecture는 실험 전 주장으로 표기, 증거·프리프린트·반증 가능성 확인, 그랜트 자격·조건, 결과 소유·공개.

---

## 5. 확인 / 미확인

### 확인 (공식 원문 직접 조회, 2026-12-26 20:14~20:20 KST)
- **Google**: Antigravity Mobile 12-21 출시(블로그·문서). Android 14+·iOS/iPadOS 26+, 개인 계정·자격 있는 Gemini Team/Workspace(원격 기능 관리자 opt-in, 기본 꺼짐), Gemini Enterprise 미지원, EEA·영국·스위스 미제공, Remote Control 암호화 WebRTC·QR 페어링·생체인증 기본 ON, Remote Agents 클라우드 샌드박스, 터미널 승인·거부, 브라우저 서브에이전트 제어, 잠금화면 알림 가림, 업무 계정 호스트 버전 요건.
- **OpenAI**: Voyager 12-21 발표, 첫 모델 GPT-Ada, 초청 전용(Plus·Pro·Business 불포함), 파트너 5곳, RISC-V 90%·5.0배·GDPx 37.1 vs 15.6, 커널 $1억→$2,800만(SemiAnalysis 검증), JS 엔진 수치, Preparedness Framework 등급.
- **Anthropic**: Claude Conjectures 12-17 게시·12-18 수정, 후보 수만 건 → 수백 건, conjecture 정의, 자체 실험 4건 예비 증거·프리프린트, 그랜트 $120,000 + $100,000 크레딧·과제당 1건·마감 없음·1월 첫째 주 심사.

### 미확인 / 엇갈림
- Voyager 가격·공개 출시일·독립 재현 벤치마크 — **미공개**.
- Antigravity Mobile **iOS Workspace 지원**: 공식 문서는 지원, 출시 당일 보도(9to5Google·Android Headlines)는 "coming soon" — 불일치. Android Authority의 "iPhone Remote Agents는 AI Pro/Ultra 필요" 보도는 공식 문서(모든 개인 플랜)와 상충.
- Anthropic 카탈로그 가설의 진위 — 실험 전 주장이며 일부는 틀리거나 이미 알려진 것일 수 있음(발표문 명시).
- 파트너·벤더 제공 수치는 독립 재현 전이다.

---

## 6. 출처

**공식**
- Google Antigravity Blog — Introducing Google Antigravity on Android and iOS (2026-12-21): <https://antigravity.google/blog/antigravity-mobile/>
- Google Antigravity Docs — Antigravity Mobile overview: <https://antigravity.google/docs/mobile/overview/>
- Google Antigravity Docs — Remote Control: <https://antigravity.google/docs/remote-control/>
- Google Antigravity Docs — Mobile workflows and UI: <https://antigravity.google/docs/mobile/workflows/>
- Google Antigravity Docs — Get started with Antigravity Mobile: <https://antigravity.google/docs/mobile/getting-started/>
- OpenAI — Introducing OpenAI Voyager (2026-12-21): <https://openai.com/index/voyager/>
- OpenAI Help Center — Requesting access to Voyager for your organization: <https://help.openai.com/en/articles/20001760-requesting-access-to-voyager-for-your-organization>
- Anthropic — Introducing Claude Conjectures (2026-12-17, 12-18 수정): <https://www.anthropic.com/conjectures>

**독립 보도·확인**
- 9to5Google — Google releases Antigravity app on Android and iPhone (2026-12-21): <https://9to5google.com/2026/12/21/google-antigravity-android-iphone/>
- Android Authority — Google rolls out Antigravity mobile app for Android and iOS (2026-12-21): <https://www.androidauthority.com/google-antigravity-mobile-app-3748845/>
- Android Headlines — Google Launches Antigravity App on Android, iOS (2026-12-21): <https://www.androidheadlines.com/2026/12/google-antigravity-mobile-app-android-ios.html>
- Tom's Hardware — OpenAI Voyager debuts for AI-assisted chip design (2026-12-21): <https://www.tomshardware.com/tech-industry/artificial-intelligence/openai-voyager-debuts-for-ai-assisted-chip-design-and-the-next-generation-of-game-development-amd-and-epic-games-among-first-customers-using-new-gpt-ada-model>
- The Next Web — OpenAI opens its unreleased GPT-Ada model to select partners via Voyager (2026-12-21): <https://thenextweb.com/news/openai-voyager-gpt-ada-unreleased-model-partners-axios>
- The Verge — OpenAI's new 'Voyager' program will give businesses early access to its new AI models (2026-12-21): <https://www.theverge.com/ai-artificial-intelligence/1060112/openais-new-voyager-program-will-give-businesses-early-access-to-its-new-ai-models>
- BBC — Anthropic offers $100m in grants to test AI-generated biology (2026-12-18): <https://www.bbc.com/news/articles/cq8e00j065nro>
- Scientific American — Claude mined genetic data for possible discoveries (2026-12-17): <https://www.scientificamerican.com/article/claude-mined-genetic-data-for-possible-discoveries-anthropic-is-asking-scientists-to-help-test-them/>
- The Verge — Anthropic's AI Claude has made thousands of biological 'discoveries' it needs human scientists to check (2026-12-18): <https://www.theverge.com/ai-artificial-intelligence/1059029/anthropic-claude-conjectures-biology-hypotheses>
- WIRED — Anthropic Wants to Solve Biology. It Needs Scientists' Help (2026-12-17): <https://www.wired.com/story/anthropic-wants-to-solve-biology-it-needs-scientists-help/>
- SiliconANGLE — Anthropic launches Claude Conjectures biology catalog with up to $100M in grants (2026-12-17): <https://siliconangle.com/2026/12/17/anthropic-launches-claude-conjectures-biology-catalog-with-up-to-100m-in-grants/>
- Engadget — Anthropic Puts Up $100 Million For Scientists To Test Possible AI Biology Discoveries (2026-12-18): <https://www.engadget.com/2350237/anthropic-puts-up-100-million-for-scientists-to-test-possible-ai-biology-discoveries/>

**뉴스픽 파트너스**: 2026-12-26 `partners.newspic.kr/search/searchWord?word=AI` 1회 확인 → `login?ref=NO_LOGIN` 리다이렉트로 로그인이 필요해 재시도 없이 스킵(제휴 링크 없음).

---

## 7. 이 폴더의 파일

| 파일 | 설명 |
| --- | --- |
| `README.md` · `README_en.md` | 이 문서 (국문·영문) |
| `ai_agent_rollout_checklist.md` | 실무·보안·검증 체크리스트 (원격 승인 권한 · 초청형 모델 데이터 경계 · AI 가설 검증) |
| `slides/` | 카드뉴스 9장 (1080×1350) — `slide_01_cover.mp4`(6.5초 무음), `slide_03_three_ways.mp4`(12초 무음) 포함, `threads_cover.png` |
| `caption.txt` | 인스타그램 캡션 (499자, 해시태그 5개, `AIBIG3` CTA) |
| `threads.txt` | Threads 3타래 원고 + 라이브 링크 |
| `bgm.txt` | 인스타 앱 수동 BGM 2곡 추천 |

*2026-12-26 기준 정리. 패치·계약·플랜 조건은 바뀔 수 있으니 도입 전 공식 문서를 다시 확인하세요.*
