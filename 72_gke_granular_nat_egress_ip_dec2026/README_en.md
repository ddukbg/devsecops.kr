# GKE Granular NAT — a fixed egress IP per namespace, no proxy fleet

[한국어](README.md) | [English](README_en.md)

> Google Cloud Blog, "GKE granular NAT: Predictable egress IPs for every namespace, with no proxy fleets" (2026-12-14, Udit Bhatia, Zihong Zheng) · GKE docs, "Configure GKE Granular NAT" / "About GKE Granular NAT" (last updated 2026-12-03, Preview) · GKE release notes 2026-11-18 · notes as of 2026-12-15

## In one line

Whichever node a pod lands on, a namespace can now present **one fixed egress IP**. Granular NAT wires GKE Dataplane V2 directly onto Cloud NAT's source-based NAT rules, and two cluster-scoped custom resources — `CloudNATGateway` and `TrafficSelector` — bind a static public IP or a private NAT subnet to a namespace. No egress proxy fleet, no manual `ip-masq-agent` CIDR exclusions.

Announced in **Preview** on the Google Cloud Blog on 2026-12-14 (UTC). The GKE release notes show the feature itself became available in Preview on 2026-11-18.

## Why it was needed

Pods move between nodes, and pod IPs are short-lived. Node-level Cloud NAT collapses every pod on a node into **one shared cluster IP**, so an upstream firewall cannot tell which application namespace a connection came from.

Payment providers, partner APIs and regulated on-premises databases require source-IP allowlists. Until now that meant running a **separate egress proxy fleet per namespace**, or a third-party CNI egress gateway — with extra network hops, operational load and throughput bottlenecks attached.

## The two custom resources

| Resource | API | Scope | Owned by | What it does |
| --- | --- | --- | --- | --- |
| `CloudNATGateway` | `networking.gke.io/v1` | Cluster | Network / platform team | Provisions a region Cloud NAT gateway (`Public` or `Private`) on your Cloud Router, or attaches the cluster to an existing customer-managed gateway |
| `TrafficSelector` | `networking.gke.io/v2` | Cluster | Cluster operators / app teams | Selects pods with `namespaceSelector`, sets destination CIDRs (`0.0.0.0/0` or an on-prem range), and binds that traffic to a reserved IP or NAT subnet |

`TrafficSelector` binds the IP with an annotation.

```yaml
apiVersion: networking.gke.io/v2
kind: TrafficSelector
metadata:
  name: payments-egress
  annotations:
    cloud.google.com/cloud-nat: '{"nat-external-ips":"nat-ip-payments"}'   # private NAT uses {"nat-subnet":"SUBNET_NAME"}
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

## The packet path, in four stages

1. **Workload identification** — inside each node, Dataplane V2 associates pod traffic with a key-value workload selector such as `namespace=payments`. This happens with or without granular NAT.
2. **Node-level translation (Link-Local SNAT)** — if the packet matches a `TrafficSelector` rule, eBPF programs on the node rewrite the source IP from the pod IP to a Link-Local IP in **`169.254.32.0/20`** assigned to that namespace.
3. **Gateway rule matching** — as the packet leaves the node and enters the VPC, Cloud NAT looks up the NAT rule programmed for that Link-Local address.
4. **Final translation** — Cloud NAT rewrites the source to the gateway's external IP (public NAT) or an internal IP from the private NAT subnet (private NAT).

The mapping survives pod restarts and rescheduling. Verification is just the egress IP seen from inside the pod.

```bash
$ kubectl exec -n payments deploy/payment-service -- curl -s https://api.ipify.org
203.0.113.10
$ kubectl exec -n batch deploy/feed-scraper -- curl -s https://api.ipify.org
203.0.113.1
```

## Turning it on

```bash
# 1) Enable on the cluster and reserve regional static IPs (Standard)
gcloud container clusters create my-cluster --region=us-central1 \
    --enable-dataplane-v2 --enable-granular-nat --network-suite=STANDARD
gcloud compute addresses create nat-ip-default nat-ip-payments --region=us-central1

# 2) Create the Cloud Router yourself — GKE does not create it for you
gcloud compute routers create my-router --network=my-vpc --region=us-central1

# 3) Apply CloudNATGateway, then TrafficSelector
kubectl apply -f cloud-nat-public.yaml -f traffic-selector-payments.yaml
```

For an existing cluster the update path is `gcloud container clusters update CLUSTER --enable-granular-nat`. **During Preview, enabling it on an existing cluster recreates all node pools**, which can disrupt running workloads. Try it on a non-production cluster first.

## Requirements

| Item | Condition |
| --- | --- |
| GKE version | **1.37.1-gke.2611000 or later** (the blog says 1.37+) |
| Dataplane | **GKE Dataplane V2 required** (`--enable-dataplane-v2`, `datapathProvider=ADVANCED_DATAPATH`) |
| Cluster | VPC-native. Standard and Autopilot, regional and zonal |
| IAM | `roles/container.admin` on the cluster; for Shared VPC the host project admin grants the GKE service agent `roles/compute.networkAdmin` |
| Cloud Router | **You create it.** GKE will not |
| Firewall | Node-targeted allow rules that specify source/destination must **include `169.254.32.0/20`** |
| Routing | Every CIDR handled by public NAT needs a static route whose next hop is the default internet gateway |

## Limits and traps

- **Preview** — Pre-GA terms apply; there is no GA date, SLA, pricing or performance figure anywhere in the blog or the docs.
- **Node pool recreation on existing clusters** — the first thing to check before planning a rollout.
- **Namespace granularity only** — no label selectors for individual pods or service accounts yet. Separate IPs mean separate namespaces.
- **128 NAT rules per gateway** — that is 128 namespaces on one gateway; beyond that you need more gateways.
- **Do not target VPC-internal ranges** — TrafficSelector destination CIDRs must not include subnet ranges of the cluster VPC or a peered VPC. Private NAT only provides connectivity for NCC spokes or hybrid NAT.
- **`ip-masq-agent` is disabled for you** — enabling granular NAT turns off the managed DaemonSet and moves masquerade management into `TrafficSelector`. Existing custom masquerade exclusions need a migration plan.
- **Standard Cloud NAT limits** on ports and connection tracking still apply.

## Four deployment patterns

1. **Per-namespace public IPs for partner allowlists** — distinct static external IPs for different namespaces in one cluster, so each partner firewall can allow or deny per application group.
2. **Dedicated private NAT subnets for hybrid networks** — a private NAT subnet per namespace (a `/29` is enough) over Cloud Interconnect, Cloud VPN or NCC, without IP exhaustion or overlapping CIDRs.
3. **Internet and on-premises at the same time** — one namespace sends `0.0.0.0/0` through a public gateway and `10.200.0.0/24` through a private gateway using destination-aware `TrafficSelector` policies.
4. **Shared gateway across clusters** — point `CloudNATGateway` resources in several clusters of the same region and VPC at one customer-managed Cloud NAT gateway, so the same namespace presents one consistent egress IP set everywhere.

## 3-minute check — `check_gke_granular_nat.sh`

Read-only. It queries and never creates or changes anything.

```bash
bash check_gke_granular_nat.sh                       # current kubeconfig context
bash check_gke_granular_nat.sh --project P --location asia-northeast3 --cluster my-cluster
bash check_gke_granular_nat.sh --json                # for CI or dashboards
bash check_gke_granular_nat.sh --self-test           # offline logic check (17/17)
```

It checks the cluster version (`1.37.1`+), Dataplane V2 (`ADVANCED_DATAPATH`), whether the `CloudNATGateway`/`TrafficSelector` CRDs and resources exist, each `TrafficSelector`'s `cloud.google.com/cloud-nat` annotation and destination CIDRs, and whether the managed `ip-masq-agent` DaemonSet is still present.

Exit codes: `0` ready · `1` needs review (warning) · `2` prerequisite missing or tools unavailable.

> The environment that produced this repo has no gcloud or kubectl, so the script has **not been run against a live cluster.** It was validated with `bash -n`, `--self-test` 17/17, and a fixture-backed fake `kubectl` for the human and JSON output paths.

## Verified / not verified

**Verified (checked directly on 2026-12-15)**

- Full blog text, Figure 1/2, sample commands and verification output
- Docs: required version `1.37.1-gke.2611000`, Dataplane V2, manual Cloud Router, Link-Local `169.254.32.0/20`, 128 NAT rules per gateway, namespace-only granularity, node pool recreation warning
- GKE release notes: Preview availability from 2026-11-18
- Second sources: Business Computing Journal (2026-12-14 18:05 UTC, explicitly notes no pricing, performance or GA date), Patchwire (2026-12-14), daily.dev (2026-12-14), Medium/Chimbu Chinnadurai (2026-11-24)

**Not verified**

- GA date, SLA, whether there is separate billing, or any performance numbers — none are published
- Behaviour when a cluster exceeds 128 rules beyond splitting gateways
- What node pool recreation looks like on Autopilot
- Any live-cluster execution of the check script

## Sources

- Google Cloud Blog, "GKE granular NAT" (2026-12-14) — <https://cloud.google.com/blog/products/networking/gke-granular-nat>
- GKE docs, "Configure GKE Granular NAT" (Preview, 2026-12-03) — <https://docs.cloud.google.com/kubernetes-engine/docs/how-to/configure-granular-nat>
- GKE docs, "About GKE Granular NAT" (Preview, 2026-12-03) — <https://docs.cloud.google.com/kubernetes-engine/docs/concepts/about-granular-nat>
- GKE release notes, new features 2026-11-18 — <https://docs.cloud.google.com/kubernetes-engine/docs/release-notes-new-features>
- Business Computing Journal, "Google Cloud Previews GKE Granular NAT To Give Platform Teams Namespace-Level Egress Control" (2026-12-14) — <https://businesscomputingjournal.com/google-cloud-gke-granular-nat-namespace-egress-control/>
