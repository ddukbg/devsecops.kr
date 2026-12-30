# Kubernetes v1.38 — How API server write throughput was scaled by cutting allocations (official blog, 2026-12-29)

[한국어](README.md) | [English](README_en.md)

> Published 2026-12-30 19:55 KST · Instagram [https://www.instagram.com/p/DhkfJ4yI7-U/](https://www.instagram.com/p/DhkfJ4yI7-U/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/DhkfiN-k8HI) → [2/3](https://www.threads.com/@devsecops.kr/post/DhkfrJqkyiR) → [3/3](https://www.threads.com/@devsecops.kr/post/DhkfznykyrM) · DM keyword `K8SAPI`

This is a summary of the Kubernetes blog post **"Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations"** (Marek Siarkowicz, Jeffrey Ying — Google, **December 29, 2026**). When a large cluster slows down, people usually blame `etcd`; the post shows the real bottleneck is **`kube-apiserver` hitting a hard Go GC allocation wall (≈6–8 GB/s)**. v1.38 cuts allocations per request and lifts the healthy write ceiling of Pod objects **2.7×, from 1,800 to 4,800 QPS, without changing `etcd`**.

> **Different from post 77 `K8S138` (2026-12-16, v1.38 release overview — 4 Stable items + 3 upgrade gates).** This document covers the **deep-dive write-throughput post (12.29)** and four December feature posts (12.16, 17, 22, 23). For the full release overview and upgrade gates, see post 77.

## At a glance

| Item | Detail |
| --- | --- |
| Source | [Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations](https://kubernetes.io/blog/2026/12/29/kubernetes-v1-38-api-server-write-throughput/) (2026-12-29, Marek Siarkowicz & Jeffrey Ying, Google) |
| Myth vs reality | "It's `etcd`" → actually `kube-apiserver` decodes, converts, merges, validates and encodes the **whole object** even for a tiny status patch, allocating **up to 150×** the original size → Go GC caps at ≈6–8 GB/s |
| v1.38 gains | Per-request bytes **-30%** overall · update/patch **-40%** · watch **-73%** |
| Measured at 1,000 writes/s | Memory alloc 4.66 → 2.88 → **1.69 GB/s (-64%)** · API server CPU 15.6 → 10.6 → **7.1 cores (-54%)** · patch P50/P99 33/98 → 23/92 → **14/51 ms** |
| Healthy write ceiling | **1,800 → 3,000 → 4,800 QPS** (v1.36→v1.37→v1.38, 2.7×) · no `etcd` change |
| Scale tests | 5,000-node test Pod resources **1.5 GB → 4.5 GB (3×)** |
| On by default | `WatchCacheStallResume` (KEP-6268, watcher terminations **-100×**) · `ConsistentGetFromCache` (Beta) — enabled by default in the v1.38 `kube-apiserver` |
| Other December posts | Workload-Aware Scheduling Core Beta (12.17) · Seccomp profiles from OCI registries Alpha (12.22) · Per-Pod PID Limits Alpha (12.23) · Dynamic Pods Alpha (12.16 release blog) |
| Check script | [`check_k8s_apiserver_pressure.sh`](check_k8s_apiserver_pressure.sh) (`--self-test` 15/15, read-only, no network, no kubectl) |
| DM keyword | `K8SAPI` |

## 1. Why it slows down — a whole-object API

- Most work in a cluster is propagating tiny changes (`spec.nodeName` from the scheduler, a container status condition from the kubelet). Because Kubernetes reconciles desired and observed state, it almost always propagates the **whole object**.
- Even a tiny Pod status patch makes `kube-apiserver` **decode → merge → validate → encode** the entire object on both the storage write path and the watch broadcast path, allocating **up to 150× more bytes than the original object**.
- Real production Pods routinely reach tens of KB (sidecars, volumes, scheduling rules, DRA, status, Server-Side Apply metadata), and init containers, probes and readiness gates multiply the number of patches.
- **Go GC ceiling**: regardless of core count, Go hits a hard ceiling around **6–8 GB/s of sustained allocations**; atomic CAS contention in the GC sweep phase consumes most of the CPU. Raising `GOGC` only buys temporary headroom at the cost of a much larger heap, and adding `kube-apiserver` replicas only delays the limit because every replica still watches `etcd`, decodes every write into its own watch cache and duplicates the full cache in memory.
- Scaling write QPS therefore requires **cutting bytes allocated per write**.

### Sticky degradation — three fallback paths

Once at the allocation limit, `kube-apiserver` falls back to recovery paths that allocate far more, cutting throughput in half right at the ceiling and trapping the server until external client traffic drops by 2×–3×.

1. **Direct `etcd` list fallbacks** — when the watch cache lags more than **3 seconds** behind `etcd` or lacks a historical pagination snapshot, list bypasses the cache and deserializes every object per client request.
2. **Optimistic concurrency conflict retries** — stale reads from watch cache lag make `GuaranteedUpdate` conflict and repeatedly fetch and decode raw objects, doing **2, 3, or even 10×** more work.
3. **Forced watcher terminations** — slow or stalled watch channels exhaust their dispatch budget, the server drops the streams, and clients and informers fall into costly retries or full re-lists.

## 2. What v1.38 did

### Direct allocation reductions

- **WatchList GA (KEP-3157)** — streaming initial collection state via watch finally beats raw list. `WatchList` and `WatchListClient` gates are **locked on**. This included removing defensive `DeepCopy` on watch event delivery, streaming watch cache iterators, indexed lookups for filtered initial events, and disabling `WithPrevKV` on storage watches.
- **Server-Side Apply** — `managedFields` tracking was more than half of write-path allocations. Skipping live conversions saved nearly 20% of update allocations; converting only patched top-level fields in strategic merge patch saved nearly 30% on patch. In v1.38, `managedFields` strings are shared via **Go string interning**, and **KEP-5958** lets clients and control-plane informers opt out of fetching them at all. String interning alone cut another 30% off Protobuf watch allocations and up to 15% off mutating requests.
- **Declarative validation and CEL admission** — zero-copy unsafe struct conversions cut update/patch bytes by 10%, removing scalar boxing cut update `allocs/op` by 10%, deprecated `resource.Quantity.DeepCopy` calls removed redundant copies, and fixing CEL `ObjectVal` cut ValidatingAdmissionPolicy allocated bytes by 20%.

### Measurement harnesses

- **`BenchmarkRequestCost`** — in-process `kube-apiserver` with `etcd`, warmed reflection/informer caches, alternating payloads so `GuaranteedUpdate` never short-circuits, deterministic watch termination. Records `B/op`, `allocs/op`, wire bytes, server setup allocations and retained heap across **132 JSON and Protobuf scenarios** (plus CBOR and Table), exported to PerfDash.
- **ClusterLoader2 `write-throughput`** (`kubernetes/perf-tests`) — seeds 10,000 realistic Pods, attaches continuous cluster-wide watchers, drives patch load while scraping Go allocation rate, GC mark-assist CPU, `etcd` latency, watch cache lag and watcher terminations.

### BenchmarkRequestCost — per-request B/op (v1.37 → v1.38)

| API Verb | Format | v1.37 B/op | v1.38 B/op | Change |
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

### Resource cost at 1,000 writes/s (30 KB Pods, 10 cluster-wide watchers, `GOGC=100`)

| Release | Achieved writes/s | Memory alloc rate | Alloc per write (vs 30 KB Pod) | API server CPU | Patch latency P50 / P99 | Watch throughput |
| --- | --- | --- | --- | --- | --- | --- |
| v1.36 | 991/s | 4.66 GB/s | 4,550 KiB (152×) | 15.6 cores | 33 / 98 ms | 289 MB/s |
| v1.37 | 995/s | 2.88 GB/s (-38%) | 2,776 KiB (93×) | 10.6 cores (-32%) | 23 / 92 ms | 290 MB/s |
| v1.38 | 1,020/s | **1.69 GB/s (-64%)** | **1,627 KiB (54×)** | **7.1 cores (-54%)** | **14 / 51 ms** | 298 MB/s |

### Healthy write-throughput ceiling at GC saturation (`c4d-standard-96`, `GOGC=100`, 10,000 30 KB Pods, 10 Protobuf watchers)

| Release | Healthy QPS ceiling | Achieved writes/s | Alloc rate at ceiling | Alloc per write | API server CPU | Patch latency P50/P99 | Watch throughput |
| --- | --- | --- | --- | --- | --- | --- | --- |
| v1.36 | 1,800 QPS | 1,787/s | 8.23 GB/s | 4,472 KiB | 27.1 cores | 35 / 98 ms | 523 MB/s |
| v1.37 | 3,000 QPS (+67%) | 2,983/s | 8.41 GB/s | 2,724 KiB | 33.4 cores | 29 / 97 ms | 874 MB/s |
| v1.38 | **4,800 QPS (+60%)** | 4,753/s | 7.77 GB/s | 1,586 KiB | 32.3 cores | 16 / 49 ms | 1,390 MB/s |

- Every release hits its limit near the same **≈8 GB/s Go GC wall**; `Max QPS ≈ Alloc Ceiling / Alloc per Write` held almost 1-for-1.
- At the ceiling v1.38 streams watch events at **1.39 GB/s** with sub-50 ms P99 patch latency.

### Eliminating degradations

- **Serving conflict retries from cache** — on a write `TXN` conflict, `kube-apiserver` waits until the watch cache reaches the required revision and reads the already-decoded object from its immutable B-tree snapshot. TXN latency rises as a trade-off, but sustained throughput is much higher and the conflict share becomes a predictable **15%** instead of jumping between **5% and 100%**. `ConsistentGetFromCache` is **Beta** and enabled by default in v1.38.
- **Handling stalled watcher reconnect storms** — with the `WatchCacheStallResume` feature gate (**KEP-6268**), the watch cache adopts `etcd`'s synced/unsynced model: a full watcher buffer is marked unsynced without delaying healthy watchers, caught up in the background from watch cache history, and rejoined to the live stream on the same connection. Watchers get `410 Gone` only when their resume position ages out of the history window. **Watcher terminations were reduced by 100×.**
- **4.5 GB Pod resource milestone** — 5,000-node scale tests moved from 1.5 GB (10 KB Pods) to 20 KB (3 GB) and then 30 KB Pods, exercising **4.5 GB** of Pod resources within all SLOs. Next ceilings are `clusterloader2` itself, `etcd` storage headroom (test backend quota 20 GiB → 32 GiB), compressed list latency and `kube-scheduler` allocation pressure.

### What comes next

`kube-apiserver` still decodes and encodes whole objects for small delta updates. **KEP-6404 Potential Future Extensions** targets O(object size) work on small subtrees such as `status` or `spec.nodeName`, and removing `managedFields` entirely.

## 3. Other v1.38 posts from December

| Date | Post | Stage | Key points |
| --- | --- | --- | --- |
| 12.17 | [Workload-Aware Scheduling Core Is Now Beta](https://kubernetes.io/blog/2026/12/17/kubernetes-v1-38-workload-aware-scheduling/) | Beta | topology-aware scheduling, CompositePodGroup API, controller integration APIs and Job integration reach Beta; Deployment integration is Alpha. **All opt-in** (off by default) and the `scheduling.k8s.io/v1beta1` API group must be enabled. Jobs use `spec.scheduling`. Gates: `GenericWorkload`, `TopologyAwareWorkloadScheduling`, `CompositePodGroup`, `WorkloadWithJob`, `WorkloadWithDeployment`. Foundation GA targeted for v1.39 |
| 12.22 | [Seccomp profiles from OCI registries (alpha)](https://kubernetes.io/blog/2026/12/22/kubernetes-v1-38-seccomp-profiles-from-oci-registries-alpha/) | Alpha | `SecurityProfileOCI` gate. `seccompProfile.type: OCI` with `oci.ref` **pinned by digest** (sha256/384/512; tags and refs without a registry are rejected). The runtime merges the pulled profile with the node base **by intersection** — it can only make a workload stricter. CRI-O v1.38 supports it; containerd work in progress. Privileged containers can't use it, `baseline`/`restricted` Pod Security Standards reject it, and a pre-v1.38 kubelet bound via `nodeName` runs the container **Unconfined** |
| 12.23 | [Per-Pod PID Limits in Alpha](https://kubernetes.io/blog/2026/12/23/kubernetes-v1-38-per-pod-pid-limits/) | Alpha | `PerPodPIDLimit` gate. `spec.resources.limits.pids` (128–16384, **limit-only** — `requests.pids` rejected). The kubelet enforces the **lower** of the Pod limit and the node `podPidsLimit` (higher requests get a `PIDLimitCapped` event). **Linux + cgroup v2 only.** No LimitRange support, `status.resources` does not report it. Disabling the gate and restarting the kubelet makes Pods with `limits.pids` **Failed** |
| 12.16 | [The Lotus of the Heart (release blog)](https://kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/) — Alpha: Dynamic Pods | Alpha | New `pods/dynamic` subresource. With `DynamicContainers`, add and remove regular containers in eligible running Linux Pods; `DynamicNodeLocalEphemeralVolumes` extends this to node-local ephemeral volumes (emptyDir, configMap, secret). For workloads like AI agents that start short-lived containers often (KEP-5972, KEP-6395) |

## 4. Three checks before upgrading

1. **Confirm clients consume watch over Protobuf.** `WatchList` and `WatchListClient` are locked on (GA). The quoted savings are Protobuf numbers; JSON watch is -43.6% (protobuf -73.2%), JSON patch -37.5%, JSON update -36.9%.
2. **Take a baseline first.** Compare API server allocation rate (slope of `go_memstats_alloc_bytes_total`), CPU, patch P99 latency and watcher terminations under the same load. The script here can compare two snapshots against the 6–8 GB/s ceiling. `WatchCacheStallResume` and `ConsistentGetFromCache` are on by default in v1.38.
3. **Stage Beta/Alpha gates first.** WAS gates are all off by default and need `--runtime-config=scheduling.k8s.io/v1beta1=true` on the API server. Turning off `PerPodPIDLimit` and restarting the kubelet makes `limits.pids` Pods Failed. A `type: OCI` Pod bound with `nodeName` to a pre-v1.38 kubelet runs **Unconfined**. For cgroupDriver, failCgroupV1 and webhook TokenReview gates see post 77.

## 5. Check script — `check_k8s_apiserver_pressure.sh`

Read-only, no network, **no `kubectl`** — reads text files only.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/130_k8s_138_api_server_dec2026/check_k8s_apiserver_pressure.sh
bash check_k8s_apiserver_pressure.sh --self-test     # 15/15

bash check_k8s_apiserver_pressure.sh --flags apiserver-flags.txt --version v1.38.0
bash check_k8s_apiserver_pressure.sh --metrics apiserver-metrics.txt
bash check_k8s_apiserver_pressure.sh --metrics-before before.txt --metrics-after after.txt --window-seconds 60
bash check_k8s_apiserver_pressure.sh --flags apiserver-flags.txt --json
```

- Checks: `WatchCacheStallResume=false`, `ConsistentGetFromCache=false`, `WatchList=false`, `WatchListClient=false`, `GOGC≥200`, and the allocation rate from summed `go_memstats_alloc_bytes_total` (all label series) across two snapshots (6–8 GB/s WARN, ≥8 GB/s HIGH).
- Exit codes: `0` clean / `1` finding / `2` nothing to check or usage error.
- **Limits**: metric names differ by version; the script only reports what is in the file you pass. It does not connect to a cluster. How to dump `/metrics` depends on your API server authentication. The 6–8 GB/s threshold is the blog's Go GC ceiling; real-world behaviour depends on Pod size, CRDs/admission webhooks, JSON vs Protobuf and network.

## 6. Preconditions and limits

- All QPS, CPU and latency numbers come from the **ClusterLoader2 benchmark published by Google engineers**: `c4d-standard-96` GCE VM, `GOGC=100`, 10,000 30 KB Pods, 10 continuous cluster-wide Protobuf Pod watchers, sustained Pod status patches.
- Real cluster experience varies with Pod size, CRDs and webhooks, JSON vs Protobuf and network conditions.
- Numbers are quoted from the official blog; this repository did not re-run the benchmark.
- Feature details follow the official posts and KEPs. v1.38.0 was released on 2026-12-16.

## Sources

- [Kubernetes v1.38: Scaling API Server Write Throughput by Cutting Allocations](https://kubernetes.io/blog/2026/12/29/kubernetes-v1-38-api-server-write-throughput/) (2026-12-29)
- [Kubernetes v1.38: The Lotus of the Heart](https://kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/) (2026-12-16)
- [Kubernetes v1.38: Workload-Aware Scheduling Core Is Now Beta](https://kubernetes.io/blog/2026/12/17/kubernetes-v1-38-workload-aware-scheduling/) (2026-12-17)
- [Kubernetes v1.38: Seccomp profiles from OCI registries (alpha)](https://kubernetes.io/blog/2026/12/22/kubernetes-v1-38-seccomp-profiles-from-oci-registries-alpha/) (2026-12-22)
- [Kubernetes v1.38: Per-Pod PID Limits in Alpha](https://kubernetes.io/blog/2026/12/23/kubernetes-v1-38-per-pod-pid-limits/) (2026-12-23)
- KEPs: 6404, 6268, 3157, 5958, 6061, 6063, 5972, 6395 (links in the Korean `README.md`)
- Benchmarks: [clusterloader2 write-throughput](https://github.com/kubernetes/perf-tests/tree/master/clusterloader2/testing/write-throughput) · [PerfDash apiserver-request-cost-benchmark](https://perf-dash.k8s.io/#/?jobname=apiserver-request-cost-benchmark&metriccategoryname=GenericMeasurements&metricname=BenchmarkRequestCostV3)
- Related: post 77 [`77_kubernetes_v1_38_release_dec2026`](../77_kubernetes_v1_38_release_dec2026/README_en.md) — v1.38 Stable 4 + upgrade gates
- Fact check: [`sources.md`](sources.md) · caption: [`caption.txt`](caption.txt) · Threads: [`threads.txt`](threads.txt) · slides: `slides/` (8 PNG + 3 silent MP4)
