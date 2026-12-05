# OpenTelemetry OBI v1.0 — zero-code eBPF tracing and its measured CPU cost

[English](README_en.md) | [Korean](README.md)

OpenTelemetry eBPF Instrumentation (OBI) reached v1.0.0 on 2026-10-30. It started as the Grafana Beyla donation and instruments HTTP and gRPC traffic from the Linux kernel without changing application code. This document pulls the release contract and a production measurement into one page: the numbers and conditions to check before rollout.

- Verified: 2026-12-06 (KST)
- Sources: [OpenTelemetry blog 2026-10-30](https://opentelemetry.io/blog/2026/obi-v1-release/) · [GitHub release v1.0.0](https://github.com/open-telemetry/opentelemetry-ebpf-instrumentation/releases/tag/v1.0.0) · [CNCF 2026-12-02 (STCLab SRE team)](https://www.cncf.io/blog/2026/12/02/lessons-from-production-scaling-opentelemetry-and-measuring-ebpf-overhead/) · [OTel trace-log correlation 2026-10-06](https://opentelemetry.io/blog/2026/obi-trace-log-correlation/)

## At a glance

| Item | Detail |
| --- | --- |
| Release | v1.0.0, 2026-10-30 17:50 UTC (first stable release) |
| Method | eBPF plus runtime-specific instrumentation; observes from outside the process, no source change or restart |
| Artifacts | Linux amd64/arm64 binaries and container images, Cosign signatures, CycloneDX SBOMs, SHA256SUMS |
| Config contract | Config v2 (since v0.11.0). Config v1 stays for compatibility but is **frozen** (no fixes, no features) |
| Collector receiver | Separate module `go.opentelemetry.io/obi/collector` on its own v0 line (`collector/v0.15.2`) |
| Privileges | Elevated privileges (sudo or capabilities). Log enrichment needs `CAP_SYS_ADMIN` and a kernel not in lockdown |
| Measured cost | 41.6 → 51.8 µs CPU per request (**+25%**), 2,400 req/s, C daemon at the production CPU limit |
| Low-traffic steady state | About **1%** of the workload cgroup CPU limit after a one-week staging gate |

## What 1.0 promises, and what it does not

**Compatibility contract**

- Public Go API of the root `go.opentelemetry.io/obi` module (source-level compatibility)
- Config v2, its generated schema, and the supported subset of declarative configuration
- Documented CLI flags, environment variables, release binaries, container image behavior
- Telemetry entries classified as `stable`, including their OTLP and Prometheus representations
- Supported environments, upgrade and deprecation rules from the support matrix and v1 versioning policy

**Outside the contract**

- Telemetry classified development, alpha, beta or release candidate (runtime metrics are experimental)
- Network flow attribute names, pending semantic-convention alignment
- Full per-process declarative configuration parity (follow-up work)
- Protocol and runtime coverage itself — only what the support matrix lists

## Measurement: +25% CPU per request

The STCLab SRE team measured a C traffic-control daemon on a dev copy with the production CPU limit, alternating OBI off and on under equal load and reading container cgroup counters.

| Item | Value | Note |
| --- | --- | --- |
| CPU time per request | 41.6 µs → 51.8 µs | **+25%** |
| Load | ~2,400 req/s | The increase grows with load |
| Side effect | Lower peak throughput | Hits the CPU limit sooner |
| Header tracking share | About two-thirds | W3C `traceparent`, **off by default** |
| Effect of sampling | No reduction in probe cost | Sampling cuts exports; probes still run on every request |
| Steady-state cost | About 1% | Low-traffic workloads, after a staging gate |

Measure inside the application's cgroup. Probes run in application threads, so measuring the agent alone hides the real cost.

## What OBI misses

| Area | Detail | Handling |
| --- | --- | --- |
| Kernel queue wait | Timing starts at socket read. A daemon frozen with `SIGSTOP` for 13s timed out on the client at 10s, yet OBI and the access log recorded `0.125 ms 200 OK` | Read it together with client timeouts, liveness failures and throttling |
| Full query string capture | URLs are captured whole, so session tokens in query strings can be stored | Strip them in the Collector before storage; first, keep secrets out of URLs |
| Java virtual threads | Trace-log correlation does not enrich virtual threads yet | Platform-thread workloads are unaffected; use SDK log integration for virtual threads |
| Log enrichment preconditions | `write()` enrichment needs Linux 6.0+, `CAP_SYS_ADMIN` and no kernel lockdown. Writes over 8 KiB are split and only the prefix is enriched | Drop NUL placeholder lines in the log pipeline; measure large log lines first |
| Service identity | Port-based discovery can pick a helper or port-forwarder instead of the workload | Use executable-path, container or Kubernetes selectors when ports are shared |

The release notes also list v1.0 operational limitations.

- **Missing metrics after Pod startup or restart**: application metrics can stay absent until OBI restarts. Root cause unconfirmed; check emission after workload restarts in a canary.
- **Span timestamp ordering**: child spans can start before parents, including same-node traces. Cause and workaround are undocumented.
- **Service graphs**: without metadata, destinations can show as `outgoing` or identities split between Kubernetes and OTel. Keep the scrape target's `instance` label when merging series from multiple OBI instances.

## Deployment rules (as run in production)

1. **Do not run it continuously on the high-traffic core.** A 25% hit on the hot path needs its own justification; that team kept only Hubble (L3/L4) cluster-wide.
2. **Run it continuously on low-traffic workloads.** Two API-call workloads, about 1% of their cgroup CPU limit, after a one-week staging gate.
3. **Widen only during incidents.** OBI expansion as a two-hour time-boxed PR, alongside a 60-second TCP tracer.
4. **Settle tokens and privileges first.** Strip query strings, scope `CAP_SYS_ADMIN`, check the kernel lockdown policy and the node kernel version (6.0+).
5. **Upgrade on Config v2.** `obi config validate` → `obi config migrate` → canary comparison → full rollout. Wire environment overrides explicitly into v2.

## Read-only check script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/48_opentelemetry_obi_v1/check_obi_readiness.sh
bash check_obi_readiness.sh
```

Options

```bash
bash check_obi_readiness.sh --config /etc/obi/config.yaml   # Config v2 and capture settings
bash check_obi_readiness.sh --obi /usr/local/bin/obi        # binary version and capabilities
bash check_obi_readiness.sh --kubectl                     # DaemonSet restarts and metric-gap signals
```

Checks

- Kernel version (6.0+ for log-enrichment `write()` path, 5.8+ for basic eBPF) and BTF (`/sys/kernel/btf/vmlinux`)
- Kernel lockdown state (`/sys/kernel/security/lockdown`)
- OBI binary version and file capabilities (`getcap`), root execution
- Config v2 (`version: '2.0'`), `traceparent` propagation and query-string capture settings
- Collector receiver version reference (`collector/v0.15.2`)
- With Kubernetes: OBI DaemonSet restart counts

## Upgrade checklist

- [ ] A Config v2 file that passes `obi config validate`
- [ ] v1 settings moved with `obi config migrate`; environment overrides wired into v2
- [ ] If using the Collector receiver, `collector/v0.15.2` pinned alongside core `v1.0.0`
- [ ] Metric emission verified after a workload restart in the canary
- [ ] Parent/child span ordering checked against dashboards and alert math
- [ ] Query strings free of session tokens, or stripped in the Collector
- [ ] A recorded decision not to run it continuously on high-traffic workloads (or the evidence for it)

## Sources

- OpenTelemetry, "OpenTelemetry eBPF Instrumentation reaches v1.0.0", 2026-10-30 — https://opentelemetry.io/blog/2026/obi-v1-release/
- GitHub, `open-telemetry/opentelemetry-ebpf-instrumentation` v1.0.0 release notes — https://github.com/open-telemetry/opentelemetry-ebpf-instrumentation/releases/tag/v1.0.0
- CNCF, "Lessons from production: Scaling OpenTelemetry and measuring eBPF overhead" (STCLab SRE team), 2026-12-02 — https://www.cncf.io/blog/2026/12/02/lessons-from-production-scaling-opentelemetry-and-measuring-ebpf-overhead/
- OpenTelemetry, "Zero-code trace-log correlation with OBI", 2026-10-06 — https://opentelemetry.io/blog/2026/obi-trace-log-correlation/
- OpenTelemetry, "Run OBI as a standalone process" — https://opentelemetry.io/docs/zero-code/obi/setup/standalone/
- Elastic Observability Labs, "Four ways to run OpenTelemetry in Java without changing a line of code", 2026-12-04 — https://www.elastic.co/observability-labs/blog/opentelemetry-java-auto-instrumentation

> This document is a checking aid. Re-check versions and settings with `obi --version` and the support matrix at deployment time, and follow your organization's security policy.
