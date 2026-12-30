# sources.md — 130편 K8SAPI (Kubernetes v1.38 API 서버 쓰기 처리량) 팩트 대조

- 확인 시각: 2026-12-30 19:35~19:38 KST (브라우저·web_fetch로 kubernetes.io/blog 원문 직접 조회, 1920×945 스크린샷 저장)
- 원본 캡처: `sources_captures/raw/` 9장 · 크롭: `sources_captures/crops/` 10장
- 발행 상태: **2026-12-30 19:55 KST 인스타그램·Threads 발행 완료** — 인스타 https://www.instagram.com/p/DhkfJ4yI7-U/

## 1. 원문 (kubernetes.io/blog)

| # | 문서 | 작성자·날짜 | URL | 캡처 |
| --- | --- | --- | --- | --- |
| 1 | Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations | Marek Siarkowicz (Google), Jeffrey Ying (Google) · Tuesday, December 29, 2026 | https://kubernetes.io/blog/2026/12/29/kubernetes-v1-38-api-server-write-throughput/ | `raw/01_main_top`, `02_main_table_1k`, `03_main_reqcost`, `04_main_ceiling`, `05_main_gc` |
| 2 | Kubernetes v1.38: The Lotus of the Heart (릴리스 블로그) | Kubernetes v1.38 Release Team · Wednesday, December 16, 2026 | https://kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/ | `raw/09_dynpods` (Alpha: Dynamic Pods 절) |
| 3 | Kubernetes v1.38: Workload-Aware Scheduling Core Is Now Beta | Antoni Zawodny, Dominik Marciński, Heba Elayoty, Maciej Wyrzuc, Matt Matejczyk · Thursday, December 17, 2026 | https://kubernetes.io/blog/2026/12/17/kubernetes-v1-38-workload-aware-scheduling/ | `raw/06_was_top` |
| 4 | Kubernetes v1.38: Seccomp profiles from OCI registries (alpha) | Sascha Grunert (Red Hat) · Tuesday, December 22, 2026 | https://kubernetes.io/blog/2026/12/22/kubernetes-v1-38-seccomp-profiles-from-oci-registries-alpha/ | `raw/07_seccomp_top` |
| 5 | Kubernetes v1.38: Per-Pod PID Limits in Alpha | Bhargavi Gudi (Red Hat) · Wednesday, December 23, 2026 | https://kubernetes.io/blog/2026/12/23/kubernetes-v1-38-per-pod-pid-limits/ | `raw/08_pid_top` |

## 2. 메인 글 검증 팩트 (원문 문장 대조)

- 통념: "Whenever a large Kubernetes cluster slows down, `etcd` usually takes the blame" — 실제로는 `kube-apiserver`가 "hits a hard Go garbage collection wall". 업데이트는 decode·convert·merge·encode를 거쳐 **"allocating up to 150× more bytes than the original object size"**.
- v1.38 개요 문단: "reduced overall per-request bytes allocated by 30%, with **update and patch allocations down 40% and watch allocations down 73%**", "lifting the healthy write ceiling of Pod objects **2.7× from 1,800 QPS to 4,800 QPS** while cutting API server CPU at 1,000 QPS by **54%**", "5,000-node scale tests to **4.5 GB** of total Pod resources in v1.38, triple the 1.5 GB footprint in v1.37".
- Go GC 천장: "Regardless of core count, the Go runtime hits a hard ceiling around **6 to 8 GB/s** of sustained allocations." GOGC 상향은 "only buys temporary headroom at the cost of much larger heaps", replica 증설은 "every replica must still watch etcd, decode every write into its own watch cache, and duplicate the full cache in memory".
- Sticky degradation: 천장에서 "cutting throughput in half ... until external client traffic drops by 2× to 3×".
  1) watch cache가 etcd보다 **3초 이상** 지연 또는 pagination 스냅샷 없음 → list가 캐시 우회
  2) `GuaranteedUpdate` 충돌 재시도 "two, three, or even ten times more work"
  3) 느린 watcher 강제 종료 → 재연결·re-list
- WatchList GA (KEP-3157): "WatchList and WatchListClient feature gates are now locked on" (릴리스 블로그). 5000노드 압축 테스트 P99 streamed pod list **60초 → 약 30초** (릴리스 블로그).
- SSA: live conversion 생략 update -20%, strategic merge patch 최상위 필드 변환 patch -30%, string interning으로 Protobuf watch **-30%**, mutating 최대 **-15%**. KEP-5958 opt-out.
- Declarative validation: zero-copy unsafe struct 변환 update/patch bytes **-10%**, boxing 제거 update `allocs/op` **-10%**, CEL `ObjectVal` 수정 ValidatingAdmissionPolicy 할당 **-20%**.
- `BenchmarkRequestCost`: 132 JSON·Protobuf 시나리오 (+CBOR·Table), 8개 verb, PerfDash export.
- ClusterLoader2 write-throughput: `kubernetes/perf-tests`, Pod 시드, cluster-wide watcher, 지속 Pod status 패치.
- **1,000 writes/s 표 (30 KB Pod, 10 cluster-wide watcher)** — `raw/02_main_table_1k` 캡처와 슬라이드 3 대조:
  | 릴리스 | Writes/s | Memory Alloc Rate | Alloc per Write | API Server CPU | Patch Latency P50/P99 | Watch |
  | --- | --- | --- | --- | --- | --- | --- |
  | v1.36 | 991/s | 4.66 GB/s | 4,550 KiB (152×) | 15.6 cores | 33 ms / 98 ms | 289 MB/s |
  | v1.37 | 995/s | 2.88 GB/s (-38%) | 2,776 KiB (93×) | 10.6 cores (-32%) | 23 ms / 92 ms | 290 MB/s |
  | v1.38 | 1,020/s | 1.69 GB/s (-64%) | 1,627 KiB (54×) | 7.1 cores (-54%) | 14 ms / 51 ms | 298 MB/s |
- **Healthy QPS ceiling 표** (`c4d-standard-96`, `GOGC=100`, 30 KB Pod 10,000, Protobuf watcher 10) — `raw/04_main_ceiling`:
  | 릴리스 | Healthy QPS Ceiling | Achieved | Alloc Rate at Ceiling | Alloc per Write | CPU | P50/P99 | Watch |
  | --- | --- | --- | --- | --- | --- | --- | --- |
  | v1.36 | 1,800 QPS | 1,787/s | 8.23 GB/s | 4,472 KiB | 27.1 cores | 35/98 ms | 523 MB/s |
  | v1.37 | 3,000 QPS (+67%) | 2,983/s | 8.41 GB/s | 2,724 KiB | 33.4 cores | 29/97 ms | 874 MB/s |
  | v1.38 | 4,800 QPS (+60%) | 4,753/s | 7.77 GB/s | 1,586 KiB | 32.3 cores | 16/49 ms | 1,390 MB/s |
- **BenchmarkRequestCost 표** (`raw/03_main_reqcost`, protobuf 기준):
  watch 2,217.2 → 593.8 KiB (-73.2%) · deletecollection 240.65 → 130.00 MiB (-46.0%) · delete 307.7 → 180.6 KiB (-41.3%) · patch 1,234.5 → 758.2 KiB (-38.6%) · update 958.5 → 601.1 KiB (-37.3%) · create 704.3 → 586.9 KiB (-16.7%) · get 129.8 → 78.1 KiB (-39.8%) · list 538.3 → 502.9 KiB (-6.6%) · JSON: watch -43.6% · patch -37.5% · update -36.9%.
- 충돌 재시도 캐시: 이전 "conflicting requests jumped between tests from 5% to 100%", 이후 "predictable rate of 15% of conflicts".
- `WatchCacheStallResume` (KEP-6268): "rate of watcher terminations was reduced by 100×", `410 Gone`은 resume 위치가 history window를 벗어났을 때만.
- `ConsistentGetFromCache` Beta + `WatchCacheStallResume` — v1.38 `kube-apiserver`에서 "enabled by default".
- 다음 단계: KEP-6404 Potential Future Extensions, `clusterloader2` 최적화, etcd 테스트 백엔드 쿼터 20 → 32 GiB.

## 3. 12월 추가 글 검증 팩트

- **WAS Beta (12.17)**: topology-aware(KEP-5732)·CompositePodGroup(KEP-6012, `v1beta1`)·controller integration API(KEP-6089, `scheduling.k8s.io/v1`)·Job integration(KEP-5547, `WorkloadWithJob`) Beta. Deployment integration(KEP-6276, `WorkloadWithDeployment`) Alpha. 표의 gate: `GenericWorkload`, `TopologyAwareWorkloadScheduling`, `CompositePodGroup`, `WorkloadWithJob`, `WorkloadWithDeployment`. "All of these feature gates are disabled by default, and so is the `scheduling.k8s.io/v1beta1` API group". GA 목표 v1.39.
- **Seccomp OCI (12.22)**: alpha `SecurityProfileOCI`. `type: OCI`, `oci.ref` must be pinned by sha256/sha384/sha512 digest, "The API server rejects tags and references without a registry". CRI `PullSecurityProfile`. 교집합 병합("can make a workload stricter, but never looser"). CRI-O v1.38 지원(cri-o#10382), containerd 진행 중(#14517, #13546). 제한: privileged 불가, `baseline`/`restricted` PSS 거부, v1.38 미만 kubelet에 `nodeName`으로 바인드하면 `Unconfined` 실행, 노드에 이미 있는 프로필은 같은 digest를 참조하는 모든 Pod에 자격 확인 없이 제공. Beta는 이르면 v1.41.
- **Per-Pod PID (12.23)**: alpha `PerPodPIDLimit`. `spec.resources.limits.pids`, limit-only(`requests.pids` rejected), kubelet은 `min(pod limit, podPidsLimit)` 적용, 초과 시 `PIDLimitCapped` 이벤트. 값 128~16384. Linux + cgroup v2 필요(Windows·cgroup v1 거부). Node Declared Features 연동. LimitRange 미지원, `status.resources` 미보고. gate 끄고 kubelet 재시작 시 `limits.pids` Pod는 rejected·Failed. Beta 목표 v1.39.
- **Dynamic Pods (12.16 릴리스 블로그)**: Alpha, `pods/dynamic` 서브리소스. `DynamicContainers` gate로 실행 중 Linux Pod에 일반 컨테이너 추가·삭제, `DynamicNodeLocalEphemeralVolumes`로 emptyDir·configMap·secret 등 노드 로컬 임시 볼륨까지. KEP-5972·6395.

## 4. 미확인·한계 (표기)

- 벤치마크 수치는 Google 엔지니어가 공개한 ClusterLoader2·BenchmarkRequestCost 결과이며, 이 저장소가 직접 재현하지는 않았습니다.
- 실제 클러스터 체감은 Pod 크기·CRD/웹훅·JSON vs Protobuf·네트워크에 따라 달라집니다(원문도 벤치마크 전제 조건을 명시).
- `apiserver_registered_watchers` 등 점검 스크립트가 찾는 메트릭 이름은 쿠버네티스 버전에 따라 달라질 수 있고, 스크립트는 준 텍스트에 있는 이름만 확인합니다.
- 12월 신기능의 기본값·gate 이름은 위 공식 블로그 기준이며, 세부적인 마이그레이션·버그 수정 내역은 CHANGELOG를 따로 확인해야 합니다.
- 77편 `K8S138`은 v1.38.0-rc.1 기준으로 발행된 릴리스 개요이고, 이 글은 2026-12-16 `v1.38.0` 릴리스 이후 12.29까지 올라온 공식 글을 기준으로 합니다.

## 5. 저작권·캡처 표기

- 슬라이드 1·2·4·6은 kubernetes.io/blog 공식 페이지 화면의 짧은 캡처(제목·본문 일부·표)를 출처를 표기해 인용했습니다(CC BY 4.0 문서 인용, `kubernetes.io/blog` · `2026.12.29` 등 캡션·크레딧 명시). 보도사진·인물 사진·AI 생성 이미지는 없습니다.
- 슬라이드 3·5·7·8의 차트·도식은 공개 수치를 직접 그린 자체 제작 그래픽입니다.

## 6. 발행 정보 (발행 후 갱신)

- 인스타그램: https://www.instagram.com/p/DhkfJ4yI7-U/ (2026-12-30 19:55 KST, 게시물 211, 8장 캐러셀)
- Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhkfiN-k8HI → 2/3 https://www.threads.com/@devsecops.kr/post/DhkfrJqkyiR → 3/3 https://www.threads.com/@devsecops.kr/post/DhkfznykyrM (Tech Threads 태그)
- GitHub: `ddukbg/devsecops.kr/130_k8s_138_api_server_dec2026` — 커밋 `6c96200` (초기) → 라이브 URL 커밋
