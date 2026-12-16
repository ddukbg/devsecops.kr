# Kubernetes v1.38 릴리스 — 실무에 닿는 Stable 4선과 업그레이드 3관문 (2026-12-16)

[한국어](README.md) | [English](README_en.md)

쿠버네티스 **v1.38.0 정식 릴리스는 2026-12-16(UTC) 예정**입니다. 이 문서를 쓰는 시점(2026-12-16 09:00 KST)에 `kubernetes/kubernetes`의 최신 공개 태그는 **`v1.38.0-rc.1`(2026-12-10, Pre-release)** 이고 `v1.38.0` 태그는 아직 없으며 GitHub Releases의 `Latest`도 `v1.37.4`입니다. 그래서 이 정리는 **rc.1 CHANGELOG + 릴리스 공지 원고 + Sneak Peek** 기준이고, 정식 태그가 공개되면 달라진 항목을 이 문서에 반영합니다.

인스타그램 카드뉴스 77편의 상세 정리본입니다. 댓글에 `K8S138`을 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 릴리스 | `v1.38.0` 정식 2026-12-16(UTC) 예정 / 현재 공개 태그 `v1.38.0-rc.1`(2026-12-10) · `v1.38.0-rc.0`(12-04) |
| 규모 | **enhancement 69개** — Stable **12** · Beta **28** · Alpha **29** |
| Stable 핵심 | Pod 단위 자원 + 재시작 없는 리사이즈(`KEP-2837`·`KEP-5419`), DRA 파티셔너블 디바이스(`KEP-4815`), WatchList(`KEP-3157`), kubectl WebSocket(`KEP-4006`), kuberc v1(`KEP-3104`), DRA consumable capacity(`KEP-5075`), DRA device binding conditions(`KEP-5007`) |
| Beta 핵심 | Workload-aware scheduling의 Job 통합(`Job.spec.scheduling`, 게이트 `WorkloadWithJob` **기본 꺼짐**), gRPC probe TLS, CRI List 스트리밍, 컨테이너 stop signal, Windows CPU·메모리 affinity |
| Alpha 핵심 | **Dynamic Pods**(`pods/dynamic`, `DynamicContainers`), Deployment용 workload-aware scheduling(`WorkloadWithDeployment`), **EvictionRequest**(`KEP-4563`), 컨테이너별 ulimits, admission webhook 인증 |
| 업그레이드 3관문 | ① CRI `RuntimeConfig` cgroup driver 필수(`KEP-4033`) ② cgroup v1 기동 차단(`KEP-5573`) ③ admission webhook 가상 리소스 제외(`KEP-5793`) |
| 점검 | `check_k8s_138_upgrade_readiness.sh` (읽기 전용, `--self-test` 7/7) |

## 지금 상태: 정식 태그 전

- 2026-12-16 09:00 KST 기준 `repos/kubernetes/kubernetes/releases` 응답: 최신 `v1.38.0-rc.1`(prerelease `true`), `v1.37.4`가 Latest. `releases/tags/v1.38.0`은 404.
- 정식 일정은 `kubernetes.dev/resources/release`의 "Wednesday 16th December 2026: Week 16 — Kubernetes v1.38.0 released".
- 릴리스 공지 블로그(`kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/`)는 12-16 09:00 KST에 아직 404다. 원고는 `kubernetes/website` PR **#60595**(커밋 `e9cd5cf`)로 올라와 있고, 이 문서의 69/12/28/29 수치는 그 원고와 `CHANGELOG-1.38.md`를 대조한 값이다.
- **미확인으로 남긴 것**: 정식 `v1.38.0`의 확정 CHANGELOG(태그 공개 전), rc.1 이후 추가·되돌림, Stable 12개 중 이 문서가 싣지 않은 5개(IP/CIDR 검증, conformance 테스트 표기, kubernetes-mixin 저장소 이전, ktesting 공개 등 릴리스 운영 항목).

## Stable로 올라오는 것

### Pod 단위 자원 + 재시작 없는 리사이즈 (`KEP-2837`, `KEP-5419`)

컨테이너마다 requests/limits를 적는 대신 `spec.resources`에 **Pod 예산 하나**를 적고 컨테이너가 그 안에서 나눠 씁니다(CPU·메모리·hugepages). 같은 필드를 `/resize` 서브리소스로 바꾸면 **파드를 다시 만들지 않고** 조정됩니다. 둘 다 GA이고 Linux 노드에서 기본 활성입니다.

### DRA 파티셔너블 디바이스 (`KEP-4815`)

GPU를 **통째로** 잡지 않고 파티션 단위로 광고·할당합니다. DRA 드라이버가 `ResourceSlices`에 "이 디바이스는 이렇게 쪼갤 수 있다"를 적고, 스케줄러는 물리 디바이스 안에 들어가는 조합만 냅니다. 게이트 `DRAPartitionableDevices`는 **잠금(locked on)** 됩니다. 릴리스 공지가 드는 대표 사례는 **NVIDIA MIG 파티션 온디맨드 생성**과 **멀티호스트 TPU**입니다.

### WatchList — informer가 LIST 대신 스트림으로 (`KEP-3157`)

informer의 첫 목록을 **한 번의 LIST 응답**으로 받지 않고 watch 캐시에서 스트리밍합니다. `WatchList`·`WatchListClient` 두 게이트가 GA로 잠깁니다. API 서버가 큰 목록을 한 번에 만들지 않아도 되니, 노드 수가 많은 클러스터에서 컨트롤러 재시작·캐시 재구축 때의 부담이 줄어드는 방향입니다.

### kubectl WebSocket 고정 (`KEP-4006`) · kuberc v1 (`KEP-3104`)

- `kubectl exec`·`attach`·`cp`는 v1.30부터, `port-forward`는 v1.31부터 SPDY 대신 WebSocket을 먼저 씁니다. v1.38에서 **Stable**이 되면서 API 서버·kubelet 쪽 게이트를 끌 수 없게 되고, **`KUBECTL_REMOTE_COMMAND_WEBSOCKETS`·`KUBECTL_PORT_FORWARD_WEBSOCKETS` 환경변수는 제거**됩니다(설정해도 효과 없음).
- `kuberc`는 kubectl 사용자 설정(별칭·기본 플래그·크리덴셜 플러그인 정책)을 kubeconfig에서 분리합니다. v1.33 Alpha → v1.34 Beta → **v1.38 Stable**. `kubectl.config.k8s.io/v1`에는 크리덴셜 플러그인 allowlist의 **`name` 필드가 없습니다**(v1.36부터 deprecated). `name:`을 쓰고 있다면 `command:`로 바꿔야 합니다.

## Beta · Alpha — AI 워크로드가 먼저 볼 것

| 단계 | 기능 | 실무 의미 | 켜는 방법 |
| --- | --- | --- | --- |
| Beta | **Workload-aware scheduling (WAS)** | 갱 스케줄링·토폴로지 제약·공유 ResourceClaim을 **`Job.spec.scheduling`** 으로 표현합니다. 갱 스케줄링·WAS preemption은 v1.37에서 Beta였고, v1.38은 토폴로지 인식·`CompositePodGroup`·Job 통합을 Beta로 올립니다 | `WorkloadWithJob` 게이트 — **beta지만 기본 비활성**. WAS는 v1.38에서도 opt-in |
| Alpha | **Dynamic Pods** | 실행 중인 Linux 파드에 **일반 컨테이너를 추가·삭제**합니다. 단기 작업마다 파드를 새로 만들던 AI 에이전트 워크로드가 파드를 재사용할 수 있습니다 | `DynamicContainers`(+ 볼륨은 `DynamicNodeLocalEphemeralVolumes`) 게이트, `pods/dynamic` 서브리소스 |
| Alpha | **EvictionRequest** | 퇴거 전에 애플리케이션이 **마이그레이션·정리를 끝낼 시간**을 갖는 조정형 퇴거입니다. PDB를 대체하지 않고, responder가 없거나 실패하면 기존 API eviction으로 넘어갑니다 | `EvictionRequestAPI` 게이트 + alpha API 그룹 |
| Alpha | Deployment용 WAS | `Deployment.spec.scheduling`으로 갱·토폴로지·disruption mode·공유 claim | `WorkloadWithDeployment` 게이트(기본 비활성) |

주의: **`pods/dynamic`의 update 권한은 기본 `admin`·`edit`·`view` 롤에 없습니다.** 파드를 동적으로 바꿀 워크로드·에이전트에는 권한을 명시적으로 부여해야 하고, 그만큼 파드 스펙 변경 권한이 넓어지는 것을 감수해야 합니다.

## 업그레이드 전 필수 확인

### ① cgroup driver는 이제 런타임이 보고한다 (`KEP-4033`, `kubernetes/kubernetes#136731`)

v1.37 이하 kubelet은 설정 파일의 `cgroupDriver`로 cgroup driver를 정했습니다. v1.38 kubelet은 **CRI `RuntimeConfig` RPC가 보고하는 값**을 씁니다.

- kubelet 설정의 **`cgroupDriver` 필드는 deprecated이고, `LegacyCgroupDriverFallback`(임시) 게이트를 켜지 않으면 거부**됩니다.
- 그래서 v1.38 노드는 사실상 **컨테이너 런타임이 kubelet보다 먼저 떠 있어야** 합니다. 런타임에서 값을 못 받으면 kubelet은 노드 등록 전에 에러로 종료합니다.
- kubeadm은 더 이상 `cgroupDriver`를 `systemd`로 기본 설정하지 않고, preflight에서 런타임이 이 RPC를 지원하지 않으면 에러를 냅니다.
- 구버전 런타임(예: 이 RPC가 없는 CRI 구현)을 쓰는 노드는 **런타임을 먼저 올린 뒤** kubelet을 올리는 순서가 필요합니다.

### ② cgroup v1 노드는 기동부터 막힌다 (`KEP-5573`)

v1.35부터 cgroup v1 노드에서는 `failCgroupV1: false`를 넣지 않으면 kubelet이 뜨지 않습니다. 이 옵션은 v1.38에도 남아 있지만 **임시 우회**이고, cgroup v1 지원 제거는 예고된 다음 단계입니다. 업그레이드 전에 노드가 cgroup v2인지 확인하고, v1이면 마이그레이션 계획을 먼저 세우세요.

### ③ admission webhook은 인증·인가 검토 요청을 받지 않는다 (`KEP-5793`)

v1.37부터 `ExcludeAdmissionWebhookVirtualResources` 게이트가 **기본 on**입니다. 이 상태에서는 validating·mutating 웹훅이 **TokenReview / SelfSubjectReview / SubjectAccessReview / SelfSubjectAccessReview / LocalSubjectAccessReview / SelfSubjectRulesReview** 로 오는 (가상) 쓰기 요청을 받지 않습니다. 웹훅 규칙에 이 리소스를 넣어두면 **deprecation 경고**가 나고, 기존 설정 중 해당되는 것은 API 서버가 기동 시 로그로 남깁니다. 이 요청을 보고 무언가 하던 웹훅이 있다면 게이트를 잠시 끌 수는 있지만, Stable이 되면 **잠금**될 예정입니다.

### ④ Pod 단위 자원 + 스왑 (`KEP-2837`)

cgroup v2 + `LimitedSwap` 노드에서 Pod 단위 자원을 쓰면, v1.38 kubelet은 **Pod 단위 메모리 설정으로 스왑 한도를 계산**합니다. **Pod의 memory request와 limit이 같으면 그 파드와 안의 모든 컨테이너가 스왑을 전혀 못 받습니다**(컨테이너가 더 낮은 request를 적어도 마찬가지). 스왑에 기대는 워크로드가 있다면 업그레이드 전에 확인해야 합니다.

### ⑤ 그 밖에 조용히 지나가기 쉬운 변화

- **`KUBECTL_*_WEBSOCKETS` 환경변수 제거** — CI 스크립트에 남아 있으면 지우세요(동작은 동일).
- **kuberc `name` → `command`** — v1 API에서 `name`이 빠집니다.
- **DRA consumable capacity·device binding conditions도 Stable** — DRA 드라이버/스케줄러 조합을 쓰고 있다면 드라이버 쪽 요구사항을 확인하세요.
- **Windows 노드 메모리 메트릭 의미 변경** — `node_memory_working_set_bytes` 계열이 working set 대신 **committed memory**를 보고합니다. 대시보드·알림 임계값·메모리 기반 오토스케일이 함께 올라 보일 수 있습니다.

## 점검 스크립트

읽기 전용입니다. 클러스터·파일을 바꾸지 않고, 판정만 출력합니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/77_kubernetes_v1_38_release_dec2026/check_k8s_138_upgrade_readiness.sh
bash check_k8s_138_upgrade_readiness.sh --self-test    # 판정 규칙 7건 확인
bash check_k8s_138_upgrade_readiness.sh                 # 이 호스트 점검(기본 경로)
bash check_k8s_138_upgrade_readiness.sh --kubelet-config /var/lib/kubelet/config.yaml \
     --kuberc ~/.kube/kuberc --manifests ./deploy --env-files ./ci --json
```

확인 항목: ① kubelet 설정·kubeadm 플래그의 `cgroupDriver` ② 노드 cgroup 버전(`/sys/fs/cgroup`) ③ CI·스크립트의 `KUBECTL_*_WEBSOCKETS` ④ kuberc allowlist의 `name` ⑤ 매니페스트·웹훅 설정의 TokenReview·SubjectAccessReview 계열 ⑥ `LimitedSwap` 설정과 Pod 단위 `resources` 사용.

## 출처

- Kubernetes Blog, **Kubernetes v1.38 Sneak Peek**, 2026-11-23 — https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/
- `kubernetes/kubernetes` **CHANGELOG/CHANGELOG-1.38.md** (rc.1 시점) — https://github.com/kubernetes/kubernetes/blob/master/CHANGELOG/CHANGELOG-1.38.md
- `kubernetes/website` PR **#60595** 릴리스 공지 원고(69 enhancements / 12·28·29, WAS·Dynamic Pods 본문)
- Kubernetes Contributors, **Kubernetes v1.38 Release Information** — https://www.kubernetes.dev/resources/release/
- GitHub Releases — https://github.com/kubernetes/kubernetes/releases
- KEP: 2837(Pod level resources) · 5419(In-place Pod-level resize) · 4815(DRA partitionable) · 5075(DRA consumable) · 5007(DRA binding) · 3157(WatchList) · 4006(SPDY→WebSocket) · 3104(kuberc) · 4033(cgroup driver from CRI) · 5573(cgroup v1 제거) · 5793(manifest based admission) · 4563(EvictionRequest) · 5972/6395(Dynamic Pods)

정리 기준일 2026-12-16. 정식 `v1.38.0` 릴리스 노트가 공개되면 이 문서와 스크립트 판정 근거를 그 기준으로 갱신합니다.
