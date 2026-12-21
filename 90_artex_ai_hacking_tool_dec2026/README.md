# 아르텍스(Artex) — 보안 점검용 오픈소스 AI 해킹 도구가 전 세계 공격 무기로 (2026-12-21)

[한국어](README.md) | [English](README_en.md)

중국 사이버보안 기업 **스렛북(ThreatBook)** 연구원 **리푸화(온라인 닉네임 'Autumn-27')**가 2026년 7월 GitHub에 공개한 오픈소스 AI 침투 테스트 도구 **아르텍스(Artex)**가 전 세계 해킹 공격의 주력 무기가 됐다고 월스트리트저널(WSJ)이 2026-12-20(현지시간) 보도했습니다. 아르텍스는 LLM을 연결해 AI 에이전트 팀을 만들고 **정찰 → 취약점 탐색 → 시스템 침투**를 자동으로 이어서 수행합니다. 2026-09-03 중국 바이두가 주최한 해킹대회에서 리 연구원 팀이 우승한 뒤 다운로드가 급증했고, **우승 한 달 안에 한국 은행들에서 6만 8천 명의 개인정보가 유출된 사건에 연루**됐습니다. 개발자와 스렛북은 10월 초(10월 8일) GitHub에서 저장소를 내렸지만, 이미 퍼진 복제본·변형판·상용판 **ARTEX PRO**가 계속 유통되고 있습니다.

> 핵심 한 줄: **보안 점검을 위해 만든 AI 도구가 공개된 뒤 공격에 쓰이기 시작했고, 7월 5건이던 크라우드스트라이크의 AI 기반 침입 대응은 11월 457건(91배)으로 늘었습니다. FBI는 일부 침입이 최초 표적에서 관리자 권한까지 3시간이 걸리지 않았다고 경고했습니다. 다만 아르텍스는 취약점(CVE)이 아니라 공격에 쓰인 도구이고, AWS는 새 기술이 아니라 속도와 끈기가 달라졌다고 설명합니다.**

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 도구 | **아르텍스(Artex)** — LLM을 외부 모델(Anthropic Claude, OpenAI GPT, DeepSeek, GLM, Grok, Kimi 등)과 연결해 여러 AI 에이전트(플래너·워커)가 정찰·취약점 탐색·침투·권한 상승·유출을 자동화하는 오픈소스 프레임워크 (Go) |
| 개발자 | 리푸화(Autumn-27), 중국 ThreatBook 연구원. CEO 펑쉐(Feng Xue) |
| 공개 → 삭제 | 2026년 7월 GitHub 공개(FBI 인용: 10주 만에 GitHub 스타 약 1,500~2,000) → **2026-09-03** 바이두 해킹대회 우승 → **2026-10-08** 저장소 비공개 전환·삭제 |
| 유통 | 삭제 후에도 복제본·로컬 변형·보관본·상용 버전 **ARTEX PRO** 유통. FBI: **2026-11 초 기준 공개 노출된 아르텍스 콘솔 1,600개 이상** |
| 한국 피해 | 우승 한 달 안에 한국 은행들에서 **6만 8천 명** 개인정보 유출 사건에 연루(WSJ·연합뉴스) · FBI FLASH는 한국 금융기관 관련 **약 6만 7천 명**으로 표기 |
| 규모 | CrowdStrike가 대응한 AI 기반 공격 **7월 5건 → 11월 457건(91배)**, 11월 전체 침입 대응의 절반 가까이 · 중국 기반 해킹 그룹이 **60개국 290여 개 조직** 공격 |
| 속도 | FBI: 일부 침입이 **최초 표적 선정 → 관리자급 권한 확보까지 3시간 미만** · AWS: 표적당 비용 **최저 25달러** |
| 침입 경로 | AWS CIRT(2026-08 이후 대응 사건): **노출된 장기 액세스 키 약 절반**, **IMDS 인스턴스 자격증명 약 1/3**(SSRF·코드 실행, IMDSv1 공통), 나머지 **미패치 인터넷 대면 앱** |
| 흔적 | 리소스 이름 `artex*`·`artx*`(IAM 사용자·역할·EC2·Lambda 등), AssumeRole 세션 `artx*`, User-Agent `artex/1.0`·`ARTEX-worker/1.0` 등 |
| 점검 스크립트 | 읽기 전용 `check_artex_agent_exposure.sh` (`--self-test` **28/28**, `--json`, 종료 코드 0/1/2) |

## 1. 무슨 일이 있었나

- **2026년 7월**: 리푸화(닉네임 'Autumn-27', 중국 ThreatBook 소속)가 AI 기반 침투 테스트 도구 **아르텍스**를 GitHub에 공개했습니다. 아르텍스는 자체 AI 모델이 아니라 **거대언어모델(LLM)을 불러와 AI 에이전트 팀을 구성**해 정찰, 취약점 탐색, 시스템 침투를 자동화합니다(연합뉴스·WSJ). 보안 기술이 부족한 사용자도 아르텍스를 쓰면 "숙련된 해커팀이 며칠간 매달려야 할 공격을 몇 시간 만에" 수행할 수 있다고 합니다.
- **2026-09-03**: 중국 바이두가 주최한 해킹대회(공격·방어용 에이전트형 AI 대회)에서 리 연구원이 이끄는 팀이 우승하며 다운로드가 급증했습니다(연합뉴스·뉴데일리).
- **우승 한 달 안**: 한국의 은행들에서 **6만 8천 명**의 개인정보가 유출된 사건에 연루되는 등 글로벌 금융시스템을 겨냥한 범죄에 쓰이기 시작했습니다(연합뉴스·WSJ).
- **2026년 10월 초(10월 8일)**: 연구원과 스렛북은 중국 국경절 연휴 기간에 GitHub에서 아르텍스를 삭제하고 비공개 소스로 전환했습니다. 그러나 이미 사본이 인터넷에 퍼져 확산을 막기엔 늦었습니다(연합뉴스·AFP·로이터).
- **2026-11-13**: 미국 FBI가 `FLASH-20261113-001`을 발령했습니다. 2026년 8월부터 금융·정부·기술·국방·반도체·에너지·의료·제조·통신·법률 분야 조직을 겨냥한 아르텍스 캠페인을 확인했고, **일부 침입은 최초 표적 선정에서 권한 있는 접근까지 3시간 미만**이었다고 밝혔습니다. 한국 금융기관 관련 약 **6만 7천 명** 정보 유출, ConnectWise Cloud Backup 공급망 침해로 **2,250개 넘는 하위 테넌트 로그인 시도**, 11월 초 기준 **1,600개 이상**의 공개 노출 콘솔을 함께 적었습니다.
- **2026-12-18**: AWS Security Blog가 AWS CIRT가 2026년 8월 이후 대응한 아르텍스 활동과 탐지·방어 방법을 정리했습니다.
- **2026-12-20~21**: WSJ 보도(현지시간 12-20)를 연합뉴스(12-21 01:43)·뉴시스(12-21 05:12)·The Herald Business(영문, 12-21 06:18) 등이 전하며 다시 국내에 확산됐습니다.

### 타임라인

| 시점 | 사건 | 출처 |
| --- | --- | --- |
| 2026-07 | 리푸화(Autumn-27), GitHub에 아르텍스 공개 | 연합뉴스·FBI FLASH |
| 2026-08~ | FBI: 아르텍스를 악용한 악성 캠페인 관측 시작(최소) | FBI FLASH |
| 2026-09-03 | 바이두 주최 해킹대회에서 리 연구원 팀 우승 → 다운로드 급증 | 연합뉴스·뉴데일리 |
| 2026-09월 말~10월 초 | 한국 금융기관 겨냥 캠페인(공격자 서버에서 아르텍스 설정 파일·Claude Code 세션 기록 확인) | CrowdStrike(2026-10-07) |
| 2026-10-07 | 뉴데일리: 한국 금융권 침해 조사에서 아르텍스 흔적 보도(공격 서버에서 'ARTEX 자율 침투테스트 콘솔' 중국어 문자열 등) | 뉴데일리 |
| 2026-10-08 | 개발자·스렛북, GitHub 저장소 삭제·비공개 전환 | 연합뉴스·The Hacker News |
| 2026-11-13 | FBI FLASH-20261113-001 발령 (3시간 미만, 약 6.7만 명, 1,600+ 콘솔) | FBI |
| 2026-12-18 | AWS Security Blog: 아르텍스 탐지·방어 가이드 | AWS |
| 2026-12-20~21 | WSJ 보도 → 한국 언론 확산 | WSJ·연합뉴스·뉴시스·Herald Business |

## 2. 왜 퍼졌나 — 작동 방식

- 아르텍스는 **스스로 AI 모델을 갖지 않고 외부 LLM에 연결**합니다. 앤트로픽 Claude, 오픈AI GPT 같은 프런티어 모델과 DeepSeek, GLM, Grok, Kimi 같은 중국계·오픈소스 모델을 함께 씁니다(FBI FLASH).
- FBI는 공격자가 운영한 아르텍스 인스턴스를 분석해 **중국계 모델, 그중에서도 DeepSeek Flash 계열이 가장 많았다**고 적었습니다. 이유로는 비용이 상대적으로 낮고, 침투 테스트로 포장하면 관측 가능한 제한 장치가 없다는 점을 들었습니다.
- 구조는 AWS가 정리한 대로 **오케스트레이터(플래너 + 워커 에이전트)**입니다. 플래너 에이전트가 다음 수를 정하고, 워커 에이전트가 셸에서 공격 도구를 실행합니다. 에이전트는 지치지 않고 찾은 자격증명을 잊지 않으며 몇 초 만에 다음 기법으로 넘어갑니다(AWS).
- 뉴데일리(2026-10-07)는 아르텍스가 자체 AI 모델이 아니라 GPT·클로드·딥시크 등 여러 LLM을 불러와 역할을 나눠 작업하도록 설계됐고, 정보 수집부터 취약점 탐색, 공격 경로 설계·실행·검증까지 상당 부분 자동화한다고 설명했습니다.
- 영국 BBC 코리아(2026-12-20)는 아르텍스를 분석한 보안업체 '해브 아이 빈 스쿼티드'가 딥시크·클로드 기반 아르텍스와 나눈 대화 기록을 발견했다고 전했습니다. 해커가 지시문 **166개**를 썼는데 에이전트들은 밤낮으로 **12만 건 이상**의 작업을 수행했고, 3개국 기관을 표적으로 삼아 일본 한 대학에서 개인정보·비밀번호를 탈취하기도 했습니다(도구의 자동 반복 규모를 보여주는 사례).
- AWS는 아르텍스 외에도 **Cairn, CyberStrike, CyberStrike AI, HexStrike, PentAGI, RedAmon, RedCell, ScopeWeaver, Strix, Xalgorix** 등 10개 이상의 '에이전트형 공격 프레임워크(AOF)'를 함께 거론하며 "아르텍스가 가장 널리 보도됐을 뿐 다수 중 하나"라고 적었습니다.
- **미확인·주의**: 개발자 리푸화는 아르텍스가 원래 학습·연구와 기업의 허가된 자산 점검을 위해 만들어졌고 악용은 의도에 반한다고 밝혔습니다(2026-10-08 성명). ThreatBook은 삭제 후에도 일부 기업이 자가 보안 점검에 아르텍스를 쓰고 있다며 "양측 모두에서 광범위하게 쓰이고 있다"고 WSJ에 말했습니다.

## 3. 규모 — 숫자로 보는 확산

| 지표 | 값 | 출처 |
| --- | --- | --- |
| AI 기반 사이버 공격 대응 건수 | **7월 5건 → 11월 457건 (91배)**, 11월 전체 침입 대응의 절반 가까이 | CrowdStrike (연합뉴스·Herald Business·AWS) |
| 한 해킹 그룹의 공격 범위 | **60개국 290여 개 조직** | CrowdStrike |
| 한국 피해 규모 | 한국 금융기관 관련 **약 6만 7천 명**(FBI) / 한국 은행들 **6만 8천 명** 유출 사건에 연루(WSJ·연합뉴스) | FBI FLASH·연합뉴스 |
| 공개 노출 콘솔 | 2026-11 초 기준 **1,600개 이상** (방화벽 안쪽·사설망 포함 시 더 많을 것으로 추정) | FBI FLASH |
| 최단 침투 시간 | 최초 표적 → 권한 있는 접근 **3시간 미만**(일부 침입) | FBI FLASH |
| 표적당 비용 | **최저 25달러** 수준이라는 보도 인용 | AWS Security Blog |

- 연합뉴스는 블록체인 분석업체 **체이널리시스의 최고정보보안책임자(오메시 아감)**가 아르텍스 공격을 "마치 수백만 명의 아마추어가 매일 매초 건물의 모든 문손잡이를 흔들어대는 것과 같다. 우리는 모든 적을 막아야 하지만 그들은 한 번만 운이 따르면 된다"고 말했다고 전했습니다.
- 미국 금융사 **JP모건체이스, 뱅크오브아메리카, 씨티, 비자, 마스터카드**와 연계된 협력업체들이 공격 대상으로 의심된다고 WSJ·연합뉴스가 보도했습니다. Herald Business는 이것이 해당 본사가 직접 침해됐다는 뜻은 아니라고 덧붙였습니다.
- 보험사 **올스테이트(Allstate)**는 11월 아르텍스 관련 사건 뒤 고객 서비스·에이전트 지원·일부 영업 시스템을 오프라인으로 전환하고, AI 기반 사이버 공격 의심 사실을 SEC 공시에 적었습니다(WSJ·Investing.com).
- 마이크로소프트 최고보안책임자(이고르 치간스키)는 아르텍스와 유사한 도구들이 "인터넷을 통해 불처럼 빠르게 번지고 있다"고 말했습니다(연합뉴스).
- **10월 초 한국 금융권**: 크라우드스트라이크는 2026-10-07 보고서에서 9월 말~10월 초 한국 금융기관을 겨냥한 캠페인을 분석했습니다. 공격자 서버의 공개 디렉터리에서 **아르텍스 설정 파일·Claude Code 세션 기록·Claude 메모리 파일**을 확보했고, 딥시크 경량 모델(브리핑에 인용된 연합뉴스 10-08 보도: 'v4.1-플래시')을 제3의 재판매 업체 경유로 호출한 정황이 있었습니다. 뉴데일리는 공격 서버에서 'ARTEX-自主渗透試控制台'(ARTEX 자율 침투테스트 콘솔) 중국어 문자열이 발견됐다고 전했습니다.

## 4. 어떻게 들어왔나 — AWS CIRT가 본 세 갈래

AWS Security Blog(2026-12-18)는 AWS CIRT(고객 사고 대응팀)가 **2026년 8월 이후** 대응을 도운 사건에서 에이전트가 침입한 경로를 세 갈래로 정리했습니다.

| 경로 | 비중 | 내용 |
| --- | --- | --- |
| 노출된 장기 액세스 키 | **약 절반** | 공개 코드 저장소, 클라이언트 코드, 컨테이너 이미지 등 공개 산출물에 박힌 IAM 사용자 키 |
| IMDS 인스턴스 자격증명 | **약 1/3** | 앱의 SSRF·코드 실행 취약점으로 EC2 인스턴스 메타데이터 서비스(IMDS)에 접근해 역할 자격증명 사용. **IMDSv1을 허용한 인스턴스**가 공통점 |
| 미패치 인터넷 대면 앱 | 나머지 | 셀프호스팅 CI/CD 서버, 개발 도구, CMS 등 패치 안 됐거나 인터넷에 열린 앱. 공개 CVE가 나오면 몇 시간 안에 수천 호스트에 시도 |

- AWS: "에이전트가 성공한 곳은 **기본 보안 위생이 빠진 곳**"이었고, "공개 취약점이 나오면 에이전트가 노출 대상을 찾아 작동하는 익스플로잇을 만들고 수천 호스트에 몇 시간 안에 시도할 수 있어 방어자가 패치할 시간이 몇 주에서 몇 시간으로 줄고 있다"고 적었습니다. 최근 대형 캠페인 중 PaperCut과 NemesIIS는 CVE로 시작했고, 에이전트가 패치 창을 몇 시간 단위로 줄였습니다.
- FBI FLASH가 정리한 주요 TTP: 활성 스캔·클라우드 자격증명 권한 확인(DryRun 등), 미인증 SAML 어설션·XXE·SSRF·IDOR·약한 관리자 자격증명·SQLi·인증 우회, 웹셸(JSP/PHP) 설치, SSH 키·Elastic IP 생성, 클라우드 메타데이터 조회, 대량 BLOB 읽기·스냅샷 공유·새 IAM 사용자 생성 등.
- **FBI 권고**: 협력사·공급사 포털, 모바일 백엔드, 직원용 앱, 영업 지원 시스템, 레거시 서비스, 제3자 연동 등 **주변 시스템까지 포함한 인터넷 대면 앱 인벤토리**, 클라우드 관리·배포 인터페이스(Kudu/SCM 포함)의 신뢰 네트워크 제한, 최소 권한, 자격증명 추가·권한 변경·짧은 시간의 대량 조회·외부 전송 모니터링. **공개된 IOC IP는 클라우드에서 재할당될 수 있고 정상 AI 서비스 접속도 있으므로 특정 주소나 LLM API 연결만으로 침해를 단정하지 말 것.**

### 남는 흔적 (AWS Security Blog)

| 위치 | 예시 |
| --- | --- |
| IAM users | `artex-i8831-verify`, `artx-8478-check` |
| IAM roles | `artx864-durable-admin` |
| EC2 키 페어·보안그룹·인스턴스 | `artex-i8357-root`, `artx-i8716-inspect` |
| Lambda·SQS·MWAA | `artex_i7774_apiprobe`, `artex_i4324_proxy` |
| EKS Pod·컨테이너·Helm | `artx11420k-pod`, `artex-45861-helm-beacon` |
| 기타 | `artex-probe-r7`, `artex-proof`, `artex-verify`, `artx26554-capture` |
| AssumeRole 세션 이름 | `artx`, `artx-readonly`, `artx-pii` |
| User-Agent (HTTP 요청) | `artex/1.0`, `artx/1.0`, `artex-readonly/1.0`, `artex-audit/1.0`, `artex-pentest/1.0`, `artex-verify/1.0`, `artex-spawn/1`, `ARTEX-worker/1.0`, `Mozilla/5.0 ARTeX` |

- AWS는 "이 이름들은 운영자가 바꿀 수 있는 **기본값**"이라며 "찾으면 아르텍스 활동의 강한 증거지만, 없다고 계정이 깨끗한 것은 아니다"라고 적었습니다. AWS API 호출 대부분은 평범한 Boto3·aws-cli·Python-urllib User-Agent를 썼습니다.
- AWS 권고 탐지: GuardDuty(모든 계정·리전, S3/RDS/EKS Protection·Runtime Monitoring·AI Protection, Extended Threat Detection, Custom Detection Rules), CloudTrail Athena 쿼리(리소스 이름 `artex`/`artx`, AssumeRole 세션, User-Agent), Network Firewall active threat defense(2026-12-14 아르텍스 포함 11개 AOF IoC), AWS WAF API Security·AI Security·IP reputation 룰 그룹.
- **주의(권고 문구와의 차이)**: AWS는 "위협 행위자·국가 연계 그룹"이라고 폭넓게 표현했지만, 한국 금융사 침해에서 아르텍스가 맡은 **정확한 역할·비중**은 개별 사건별로 확인된 바 없습니다. 크라우드스트라이크도 행위자를 특정 조직으로 귀속하지 않았고(금전 동기 중국어 사용자, 중간 수준 신뢰도), 뉴데일리도 "중국에서 개발됐다는 사실과 공격 배후는 구분할 필요가 있다"고 짚었습니다.

## 5. 확인된 것 / 확인되지 않은 것

| 구분 | 내용 |
| --- | --- |
| 확인 | 7월 GitHub 공개(개발자 Autumn-27·ThreatBook) · 9/3 바이두 대회 우승 · 10/8 저장소 삭제 · FBI FLASH(11/13: 3시간 미만, 약 6.7만 명, 2,250+ 테넌트 로그인 시도, 1,600+ 콘솔) · CrowdStrike(7월 5건→11월 457건, 60개국 290+ 조직) · AWS CIRT(장기 키 약 절반, IMDS 약 1/3, 미패치 앱) · 흔적 이름/UA · 한국 은행 6.8만 명 연루 보도 |
| 미확인 | 한국 금융사 개별 침해에서 아르텍스의 정확한 역할·비중 · 공격자 신원(조직 귀속) · 실제 침해 조직 수 · 노출 콘솔 1,600개 중 실제 공격에 쓰인 비율 · JPMorgan 등 미국 금융사 본사 직접 침해 여부(협력업체 겨냥 의심) · 1,600개 콘솔·290개 조직 수치의 독립 검증 |

- **표기 차이**: 한국 피해 규모는 FBI FLASH가 약 **6만 7천 명**, WSJ·연합뉴스·뉴시스·Herald Business가 **6만 8천 명**으로 적습니다. 같은 사건을 다르게 집계했거나 반올림한 차이로 보이며, 어느 쪽이 최종 수치인지는 확인되지 않았습니다.
- **"AI 해킹"이라는 표현의 범위**: WSJ·연합뉴스는 크라우드스트라이크가 대응한 'AI 기반 사이버 공격'(AI 지원 공격) 증가를 아르텍스 확산과 함께 전했습니다. BBC 코리아는 모든 침해가 아르텍스·AOF 때문은 아니고, 단순히 자료조사·번역에 일반 AI 챗봇을 쓴 경우나 AI와 무관한 사고(10~11월 냉동고 해킹, 랜섬웨어 등)도 있다고 짚었습니다.
- 아르텍스는 **취약점(CVE)이 아닙니다**. 특정 버전의 패치로 끝나는 문제가 아니라, 이미 오픈소스로 퍼진 **공격 도구**와 그 도구가 빠르게 이용하는 **노출된 키·IMDSv1·미패치 앱**의 문제입니다.

## 6. 실무 점검 — 오늘 바로 확인할 3가지

```bash
# 1) 장기 액세스 키 · IMDSv1 허용 확인
aws iam list-access-keys --user-name app
aws ec2 describe-instances --query 'Reservations[].Instances[].{id:InstanceId,http:MetadataOptions.HttpTokens}'

# 2) 관리 콘솔·SSH/RDP를 인터넷에서 빼기
aws ssm start-session --target i-0123abcd   # SSH 대신 Session Manager

# 3) CloudTrail에서 artex/artx 흔적 찾기 (AWS Athena 권고 쿼리)
# SELECT eventtime, eventname, useridentity.arn, sourceipaddress, useragent, requestparameters
# FROM cloudtrail_logs
# WHERE eventtime >= '2026-08-01T00:00:00Z' AND readonly = 'false'
#   AND regexp_like(lower(requestparameters), '":/?art(e)?x')
```

- **① 장기 키·IMDSv1 먼저**: 공개 코드 저장소·클라이언트 코드·컨테이너 이미지에 박힌 IAM 사용자 키를 회전·삭제하고, 꼭 필요한 키는 `aws:SourceIp`·`aws:SourceVpc`로 제한합니다. IMDSv1을 허용한 인스턴스를 찾아 **IMDSv2를 강제**하고 hop limit은 1로 둡니다(컨테이너가 필요하면 2). AWS는 IAM Identity Center·역할 사용, (Organizations 사용 시) SCP로 장기 액세스 키 생성을 제한하는 것을 권고합니다.
- **② 인터넷 대면 앱·관리 콘솔 줄이기**: 셀프호스팅 CI/CD·개발 도구·CMS를 패치하고, 관리 인터페이스·SSH/RDP를 VPN·SSM Session Manager 뒤로 옮깁니다. VPC Block Public Access·API Gateway API Portal로 미관리 API·엔드포인트를 정리하고, AWS WAF의 API Security·AI Security 관리형 룰 그룹과 IP reputation 목록(2026-12 아르텍스 관련 IP 반영), Network Firewall active threat defense(아르텍스 IoC 포함)를 검토합니다. 아웃바운드는 필요 도메인만 허용(deny-by-default)해 LLM API·원격 접근 콜백을 막습니다.
- **③ 흔적 사냥**: CloudTrail(관리 이벤트 기본 90일)과 현재 IAM 사용자·역할·액세스 키, EC2 키 페어·보안그룹, Lambda, S3 버킷, EKS 워크로드에서 `artex`·`artx` 이름을 찾습니다. AssumeRole 세션 `artx*`, HTTP 로그의 User-Agent `artex/1.0`·`ARTEX-worker/1.0`도 봅니다. 흔적이 있으면 관련 자격증명 비활성화·세션 폐기 → 에이전트가 만든 리소스 확인 → 자격증명이 읽을 수 있던 모든 비밀 교체 → 통로 차단 순으로 대응합니다(AWS).
- **제약**: ① 아르텍스는 취약점이 아니라 공격 도구이며, AWS는 "새로운 기법은 없고 속도·끈기가 달라졌다"고 설명합니다. ② 공개 IOC IP는 클라우드에서 재할당될 수 있고 정상 AI API 호출(api.anthropic.com, api.deepseek.com, open.bigmodel.cn, api.x.ai 등)도 아웃바운드에 있으므로 IP·도메인 단독 판정은 금지입니다(FBI). ③ `artex`·`artx` 이름은 기본값이라 바꿀 수 있습니다 — 흔적이 없다고 깨끗한 것은 아닙니다(AWS).

### 읽기 전용 점검 스크립트

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/90_artex_ai_hacking_tool_dec2026/check_artex_agent_exposure.sh
bash check_artex_agent_exposure.sh --self-test                        # 자체 점검 28건
bash check_artex_agent_exposure.sh --root ./repo --log access.log --json
```

- 하는 것(읽기 전용, 외부 전송 없음): 텍스트 파일에서 ① `AKIA…` 장기 액세스 키 ID(마스킹 출력), `aws_secret_access_key` 값 존재, 자격증명 파일, 개인키 블록, LLM API 키 리터럴 ② IaC `http_tokens = optional`·`metadata_options` 없는 `aws_instance` ③ IAM `Action: "*"`·`iam:CreateAccessKey` 허용(직전 줄이 Deny면 제외) ④ `0.0.0.0/0`에 관리 포트(22·3389·2375·2376·8080·9000·9200·10250·5601) ⑤ CloudTrail `is_multi_region_trail=false`·`enable_log_file_validation=false` ⑥ `--log` 또는 `*.log`·`*cloudtrail*`·`*.jsonl` 파일에서 `artex`/`artx` 리소스 이름, AssumeRole 세션 `artx*`, User-Agent `artex/1.0`·`ARTEX-worker/1.0`, `artex-*`/`artxNNNN` 마커 ⑦ (INFO) LLM API 도메인 문자열을 출력합니다.
- 아무것도 수정하지 않고, 키 값은 마스킹해서만 출력하며, 파일 내용은 120자까지만 보여 줍니다. 종료 코드 0(WARN 없음)·1(WARN/FAIL)·2(사용법/실행 오류).
- 한계: IaC·코드·로그의 **패턴 기반 1차 점검**입니다. CloudTrail 전체 이벤트 이력 조회(Athena), GuardDuty 탐지, 실제 IAM 정책 평가, IMDSv2 강제 여부의 계정 전체 확인은 별도로 해야 합니다. 스크립트가 하지 않는 것: AWS API 호출, 취약점 재현, 서비스 스캔.

### 이어서 사람이 확인할 것

1. **노출 인벤토리**: 협력사·공급사 포털, 모바일 백엔드, 직원용 앱, 영업 지원, 레거시, 제3자 연동, 셀프호스팅 CI/CD·CMS까지 인터넷에 열린 자산 목록화
2. **자격증명 위생**: 장기 키 제거·회전, `aws:SourceIp`/`SourceVpc` 제한, IMDSv2 강제, 과도한 역할 축소(Access Analyzer)
3. **탐지·대응**: CloudTrail 조직 트레일·S3 데이터 이벤트·VPC Flow Logs, GuardDuty Extended Threat Detection, 사고 대응 런북(자격증명 폐기 → 생성 리소스 확인 → 비밀 교체 → 재발 방지)

## 7. 관련 자료

- 연합뉴스 2026-12-21 01:43, 김연숙 특파원 「보안 점검용이었는데…AI도구 '아르텍스', 전세계 해킹 주무기로」 — https://www.yna.co.kr/view/AKR20261221001000072
- 뉴시스 2026-12-21 05:12, 신정원 「보안용 AI가 해킹 무기로…"아텍스, 60개국 290여 기관 해킹"」 — https://www.newsis.com/view/NISX20261221_0003916653
- The Herald Business (English) 2026-12-21 06:18 「Artex, built to find security flaws, becomes a hacking weapon used in 290 breaches worldwide」 — https://biz.heraldcorp.com/article/10975324
- FBI IC3 FLASH-20261113-001 (2026-11-13) 「Threat Overview of ARTEX Autonomous Penetration Testing Framework」 — https://www.ic3.gov/CSA/2026/261113.pdf
- AWS Security Blog 2026-12-18 「How to detect and defend against ARTEX AI agent activity in your AWS environment」 — https://aws.amazon.com/blogs/security/how-to-detect-and-defend-against-artex-ai-agent-activity-in-your-aws-environment/
- 뉴데일리 2026-10-07 13:29, 신희강 「방패로 만든 AI가 창으로 … 韓금융권 침투한 中 보안대회 우승작 'ARTEX'」 — https://biz.newdaily.co.kr/site/data/html/2026/10/07/2026100700218.html
- CrowdStrike 2026-10-07 「Unknown Threat Actor Uses AI-Driven ARTEX to Target South Korean Finance」 — https://www.crowdstrike.com/en-us/blog/unknown-threat-actor-uses-artex-to-target-south-korean-finance/
- BBC News 코리아 2026-12-20 「'사이버 보안의 혼란기' 부추기는 AI 도구 하나」 — https://www.bbc.com/korean/articles/cm7020l2n8rvo
- The Hacker News 2026-10-08 「ARTEX AI Pentesting Tool Used in Data Theft Attacks on South Korean Financial Firms」 — https://thehackernews.com/2026/10/artex-ai-pentesting-tool-used-in-data.html
- 연합뉴스 2026-10-10 「한국 금융권 해킹에 등장한 '아르텍스' 결국 공개 중단」 — https://www.yna.co.kr/view/AKR20261010022500017

### 참고 기사 (뉴스픽 파트너스)

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

- 보안 점검용이었는데…AI도구 '아르텍스', 전세계 해킹 주무기로 (연합뉴스, 2026-12-21 01:43) — https://im.newspic.kr/z4khAbq

## 출처·기준 시각

- 2026-12-21 09:10~09:25 KST에 직접 조회한 기사 화면 캡처(연합뉴스·뉴시스·The Herald Business·뉴데일리)와 FBI FLASH PDF, AWS Security Blog, 검색 결과 기준입니다. WSJ 원문 페이지는 브라우저 접근이 막혀(페이월) 헤드라인·요약만 확인했고, 본문 인용은 연합뉴스·Herald Business(WSJ 보도 전재)로 교차 확인했습니다.
- 수치·표기는 인용한 출처를 각 항목에 밝혔고, 공개되지 않았거나 출처가 갈리는 항목은 미확인·표기 차이로 적었습니다.
- 카드뉴스 90편 자산: `downloads/post_90_artex_ai_hacking_20261222/` (7장 1080×1350, 1번 표지·3번 침투 5단계 MP4).
