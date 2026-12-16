# Kubernetes v1.38 — the four Stable items that reach production, and three gates before you upgrade (2026-12-16)

[한국어](README.md) | [English](README_en.md)

**Kubernetes v1.38.0 is scheduled for 2026-12-16 (UTC).** At the time of writing (2026-12-16 09:00 KST) the newest published tag in `kubernetes/kubernetes` is **`v1.38.0-rc.1` (2026-12-10, Pre-release)**; the `v1.38.0` tag does not exist yet and GitHub Releases still marks `v1.37.4` as Latest. This note is therefore based on the **rc.1 CHANGELOG, the release announcement draft, and the Sneak Peek**, and we will update the affected lines once the final tag ships.

Companion document for Instagram card news #77. Comment `K8S138` and the notes and the read-only check script are sent by DM.

## At a glance

| Item | Detail |
| --- | --- |
| Release | `v1.38.0` due 2026-12-16 (UTC); published tags today are `v1.38.0-rc.1` (2026-12-10) and `v1.38.0-rc.0` (12-04) |
| Size | **69 enhancements** — Stable **12**, Beta **28**, Alpha **29** |
| Stable highlights | Pod-level resources + in-place pod-level resize (`KEP-2837`, `KEP-5419`), DRA partitionable devices (`KEP-4815`), WatchList (`KEP-3157`), kubectl WebSocket streaming (`KEP-4006`), kuberc v1 (`KEP-3104`), DRA consumable capacity (`KEP-5075`), DRA device binding conditions (`KEP-5007`) |
| Beta highlights | Workload-aware scheduling for Jobs (`Job.spec.scheduling`, gate `WorkloadWithJob`, **off by default**), TLS for gRPC probes, CRI List streaming, container stop signals, Windows CPU/memory affinity |
| Alpha highlights | **Dynamic Pods** (`pods/dynamic`, `DynamicContainers`), workload-aware scheduling for Deployments (`WorkloadWithDeployment`), **EvictionRequest** (`KEP-4563`), per-container ulimits, API server auth to admission webhooks |
| Three gates | (1) CRI `RuntimeConfig` cgroup driver required (`KEP-4033`) (2) cgroup v1 blocks kubelet start (`KEP-5573`) (3) admission webhooks stop receiving auth review requests (`KEP-5793`) |
| Check | `check_k8s_138_upgrade_readiness.sh` (read-only, `--self-test` 7/7) |

## State of the release

- `repos/kubernetes/kubernetes/releases` on 2026-12-16 09:00 KST returns `v1.38.0-rc.1` with `prerelease: true`; `v1.37.4` is Latest; `releases/tags/v1.38.0` returns 404.
- The official schedule (`kubernetes.dev/resources/release`) lists "Wednesday 16th December 2026: Week 16 — Kubernetes v1.38.0 released".
- The release blog post (`kubernetes.io/blog/2026/12/16/kubernetes-v1-38-release/`) still returns 404 at that time. The draft lives in `kubernetes/website` PR **#60595** (commit `e9cd5cf`); the 69 / 12 / 28 / 29 counts here are cross-checked against that draft and `CHANGELOG-1.38.md`.
- **Unverified / open**: the final `v1.38.0` CHANGELOG (not published yet), anything added or reverted after rc.1, and the five Stable items this note skips (IP/CIDR validation, conformance test markers, kubernetes-mixin move, ktesting publication and similar release-ops items).

## What reaches production in Stable

### Pod-level resources + in-place resize (`KEP-2837`, `KEP-5419`)

Instead of per-container requests and limits you can describe one **Pod budget** in `spec.resources` (CPU, memory, hugepages) and let containers share it. The same field can be changed through the `/resize` subresource **without recreating the Pod**. Both are GA and enabled by default on Linux nodes.

### DRA partitionable devices (`KEP-4815`)

A workload that needs a GPU no longer has to take the whole card. A DRA driver advertises a device together with the partitions it supports and the scheduler only hands out combinations that fit inside the physical device. `DRAPartitionableDevices` is **locked on**. The announcement names on-demand NVIDIA MIG partitions and multi-host TPUs as the main use cases.

### WatchList — informers stream the first list (`KEP-3157`)

Informers can receive their initial content from the watch cache as a stream instead of one large LIST response. `WatchList` and `WatchListClient` graduate to GA and are locked on. The API server no longer has to materialise a huge list in one go, which is the pressure point when controllers restart or rebuild caches on clusters with many nodes.

### kubectl WebSocket by default (`KEP-4006`), kuberc v1 (`KEP-3104`)

- `kubectl exec`, `attach` and `cp` have preferred WebSockets since v1.30, `port-forward` since v1.31. With GA, the API server and kubelet feature gates can no longer be disabled and the **`KUBECTL_REMOTE_COMMAND_WEBSOCKETS` / `KUBECTL_PORT_FORWARD_WEBSOCKETS` environment variables are removed** (they no longer do anything).
- `kuberc` keeps kubectl preferences (aliases, default flags, credential plugin policy) out of the kubeconfig. Alpha in v1.33, Beta in v1.34, **Stable in v1.38**. The `kubectl.config.k8s.io/v1` API has **no `name` field** in the credential plugin allowlist (deprecated since v1.36), so allowlist entries must use `command`.

## Beta and Alpha — what AI workloads look at first

| Stage | Feature | What it changes | How to turn it on |
| --- | --- | --- | --- |
| Beta | **Workload-aware scheduling (WAS)** | Gang scheduling, topology constraints and shared resource claims expressed through **`Job.spec.scheduling`**. Gang scheduling and WAS preemption were Beta in v1.37; v1.38 graduates topology-aware scheduling, `CompositePodGroup` and the Job integration to Beta | `WorkloadWithJob` — beta but **disabled by default**; WAS stays opt-in in v1.38 |
| Alpha | **Dynamic Pods** | Add and remove regular containers in an eligible **running** Linux Pod, so an AI agent can reuse a Pod instead of creating one per task | `DynamicContainers` (volumes: `DynamicNodeLocalEphemeralVolumes`), `pods/dynamic` subresource |
| Alpha | **EvictionRequest** | A coordinated eviction that gives the application time to migrate or clean up. It does not replace PDBs; without a responder it falls back to API-initiated eviction | `EvictionRequestAPI` gate plus the alpha API group |
| Alpha | WAS for Deployments | `Deployment.spec.scheduling` with gang, topology, disruption modes and shared claims | `WorkloadWithDeployment` (off by default) |

Note: **update permission on `pods/dynamic` is not part of the default `admin`, `edit` or `view` roles.** Grant it explicitly to the controllers or agents that will mutate running Pods, and accept that the permission widens who can change Pod specs.

## Three gates before you upgrade

### 1. The container runtime must report the cgroup driver (`KEP-4033`, `kubernetes/kubernetes#136731`)

v1.37 and older kubelets took the cgroup driver from the config file. v1.38 takes the value reported by the **CRI `RuntimeConfig` RPC**.

- The **`cgroupDriver` field in the kubelet config is deprecated and rejected** unless the temporary `LegacyCgroupDriverFallback` gate is enabled.
- In practice a v1.38 node needs the **container runtime running before the kubelet**; if the kubelet cannot get the cgroup driver from the runtime even after retrying, it exits with an error before registering the node.
- kubeadm no longer sets `cgroupDriver: systemd` by default, and its preflight checks report an error when the runtime does not support the RPC.
- Nodes on an older runtime that predates this RPC should have the runtime upgraded **before** the kubelet.

### 2. cgroup v1 nodes fail to start (`KEP-5573`)

Since v1.35 the kubelet refuses to start on cgroup v1 nodes unless `failCgroupV1: false` is set. The option remains in v1.38 but it is a **short-term workaround**; removal of cgroup v1 support is planned. Check that nodes run cgroup v2 and plan the migration before upgrading.

### 3. Admission webhooks no longer receive authentication and authorization reviews (`KEP-5793`)

Since v1.37 the `ExcludeAdmissionWebhookVirtualResources` gate is **enabled by default**. Validating and mutating webhooks no longer receive (virtual) write requests for **TokenReview, SelfSubjectReview, SubjectAccessReview, SelfSubjectAccessReview, LocalSubjectAccessReview and SelfSubjectRulesReview**. A webhook configuration whose rules name these resources produces a **deprecation warning**, and the API server logs affected existing configurations at startup. The gate can be turned off for now, but it is planned to be locked on when the feature goes Stable.

### 4. Pod-level resources and swap (`KEP-2837`)

On cgroup v2 nodes configured with `LimitedSwap`, the v1.38 kubelet applies swap limits from the **Pod-level memory settings**. Pods whose pod-level memory request equals their limit get **no swap at all**, for the Pod and every container in it, even when a container sets a lower request. Check workloads that rely on swap.

### 5. Changes that pass quietly

- **`KUBECTL_*_WEBSOCKETS` removed** — drop the variables from CI scripts (behaviour is unchanged).
- **kuberc `name` → `command`** — the `name` field is gone from the v1 API.
- **DRA consumable capacity and device binding conditions are Stable too** — if you run a DRA driver/scheduler combination, check the driver's requirements.
- **Windows memory metrics** — `node_memory_working_set_bytes` and related metrics now report **committed memory** instead of working set, so dashboards, alerts and memory-based autoscaling may read higher after the upgrade.

## Check script

Read-only: it changes nothing in the cluster or on disk.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/77_kubernetes_v1_38_release_dec2026/check_k8s_138_upgrade_readiness.sh
bash check_k8s_138_upgrade_readiness.sh --self-test    # verify the 7 detection rules
bash check_k8s_138_upgrade_readiness.sh                 # scan this host (default paths)
bash check_k8s_138_upgrade_readiness.sh --kubelet-config /var/lib/kubelet/config.yaml \
     --kuberc ~/.kube/kuberc --manifests ./deploy --env-files ./ci --json
```

It looks at: (1) `cgroupDriver` in the kubelet config and kubeadm flags (2) the node's cgroup version (3) `KUBECTL_*_WEBSOCKETS` in scripts and CI (4) `name` in the kuberc allowlist (5) TokenReview/SubjectAccessReview resources in manifests and webhook configs (6) `LimitedSwap` and pod-level `resources` usage.

## Sources

- Kubernetes Blog, **Kubernetes v1.38 Sneak Peek**, 2026-11-23 — https://kubernetes.io/blog/2026/11/23/kubernetes-v1-38-sneak-peek/
- `kubernetes/kubernetes` **CHANGELOG/CHANGELOG-1.38.md** (as of rc.1) — https://github.com/kubernetes/kubernetes/blob/master/CHANGELOG/CHANGELOG-1.38.md
- `kubernetes/website` PR **#60595** release announcement draft (69 enhancements; 12 / 28 / 29; WAS and Dynamic Pods sections)
- Kubernetes Contributors, **Kubernetes v1.38 Release Information** — https://www.kubernetes.dev/resources/release/
- GitHub Releases — https://github.com/kubernetes/kubernetes/releases
- KEPs: 2837, 5419, 4815, 5075, 5007, 3157, 4006, 3104, 4033, 5573, 5793, 4563, 5972/6395

Written 2026-12-16 against rc.1. Updated once the final `v1.38.0` release notes are published.
