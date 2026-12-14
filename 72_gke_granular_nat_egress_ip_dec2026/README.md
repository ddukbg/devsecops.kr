# GKE granular NAT — 프록시 없이 네임스페이스별 고정 Egress IP

[한국어](README.md) | [English](README_en.md)

> Google Cloud Blog 「GKE granular NAT: Predictable egress IPs for every namespace, with no proxy fleets」(2026-12-14, Udit Bhatia·Zihong Zheng) · GKE 문서 「Configure GKE Granular NAT」·「About GKE Granular NAT」(Last updated 2026-12-03, Preview) · GKE release notes 2026-11-18 · 정리 기준일 2026-12-15

## 한 줄 요약

파드가 어느 노드로 옮겨가든 **네임스페이스마다 정해진 Egress IP 하나**를 내보낼 수 있게 됐습니다. Cloud NAT의 소스 기반 NAT 규칙 위에 GKE Dataplane V2를 직접 연결해서, `CloudNATGateway`와 `TrafficSelector` **CRD 두 개**로 공인 IP 또는 사설 NAT 서브넷을 네임스페이스에 묶습니다. 프록시 파드도, `ip-masq-agent` CIDR 예외 설정도 필요 없습니다.

2026년 12월 14일(UTC) 구글 클라우드 블로그로 **Preview** 공개됐습니다. 실제 기능은 GKE release notes 기준 2026년 11월 18일부터 Preview로 제공됐습니다.

## 왜 필요했나 — 노드 단위 NAT의 한계

파드는 노드를 옮겨 다니고 파드 IP는 짧게 살다 바뀝니다. 노드 단위 Cloud NAT는 **한 노드의 모든 파드를 클러스터 공유 IP 하나로** 뭉치기 때문에, 파드가 서로 다른 네임스페이스에서 와도 상대 방화벽은 어느 애플리케이션인지 구분하지 못합니다.

PG·파트너 API·규제 대상 온프레미스 DB는 출처 IP allowlist를 요구합니다. 그래서 지금까지는 **네임스페이스마다 egress 프록시 플릿**을 따로 돌리거나 서드파티 CNI egress 게이트웨이를 붙였고, 그만큼 네트워크 홉·운영 부담·처리량 병목이 붙었습니다.

## 무엇이 바뀌나 — 클러스터 스코프 CRD 두 개

| 리소스 | API | 범위 | 만드는 팀 | 하는 일 |
| --- | --- | --- | --- | --- |
| `CloudNATGateway` | `networking.gke.io/v1` | 클러스터 스코프 | 네트워크·플랫폼 팀 | Cloud Router에 GKE 관리형 Cloud NAT 게이트웨이(`Public`/`Private`)를 프로비저닝하거나, 기존 고객 관리형 게이트웨이에 클러스터를 연결 |
| `TrafficSelector` | `networking.gke.io/v2` | 클러스터 스코프 | 클러스터 운영·앱 팀 | `namespaceSelector`로 대상 파드를 고르고, 목적지 CIDR(`0.0.0.0/0` 또는 사내망 등)과 함께 어떤 NAT IP·서브넷으로 내보낼지 지정 |

`TrafficSelector`는 annotation으로 IP를 바인딩합니다.

```yaml
apiVersion: networking.gke.io/v2
kind: TrafficSelector
metadata:
  name: payments-egress
  annotations:
    cloud.google.com/cloud-nat: '{"nat-external-ips":"nat-ip-payments"}'   # private NAT 는 {"nat-subnet":"SUBNET_NAME"}
spec:
  action:
    kind: CloudNATGateway
    name: cloud-nat-public-managed
  subject:
    pods:
      namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: payments
  egress:
    to:
      ipBlock:
        cidrs:
        - 0.0.0.0/0
```

## 패킷은 네 단계로 나갑니다

1. **워크로드 식별** — 노드 안에서 Dataplane V2가 파드 트래픽에 `namespace=payments` 같은 키-값 선택자를 붙입니다(granular NAT를 쓰지 않아도 항상 있는 동작입니다).
2. **노드 단위 변환(링크로컬 SNAT)** — `TrafficSelector` 규칙과 일치하면 노드의 eBPF 프로그램이 소스 IP를 파드 IP에서 **`169.254.32.0/20` 대역의 링크로컬 IP**로 바꿉니다. 네임스페이스마다 하나씩 배정됩니다.
3. **게이트웨이 규칙 매칭** — 패킷이 노드를 떠나 VPC로 들어가면 Cloud NAT가 그 링크로컬 IP로 프로그래밍된 NAT 규칙을 찾습니다.
4. **최종 변환** — Cloud NAT가 소스 IP를 게이트웨이의 공인 IP(public NAT) 또는 사설 NAT 서브넷의 내부 IP(private NAT)로 바꿉니다.

파드가 재시작하거나 다른 노드로 옮겨도 이 매핑은 자동으로 유지됩니다. 검증은 파드 안에서 나가는 IP를 보면 됩니다.

```bash
$ kubectl exec -n payments deploy/payment-service -- curl -s https://api.ipify.org
203.0.113.10
$ kubectl exec -n batch deploy/feed-scraper -- curl -s https://api.ipify.org
203.0.113.1
```

## 켜는 순서

```bash
# 1) 클러스터에서 기능 켜기 + 리전 고정 IP 예약 (Standard 기준)
gcloud container clusters create my-cluster --region=us-central1 \
    --enable-dataplane-v2 --enable-granular-nat --network-suite=STANDARD
gcloud compute addresses create nat-ip-default nat-ip-payments --region=us-central1

# 2) Cloud Router 는 직접 만들어야 합니다 (GKE 가 만들어 주지 않습니다)
gcloud compute routers create my-router --network=my-vpc --region=us-central1

# 3) CloudNATGateway → TrafficSelector 순서로 적용
kubectl apply -f cloud-nat-public.yaml -f traffic-selector-payments.yaml
```

이미 있는 클러스터에 켤 때는 `gcloud container clusters update CLUSTER --enable-granular-nat`입니다. **단, Preview 동안은 기존 클러스터에 켜는 순간 모든 노드풀이 재생성됩니다.** 실행 중인 워크로드가 끊길 수 있으니 비운영 클러스터에서 먼저 확인하세요.

## 실무 요구 사항

| 항목 | 조건 |
| --- | --- |
| GKE 버전 | **1.37.1-gke.2611000 이상** (블로그 표기는 1.37+) |
| 데이터플레인 | **GKE Dataplane V2 필수** (`--enable-dataplane-v2`, `datapathProvider=ADVANCED_DATAPATH`) |
| 클러스터 | VPC-native. Standard·Autopilot 모두, 리전·존 클러스터 모두 지원 |
| 권한 | 클러스터에 `roles/container.admin`. Shared VPC면 호스트 프로젝트 관리자가 GKE 서비스 에이전트에 `roles/compute.networkAdmin` 부여 |
| Cloud Router | **직접 생성**. GKE가 대신 만들어 주지 않습니다 |
| 방화벽 | 노드를 대상으로 하는 allow 규칙에 source/destination을 명시했다면 **`169.254.32.0/20`을 포함**해야 합니다 |
| 라우팅 | public NAT로 처리할 CIDR마다 기본 인터넷 게이트웨이를 next hop으로 하는 정적 경로가 VPC에 있어야 합니다 |

## 제약과 함정

- **Preview 단계** — Pre-GA 약관이 적용되고, GA 일정·SLA·가격·성능 수치는 블로그와 문서 어디에도 없습니다.
- **기존 클러스터에 켜면 노드풀 전체 재생성** — Preview 기간의 동작입니다. 이게 이 기능에서 가장 먼저 확인할 항목입니다.
- **네임스페이스 단위까지만** — 같은 네임스페이스 안에서 파드나 서비스어카운트 단위로 IP를 나누는 라벨 선택자는 아직 없습니다. IP를 다르게 가져가려면 네임스페이스를 나눠야 합니다.
- **게이트웨이당 NAT 규칙 128개** — 네임스페이스 128개가 한 게이트웨이의 한도입니다. 넘으면 게이트웨이를 더 만들어야 합니다.
- **VPC 내부 대역은 목적지로 쓰지 않습니다** — 클러스터 VPC나 피어링된 VPC의 서브넷 대역을 `TrafficSelector` 목적지 CIDR로 넣으면 안 됩니다. Private NAT는 NCC 스포크나 하이브리드 NAT 연결에만 통합니다.
- **`ip-masq-agent`는 자동으로 꺼집니다** — granular NAT를 켜면 GKE가 매니지드 `ip-masq-agent` DaemonSet을 비활성화하고 `TrafficSelector`로 masquerade까지 관리합니다. 기존에 masquerade 예외를 직접 관리했다면 이전 계획이 필요합니다.
- **Cloud NAT 자체의 한도** — 포트 수, 연결 추적 등 표준 Cloud NAT 제약이 그대로 적용됩니다.

## 네 가지 배치 패턴

1. **파트너·PG allowlist용 네임스페이스별 공인 IP** — 같은 클러스터의 여러 네임스페이스에 각각 다른 고정 공인 IP를 주고, 상대 방화벽이 앱 그룹별로 따로 allow/deny 하게 합니다.
2. **하이브리드망용 전용 사설 NAT 서브넷** — Cloud Interconnect·Cloud VPN·NCC 구간에서 네임스페이스마다 사설 NAT 서브넷(`/29` 같은 작은 대역도 가능)을 붙여, IP 고갈이나 대역 중복 없이 온프레미스 방화벽이 앱 단위로 통제합니다.
3. **인터넷과 사내망 동시 분기** — 한 네임스페이스의 `0.0.0.0/0` 트래픽은 public 게이트웨이로, `10.200.0.0/24` 트래픽은 private 게이트웨이로 동시에 보냅니다. 목적지 인식 `TrafficSelector` 정책으로 처리합니다.
4. **여러 클러스터가 게이트웨이 공유** — 같은 리전·VPC의 여러 클러스터에 있는 `CloudNATGateway`를 기존 고객 관리형 Cloud NAT 게이트웨이로 향하게 해서, 같은 애플리케이션 네임스페이스가 어느 클러스터에서 돌든 같은 Egress IP 집합을 씁니다.

## 3분 점검 — `check_gke_granular_nat.sh`

읽기 전용입니다. 아무것도 만들거나 바꾸지 않고 조회만 합니다.

```bash
bash check_gke_granular_nat.sh                       # 현재 kubeconfig 컨텍스트
bash check_gke_granular_nat.sh --project P --location asia-northeast3 --cluster my-cluster
bash check_gke_granular_nat.sh --json                # CI·대시보드용
bash check_gke_granular_nat.sh --self-test           # 네트워크 없이 로직만 검증 (17/17)
```

확인하는 것: 클러스터 버전(`1.37.1` 이상), Dataplane V2(`ADVANCED_DATAPATH`), `CloudNATGateway`·`TrafficSelector` CRD 설치와 리소스 수, 각 `TrafficSelector`의 `cloud.google.com/cloud-nat` annotation과 목적지 CIDR, 매니지드 `ip-masq-agent` DaemonSet 존재 여부.

종료 코드: `0` 조건 충족 · `1` 확인 필요(경고) · `2` 사전 조건 미달 또는 도구 없음.

> 이 저장소를 만든 환경에는 gcloud·kubectl이 없어서 **실제 클러스터에 붙여 실행하지는 못했습니다.** `bash -n` 문법 검사, `--self-test` 17/17, 가짜 kubectl 픽스처로 출력·JSON 형식까지 확인했습니다.

## 확인한 것 / 확인하지 못한 것

**확인 (2026-12-15 직접 조회)**

- 블로그 본문·Figure 1/2·예제 명령·검증 출력 전체
- 문서의 필수 버전(`1.37.1-gke.2611000`), Dataplane V2, Cloud Router 수동 생성, 링크로컬 `169.254.32.0/20`, 게이트웨이당 NAT 규칙 128개, 네임스페이스 단위 한계, 기존 클러스터 노드풀 재생성 경고
- GKE release notes의 Preview 제공 시작일(2026-11-18)
- 2차 매체: Business Computing Journal(2026-12-14 18:05 UTC, 가격·성능·GA 일정 없음 명시), Patchwire(2026-12-14), daily.dev(2026-12-14), Medium/Chimbu Chinnadurai(2026-11-24)

**확인하지 못한 것**

- GA 일정, SLA, 별도 과금 여부, 네임스페이스·게이트웨이 규모별 성능 수치 — 어디에도 공개되지 않았습니다
- 128개 규칙을 넘길 때의 실제 동작(게이트웨이 분할 외 우회)
- 기존 클러스터 노드풀 재생성이 Autopilot에서 어떤 형태로 일어나는지
- 실제 클러스터에서의 실행 검증(위 스크립트 항목 참고)

## 출처

- Google Cloud Blog, 「GKE granular NAT: Predictable egress IPs for every namespace, with no proxy fleets」 (2026-12-14) — <https://cloud.google.com/blog/products/networking/gke-granular-nat>
- GKE 문서, 「Configure GKE Granular NAT」 (Preview, Last updated 2026-12-03) — <https://docs.cloud.google.com/kubernetes-engine/docs/how-to/configure-granular-nat>
- GKE 문서, 「About GKE Granular NAT」 (Preview, Last updated 2026-12-03) — <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/about-granular-nat>
- GKE release notes (new features), 2026-11-18 — <https://docs.cloud.google.com/kubernetes-engine/docs/release-notes-new-features>
- Business Computing Journal, 「Google Cloud Previews GKE Granular NAT To Give Platform Teams Namespace-Level Egress Control」 (2026-12-14) — <https://businesscomputingjournal.com/google-cloud-gke-granular-nat-namespace-egress-control/>
