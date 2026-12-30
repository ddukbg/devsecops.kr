# Kubernetes v1.38 — API 서버 쓰기 처리량을 올린 방법: 할당 줄이기 (2026-12-29 공식 블로그) (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> 2026-12-30 19:55 KST 발행 · 인스타그램 [https://www.instagram.com/p/DhkfJ4yI7-U/](https://www.instagram.com/p/DhkfJ4yI7-U/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/DhkfiN-k8HI) → [2/3](https://www.threads.com/@devsecops.kr/post/DhkfrJqkyiR) → [3/3](https://www.threads.com/@devsecops.kr/post/DhkfznykyrM) · DM 키워드 `K8SAPI`

쿠버네티스 공식 블로그가 2026년 **12월 29일** 올린 **"Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations"**(Marek Siarkowicz·Jeffrey Ying, Google)를 정리했습니다. 대형 클러스터가 느려지면 보통 `etcd` 탓부터 하지만, 글은 실제 병목이 **`kube-apiserver`의 Go GC 할당 벽(≈6~8 GB/s)** 이라고 짚습니다. v1.38은 요청당 할당을 줄여 `etcd`를 바꾸지 않고도 Pod 객체의 건강한 쓰기 상한을 **1,800 → 4,800 QPS(2.7배)** 로 올렸습니다.

> **77편 `K8S138`(2026-12-16, v1.38 릴리스 개요 — Stable 4선 + 업그레이드 3관문)과 다른 자료입니다.** 이 문서는 77편 이후 공식 블로그에 올라온 **v1.38 쓰기 처리량 심층 글(12.29)** 과 12월 신기능 글 4개(12.16·17·22·23)를 다룹니다. 릴리스 전체 개요와 업그레이드 관문은 77편을 보세요.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 원문 | [Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations](https://kubernetes.io/blog/2026/12/29/kubernetes-v1-38-api-server-write-throughput/) (2026-12-29, Marek Siarkowicz·Jeffrey Ying, Google) |
| 통념 vs 실제 | 느리면 `etcd` 탓 → 실제로는 `kube-apiserver`가 작은 패치에도 객체 전체를 decode→convert/merge→validate→encode 하며 **원본의 최대 150배** 할당 → Go GC가 ≈6~8 GB/s에서 멈춤 |
| v1.38 개선 | 요청당 평균 할당 **-30%** · update/patch **-40%** · watch **-73%** |
| 실측(1,000 writes/s) | 메모리 할당 4.66 → 2.88 → **1.69 GB/s(-64%)** · API 서버 CPU 15.6 → 10.6 → **7.1 cores(-54%)** · P50/P99 패치 지연 33/98 → 23/92 → **14/51 ms** |
| 쓰기 상한 | **1,800 → 3,000 → 4,800 QPS**(v1.36→v1.37→v1.38, 2.7×) · `etcd`는 변경 없음 |
| 스케일 테스트 | 5,000노드 테스트의 Pod 리소스 총량 **1.5 GB → 4.5 GB(3×)** |
| 기본 켜짐 | `WatchCacheStallResume`(KEP-6268, watcher 강제 종료 **100× 감소**) · `ConsistentGetFromCache`(Beta) — v1.38 `kube-apiserver`에서 기본 활성 |
| 함께 본 12월 글 | Workload-Aware Scheduling Core Beta(12.17) · Seccomp profiles from OCI registries Alpha(12.22) · Per-Pod PID Limits Alpha(12.23) · Dynamic Pods Alpha(12.16 릴리스 블로그) |
| 점검 스크립트 | [`check_k8s_apiserver_pressure.sh`](check_k8s_apiserver_pressure.sh) (`--self-test` 15/15, 읽기 전용·네트워크 없음·kubectl 불필요) |
| DM 키워드 | `K8SAPI` |

## 1. 왜 느려지나 — 객체 전체를 매번 다시 만드는 API

- 쿠버네티스는 스케줄러가 `spec.nodeName`을 쓰거나 kubelet이 컨테이너 상태를 바꾸는 식으로 **작은 변경을 계속 전파**합니다. reconciling 설계라서 거의 항상 **객체 전체**를 전파합니다.
- 작은 Pod status 패치 하나에도 `kube-apiserver`는 **decode → merge → validate → encode**를 저장 경로와 watch 전송 경로 양쪽에서 합니다. 이때 **원본 크기의 최대 150배**를 할당합니다(예: 수십 KB짜리 실제 Pod → 패치 한 번에 MB 단위).
- 옛날 웹서버 시절엔 문제가 아니었지만, sidecar·volume·스케줄링 규칙·DRA·status·Server-Side Apply 메타데이터가 쌓이면서 프로덕션 Pod가 수십 KB에 이르고, init 컨테이너·probe·readiness gate가 패치 횟수를 늘립니다.
- **Go GC 천장**: 코어 수와 무관하게 Go 런타임은 지속 할당 **≈6~8 GB/s**에서 멈춥니다. 그 속도에서는 GC sweep 단계의 atomic CAS 경합이 CPU 대부분을 먹습니다. `GOGC`를 올리면 힙만 커지고, `kube-apiserver` replica를 늘려도 각 replica가 `etcd`를 watch하고 모든 write를 디코드해 **watch cache를 메모리에 복제**하므로 한계가 미뤄질 뿐입니다.
- 그래서 쓰기 QPS를 올리려면 **write당 할당 바이트를 줄여야** 합니다.

### Sticky degradation — 한 번 넘어가면 스스로 더 느려짐

할당 한계에 닿으면 평상시 경로 밖의 fallback이 켜지면서, 천장에서 처리량이 **절반**으로 떨어지고 외부 트래픽이 2~3배 줄기 전까지 빠져나오지 못합니다. 글은 세 경로를 듭니다.

1. **etcd 직접 list fallback** — watch cache가 `etcd`보다 **3초 이상** 뒤처지거나 과거 pagination 스냅샷이 없으면, list가 캐시를 건너뛰고 클라이언트 요청마다 모든 객체를 디코드합니다.
2. **낙관적 동시성 충돌 재시도** — watch cache 지연으로 stale read가 생기면 `GuaranteedUpdate`가 충돌할 때마다 원본 객체를 다시 fetch·decode 해 **2·3·10배** 더 일합니다.
3. **watcher 강제 종료** — 느리거나 막힌 watch 채널이 dispatch 예산을 쓰면 `kube-apiserver`가 스트림을 끊고, 클라이언트·informer가 비싼 재연결·전체 re-list에 빠집니다.

## 2. v1.38이 한 일

### 할당 직접 줄이기 (happy path)

- **WatchList GA (KEP-3157)** — watch로 첫 목록을 스트림으로 받습니다. `WatchList`·`WatchListClient` 게이트는 **locked on**(끌 수 없음). watch 이벤트 전달의 `DeepCopy` 제거, watch cache 반복자 스트리밍, 필터 초기 이벤트 인덱스 조회, storage watch의 `WithPrevKV` 비활성(삭제 시 이전 객체 디코드 제거).
- **Server-Side Apply** — `managedFields`가 write-path 할당의 절반 이상이었습니다. live conversion 생략으로 update 할당 -20%, strategic merge patch에서 패치된 최상위 필드만 변환해 patch -30%. v1.38은 `managedFields` 문자열을 **Go string interning**으로 공유하고, **KEP-5958**로 클라이언트·컨트롤플레인 informer가 아예 가져오지 않게 할 수 있습니다. interning만으로 Protobuf watch 할당 -30%, mutating 요청 최대 -15%.
- **Declarative validation · CEL admission** — zero-copy unsafe struct 변환으로 update/patch 바이트 -10%, 스칼라 박싱 제거로 update `allocs/op` -10%, 불필요한 `resource.Quantity.DeepCopy` 제거. CEL `ObjectVal` 수정으로 ValidatingAdmissionPolicy 할당 -20%.

### 측정 도구

- **`BenchmarkRequestCost`** — in-process `kube-apiserver` + `etcd`, reflection·informer 캐시 예열, `GuaranteedUpdate` 단락 방지, 프레임 수로 watch 종료. 132개 JSON·Protobuf 시나리오(+CBOR·Table)에서 `B/op`·`allocs/op`·wire bytes·retained heap을 기록해 **PerfDash**로 내보냅니다.
- **ClusterLoader2 `write-throughput`**(`kubernetes/perf-tests`) — Pod 1만 개 시드, cluster-wide watcher, patch 부하, Go 할당률·GC mark-assist CPU·etcd 지연·watch cache lag·watcher 종료 수집.

### BenchmarkRequestCost — 요청당 할당(B/op) v1.37 → v1.38

| API Verb | Format | v1.37 B/op | v1.38 B/op | 변화 |
| --- | --- | --- | --- | --- |
| watch | protobuf | 2,217.2 KiB | 593.8 KiB | **-73.2%** |
| watch | json | 2,337.0 KiB | 1,317.0 KiB | -43.6% |
| deletecollection | protobuf | 240.65 MiB | 130.00 MiB | **-46.0%** |
| delete | protobuf | 307.7 KiB | 180.6 KiB | -41.3% |
| patch | protobuf | 1,234.5 KiB | 758.2 KiB | **-38.6%** |
| patch | json | 1,278.4 KiB | 799.0 KiB | -37.5% |
| update | protobuf | 958.5 KiB | 601.1 KiB | **-37.3%** |
| update | json | 1,022.5 KiB | 644.8 KiB | -36.9% |
| create | protobuf | 704.3 KiB | 586.9 KiB | -16.7% |
| get | protobuf | 129.8 KiB | 78.1 KiB | -39.8% |
| list | protobuf | 538.3 KiB | 502.9 KiB | -6.6% |

### Write throughput 실측 — 1,000 writes/s (30 KB Pod 1만 개 · cluster-wide watcher 10개 · `GOGC=100`)

| 릴리스 | 달성 writes/s | 메모리 할당률 | write당 할당(vs 30 KB Pod) | API 서버 CPU | 패치 지연 P50 / P99 | watch 처리량 |
| --- | --- | --- | --- | --- | --- | --- |
| v1.36 | 991/s | 4.66 GB/s | 4,550 KiB (152×) | 15.6 cores | 33 / 98 ms | 289 MB/s |
| v1.37 | 995/s | 2.88 GB/s (-38%) | 2,776 KiB (93×) | 10.6 cores (-32%) | 23 / 92 ms | 290 MB/s |
| v1.38 | 1,020/s | **1.69 GB/s (-64%)** | **1,627 KiB (54×)** | **7.1 cores (-54%)** | **14 / 51 ms** | 298 MB/s |

### Healthy write-throughput ceiling — GC 포화 시점 (`c4d-standard-96`, `GOGC=100`, 30 KB Pod 1만 개, Protobuf watcher 10개)

| 릴리스 | 건강한 QPS 상한 | 달성 writes/s | 상한에서 할당률 | write당 할당 | API 서버 CPU | 패치 지연 P50/P99 | watch 처리량 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| v1.36 | 1,800 QPS | 1,787/s | 8.23 GB/s | 4,472 KiB | 27.1 cores | 35 / 98 ms | 523 MB/s |
| v1.37 | 3,000 QPS (+67%) | 2,983/s | 8.41 GB/s | 2,724 KiB | 33.4 cores | 29 / 97 ms | 874 MB/s |
| v1.38 | **4,800 QPS (+60%)** | 4,753/s | 7.77 GB/s | 1,586 KiB | 32.3 cores | 16 / 49 ms | 1,390 MB/s |

- 모든 릴리스가 **≈8 GB/s Go GC 할당 벽** 근처에서 한계에 닿습니다. `Max QPS ≈ Alloc Ceiling / Alloc per Write` 관계가 거의 1:1로 확인됐습니다.
- 상한에서 v1.38은 watch 이벤트를 **1.39 GB/s** 스트리밍하면서 패치 P99 **50ms 미만**을 유지합니다.

### 악화 경로 제거

- **충돌 재시도를 캐시에서** — write `TXN`이 충돌하면 watch cache가 필요한 revision에 도달할 때까지 기다렸다가 **이미 디코드된 객체를 immutable B-tree 스냅샷에서** 읽습니다. TXN 지연은 늘지만 지속 처리량이 크게 올라가고, 충돌 비율이 테스트마다 5~100%로 튀던 것이 **15% 수준으로 예측 가능**하게 됐습니다. `ConsistentGetFromCache` **Beta**, v1.38 `kube-apiserver` 기본 활성.
- **멈춘 watcher의 재연결 폭풍 막기** — `WatchCacheStallResume`(**KEP-6268**)으로 `etcd`의 synced/unsynced watcher 모델을 watch cache에 도입. watcher 버퍼가 차면 **unsynced로 표시해 정상 watcher를 막지 않고**, watch cache 기록에서 백그라운드로 따라잡은 뒤 같은 연결로 live 스트림에 복귀합니다. `410 Gone`은 resume 위치가 히스토리 창을 벗어났을 때만. **watcher 강제 종료 100× 감소**. v1.38 기본 활성.
- **4.5 GB Pod 리소스 마일스톤** — 5,000노드 테스트가 20 KB(3 GB) → 30 KB Pod로 **4.5 GB**까지 올라갔고(v1.37의 3배), 이제 `kube-apiserver` 쓰기 처리량은 병목이 아닙니다. 다음 병목은 `clusterloader2` 최적화, `etcd` 용량 테스트 쿼터 20 GiB→32 GiB, gzip 압축 list 지연, `kube-scheduler` 할당 압박입니다.

### 남은 과제

`kube-apiserver`는 여전히 작은 변경에도 **객체 전체**를 디코드·인코드합니다. **KEP-6404 Potential Future Extensions**가 `status`·`spec.nodeName` 같은 작은 subtree만 바뀔 때 O(object size) 작업을 줄이고 `managedFields`를 없애는 다음 단계를 다룹니다.

## 3. 12월 공식 블로그에 더 올라온 v1.38 (겹치지 않는 것만)

| 날짜 | 글 | 상태 | 핵심 |
| --- | --- | --- | --- |
| 12.17 | [Workload-Aware Scheduling Core Is Now Beta](https://kubernetes.io/blog/2026/12/17/kubernetes-v1-38-workload-aware-scheduling/) | Beta | topology-aware·CompositePodGroup·controller integration API·Job 통합이 Beta, Deployment 통합은 Alpha. **전부 opt-in**(기본 꺼짐), `scheduling.k8s.io/v1beta1` API group 필요. Job은 `spec.scheduling`. gate: `GenericWorkload`·`TopologyAwareWorkloadScheduling`·`CompositePodGroup`·`WorkloadWithJob`·`WorkloadWithDeployment`. GA는 v1.39 목표 |
| 12.22 | [Seccomp profiles from OCI registries (alpha)](https://kubernetes.io/blog/2026/12/22/kubernetes-v1-38-seccomp-profiles-from-oci-registries-alpha/) | Alpha | `SecurityProfileOCI` gate. `seccompProfile.type: OCI` + `oci.ref`를 **digest(sha256/384/512)로 고정**(tag·registry 없는 ref는 API 서버가 거부). 런타임이 노드 기본 프로필과 **교집합 병합** → 레지스트리 프로필은 더 엄격하게만 만들 수 있음. CRI-O v1.38 지원, containerd 작업 중. privileged 컨테이너 불가, `baseline`/`restricted` PSS 거부, **v1.38 미만 kubelet에 `nodeName`으로 붙이면 Unconfined로 실행** |
| 12.23 | [Per-Pod PID Limits in Alpha](https://kubernetes.io/blog/2026/12/23/kubernetes-v1-38-per-pod-pid-limits/) | Alpha | `PerPodPIDLimit` gate. `spec.resources.limits.pids`(128~16384, **limit 전용** — `requests.pids` 거부). kubelet은 Pod 한도와 노드 `podPidsLimit` 중 **낮은 값**을 적용(초과 요청 시 `PIDLimitCapped` 경고). **Linux + cgroup v2만**(cgroup v1·Windows는 거부). LimitRange 미지원, `status.resources` 미보고. gate 끄고 kubelet 재시작 시 `limits.pids` Pod는 Failed |
| 12.16 | [The Lotus of the Heart (릴리스 블로그)](https://kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/) 중 Alpha: Dynamic Pods | Alpha | `pods/dynamic` 서브리소스. `DynamicContainers` gate로 **실행 중인 Linux Pod에 일반 컨테이너 추가·삭제**, `DynamicNodeLocalEphemeralVolumes`로 emptyDir·configMap·secret 같은 노드 로컬 임시 볼륨까지. AI 에이전트처럼 짧은 작업 컨테이너를 자주 띄우는 워크로드용(KEP-5972·6395) |

## 4. 업그레이드 전에 확인할 세 가지

1. **클라이언트가 watch를 Protobuf로 받는지 확인**
   - `WatchList`·`WatchListClient`는 GA로 잠겨 되돌릴 수 없습니다.
   - 절감 수치는 Protobuf 기준. JSON watch는 -43.6%(protobuf -73.2%), JSON patch -37.5%, JSON update -36.9%로 폭이 작습니다.
2. **업그레이드 전에 기준선부터 찍기**
   - 같은 부하로 API 서버의 **할당률(`go_memstats_alloc_bytes_total` 증가율)·CPU·패치 P99 지연·watcher 종료 수**를 비교하세요. 이 저장소의 스크립트로 두 스냅샷의 할당률을 6~8 GB/s 천장과 비교할 수 있습니다.
   - `WatchCacheStallResume`·`ConsistentGetFromCache`는 v1.38에서 **기본 켜짐**이라 업그레이드만으로 적용됩니다.
3. **Beta·Alpha gate는 스테이징에서 먼저**
   - WAS gate는 전부 기본 꺼짐 + `scheduling.k8s.io/v1beta1` API group을 API 서버에 켜야 합니다(`--runtime-config=scheduling.k8s.io/v1beta1=true`).
   - `PerPodPIDLimit`: gate를 끄고 kubelet을 재시작하면 `limits.pids`가 있는 실행 중 Pod가 **Failed**가 됩니다. Linux cgroup v2 노드만.
   - `SecurityProfileOCI`: `type: OCI` Pod를 v1.38 미만 kubelet에 `nodeName`으로 직접 붙이면 **seccomp 없이 Unconfined**로 실행됩니다.
   - 업그레이드 관문(cgroupDriver·failCgroupV1·웹훅 TokenReview 등)은 **77편 `K8S138`** 문서를 보세요.

## 5. 점검 스크립트 — `check_k8s_apiserver_pressure.sh`

읽기 전용·네트워크 없음·`kubectl` 없이 **텍스트 파일만** 읽습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/130_k8s_138_api_server_dec2026/check_k8s_apiserver_pressure.sh
bash check_k8s_apiserver_pressure.sh --self-test     # 15/15

# 1) kube-apiserver 플래그/매니페스트 텍스트 점검
bash check_k8s_apiserver_pressure.sh --flags apiserver-flags.txt --version v1.38.0

# 2) /metrics 스냅샷에서 관련 메트릭 존재 확인
bash check_k8s_apiserver_pressure.sh --metrics apiserver-metrics.txt

# 3) 두 스냅샷으로 할당률(GB/s) 계산 → 6~8 GB/s 천장 비교 (6~8 WARN, ≥8 HIGH)
bash check_k8s_apiserver_pressure.sh --metrics-before before.txt --metrics-after after.txt --window-seconds 60

# JSON 출력
bash check_k8s_apiserver_pressure.sh --flags apiserver-flags.txt --json
```

- 검사 항목: `WatchCacheStallResume=false`·`ConsistentGetFromCache=false`·`WatchList(false)`·`WatchListClient(false)`·`GOGC≥200`, 그리고 `go_memstats_alloc_bytes_total` 합계(여러 인스턴스 라벨 합산)로 계산한 할당률.
- 종료 코드: `0` 이상 없음 / `1` 발견 / `2` 입력 없음·사용 오류.
- **한계**: 메트릭 이름은 버전에 따라 다르고, 스크립트는 준 파일에 어떤 이름이 있는지만 봅니다. 노드·클러스터에 직접 접속하지 않으며, `/metrics` 덤프를 만드는 방법(예: `curl -s http://<apiserver>:6443/metrics` 등)은 클러스터 인증 설정에 따라 다릅니다. 임계값 6~8 GB/s는 공식 블로그의 Go GC 천장 설명을 그대로 쓴 것이고 실제 클러스터의 Pod 크기·CRD/웹훅·JSON/Protobuf·네트워크에 따라 체감은 달라집니다.

## 6. 전제 조건과 한계 (꼭 같이 읽기)

- 위 QPS·CPU·지연 수치는 **Google 엔지니어가 공개한 ClusterLoader2 벤치마크**입니다: `c4d-standard-96` GCE VM, `GOGC=100`, 30 KB Pod 1만 개, cluster-wide Protobuf Pod watcher 10개, 지속 Pod status 패치.
- 실제 클러스터 체감은 Pod 크기, CRD·admission webhook, JSON vs Protobuf, 네트워크 환경에 따라 달라집니다.
- 수치는 공개 블로그 기준이며 이 저장소가 재현 테스트를 돌린 것은 아닙니다.
- 12월 신기능 표의 세부(기본값·gate 이름·제약)는 각 공식 블로그와 KEP를 기준으로 정리했습니다. v1.38.0은 2026-12-16 릴리스입니다.

## 출처

- [Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations](https://kubernetes.io/blog/2026/12/29/kubernetes-v1-38-api-server-write-throughput/) (2026-12-29)
- [Kubernetes v1.38: The Lotus of the Heart](https://kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/) (2026-12-16)
- [Kubernetes v1.38: Workload-Aware Scheduling Core Is Now Beta](https://kubernetes.io/blog/2026/12/17/kubernetes-v1-38-workload-aware-scheduling/) (2026-12-17)
- [Kubernetes v1.38: Seccomp profiles from OCI registries (alpha)](https://kubernetes.io/blog/2026/12/22/kubernetes-v1-38-seccomp-profiles-from-oci-registries-alpha/) (2026-12-22)
- [Kubernetes v1.38: Per-Pod PID Limits in Alpha](https://kubernetes.io/blog/2026/12/23/kubernetes-v1-38-per-pod-pid-limits/) (2026-12-23)
- KEP: [6404 apiserver write throughput](https://github.com/kubernetes/enhancements/tree/master/keps/sig-api-machinery/6404-apiserver-write-throughput) · [6268 watch cache stall resume](https://github.com/kubernetes/enhancements/tree/master/keps/sig-api-machinery/6268-watch-cache-stall-resume) · [3157 watch list](https://github.com/kubernetes/enhancements/tree/master/keps/sig-api-machinery/3157-watch-list) · [5958 client opt-out managedFields](https://github.com/kubernetes/enhancements/tree/master/keps/sig-api-machinery/5958-client-opt-out-managedfields) · [6061 security profile distribution](https://www.kubernetes.dev/resources/keps/6061/) · [6063 per-pod PID limit](https://www.kubernetes.dev/resources/keps/6063/) · [5972](https://www.kubernetes.dev/resources/keps/5972/) · [6395](https://www.kubernetes.dev/resources/keps/6395/)
- 벤치마크: [clusterloader2 write-throughput](https://github.com/kubernetes/perf-tests/tree/master/clusterloader2/testing/write-throughput) · [PerfDash apiserver-request-cost-benchmark](https://perf-dash.k8s.io/#/?jobname=apiserver-request-cost-benchmark&metriccategoryname=GenericMeasurements&metricname=BenchmarkRequestCostV3)
- 관련: 77편 [`77_kubernetes_v1_38_release_dec2026`](../77_kubernetes_v1_38_release_dec2026/README.md) — v1.38 Stable 4선 + 업그레이드 관문
- 팩트 대조: [`sources.md`](sources.md) · 캡션: [`caption.txt`](caption.txt) · Threads: [`threads.txt`](threads.txt) · 슬라이드: `slides/` (PNG 8 + 무음 MP4 3)
