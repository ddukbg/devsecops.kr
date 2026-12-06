# Prometheus v3.17.0-rc.0 — two Remote Write 2.0 modes, metadata relabeling, UTF-8 PromQL names

[한국어](README.md) | [English](README_en.md)

A practitioner's read of **Prometheus `v3.17.0-rc.0`**, published 2026-12-01 (tag name `2026-11-30`; release page timestamp 2026-12-01 14:55 UTC). It is a pre-release, so this document is ordered around **what to check before turning it on**, not around the feature list.

- Checked: 2026-12-06 (KST)
- Sources: [Release v3.17.0-rc.0](https://github.com/prometheus/prometheus/releases/tag/v3.17.0-rc.0) · [Full changelog v3.16.0...v3.17.0-rc.0](https://github.com/prometheus/prometheus/compare/v3.16.0...v3.17.0-rc.0)
- Docs at the tag: [`docs/configuration/configuration.md`](https://github.com/prometheus/prometheus/blob/v3.17.0-rc.0/docs/configuration/configuration.md) · [`docs/querying/basics.md`](https://github.com/prometheus/prometheus/blob/v3.17.0-rc.0/docs/querying/basics.md)
- Protocol: [Prometheus Remote-Write 2.0 spec](https://prometheus.io/docs/specs/prw/remote_write_spec_2_0/)

## At a glance

| Item | Detail |
| --- | --- |
| Version | `v3.17.0-rc.0` — **pre-release**; the notes open with "is out for testing" |
| Size | 188 PRs · 362 changed files · `+41,942 / -20,606` lines, described in the notes as **the largest code diff of the last five minor releases**; 71 contributors (36 first-time) |
| Remote Write 2.0 | Experimental `stateless` and `stateless-st` values for `remote_write.mode` (#20098), per-batch exemplar coalescing (#20070), per-field metadata delivery metrics (#20107), WAL metadata fallback when `type-and-unit-labels` is on (#20223) |
| Metadata | `--enable-feature=metadata-relabeling` exposes `__type__`·`__unit__`·`__help__` to metric relabeling (#20101); recording rule `metadata` blocks (#20243), automatic deduction (#20274), reserved schema labels stripped from alerts (#20407) |
| PromQL | Dot and UTF-8 names accepted **unquoted by default** (#20169 #20345), bitwise `bitand`·`bitor`·`bitxor` (#19827), NHCB queryable as classic histograms behind a flag (#18048), `OpenMetricsText2.0.0-rc` scrape support (#20091) |
| Security | Go 1.26.10 (`CVE-2026-111943`, #20156), `golang.org/x/net` v0.62.0 (`CVE-2026-78661` / `CVE-2026-97045`, #20211), `/graph` open redirect via `..` segments (#20055) |
| Performance | Incremental sliding windows in `rate`·`increase`·`resets`·`changes` (#20353), in-place unary float evaluation (#20355), smaller `scrapeCache` (#20316·#20318·#20319·#20321·#20322), faster XOR/histogram chunk writes (#20404) |

## 1. Remote Write 2.0 — `mode: stateless | stateless-st`

`remote_write` gains an experimental `mode` field (#20098). It only applies when **`protobuf_message: io.prometheus.write.v2.Request`**. The default is `none`, which keeps today's behaviour.

| Value | Requirement | Behaviour |
| --- | --- | --- |
| `none` (default) | — | Plain Remote Write 2.0, no field restrictions |
| `stateless` | `--enable-feature=metadata-wal-records` **or** `--enable-feature=type-and-unit-labels` | Appends `;mode=stateless` to the Content-Type, defaults `send_native_histograms` to true, and makes each batch self-contained. **Drops classic histogram float series, series with an unspecified `Metadata.type`, and exemplars with no matching live sample/histogram in the same shard batch** |
| `stateless-st` | Above + `--enable-feature=st-storage` | All `stateless` rules plus **drops cumulative series (counter, histogram, summary `_sum`/`_count`) without a start timestamp** |

From the `<remote_write>` comment in `docs/configuration/configuration.md` at the tag, plus [Remote-Write 2.0 spec Modes](https://prometheus.io/docs/specs/prw/remote_write_spec_2_0/#modes). The spec defines `stateless` as the mode that makes every `TimeSeries` message self-contained and typed (exemplars attached, classic histograms converted to NHCB, `Metadata.type` always set) and `stateless-st` as adding a `start_timestamp` requirement on cumulative types. A receiver that does not know a mode may reject it early with **415 Unsupported Media Type**.

```yaml
remote_write:
  - url: https://receiver.example/api/v1/write
    protobuf_message: io.prometheus.write.v2.Request
    mode: stateless
```

### Other Remote Write changes in the same release

- **Per-batch exemplar coalescing** (#20070): exemplars are attached to matching `io.prometheus.write.v2.TimeSeries` entries within a batch, in all modes. This is why exemplar delivery works in `stateless`/`stateless-st`. In `none` mode, unmatched exemplars are still sent detached rather than dropped.
- **Per-field metadata metrics** (#20107): `prometheus_remote_storage_samples_metadata_total` and `prometheus_remote_storage_histograms_metadata_total` carry a `field` label (`type`/`unit`/`help`). This is how you measure what metadata actually leaves the sender.
- **WAL metadata fallback** (#20223): with `type-and-unit-labels` enabled, empty `__type__`/`__unit__` labels fall back to cached WAL metadata.

## 2. Metadata, end to end

| Feature | Flag / condition | What happens |
| --- | --- | --- |
| Metadata relabeling (#20101) | `--enable-feature=metadata-relabeling` | `metric_relabel_configs` can read and modify `__type__`, `__unit__`, `__help__`. Replacing with an empty value clears the field. `labeldrop`/`labelkeep` do not remove metadata |
| Recording rule `metadata` (#20243) | `metadata-wal-records` or `type-and-unit-labels` | Rules accept `metadata: {help, type, unit}`; the values are recorded when one of those flags is on |
| Automatic deduction (#20274) | `--enable-feature=auto-recording-metadata` | Derives series metadata for recording rule output |
| Alert label cleanup (#20407) | Always | `__type__`/`__unit__` are stripped from `Alert.Labels`, `ALERTS`, `ALERTS_FOR_STATE`, including when set explicitly in rule or group `labels` |

Two cautions:

1. If you already used `__type__`/`__unit__`/`__help__` as temporary label names, turning this on **changes what those relabels do** — the release notes warn about exactly this.
2. With `metadata-relabeling` alone, the labels are **only visible during relabeling** and are not stored on the series. `type-and-unit-labels` is a separate flag for that, and `__help__` stays metadata-only even then.

## 3. PromQL and histograms

### Dot and UTF-8 names (accepted by default)

```promql
# Up to 3.16 — quoted selector
{"http.server.request.duration", "service.name"="api"}

# 3.17 — the same series, unquoted
http.server.request.duration{service.name="api"}
```

| Name | First character | Subsequent characters |
| --- | --- | --- |
| Metric | Unicode letter, `_`, `:` | Unicode letter, ASCII digit, `_`, `:`, `.` |
| Label | Unicode letter, `_` | Unicode letter, ASCII digit, `_`, `.` |

- Dots are ordinary name characters. `resource.k8s.namespace` and `target.info` have no namespace or field-access meaning. Consecutive and trailing dots (`foo..bar`, `foo.`) are allowed.
- A leading dot or digit (`.5`), combining marks, non-ASCII digits, emoji, spaces and other punctuation still require quotes.
- `Inf`, `NaN` and `5m` remain numeric/duration literals. Select metrics with those names via `{"Inf"}`, `{"NaN"}`, `{"5m"}`; `Inf.total` and `NaN.total` are metric names.
- Names keep their exact spelling with no normalization or case folding (Latin `a` and Cyrillic `а` differ; precomposed `ö` can be unquoted, `o` + combining diaeresis cannot).
- **Printing still quotes by default.** `--enable-feature=promql-unquoted-utf8-names` changes *printing only*; it does not affect what input is accepted. This keeps stored rule files stable across 3.x.
- **Storage, ingestion validation, text exposition and name translation are unchanged.** Only the query grammar got wider.

### The rest

- **Bitwise operators** (#19827): `bitand`, `bitor`, `bitxor` as binary operators.
- **NHCB as classic** (#18048): with `--enable-feature=promql-native-histograms-as-classic`, custom-bucket native histograms can be queried like classic histograms.
- **OpenMetrics 2.0 RC scraping** (#20091): `--enable-feature=openmetrics2` accepts `application/openmetrics-text;version=2.0.0-rc`.
- **Performance** (#20353 and friends): sliding windows are scanned incrementally in `rate`·`increase`·`resets`·`changes`, which removes per-step float slice shifts in `matrixIterSlice`. Same values, lower cost on wide range queries.

## 4. Upgrade checklist (RC)

1. **Keep production on 3.16.** `v3.17.0-rc.0` is a pre-release and the notes call it a testing release.
2. **Fix the flag combination first.** Which of `metadata-relabeling` / `metadata-wal-records` / `type-and-unit-labels` / `st-storage` / `promql-native-histograms-as-classic` / `openmetrics2` / `promql-unquoted-utf8-names` are on determines which fields and labels appear.
3. **`mode` only works with the v2 message.** With the default `prometheus.WriteRequest`, `mode` does not do what you expect.
4. **Count what gets dropped.** `stateless` drops classic histogram floats, untyped series and unmatched exemplars; `stateless-st` also drops cumulative series without a start timestamp. Compare series counts before and after.
5. **Check ingestion name validation.** With `metric_name_validation_scheme: legacy`, dot/UTF-8 names are not stored as-is. OTel-style names need `utf8`.
6. **Diff rules and dashboards.** Query input got wider but output stays quoted; if a re-saved rule file shows a diff, that is a different change.
7. **Watch delivery with metrics.** Use `prometheus_remote_storage_samples_metadata_total{field="type"}` (#20107).

```bash
bash check_prom_317_readiness.sh --url http://localhost:9090
bash check_prom_317_readiness.sh --config /etc/prometheus/prometheus.yml
```

## 5. The check script

`check_prom_317_readiness.sh` is **read-only**: it makes GET requests to `/api/v1/status/buildinfo`, `/flags` and `/config`, or reads a config file you pass. It reports version and pre-release status, relevant feature flags and combination warnings (e.g. `stateless` without the metadata flags, `stateless-st` without `st-storage`), `remote_write.mode` against `protobuf_message`, and the ingestion name validation scheme.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/51_prometheus_v317_rc/check_prom_317_readiness.sh
bash check_prom_317_readiness.sh --self-test     # 13 checks, no network
bash check_prom_317_readiness.sh --url http://localhost:9090
```

As of 2026-12-06 the self-test passes 13/13.

## 6. Fact table

| Item | Value / condition | Source |
| --- | --- | --- |
| Publication | tag name `2026-11-30`, released `2026-12-01 14:55 UTC`, `prerelease: true` | GitHub Releases API |
| Size | 188 PRs · 362 files · `+41,942/-20,606` · "largest code diff of the last five minor releases" · 71 contributors (36 first-time) | Release body |
| `mode` field | `none`/`stateless`/`stateless-st`, v2 request only, default `none` | `<remote_write>` comment at tag, #20098 |
| `stateless` requirement | `metadata-wal-records` or `type-and-unit-labels` | same comment |
| `stateless-st` requirement | above + `st-storage` | same comment |
| `stateless` drops | classic histogram float series, series without `Metadata.type`, unmatched exemplars in the same shard batch | same comment |
| Mode definitions | self-contained TimeSeries; `stateless-st` adds `start_timestamp` on cumulative types; unknown mode may be rejected with 415 | Remote-Write 2.0 spec, Modes |
| Metadata relabeling | `--enable-feature=metadata-relabeling`, `__type__`/`__unit__`/`__help__`, empty replace clears, `labeldrop`/`labelkeep` do not remove | `<metric_relabel_configs>` comment at tag |
| Recording rule metadata | `metadata: {help, type, unit}` with `metadata-wal-records` or `type-and-unit-labels` | #20243 |
| Alert labels | `__type__`/`__unit__` stripped from `Alert.Labels`, `ALERTS`, `ALERTS_FOR_STATE`, rule/group `labels` | #20407 |
| PromQL name rules | first/subsequent character table, quoting exceptions, `Inf`/`NaN`/duration literals, no normalization | `docs/querying/basics.md`, "Metric and label names" |
| Printing default | quoted; `promql-unquoted-utf8-names` affects printing only | same doc; commit `a3bd20c` "restore conservative name printing by default" |
| Security | Go 1.26.10 (`CVE-2026-111943`), x/net v0.62.0 (`CVE-2026-78661`/`CVE-2026-97045`), `/graph` open redirect | three `[SECURITY]` entries in the release notes |

### Not verified

- No independent press or blog coverage was cross-checked (the search API was unavailable). Everything above comes from primary sources: the release notes, the docs at the tag, and the protocol spec.
- How many exemplars actually get attached in `stateless` mode in a real deployment — measure with the #20107 metrics.
- The date of the final 3.17.0 release has not been published.
