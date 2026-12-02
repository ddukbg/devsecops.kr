# AWS re:Invent 2026 — 에이전트 인프라·보안 4종

[한국어](README.md) | [English](README_en.md)

2026-12-01~02 AWS re:Invent 2026에서 나온 에이전트 통제 관련 발표 네 건을 실무 기준으로 정리했습니다. 확인 기준일은 2026-12-03이고, 상태(Preview·GA)·리전·가격은 발표 시점 값이라 바뀔 수 있습니다. 결제·계약 판단은 소속 조직 기준으로 확인하세요.

DM 키워드: `GREENLIGHT`

## 한눈에

| 서비스 | 상태 | 무엇을 하나 | 실무 제약 |
| --- | --- | --- | --- |
| AWS Greenlight | Preview, 7개 리전 | 자연어 규칙을 결정론 규칙으로 바꾸고, 에이전트 하네스 밖(Strands Box·AgentCore Gateway)에서 호출마다 검사 | 실행 엔진을 지나는 호출만 통제. 누적·분할 조건은 규칙에 직접 넣어야 함 |
| IAM for Agents · EKS Workload Identity | Preview | 에이전트·워크로드마다 SPIFFE 규격 신원, JWT·X.509 단기 자격증명, CloudTrail 추적 | EKS는 바레인·UAE 제외 상용 리전에서 추가 비용 없음 |
| Amazon Bedrock Gateway | Gated Preview(사전 신청) | 사용자·그룹·IAM 역할별 달러 한도, 초과 시 모델 호출 전 차단, 요청별 S3 기록 | 선택 고객 대상. 콘솔에서 신청해야 열림 |
| Amazon Ergo | GA(Bedrock·Hugging Face) | 1.1T MoE(토큰당 55B 활성), 1M 컨텍스트, 400+ tok/s, 입력 $1·출력 $3(1M 토큰) | 자체 `Amazon Ergo Open-Weights License`. 모델 서비스 사업자이면서 연매출 $20M 초과 시 별도 계약 |

## 왜 이 네 개가 같이 나왔나

기존 구성에서는 에이전트가 사람 역할을 그대로 물려받았습니다. 그래서 세 가지가 동시에 비었습니다.

- **신원**: 여러 에이전트가 같은 IAM 역할을 쓰면 CloudTrail에는 역할 이름만 남고, 어느 에이전트가 실행했는지 구분되지 않습니다.
- **규칙 집행**: 가드레일을 프롬프트나 에이전트 코드에 넣으면 모델이 단계를 건너뛰거나 무시할 수 있습니다. 테스트는 사람이 생각한 경우만 잡습니다.
- **비용 경계**: 호출 주체별 한도가 없으면 루프 한 번에 청구서가 뜁니다. 사후 알림은 이미 늦습니다.

AWS가 내놓은 답은 통제 지점을 에이전트 밖으로 옮기는 것입니다. 신원은 발급기관이 증명하고(IAM for Agents), 예산은 모델 앞단에서 끊고(Bedrock Gateway), 규칙은 샌드박스가 실행 전에 판정합니다(Greenlight). 모델 자체는 Ergo로 단가를 낮추는 선택지가 붙었습니다.

## AWS Greenlight

- **검사 위치**: 승인한 정책을 `Strands Box`(오픈소스 에이전트 샌드박스, Dogwood 정책 파일 `policy.dw`) 또는 `Amazon Bedrock AgentCore Gateway`에 배포합니다. 에이전트 하네스 밖이라 에이전트가 읽거나 바꿀 수 없습니다. 규칙을 어기는 호출은 실행 전에 막힙니다.
- **규칙 초안**: LLM이 절차서·보안 기준·AWS Context 그래프·과거 트레이스에서 규칙 초안을 만들고, 자동 추론(automated reasoning)이 조합을 수학적으로 검증합니다. 충돌·과도 권한이 있으면 승인 전에 보여줍니다.
- **기본값**: 새 에이전트는 승인하지 않은 도구·네트워크 목적지에 접근할 수 없는 상태(deny-by-default)에서 시작합니다.
- **개발자 접점**: Kiro power, Claude Code·Codex 플러그인. "govern my agent"로 규칙 제안을 시작합니다.
- **리전(7)**: `us-east-1`, `us-east-2`, `us-west-2`, `eu-central-1`, `eu-west-1`, `eu-north-1`, `ap-southeast-2`.
- **제약**
  - 정책은 실행 엔진(Strands Box·AgentCore Gateway)을 지나는 호출에만 적용됩니다. 그 밖의 경로로 나가는 액션은 별도 통제가 필요합니다.
  - 정책은 호출 단위로 판정됩니다. "1회 $200까지 승인" 같은 규칙은 $150 요청 두 번으로 나누면 그대로 통과하므로, 누적 합계·연속 호출 같은 조건을 규칙에 직접 넣어야 합니다.
  - 배포 대상이 없어도 도구 스키마로 정책을 만들고 검사·export할 수 있지만, 이 모드에서는 라이브 트래픽을 읽지 않습니다.
  - 정식 출시 전 Preview이며, 멀티 에이전트와 AWS Context 심화 통합은 예고 단계입니다.

## IAM for Agents · EKS Workload Identity

- 에이전트·워크로드(사람이 아닌 호출자)마다 검증 가능한 신원을 붙입니다. **역할은 할 수 있는 일**을, **신원은 누가 했는지**를 나타냅니다.
- 신원은 SPIFFE 규격이고, 서비스가 자기 자신을 증명한 뒤에만 발급됩니다. JWT·X.509 단기 자격증명이 자동 갱신되며, 계정·조직 단위로 한 번 설정해 수백만 개까지 확장한다고 발표했습니다.
- IAM 정책에서 신원을 참조하고, CloudTrail에서 감사할 수 있습니다. 같은 역할을 쓰던 시절의 "역할 이름만 남는" 문제를 없애는 것이 목적입니다.
- EKS는 Pod Identity에서 활성화합니다(콘솔·CLI·API·CloudFormation). **모든 상용 리전에서 추가 비용 없음, 단 바레인·UAE는 제외**입니다. AgentCore Runtime·AgentCore Gateway도 지원 대상입니다.
- 같은 묶음: `AWS IAM Credential Broker`(Preview, 에이전트의 외부 서비스 자격증명), `Enterprise-Managed Authorization for AWS Sign-In`(AWS MCP Server 접근 단순화).

## Amazon Bedrock Gateway · smart routing

- IdP(Okta, Microsoft Entra ID) 또는 IAM을 연결하고, 애플리케이션·코딩 도구를 게이트웨이 엔드포인트로 돌립니다. 기존 Anthropic·OpenAI SDK를 그대로 씁니다.
- 요청을 사람·애플리케이션에 묶고, 사용자·그룹별 모델 접근을 제한하고, **일·주·월 달러 한도**를 겁니다. 한도에 닿으면 모델에 도달하기 전에 끊기고, 재시도도 한도 안에서만 이뤄집니다. 한도 변경은 CloudTrail에 남고, 응답마다 남은 예산이 표시됩니다.
- 요청마다 호출자·모델·비용을 고객 S3 버킷에 기록하고, CloudWatch·OpenTelemetry·CloudTrail로 관측할 수 있습니다.
- **smart routing**: 작업 난이도에 따라 프런티어 모델과 저비용 모델로 나눠 보냅니다. 라우팅 규칙을 직접 만들 필요가 없고, 초기 결과로 같은 품질에 **추론 비용 40~50% 절감**을 제시했습니다(고객사 Monday.com은 57%). shadow mode로 실제 트래픽에서 선택과 절감액을 먼저 확인할 수 있습니다.
- **상태**: Bedrock Gateway와 smart routing 모두 선택 고객 대상 Gated Preview입니다. 콘솔에서 사전 신청이 필요합니다.

## Amazon Ergo

- **사양**: 총 1.1조 파라미터 MoE, 토큰당 55B 활성, 컨텍스트 1M(1,048,576), 최대 출력 128K.
- **가격·속도(Bedrock)**: 입력 $1 / 출력 $3 (1M 토큰), 캐시 입력 $0.03. Trainium3에서 **400+ tok/s**. Turbo mode(Trainium3SR)는 2,200 tok/s지만 제한 Preview이고 가격 미정입니다.
- **배포 경로**: Amazon Bedrock, 오픈 웨이트(SGLang·vLLM), SageMaker AI, Claude Code·Codex·OpenCode·Kiro.
- **데이터**: Bedrock에서는 제로 데이터 보존, 프롬프트·출력 미저장·미학습, Nitro System 기반 무운영자 접근.
- **라이선스 주의**: `Amazon Ergo Open-Weights License`(OSI 표준 아님). 무료로 실행·수정·재배포·상용 제품 탑재가 가능하지만 다음이 붙습니다.
  - 라이선스 사본 포함, 허용 사용 정책(AUP) 준수, 학습 데이터 역추출 시도 금지.
  - **모델을 서비스로 제공하는 사업자(MaaS)이면서 최근 12개월 매출이 $20M을 넘으면 아마존과 별도 서면 계약**이 필요합니다. 내부 사용, 연구, 자사 제품 기능에 쓰는 경우는 예외입니다.
  - 자체 호스팅 시 런타임 데이터 보호와 통제는 사용자 책임입니다.

## 10분 점검

1. 에이전트마다 신원이 따로 있는가 — 역할 공유는 CloudTrail에서 구분이 안 됩니다.
2. 모델 호출에 달러 한도가 걸려 있는가 — 한도는 사고 후가 아니라 호출 전에 걸려야 합니다.
3. 차단 규칙이 에이전트 하네스 밖에 있는가 — 프롬프트 안에 있으면 모델이 건너뛸 수 있습니다.

```bash
# 읽기 전용 점검 (AWS CLI v2, 변경 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-reinvent-2026-agent-guardrails-iam/check_agent_guardrails.sh
bash check_agent_guardrails.sh                    # 기본 점검
bash check_agent_guardrails.sh --cluster my-eks   # EKS Pod Identity까지
bash check_agent_guardrails.sh --csv > guardrails.csv
```

같은 폴더의 `greenlight_rules_example.md`는 Greenlight에 넣을 자연어 규칙 **초안 예시**입니다. 공식 문법이 아니라 요구사항 정리용 문장이므로, 실제 정책은 승인 전에 콘솔에서 검증하세요.

## 출처

- aboutamazon.com — *AWS re:Invent 2026: AI innovations, AWS news and launches* (2026-12-02 갱신)
- aws.amazon.com/whats-new — *AWS Greenlight (Preview)* (2026-12-01), *Amazon Bedrock Gateway and smart routing are now available in gated preview* (2026-12-01)
- aws.amazon.com/greenlight — 제품 페이지·FAQ (2026-12-01)
- aboutamazon.com — *AWS Greenlight lets organizations trust AI agents with their most complex work* (2026-12-01)
- aws.amazon.com/whats-new — *AWS Identity and Access Management (IAM) announces support for agent and workload identity (preview)*, *Amazon EKS announces support for agent and workload identity (Preview)* (각 2026-12-01)
- aboutamazon.com/amazon-ergo — *Introducing Amazon Ergo* (2026-12-01)
- huggingface.co/Amazon-FMR/Ergo — `LICENSE.md`(*Amazon Ergo Open-Weights License*, AUP 2026-12-01)
