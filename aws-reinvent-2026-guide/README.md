# AWS re:Invent 2026 — 키노트 5개와 보안 트랙 실무 가이드

2026년 11월 30일 ~ 12월 4일, 라스베이거스. 15번째 행사이고 세션은 2,200개가 넘습니다(약 70%가 인터랙티브). 이 문서는 **한국 시간(KST) 기준 키노트 일정**과 **보안 트랙에서 실무자가 먼저 볼 세션**, 그리고 **행사 전에 사내에서 확인할 것**을 한 장으로 정리한 것입니다.

- 확인일: 2026-11-29
- 기준 문서: AWS 공식 키노트 페이지, AWS Security Blog의 re:Invent 2026 보안 가이드(2026-11-19), Amazon 공식 뉴스(2026-11-13 갱신)
- **주의**: AWS는 세션 날짜·장소가 바뀔 수 있다고 안내합니다. 아래 시각은 공지 기준이며, 실제 참석·시청 전에 이벤트 카탈로그에서 다시 확인하세요. 라이브 스트리밍 등록은 무료입니다.

## 1. 규모와 무료 시청

| 항목 | 내용 |
| --- | --- |
| 기간 | 2026-11-30(월) ~ 12-04(금), 미국 라스베이거스 (PST) |
| 규모 | 참가 예상 60,000명 이상, 세션 2,200개 이상(70% 인터랙티브), 15회째 |
| 무료 라이브 | 키노트 전편 + 50개 이상 세션 실시간 중계, 등록 무료 |
| 다시보기 | 키노트·breakout 세션 녹화와 발표 PDF가 행사 후 공개 |
| 런치 세션 | 키노트에서 발표된 서비스를 같은 주에 직접 만져보는 세션 90개 이상 |

## 2. 키노트 5개 — 한국시간(KST)

PST(UTC-8) 기준 공지 시각을 KST(UTC+9)로 환산했습니다. 새벽 시간대가 많으니 녹화 시청을 전제로 계획하는 편이 현실적입니다.

| KST | PST 원문 | 키노트 | 연사 | 주제 |
| --- | --- | --- | --- | --- |
| 12/1(화) 12:30 | 11/30(월) 19:30–20:45 | Developer Keynote | Marc Brooker, Eric Johnson, Martin Beeby, Neha Rungta | 아이디어에서 라이브 배포까지, AI가 쓴 코드를 신뢰하는 법 |
| 12/2(수) 01:30 | 12/1(화) 08:30–10:45 | CEO Keynote | Matt Garman, Peter DeSantis, **Sam Altman(OpenAI)**, Tony Xu(DoorDash), Barbara Karuth-Zelle(Allianz) | 에이전틱 시대의 AI 인프라(커스텀 실리콘·양자)와 에이전트 |
| 12/3(목) 01:30 | 12/2(수) 08:30–10:00 | Data & AI Keynote | Dr. Swami Sivasubramanian, Andy Warfield, Francessca Vasquez, Hannes Mühleisen 외 | 에이전트를 프로덕션으로 — DB·분석 재설계와 새 빌딩 블록 `context` |
| 12/3(목) 08:00 | 12/2(수) 15:00–16:00 | Partner Keynote | Dr. Ruba Borno, Matt Garman, Matt Yanchyshyn 외 | 파트너 투자처와 공동 판매(마켓플레이스) 전략 |
| 12/4(금) 01:30 | 12/3(목) 08:30–10:00 | Technical Innovations Keynote | Dr. Matt Wood, **Amy Herzog(CISO)**, Colm MacCárthaigh, Ron Diamant(Trainium) | 실리콘 → 스토리지 → 보안, 예측 불가능한 에이전트 트래픽 대응 |

- 공식 키노트 페이지: <https://aws.amazon.com/events/reinvent/sessions/keynotes/>
- 무료 라이브 등록/시청: <https://aws.amazon.com/events/reinvent/> (Livestream)

### 읽는 법

- **2025년이 "에이전트를 보여준 해"였다면 2026년은 "에이전트를 굴리는 해"**입니다. Data & AI 키노트 소개 문구가 `get agents into production`인 것이 이를 그대로 말합니다.
- CEO 키노트는 Matt Garman과 Peter DeSantis가 커스텀 실리콘·양자를, Technical Innovations는 Amy Herzog CISO와 Ron Diamant가 보안·Trainium을 맡습니다. 두 키노트가 "운영 조건"을 다룹니다.
- 새벽 키노트 3개(01:30)는 녹화로 보고, 실시간으로 보기 좋은 것은 12/1 12:30 개발자 키노트와 12/3 08:00 파트너 키노트입니다.

## 3. 보안 트랙 — 숫자로 보는 규모

AWS Security Blog(2026-11-19) 기준입니다.

| 항목 | 내용 |
| --- | --- |
| 보안 세션 | 거의 120개 (breakout·chalk talk·workshop·code talk·builders' session·lightning talk) |
| 목요일(12/3) | Wynn 한 건물에서 78개, 08:00–17:30. 대부분 300레벨 이상 |
| 목요일 구성 | 워크숍 12, 빌더스 세션 11, 칠크톡 22 — 대부분 실습·인터랙티브 |
| 일자별 세션 수 | 월 12, 화 16, 수 9, 목 78, 금 3 (반복 세션 제외) |
| 올해 5개 테마 | 에이전틱 기업 보안, 배포 속도에 맞춘 안전한 빌드, 단일 보안 운영 모델, 규제·디지털 주권, 보안 문화 |

### 목요일 메인 스테이지 (Bandol 1)

| 시각(PST) | 발표 | 연사 |
| --- | --- | --- |
| 11:00 | The Future of Security | Chet Kapoor, AWS VP of Security, Search, and Observability |
| 13:00 | **The Old Security Playbook Is Dead** | Amy Herzog, AWS Chief Information Security Officer |
| 15:00 | Operationalizing security for the future with best practices today | Eric Brandwine, VP/Distinguished Engineer, AWS Security |

Amy Herzog 세션의 핵심은 **"취약점이 생기고 악용되기까지의 창이 몇 년에서 몇 분으로 줄었다"**는 전제입니다. AWS가 자기 운영을 어떻게 바꿨는지, 그리고 고객이 바꿀 수 있는 것이 무엇인지를 다룹니다.

## 4. 실무자가 먼저 볼 세션

| 세션 | 시각(PST) | 형식 | 왜 |
| --- | --- | --- | --- |
| **SEC343** | 목 12:00 | Builders' session | MCP 툴 오염(tool poisoning) 공격을 직접 보고 방어를 함께 구성 |
| **SEC341** | 목 15:00 | Workshop | 프롬프트 → 모델 → 툴 실행까지 에이전트 방어를 겹겹이 쌓기 |
| **SEC349** | 목 08:30 | Workshop | 에이전트 플릿(fleet) 단위의 다층 통제 스택 구성 |
| **SEC342** | 목 11:30 | Breakout | AWS Office of the CISO가 Project Glasswing에서 배운 것 |
| **SEC425** | 수 09:00 | Breakout | 자동 추론(automated reasoning)·뉴로심볼릭 AI로 보안 속성을 증명 |
| **SEC362** | 목 08:00 | Workshop | AI 에이전트의 인증·인가·감사 직접 구현 |
| **SEC419** | 목 11:30 | Chalk talk | Bedrock AgentCore Identity 기반 에이전트 OAuth 위임 패턴 |
| **SEC328** | 화 11:30 | Chalk talk | 조직 전체에 AI 가드레일을 속도 저하 없이 적용 |
| **SEC316** | 목 16:00 | Builders' session | 양자내성암호(PQC) 마이그레이션 실전 |
| **SEC303** | 수 10:00 | Breakout | 에이전트 워크로드를 위한 네트워크 보안 기능 |
| **SEC313** | 목 14:30 | Builders' session | AWS Network Firewall 프록시로 이그레스 통제 |
| **SEC427 / SEC384** | 월 12:00 / 목 14:30 | Code talk / Breakout | 에이전트 개발 워크플로 위협 모델링과 AWS Continuum의 취약점 발견·수정 |

세션 코드는 이벤트 카탈로그에서 `SEC343`처럼 검색하면 예약 화면으로 바로 갑니다. 인기 세션은 좌석이 빠듯하니 즐겨찾기와 좌석 예약을 먼저 해 두세요. 라이트닝 토크는 현장 워크업만 가능합니다.

## 5. 행사 전에 사내에서 확인할 것

키노트를 보고 나서 "그래서 우리는?"이 남지 않으려면, 발표를 우리 환경에 대입할 기준이 먼저 있어야 합니다.

1. **MCP 서버·툴 인벤토리** — 어떤 에이전트가 어떤 MCP 서버에 붙어 있고, 각 툴에 어떤 권한(읽기/쓰기/배포)이 위임됐는지 목록이 있는가. SEC343의 공격면은 "툴 설명"이라는 신뢰 경계에서 시작합니다.
2. **에이전트 신원** — 에이전트가 사람 계정을 빌려 쓰고 있지 않은가. 위임 범위·만료·감사 로그가 남는가(SEC362·SEC419).
3. **가드레일 위치** — 프롬프트·모델 응답·툴 실행 중 어디서 무엇을 막는지 정해져 있는가(SEC341·SEC349·SEC328).
4. **AI가 쓴 코드의 경계** — 리뷰·커밋 서명·배포 권한이 여전히 사람 기준으로 남아 있는가(개발자 키노트의 "trust the code AI writes").
5. **비용·용량** — 에이전트 트래픽은 예측이 어렵습니다. Technical Innovations가 다루는 실리콘·스토리지 방향을 우리 워크로드 비용 구조와 비교해 두면 좋습니다.

## 6. 출처

- AWS re:Invent 2026 공식: <https://aws.amazon.com/events/reinvent/>
- 키노트 라인업·연사: <https://aws.amazon.com/events/reinvent/sessions/keynotes/>
- 보안·아이덴티티·거버넌스 가이드(2026-11-19): <https://aws.amazon.com/blogs/security/your-aws-security-identity-and-governance-guide-to-reinvent-2026/>
- 규모·참가 예상(2026-11-13 갱신): <https://www.aboutamazon.com/news/aws/what-is-aws-reinvent>
- 현장 준비 안내: <https://aws.amazon.com/events/reinvent/know-before-you-go/>

> 이 문서는 공개된 공식 안내를 정리한 참고 자료입니다. 세션 일정·연사는 변경될 수 있고, 참석·예약은 AWS 이벤트 포털 기준입니다.
