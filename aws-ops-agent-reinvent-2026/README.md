# AWS Ops Agent (구 DevOps Agent) re:Invent 2026 대개편 — AI SRE · Constellations · 보안·과금 가드레일

> 기준일: 2026-12-07 KST | 유형: AWS re:Invent 2026 클라우드·DevOps·AI SRE 트렌드 | DM 키워드: `OPSAGENT`

---

## 1. 한눈에 이해하기 (일상 비유)

새벽 3시에 서비스 장애 알람이 울리면, 당직 엔지니어가 노트북을 켜기 전에 **CCTV(로그)·건물 도면(토폴로지)·전기요금 고지서(비용)를 먼저 훑어 원인 보고서와 복구 초안을 책상 위에 올려두는 24시간 AI 당직 SRE 팀**이라고 보시면 됩니다.

다만 AI 당직 팀에게 **건물 전체 마스터키(`AdministratorAccess`)**를 쥐여주거나, **사소한 센서 오작동까지 전부 긴급 출동(초당 과금)**하게 두면 보안 사고와 요금 폭탄이 함께 터집니다. 이번 AWS re:Invent 2026에서 `AWS DevOps Agent`가 **`AWS Ops Agent`**로 확대 개편되면서, 실무 DevSecOps 팀이 도입 전에 반드시 점검해야 할 기능·예외·보안·과금 기준을 정리했습니다.

---

## 2. 무엇이 바뀌었나? (2026-12-02 AWS re:Invent 2026 공식 발표)

2026년 3월 31일 GA로 출시된 `AWS DevOps Agent`가 2026년 12월 2일 **`AWS Ops Agent`**로 리브랜딩되며 사후 장애 대응 중심에서 **사전 배포 위험 차단 + 멀티 팀 협업 + 도메인 전문 진단** 체계로 확장되었습니다.

| 영역 | 주요 변화 | 상태 (2026-12-07 기준) |
| --- | --- | --- |
| **Code Change Risk Analysis** | PR·코드 변경을 배포 전 프로덕션 토폴로지·IAM/리소스 정책·CloudWatch 알람과 대조 검증 (`.aws-code-review.yaml` 브랜치별 깊이 설정, AWS KMS CMK 지원) | **GA** (2027-02-02까지 무료) |
| **Agent Space Constellations** | 리드 Agent Space가 장애 지휘관(Incident Commander) 역할을 하며 멀티 팀·멀티 계정 멤버 Agent Space를 호출·실시간 컨텍스트 공유 | **GA** (상용 `aws` 파티션) |
| **Directed Mitigation Plans** | 채팅에서 완화 계획을 1단계씩 실행. **기본값 OFF**, 활성화 시에도 매 단계 운영자 수동 승인 필수(승인 시 운영자 Elevated Role 사용) | **GA** (기본 비활성화) |
| **도메인 Specialists** | Networking(자동 추론 연결성·방화벽), FinOps(조직 비용 이상 탐지), AI Workload Ops(3만+ 지원 케이스 기반 Bedrock·SageMaker 점검), Well-Architected(IaC 검사) | Networking·FinOps **Preview** / AI Ops·WA **GA** |
| **구 Release testing** | 2026-12-02부로 신규 실행 종료(기존 리포트 읽기 전용 유지) → `Code Change Risk Analysis` + `automatic verification testing`으로 대체 | **종료(Removed)** |

---

## 3. 실무 적용 조건 · 예외 환경 · 취약점(PoC) 구분

### 적용·호환 조건
- **기존 AWS DevOps Agent 사용자**: 별도 마이그레이션 작업 불필요. 기존 Agent Space, GitHub/GitLab/Datadog/Slack 연동, API, AWS CLI, SDK, IAM 액션(`aidevops:*`), 관리형 정책명이 100% 동일하게 유지됩니다.
- **서울 리전(`ap-northeast-2`) 지원**: AWS Ops Agent Agent Space 생성·운영 지원(도쿄 `ap-northeast-1`, 버지니아 `us-east-1` 포함). 생성 리전 외 다른 리전의 리소스도 크로스 리전으로 조회·조사 가능합니다.

### 예외 환경 및 제약사항
- **Networking Specialist (Preview)**: US East(버지니아·오하이오), US West(오레곤), Europe(프랑크푸르트·아일랜드·스톡홀름), Asia Pacific(뭄바이·싱가포르·시드니·도쿄) 10개 리전 한정 — **서울 리전(`ap-northeast-2`) 미포함**.
- **FinOps Specialist (Preview)**: **US East (N. Virginia, `us-east-1`) 전용**.
- **Agent Space Constellations**: AWS 상용(`aws`) 파티션 지원, **AWS GovCloud (US) 미지원**.
- **데이터 처리 주의**: 고객 데이터는 Agent Space 생성 리전에 저장되나, 입력 프롬프트·추론 결과는 Amazon Bedrock을 통해 동일 지리 권역 내 최적화 리전에서 처리될 수 있어 금융·공공 규제 환경은 컴플라이언스 검토가 필요합니다.

### PoC·취약점 여부 (팩트 구분)
- 본 건은 **CVE 보안 취약점이나 외부 익스플로잇(PoC) 공개 사건이 아닙니다.**
- 단, AI 운영 에이전트 특성상 ① **프롬프트 인젝션(Prompt Injection)을 통한 비인가 쓰기 실행 위험**(AWS가 Directed Actions를 기본 OFF 및 단계별 운영자 승인으로 제한한 이유), ② **크로스 어카운트 IAM Role 신뢰 정책의 `aws:SourceAccount` / `aws:SourceArn` 누락(Confused Deputy)**, ③ **과도한 Elevated Role 부여**가 핵심 실무 보안 리스크입니다.

---

## 4. AWS · Amazon EKS 실무 영향 및 과금 함정

### Amazon EKS / 컨테이너 환경 영향
- EKS 파드 크래시(`CrashLoopBackOff`, `OOMKilled`), 롤아웃 장애, IAM/Pod Identity 권한 오류를 CloudWatch·Datadog·GitHub 배포 이력과 상관분석해 초기 RCA(근본 원인 분석) 시간을 크게 줄입니다.
- 단, 침습적 저수준 명령(예: 대화형 `kubectl exec`)은 보안 가드레일상 제한되며, 클러스터 조회를 위해서는 EKS Access Entry 또는 최소권한 읽기 전용 RBAC 설계가 선행되어야 합니다.
- 웹앱 접근 제어는 IAM Identity Center 그룹별로 IAM Role을 차등 매핑하는 **Access Profiles**를 사용해 개발자(읽기 전용)와 온콜 SRE(승인 가능)를 반드시 분리해야 합니다.

### 과금 구조와 반드시 꺼두거나 통제해야 할 2가지 함정

| 항목 | 요금 (Pay-As-You-Go) | 비고 |
| --- | --- | --- |
| **Investigations (장애 조사)** | `$0.0083 / agent-second` (`~$29.88/시간`) | 유휴(Idle) 시 `$0` |
| **Evaluations (신뢰성 평가)** | `$0.0083 / agent-second` (`~$29.88/시간`) | 2개월 무료 체험 포함 |
| **On-demand SRE tasks (채팅·커스텀 에이전트)** | `$0.0083 / agent-second` (`~$29.88/시간`) | 스케줄/웹훅 트리거 주의 |
| **Code Change Risk Analysis (정적 리뷰)** | **2027-02-02까지 무료** → 이후 `$0.0036/sec` | 약 `$12.96/시간` |
| **Code Change Risk Analysis (검증 테스트)** | **2027-02-02까지 무료** → 이후 `$0.0042/sec` | 약 `$15.12/시간` |

> **무료 체험 및 Support 크레딧**: 신규 고객은 첫 작업 기준 2개월간 월 Agent Space 10개 · 조사 20시간 · 평가 15시간 · 채팅 20시간 무료. 유료 AWS Support 플랜은 전월 Support 요금 기준 Unified Operations 100% / Enterprise 75% / Business Support+ 30% 월 크레딧 제공(월말 소멸).

1. **함정 ① `Fast Agent` 기본 ON 과금 합산**: 2026-11-26부터 장애 조사 시작 시 예비 원인을 빠르게 띄우는 Fast Agent가 **기본 활성화(ON)** 되어 있으며, **Fast Agent 실행 시간도 조사 시간(`$0.0083/sec`)에 합산 청구**됩니다. 비용을 통제하려면 Agent Space → `Configuration` 탭에서 OFF로 전환할 수 있습니다.
2. **함정 ② 알람 폭주(Alert Storm) 자동 트리거**: CloudWatch/PagerDuty/Datadog의 모든 저등급 알람을 웹훅 자동 조사에 연결하면, 연쇄 장애 시 수십 건의 조사가 동시 기동되어 요금이 급증합니다. **P1/P2 치명 알람만 선택 연동**하고 `Cost Explorer`에서 서비스 `DevOpsAgent` · `Usage Type` 필터와 AWS Budgets 알람을 함께 거세요.

---

## 5. 즉시 실행 가능한 읽기 전용 점검 스크립트

아래 스크립트는 AWS 리소스를 일절 변경하지 않는 **읽기 전용(`Describe*` / `List*` / `Get*`)** 점검 도구입니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-ops-agent-reinvent-2026/check_aws_ops_agent_readiness.sh
bash check_aws_ops_agent_readiness.sh --region ap-northeast-2
```

### 점검 항목
1. `aidevops.amazonaws.com` 신뢰 관계 또는 `DevOpsAgent`/`OpsAgent` 이름 패턴을 가진 IAM Role 탐색 → `AdministratorAccess`·와일드카드(`*:*`) 과권한 및 `aws:SourceAccount`/`aws:SourceArn` 조건 키 누락 여부 점검
2. CloudTrail 다중 리전 관리 이벤트(`aidevops` 감사 로그) 활성화 여부 확인
3. CloudWatch 알람 총량 및 현재 `ALARM` 상태 개수 점검(알람 폭주 과금 리스크 사전 진단)
4. Amazon EKS 클러스터 인증 모드(`API` / `API_AND_CONFIG_MAP`) 및 Access Entry 현황 확인
5. 현재 로컬 Git 저장소의 `.aws-code-review.yaml` 구성 유무 확인

---

## 6. 교차 검증 출처 (공식 + 독립 소스)

1. AWS What's New (2026-12-02) — [AWS Ops Agent adds expertise for networking, AI, FinOps, and architecture](https://aws.amazon.com/about-aws/whats-new/2026/12/aws-ops-agent-adds-domain-expertise/)
2. AWS What's New (2026-12-02) — [AWS Ops Agent adds constellations for cross-team incident response](https://aws.amazon.com/about-aws/whats-new/2026/12/aws-ops-agent-constellations/)
3. AWS What's New (2026-12-02) — [AWS Ops Agent code change risk analysis is now generally available](https://aws.amazon.com/about-aws/whats-new/2026/12/ops-agent-code-change-analysis/)
4. AWS Documentation — [What's new in AWS Ops Agent (formerly DevOps Agent)](https://docs.aws.amazon.com/devopsagent/latest/userguide/whats-new.html)
5. AWS Official Pricing — [AWS Ops Agent Pricing](https://aws.amazon.com/ops-agent/pricing/)
6. Classmethod DevelopersIO (독립 기술 검증) — [I examined the cost information for AWS DevOps Agent from Cost Explorer and CUR](https://dev.classmethod.jp/en/articles/aws-devops-agent-cost-check/)
