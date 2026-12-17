# 2026 랜섬웨어 트렌드 — AI 에이전트 · 57초 · 이중 갈취 (2026-12-17)

[한국어](README.md) | [English](README_en.md)

2026년 랜섬웨어는 파일을 잠그고 몸값을 받는 도구가 아니라, **AI 코딩 에이전트가 침투 스크립트를 쓰고 자료를 훔쳐 협박하며 유출·결제까지 자동화하는 사업**으로 바뀌었습니다. 이 문서는 2026-12-17 기준 공개 자료로 ① 왜 지금 공격이 랜섬웨어로 모이는지 ② 침투에서 암호화까지 걸리는 시간이 어디까지 줄었는지 ③ 국내 12월 사고가 어떤 경로로 뚫렸는지 ④ 실무 방어 4축을 정리하고, 읽기 전용 점검 스크립트 `check_ransomware_readiness.sh` 를 함께 제공합니다.

인스타그램 카드뉴스 79편의 상세 정리본입니다. 댓글에 `RANSOM26` 을 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 2026-11 글로벌 주장 건수 | **1,123건** — 전년 동월 대비 **+54%**, 역대 최대 · 88개 조직 (Check Point Research) |
| 성장 곡선 | 9월 824 → 10월 1,063 → 11월 1,123건 (두 달 +36.3%) |
| AI 조직 `n0n` | 9월 등장 → 두 달 만에 11월 점유율 **10.5%** 1위 · 150+ LLM에 걸친 코딩 에이전트 프레임워크 |
| `n0n` 비용·요구액 | AI API 사용료 **7,216달러** · 93개 기업에 몸값 **2억 8,370만 달러**(약 4,000억 원) 요구 |
| 최근 1년 유출 사이트 게시 | **9,471건** (+43.8%) · 제조·산업 **1,396건** 4년 연속 1위 (AhnLab, 2025-10~2026-09) |
| 속도 | **NemesIIS**(`CVE-2026-142748`) 연결 → **57초** 만에 Weaxor 첫 감지(232개 파일) → 11초 뒤 441개 |
| 확산 | 첫 악용 12-09 08:44 UTC → **+4시간 25분** ARTEX 스타일 배포, 66개 조직 (Bitdefender) |
| 국내 | KISA 상반기 신고 **145건** (+76.8%) · 포티넷 한국 표적 조직 **11→24개** · 12월 LG에너지솔루션·병·의원 136곳·제주도시가스·본그룹·인천공항보안 |
| 2027 키워드 | **AGENT** — Autonomous Attack · Granted Access · Extortion Evolution · Neutralized Defenses · Trust Exploitation |
| 점검 | `check_ransomware_readiness.sh` (읽기 전용, `--self-test` 28/28) |

## 왜 지금 해킹이 랜섬웨어로 모이나

예전에는 취약점 스캔, 초기 침투, 권한 상승, 암호화 도구 제작을 사람이 단계별로 했습니다. 2026년에는 그중 **문서 작성·도구 제작·디버깅·협박 문구**를 AI 코딩 에이전트가 맡습니다. 사람이 목표와 지휘만 잡으면, 한 번 뚫은 뒤에는 돈을 받는 단계까지 자동화됩니다.

1. **문턱이 사라졌습니다.** `n0n` 은 오픈코드(opencode) AI 코딩 에이전트에 7개 사업자 154개 모델 항목을 연동하고, 파이썬 589·셸 207·파워셸 28 등 **829개 스크립트와 C++ 암호화기**를 만들었습니다. 10월 22일까지 AI API 사용료는 7,216달러(약 956만 원)였습니다(SOCRadar·보안뉴스). 초기 침투는 취약점 악용보다 **취약하거나 탈취한 자격증명**(FortiGate VPN 대입, 약한 RDP 비밀번호, 노출된 클라우드 키)이 주였습니다.
2. **돈이 되는 구조가 남았습니다.** `n0n` 은 10월 19일 기준 유출 사이트에 93개 기업을 등재하고 총 **2억 8,370만 달러**를 요구했습니다. 유출 사이트 게시물에는 4일 카운트다운을 붙여 자동 공개하고, 피해 기업별 비트코인 지갑을 자동 생성하는 RaaS형 백엔드를 썼습니다.
3. **속도가 사람을 넘었습니다.** 패치 다음 날 대량 악용이 시작되고, 첫 요청에서 암호화까지 57초가 걸립니다. Bitdefender는 첫 악용 4시간 25분 뒤 ARTEX 스타일 배포(안티바이러스 무력화 + v8agent 원격접속 도구)가 66개 조직에 도달한 것을 기록했습니다. Symantec은 7시간 반 동안 500자 이상 스크립트 100개 이상을 오타 없이 제출한 세션, 9분에 480개 명령을 중앙값 1초 간격으로 실행한 세션(대만, CyberStrikeAI)을 공개했습니다.

> SOCRadar는 `n0n` 이 완전 자율 공격 시스템이 아니라 **사람이 지휘하고 AI가 도구 개발·자동화를 돕는 형태**라고 평가했습니다. AhnLab도 2026년까지는 사람이 최종 실행을 결정하는 형태가 일반적이라고 밝혔습니다. "AI가 스스로 해킹한다"는 과장보다, **사람 한 명이 할 수 있는 작업량과 속도가 몇 배로 늘었다**는 쪽이 문서에 담긴 사실에 가깝습니다.

## 1. 숫자로 보는 2026년

### Check Point Research — 2026년 11월 위협 동향 (2026-12-08)

- 2026년 11월 랜섬웨어 조직이 공개한 피해 주장은 **1,123건**으로, 2025년 11월보다 **54% 증가**했고 단월 기준 역대 최대입니다. 활동 조직은 88개입니다.
- 9월 824건 → 10월 1,063건 → 11월 1,123건으로 두 달 사이 36.3% 늘었습니다.
- 산업별 비중: **비즈니스 서비스 27.3%**, 소비재·서비스 14.0%, 산업 제조 12.5%, 의료 8.8%, 금융 7.1% 순입니다. 비즈니스 서비스는 여러 고객의 데이터·시스템 접근 권한을 함께 갖는 경우가 많아 한 곳이 뚫리면 피해가 고객사로 번집니다.
- 지역별로는 북미 54%, 유럽 20%, APAC 17%입니다.
- **`n0n` 이 10.5%로 1위**에 올랐습니다. 9월 처음 관측되고 두 달 만이며, 2위 The Gentlemen(10.4%)과 차이가 0.1%p입니다. INC Ransom이 3위, Qilin은 7.3%로 4위로 밀렸습니다.
- `n0n` 은 150개 넘는 LLM에 걸쳐 설정한 코딩 에이전트 프레임워크를 운용했고, 관측된 초기 접근은 취약점 악용보다 **취약하거나 탈취한 자격증명**이었습니다.
- 이 수치는 이중 갈취 조직의 공개 유출 사이트("shame site")를 기반으로 하므로 편향이 있고, 실제 침해 건수와 같지 않습니다. 뒤에 나오는 AhnLab·SOCRadar 수치도 집계 기준이 서로 다릅니다.

### AhnLab — 「2026년 사이버 위협 동향 및 2027년 전망 보고서」 (2026-12-08)

- 2025년 10월~2026년 9월 전 세계 랜섬웨어 조직의 유출 사이트(DLS) 게시 건수는 **9,471건**으로 전년 대비 **43.8% 증가**했습니다.
- 산업별로는 **제조·산업 1,396건**이 가장 많았고, 제조업은 **4년 연속 1위**입니다. 유출 사이트에서 정보가 게시된 피해 조직 수는 96곳에서 139곳으로 44.8% 늘었습니다(이데일리 그래픽).
- 2026년 11월까지 공개된 CVE 수는 전년 대비 **2.2배**로 늘었습니다.
- 2027년 키워드는 **AGENT**입니다. Autonomous Attack(자율형 공격), Granted Access(위임된 권한 악용), Extortion Evolution(갈취·협박의 진화), Neutralized Defenses(보안 무력화), Trust Exploitation(신뢰 관계 악용)의 머리글자입니다.
- 안랩은 랜섬웨어가 파일 암호화보다 **데이터 탈취와 공개 협박**에 무게를 싣고 있으며, 침투·탈취·협박·협상을 여러 조직이 나눠 맡는 분업화가 커진다고 봤습니다. 아르텍스(ARTEX) 인프라는 2026년 10월 중순 기준 전 세계 900개 이상 IP에서 운영된 것으로 파악됐습니다.

### SOCRadar — 「Agentic Ransomware Report 2026」 (보안뉴스 2026-12-01 · SOCRadar 10-28 공개)

- `n0n` 의 노출된 스테이징 서버(1,719개 파일)에서 **829개 공격 스크립트**(파이썬 589·셸 207·파워셸 28), C++ 암호화기 소스 5개, AI 코딩 에이전트 `opencode` 환경이 확인됐습니다. 7개 사업자 **154개 모델 항목**이 등록돼 있었습니다.
- 모델 API 사용료는 10월 22일 기준 **7,216달러 이상**(약 956만 원)이고, 대부분 안전 정렬이 제거된 모델에 썼습니다.
- 10월 19일 기준 유출 사이트에 **93개 기업**이 등재되고 총 **2억 8,370만 달러**(약 4,000억 원)의 몸값이 요구됐습니다. 이는 공격자 주장 금액의 합계로 실제 지급액이 아닙니다.
- 노출 서버 자료에서 확인된 실제 침해 정황은 **14개국 23개 조직**입니다. 초기 접근은 약 305대의 FortiGate SSL-VPN을 겨냥한 자격증명 대입, RDP·WinRM, 노출된 클라우드 키, 탈취 관리자 계정 등이었습니다.
- SOCRadar가 정리한 AI 에이전트의 실수: 암호화 도구 오작동, 여러 피해 조직에 같은 키 재사용, 엉뚱한 기업에 협박 요구서 발송, **공격자 서버에 AI 세션 로그가 노출돼 작전 전체가 탄로**. 방어자에게는 추적 단서입니다.

### Symantec — 「Machine Speed: AI-Assisted Attacks in the Wild」 (2026-12-15)

- 미국의 한 웹 서비스 업체는 IIS 서버의 비밀번호 보호 웹셸로 침투한 뒤 10일 뒤 WallStreet 랜섬웨어를 배포했습니다. 첫 1시간은 수작업처럼 보였지만, 이어진 약 7시간 반 동안 **500자 이상의 서로 다른 스크립트 100개 이상**을 제출했고 수백 개 명령에 **오타가 하나도 없었습니다**. AI 도움을 받았다고 높은 확신으로 평가합니다.
- 대만의 한 기관에서는 웹셸로 **약 9분 동안 480개 명령**을, 중앙값 간격 1초로 실행했습니다. 오픈소스 AI 프레임워크 CyberStrikeAI 흔적이 있었습니다.
- 남아시아 IT 서비스 기업에서는 20초 동안 정찰 명령 19개를 실행했습니다.
- Symantec이 운영하는 AI 허니팟에는 2026년 5~9월 **134개국 32,000여 IP에서 127,000건 이상**의 연결이 들어왔습니다.

## 2. 57초 킬체인 — NemesIIS에서 Weaxor까지

### 취약점

| 항목 | 내용 |
| --- | --- |
| 이름·ID | **NemesIIS** · **CVE-2026-142748** (2026-12-08 .NET Framework 보안 업데이트) |
| 종류 | ASP.NET 런타임 컴파일 파이프라인 코드 주입 → 인증 전 원격 코드 실행 (CVSS 3.1 **9.8**, Critical) |
| 영향 | .NET Framework **3.5, 4.6.2~4.8.1** (Windows 10·11, Windows Server 2016~2025). classic ASP.NET(System.Web)을 IIS에서 서비스하는 서버. **ASP.NET Core·.NET 5+는 미영향** |
| 표면 | 사용자 정의 앱이 없어도, IIS에서 ASP.NET만 켜져 있으면 노출됩니다. Exchange Server·SharePoint Server·서드파티 ASP.NET 앱도 같은 스택입니다 |
| 상태 | 12-08 패치 → 12-09 **CISA KEV 등재** → 12-11 Microsoft Security Blog가 대량 악용 확인, 12-15 갱신에서 **자기 전파 웜**이 NemesIIS를 악용해 인터넷 노출 IIS 서버를 스캔·전파하는 것을 관측 |
| 패치 | 해당 .NET Framework 업데이트 설치 후 **서버 재부팅 필요**(IIS 재시작·앱 풀 재활용만으로는 부족). 같은 날 별건 IIS 취약점 `CVE-2026-105519`는 12-10 OOB 업데이트로 별도 패치 |

> 명칭 주의: 2026년 12월 초 별도로 공지된 IIS 취약점 `CVE-2026-105519`(NemesIIS로도 불렸던 건)와 `CVE-2026-142748`은 **다른 취약점**입니다. Microsoft는 두 CVE의 업데이트가 각각 필요하다고 안내합니다. 이 문서의 "NemesIIS"는 ThreatDown·Bitdefender·Microsoft가 `CVE-2026-142748`에 붙인 이름입니다.

### ThreatDown EDR가 잡은 57초 (2026-12-10 사례)

| 시각 (UTC) | 사건 |
| --- | --- |
| 08:38:00 | 외부 IP `103.96.1.40` → IIS 워커 `w3wp.exe`로 TCP 연결 |
| 08:38:00~ | `w3wp.exe` 가 VB 컴파일러 `vbc.exe`·`cvtres.exe` 를 SYSTEM으로 실행, 임시 ASP.NET 폴더에 DLL 생성. 요청 헤더 `X-P` 로 Base64 .NET 로더를 메모리 실행 — 디스크에 전통적인 웹셸을 남기지 않음 |
| 08:38:57 **(+57초)** | Weaxor 랜섬웨어 첫 감지. **232개 파일**이 `.ROX` 확장자로 암호화 |
| 08:39:08 **(+11초)** | **441개 파일** 암호화. 같은 시간 Windows 이벤트 로그 삭제 시도 |
| 이후 | `C:\Windows\System32\svchost.<무작위 5자>.exe` 를 만들어 SYSTEM으로 실행 |

출처: ThreatDown, 「From NemesIIS exploit to Weaxor ransomware in 57 seconds」(2026-12-14) · CSO Online(2026-12-15). ThreatDown은 이 사건에서 EDR가 암호화가 더 퍼지기 전에 탐지·차단했다고 밝혔습니다. 57초는 **이 한 사건의 원격측정 값**으로, 모든 공격의 일반 시단이 아닙니다.

### 같은 날의 확산 — Bitdefender (2026-12-10)

- 2026-12-09 08:44 UTC 첫 악용 → **+3시간 16분** 첫 수동 활동(쓰기 가능한 디렉터리 탐색) → **+4시간 25분** 첫 **ARTEX 스타일 배포**(안티바이러스 무력화 키트 + `v8agent` 원격접속 도구). 자료 마감까지 **66개 조직**에 도달했습니다.
- 12-10 07:38 UTC까지 62개국 **655개 조직**을 분석해 96곳 High·4곳 Medium을 "에이전트 의심"으로 분류했습니다. 공격자 한 명이 한 서버에서 단일 스크립트로 AV killer + v8agent 설치, 지속성 항목 6개, C2 연결까지 **87초**에 끝낸 사례도 있습니다.
- 단, Bitdefender는 대부분의 High 판정이 스크립트 안의 ARTEX 상태 표식 같은 프레임워크 흔적에 근거하고 공개된 ARTEX 지표는 이 서버들에서 그대로 관측되지 않았으며, **사람 운영자와의 속도 비교 기준(휴먼 베이스라인)은 측정하지 않았다**고 밝혔습니다.
- Symantec은 "웹셸을 부른 워커 프로세스(`w3wp.exe`)가 컴파일러·명령 인터프리터를 자식으로 만드는 체인"이 서명 없이도 탐지 가능한 행위 신호라고 정리했습니다. Microsoft도 `w3wp.exe → vbc.exe`, `App_Web_*.dll` 로드를 침해 흔적으로 제시합니다. 패치 후에는 **ASP.NET machine key 회전**이 필요합니다 — 탈취된 키는 교체 전까지 계속 유효합니다.

## 3. 국내 현황 — 상반기 신고 145건, 12월은 위탁·외주 경로

### 통계

- **KISA 상반기 랜섬웨어 피해 신고 145건**으로 전년 동기(82건)보다 **76.8% 증가**했습니다. 같은 기간 전체 사이버 침해 신고 증가율(19.5%)의 약 4배입니다. DDoS 신고는 56.7% 늘었고 서버 해킹 신고는 8.3% 줄어 대비됩니다(연합뉴스·디지털타임스 2026-12-08).
- 랜섬웨어닷라이브 기준 2026년 12월 5일까지 국내 기업·기관이 유출 사이트에 공개된 사례는 **93건**으로 작년 연간(45건)의 두 배를 넘었습니다. 산업별로는 제조업 27건(29%)이 가장 많고 기술 19건, 운송 12건, 의료 8건 순입니다.
- S2W 분석: 상반기 전 세계 유출 공개 기업 5,984곳(+35.1%), 한국 대상은 36건으로 약 3.3배 늘었습니다.
- **Fortinet**: 한국을 겨냥한 랜섬웨어 조직이 작년 11개에서 올해 24개로 두 배 이상 늘었습니다. 유출 사이트에 공개된 국내 피해 기관도 18곳 → 1~10월 43곳(2.4배)입니다. 국내 최다 활동은 Qilin, 10월에는 `n0n` 이 국내 해운·항만·물류 12곳을 지목했습니다(연합뉴스 2026-11-24, 보안뉴스).

### 2026년 12월 국내 사례 — 대부분 유지보수·위탁 경로에서 시작

| 날짜 | 대상 | 확인된 내용 |
| --- | --- | --- |
| 12-06 | **LG에너지솔루션** | 랜섬웨어로 추정되는 공격을 확인해 6개국 **15개 생산시설 가동 중단**, 12-08 13곳 재개. 증권가 추산 4분기 하루 평균 매출 약 1,000억 원 — 사흘 중단 단순 계산으로 3,000억 원 손실 추정(회사 공식 손실액 아님). 공격 주체·유출 여부는 미확인 |
| 12-08 | **병·의원 136곳 · NightSpire** | 경찰청·KISA·한국사회보장정보원: EMR·PACS·OCS 유지보수 업체 내부망을 먼저 침투해 원격제어 프로그램을 설치하고, 고객사인 병·의원 접근 권한을 확보해 유포. 5개 병원의 **627만여 개 암호화 파일 복구**, **136개소** 추가 침입 확인(공격 준비 단계 차단). 내부 자료를 먼저 탈취해 **매출액의 10%** 를 비트코인으로 요구하는 이중 갈취. 복호화 도구 지원 중 |
| 12-10 | **제주도시가스** | 22시경 외부 인프라를 통해 운영하던 정보시스템에 외부인 불법 접근. 성명·생년월일·성별·연락처·주소·이메일·고객번호, 자동이체 고객의 은행명·계좌번호·예금주까지 유출 가능 항목. 실제 유출 여부·규모는 미확인, 개인정보위·KISA 신고 |
| 12-12 | **본그룹(본죽·본도시락)** | 23:01 서버 랜섬웨어 감염 → 23:25(24분 뒤) 서버 관제업체 통보로 인지해 접속 차단. 일부 매장 키오스크·POS와 본오더 주문·결제 장애. 고객 성명·생년월일·아이디·휴대전화·이메일·주소, 임직원 암호화 주민등록번호 유출 가능성(정밀 조사 중) |
| 12-10 | **인천공항보안(인천공항공사 자회사)** | 22:00 더존비즈온 클라우드 위탁 ERP의 AP 서버 1대 랜섬웨어 감염. ERP DB는 감염되지 않았고 개인정보 유출은 확인되지 않았다는 회사 입장이나, AP 서버가 DB와 연동돼 있어 전·현직 임직원 이름·주민등록번호·연락처·급여 정보 유출 가능성을 선제 안내. 공항 운영·여객 피해는 없다고 밝힘. 앞서 11-20 인천공항시설관리 백업 서버 침해로 암호화된 일부 데이터 반출 정황 |

> 경찰청 「NightSpire 랜섬웨어 위협정보 및 권고사항」(2026-12-09, TLP:CLEAR)의 침투 흐름: 외부 노출 DB 취약점(SQL 인젝션·인증 우회 등) 또는 보안장비 취약점(FortiOS `CVE-2024-55591`) → AnyDesk 설치·지속성 → Mimikatz로 LSASS 메모리에서 관리자 계정 탈취 → Advanced IP Scanner·RDP·PsExec로 횡이동 → DB 서비스 종료 후 conhost.exe 등을 이용해 암호화 → WinSCP·MEGACmd로 유출. 권고: 의료정보시스템 망분리, 원격제어 접근관리·MFA, 오프사이트·오프라인 백업, 취약점 패치. 공개 IoC는 `158.173.89.26`·`158.173.89.17` 등.

## 4. 실무 방어 4축

### ① 엣지·웹서버 패치 — 며칠이 아니라 시간 단위로

- NemesIIS는 12-08 패치, 12-09 KEV 등재, 다음 날부터 대량 악용·웜까지 나왔습니다. 인터넷에 닿는 IIS·ASP.NET 서버는 패치를 대기하지 말고 **격리 → 패치 → 재부팅 → 검증**을 시간 단위로 실행합니다.
- 패치는 서버 **재부팅**까지 마쳐야 합니다. IIS 재시작만으로는 임시 컴파일 파일이 갱신되지 않습니다. .NET Framework 3.5·4.x 버전과 패치 설치 여부를 함께 확인하고, **ASP.NET Core·.NET 5+는 미영향**입니다.
- 패치 뒤에도 `w3wp.exe → vbc.exe/csc.exe`, `App_Web_*.dll` 생성, worker의 의심 자식 프로세스가 있는지 확인합니다. 침해가 의심되면 web shell·지속성 제거 후 **ASP.NET machine key와 web.config 연결 문자열·비밀값을 교체**합니다.
- 같은 취약점 시리즈(Exchange·SharePoint 등 같은 .NET Framework 스택 위 앱)도 함께 봅니다.

### ② 위탁·외주 계정 통제

- NightSpire는 병·의원이 아니라 **EMR·PACS·OCS 유지보수 업체**를 먼저 뚫었고, 인천공항보안은 **위탁 ERP**, 제주도시가스는 **위탁 운영 정보시스템**에서 시작됐습니다.
- 유지보수 업체가 보유한 원격 접속 정보·계정을 목록화하고, 계정을 업무·업체별로 분리합니다. 외부 접속은 **MFA + 접속 가능 시스템·계정 제한 + 한시 개방(승인 후 자동 만료)**으로 좁히고, 끝나면 회수합니다.
- 원격관리 프로그램(AnyDesk 등)의 불필요한 설치를 제한하고, PC·설정 파일에 접속 정보를 저장하지 않습니다. 퇴직자·협력사 종료 계정도 정기 회수합니다.
- 공급망 사고 통보를 받으면 같은 provider를 쓰는 자회사·계열사를 함께 확인합니다(인천공항 자회사 2곳이 같은 더존비즈온 서비스를 사용).

### ③ 운영망과 분리된 불변(Immutable) 백업·복구 훈련

- 오프사이트·오프라인 사본을 두고, 저장소는 **Object Lock/WORM·불변 정책**으로 보호합니다. 백업 계정은 운영망 도메인·자격증명과 분리합니다.
- 백업 서버도 표적입니다 — 인천공항시설관리는 **백업 서버**에서 암호화된 일부 데이터 반출 정황이 있었습니다.
- 복구 절차를 **실제로 한 번 훈련**해 RTO·RPO를 확인합니다. 백업이 녹색 불이어도 복구가 안 되면 소용없습니다.

### ④ 암호화 전에 탐지

- NightSpire는 암호화 전에 **AnyDesk·Mimikatz·Advanced IP Scanner·PsExec·WinSCP·MEGACmd** 를 썼고, `n0n` 은 대량 유출 후 4일 카운트다운을 걸었습니다. 암호화가 시작되면 늦습니다.
- 볼 신호: 비정상 대량 조회, 압축 파일 생성(zip·rar·7z), 대량 외부 전송(WinSCP·MEGACmd·클라우드 동기화), IIS worker가 만든 컴파일러·인터프리터 자식 프로세스, Windows 이벤트 로그 삭제 시도.
- **AI 세션 로그**도 남깁니다. `n0n` 은 공격자 서버에 남은 AI 세션 로그로 작전이 드러난 사례가 있습니다. 공격자가 남긴 흔적(재시도, 실패한 암호화, 잘못 보낸 협박 메일)을 추적 단서로 씁니다.
- EDR의 행위 기반 차단(프로세스 계보)을 켭니다. 패치 전 Windows 이벤트 로그·메모리·네트워크 로그를 보존해야 협박·유출 단계를 복원할 수 있습니다.

## 5. 점검 스크립트 — `check_ransomware_readiness.sh`

읽기 전용입니다. 패키지 설치·서비스 중지·재시작·방화벽 변경·파일 쓰기를 하지 않습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/79_ransomware_trend_agentic_dec2026/check_ransomware_readiness.sh
bash check_ransomware_readiness.sh --self-test      # 판정 규칙 28/28
bash check_ransomware_readiness.sh                   # 이 호스트 점검 (--json, --root, --ss-file, --ps-file, --ssh-config)
```

| 옵션 | 설명 |
| --- | --- |
| `--self-test` | 좋은/나쁜 픽스처로 판정 규칙 28건 검증 |
| `--json` | 결과를 JSON으로 출력 |
| `--root DIR` | 다른 루트(fixture)를 기준으로 점검 |
| `--ss-file PATH` / `--ps-file PATH` | `ss -lnt`, `ps -eo user,args` 출력을 파일로 넣어 오프라인 점검 |
| `--ssh-config PATH` | `sshd_config` 경로 지정 |
| 종료 코드 | `0` 점검 완료(경고 유무와 무관), `2` 사용법 오류 |

확인 항목:

1. 자동 보안 업데이트(unattended-upgrades / dnf-automatic)
2. SSH `PermitRootLogin` · `PasswordAuthentication` · PAM MFA
3. NOPASSWD sudo 항목
4. RDP(3389)·SMB(445)·WinRM(5985/5986)·Docker API(2375)·Telnet(23) 의 모든 인터페이스 대기 여부 (SSH 22는 참고 표시)
5. 원격지원 도구(AnyDesk·TeamViewer·RustDesk·ToDesk·ScreenConnect)
6. 백업 설정·타이머, 오프사이트·불변(Object Lock/WORM) 키워드
7. EDR/AV 프로세스(falcon-sensor·SentinelOne·mdatp·osqueryd·Wazuh·clamd 등)
8. auditd execve 감사 규칙
9. 참고: 웹서버·프록시 프로세스(NemesIIS 패치·자식 프로세스 점검 안내)

검증: `bash -n` 통과, `--self-test` **28/28**, 좋은 픽스처(경고 0)와 나쁜 픽스처(경고 11·참고 2) 모두 확인했습니다. 이 컨테이너에서 실행하면 자동 업데이트·EDR·auditd 경고가 뜨는데, 컨테이너 환경이라 예상된 결과입니다. 실제 운영 서버에서 실행해야 의미가 있습니다.

## 확인하지 못한 것

- **1,123건·9,471건·93건** 은 유출 사이트 공개 주장과 집계 기관의 산정 기준에 따른 수치로, 실제 침해·피해 기업 수와 같지 않습니다.
- `n0n` 의 자율성 수준: SOCRadar는 사람이 지휘하고 AI가 도구 개발·자동화를 돕는 형태로 봤습니다. "완전 자율 공격"은 확인되지 않았습니다.
- LG에너지솔루션 공격 주체·유출 여부·정확한 피해액, 본그룹·인천공항보안의 실제 유출 규모·유출 항목·공격 조직, 제주도시가스의 실제 유출 여부·규모는 미확인입니다.
- 병·의원 136곳은 "해커가 침입해 공격을 준비 중인 것을 확인한 곳"이고, 복구된 5곳과 별개 집계입니다.
- KISA 하반기 랜섬웨어 신고 수치는 이 문서 작성 시점에 공개되지 않았습니다.
- Bitdefender의 "ARTEX 스타일"은 공개된 ARTEX 지표와 완전히 일치하는 것이 아니며, Symantec의 AI 작성 판단은 행위 정황에 근거한 평가입니다.

## 출처

- Check Point Research, 「November 2026 Cyber Threat Landscape: Record Ransomware, Rising GenAI Risk and n0n Taking the Top Spot」 (2026-12-08): https://blog.checkpoint.com/security/november-2026-cyber-threat-landscape-record-ransomware-rising-genai-risk-and-n0n-taking-the-top-spot/
- 뉴스1, 「랜섬웨어 공격 역대 최대…AI 에이전트 시대 보안 허점도 커진다」 (2026-12-15): https://www.news1.kr/it-science/security-hacking/6387572
- 이데일리, 「공장 멈춘 AI發 해킹…"랜섬웨어 급증 43.8%↑"」 (2026-12-08): https://www.edaily.co.kr/News/Read?newsId=03630966645676552
- 연합뉴스, 「'AI가 해킹하고 해킹당한다'…내년 사이버 위협 대전환」 (2026-12-08): https://www.yna.co.kr/view/AKR20261208091300017
- AhnLab, 「2026년 위협 동향 & 2027년 전망 보고서」: https://www.ahnlab.com/ko/contents/content-center/36434
- AhnLab, 「국내 병·의원에 침투한 나이트스파이어, 그들은 누구인가」 (2026-12-09): https://www.ahnlab.com/ko/contents/content-center/36435
- 연합뉴스, 「한국 겨냥한 랜섬웨어 급증…피해 공개 10건 중 3건은 제조업」 (2026-12-08): https://www.yna.co.kr/view/AKR20261208071800017
- 디지털타임스, 「[기획] 랜섬웨어 피해 77% 급증… K-제조업, 해킹 놀이터 됐다」 (2026-12-08): https://www.dt.co.kr/article/12099618
- 연합뉴스, 「韓 노린 랜섬웨어 조직 1년새 2배 이상↑…"매력적인 표적"」 (2026-11-24): https://www.yna.co.kr/view/AKR20261124138700017
- 보안뉴스, 「포티넷 "10개월 만에 피해 규모 이미 작년 2.4배… 랜섬웨어 먹잇감 된 한국 기업"」 (2026-11-24): https://www.boannews.com/news/articleView.html?idxno=147499
- SOCRadar, 「Agentic Ransomware Report 2026」: https://socradar.io/resources/report/agentic-ransomware-report-2026.html
- SOCRadar, 「Dark Web Profile: n0n Ransomware」 (2026-11-12, 2026-11-17 갱신): https://socradar.io/blog/dark-web-profile-n0n-ransomware/
- 보안뉴스, 「협박까지 자동화... '2026년 AI 랜섬웨어' 근황은?」 (2026-12-01): https://www.boannews.com/news/articleView.html?idxno=147648
- 보안뉴스, 「한국 기업 최다 타격 랜섬웨어 '논', 공격 위한 AI에만 월 1000만원 썼다」 (2026-10-31): https://www.boannews.com/news/articleView.html?idxno=146900
- 데일리시큐, 「AI 활용 신종 랜섬웨어 조직 'n0n', 14개국 23개 조직 공격 정황…몸값 요구액 4천억원 육박」 (2026-10-28): https://www.dailysecu.com/news/articleView.html?idxno=209146
- ThreatDown, 「From NemesIIS exploit to Weaxor ransomware in 57 seconds」 (2026-12-14): https://www.threatdown.com/blog/from-nemesiis-exploit-to-weaxor-ransomware-in-57-seconds/
- CSO Online, 「Hackers turn NemesIIS exploit into ransomware attack in 57 seconds」 (2026-12-15): https://www.csoonline.com/article/4261231/hackers-turn-nemesiis-exploit-into-ransomware-attack-in-57-seconds.html
- Bitdefender, 「NemesIIS: AI Agents Joined the Edge Exploitation Playbook in Four Hours」 (2026-12-10): https://www.bitdefender.com/en-us/blog/businessinsights/nemesiis-ai-agents-join-edge-exploitation-playbook-in-four-hours
- The Hacker News, 「NemesIIS Hackers Use ARTEX AI to Hunt for ASP.NET Keys That Could Preserve Post-Patch Access」 (2026-12-12): https://thehackernews.com/2026/12/nemesiis-hackers-use-artex-ai-to-hunt.html
- Symantec (SECURITY.COM), 「Machine Speed: AI-Assisted Attacks in the Wild」 (2026-12-15): https://www.security.com/blog-post/ai-assisted-attacks-machine-speed
- Microsoft Security Blog, 「Critical ASP.NET and IIS vulnerabilities: Exploitation, mitigation, and Microsoft guidance」 (2026-12-11, 12-15 갱신): https://www.microsoft.com/en-us/security/blog/2026/12/11/critical-asp-net-iis-vulnerabilities-exploitation-mitigation-microsoft-defender-guidance/
- CERT-EU Security Advisory 2026-024: https://cert.europa.eu/publications/security-advisories/2026-024
- 연합뉴스, 「중소 병의원 노린 랜섬웨어…의료정보 접속 불가에 휴진까지」 (2026-12-08): https://www.yna.co.kr/view/AKR20261208083000004
- 경찰청·KISA·한국사회보장정보원, 「NightSpire 랜섬웨어 위협정보 및 권고사항」 (2026-12-09): https://www.korea.kr/common/download.do?fileId=198605290&tblKey=GMN
- 연합뉴스, 「본그룹 "랜섬웨어 공격으로 고객·임직원 개인정보 유출 가능성"」 (2026-12-16): https://www.yna.co.kr/view/AKR20261216043000030
- 연합뉴스, 「인천공항 자회사 2곳 개인정보 유출 가능성…"여객 피해 없어"」 (2026-12-16): https://www.yna.co.kr/view/AKR20261216084600065
- 파이낸셜뉴스, 「제주도시가스 랜섬웨어 공격 받아…"고객 개인정보 유출 가능성"」 (2026-12-15): https://www.fnnews.com/news/202612151002088333
- 이데일리, 「인천공항 보안업체 서버 해킹, 랜섬웨어 감염에 피해 우려」 (2026-12-16) — 뉴스픽 파트너스: https://im.newspic.kr/B9Z8cBa
  - [안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.
