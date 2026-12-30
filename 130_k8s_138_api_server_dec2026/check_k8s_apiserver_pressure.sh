#!/usr/bin/env bash
# check_k8s_apiserver_pressure.sh — read-only local check for Kubernetes v1.38 API server
# write-throughput signals (v1.0.0)
# Part of ddukbg/devsecops.kr · 130_k8s_138_api_server_dec2026 (Post 130, 2026-12-30)
#
# What it does — READ ONLY, no network, no cluster access, no kubectl required:
#   1. --flags FILE   : greps a kube-apiserver flag/manifest/config text for v1.38 feature gates
#                       that are on by default (WatchCacheStallResume, ConsistentGetFromCache)
#                       and for gates that should NOT be turned off (WatchList, WatchListClient).
#                       Also flags GOGC >= 200 seen in the text (raising GOGC only grows the heap).
#   2. --metrics FILE : greps a Prometheus text snapshot (e.g. saved from
#                       /metrics on kube-apiserver) and lists which allocation / watch-cache
#                       metric families are present. Names vary by version — absence of a name
#                       is reported as "not found in this file", not as an error.
#      --metrics-before FILE --metrics-after FILE --window-seconds N
#                     : sums go_memstats_alloc_bytes_total from two snapshots and computes the
#                       sustained allocation rate (GB/s) against the ≈6–8 GB/s Go GC ceiling
#                       described in the v1.38 blog (kubernetes.io/blog/2026/12/29).
#                       6–8 GB/s => WARN, >= 8 GB/s => HIGH.
#   3. --version vX.Y.Z : notes whether v1.38+ defaults apply (v1.38 turns the two gates on by
#                       default; older versions need them enabled explicitly to get the wins).
#   4. --self-test    : runs built-in fixture tests (no cluster, no files outside a temp dir).
#
# Exit codes: 0 = checked, nothing flagged
#             1 = flagged (a gate turned off, GOGC high, or allocation rate over the ceiling)
#             2 = usage error or nothing to check
#
# Usage:
#   bash check_k8s_apiserver_pressure.sh --flags apiserver-flags.txt
#   bash check_k8s_apiserver_pressure.sh --metrics apiserver-metrics.txt
#   bash check_k8s_apiserver_pressure.sh --metrics-before before.txt --metrics-after after.txt --window-seconds 60
#   bash check_k8s_apiserver_pressure.sh --flags apiserver-flags.txt --version v1.38.0 --json
#   bash check_k8s_apiserver_pressure.sh --self-test
#
# Never changes anything. It only reads text files you pass in.
set -u

VERSION="1.0.0"
FLAGS_FILE=""
METRICS_FILE=""
MBEFORE=""
MAFTER=""
WINDOW="60"
KVER=""
JSON=0
QUIET=0
SELFTEST=0

FINDINGS=0
NOTES=0

usage() {
  sed -n '2,40p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --flags) FLAGS_FILE="${2:-}"; shift 2 ;;
    --metrics) METRICS_FILE="${2:-}"; shift 2 ;;
    --metrics-before) MBEFORE="${2:-}"; shift 2 ;;
    --metrics-after) MAFTER="${2:-}"; shift 2 ;;
    --window-seconds) WINDOW="${2:-}"; shift 2 ;;
    --version) KVER="${2:-}"; shift 2 ;;
    --json) JSON=1; shift ;;
    --quiet) QUIET=1; shift ;;
    --self-test) SELFTEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

say()  { [ "$QUIET" -eq 1 ] || echo "$@"; }
flag() { FINDINGS=$((FINDINGS + 1)); [ "$QUIET" -eq 1 ] || echo "FLAG  $*"; }
note() { NOTES=$((NOTES + 1));    [ "$QUIET" -eq 1 ] || echo "INFO  $*"; }
ok()   { [ "$QUIET" -eq 1 ] || echo "OK    $*"; }

# ---------------------------------------------------------------------------
# flags / manifest text checks
# ---------------------------------------------------------------------------
check_flags_text() {
  local file="$1"
  local lines="" rc=0

  lines=$(grep -nE 'WatchCacheStallResume[[:space:]]*=[[:space:]]*false' "$file" 2>/dev/null || true)
  if [ -n "$lines" ]; then
    flag "WatchCacheStallResume=false found — v1.38 keeps this gate on by default; turning it off brings back forced watcher terminations."
  fi
  lines=$(grep -nE 'ConsistentGetFromCache[[:space:]]*=[[:space:]]*false' "$file" 2>/dev/null || true)
  if [ -n "$lines" ]; then
    flag "ConsistentGetFromCache=false found — v1.38 has this Beta gate on by default; turning it off stops conflict retries being served from the watch cache."
  fi
  lines=$(grep -nE 'WatchList(Client)?[[:space:]]*=[[:space:]]*false' "$file" 2>/dev/null || true)
  if [ -n "$lines" ]; then
    flag "WatchList/WatchListClient=false found — these gates are locked on in v1.38 (GA); remove the false entry before upgrading."
  fi

  # GOGC in a manifest / env dump (e.g. GOGC: "400", GOGC=400, or name: GOGC / value: "400")
  local gogc g1 g2
  g1=$(grep -oE 'GOGC["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"']?[0-9]+' "$file" 2>/dev/null | grep -oE '[0-9]+$' || true)
  g2=$(grep -A1 -E 'GOGC' "$file" 2>/dev/null | grep -iE 'value' | grep -oE '[0-9]+' || true)
  gogc=$(printf '%s\n%s\n' "$g1" "$g2" | grep -E '^[0-9]+$' | sort -n | tail -1 || true)
  if [ -n "$gogc" ] && [ "$gogc" -ge 200 ] 2>/dev/null; then
    flag "GOGC=$gogc found — raising GOGC buys temporary headroom at the cost of a much larger heap; it does not raise the ≈6–8 GB/s allocation ceiling."
  elif [ -n "$gogc" ]; then
    ok "GOGC=$gogc found (below 200)."
  fi

  if [ "$FINDINGS" -eq 0 ]; then
    ok "no gate turned off / no high GOGC in $file"
  fi
}

# ---------------------------------------------------------------------------
# metrics text helpers
# ---------------------------------------------------------------------------
METRIC_RE_ALLOC='^go_memstats_alloc_bytes_total([[:space:]]|\{)'
METRIC_FAMILIES="go_memstats_alloc_bytes_total go_memstats_heap_alloc_bytes go_gc_duration_seconds process_cpu_seconds_total apiserver_registered_watchers apiserver_watch_cache_events_dispatched_total apiserver_request_duration_seconds etcd_request_duration_seconds apiserver_storage_objects apiserver_longrunning_requests"

check_metrics_presence() {
  local file="$1" found=0
  for fam in $METRIC_FAMILIES; do
    if grep -qE "^${fam}([[:space:]]|\{)" "$file" 2>/dev/null; then
      ok "metric present: $fam"
      found=$((found + 1))
    else
      say "MISS  metric not in this file: $fam"
    fi
  done
  if [ "$found" -eq 0 ]; then
    note "none of the known allocation / watch-cache metric families were found in $file — check that this is a kube-apiserver /metrics text dump."
  fi
  local watchers
  watchers=$(awk '/^apiserver_registered_watchers(\{|[[:space:]])/ {s+=$NF} END {printf "%d", s+0}' "$file" 2>/dev/null || echo 0)
  if [ -n "$watchers" ] && [ "$watchers" -gt 0 ] 2>/dev/null; then
    note "apiserver_registered_watchers total = $watchers (watch count baseline — compare before/after upgrade)."
  fi
  # watch cache stall / watcher termination counters (names differ by version; grep loosely)
  local wstall
  wstall=$(grep -cE 'watch_cache.*(terminat|stall|unsync)|watcher.*terminat' "$file" 2>/dev/null || true)
  if [ "${wstall:-0}" -gt 0 ] 2>/dev/null; then
    note "watch-cache stall/termination metric lines present: $wstall — record this counter before and after the upgrade."
  fi
}

sum_alloc_bytes() {
  awk '/^go_memstats_alloc_bytes_total([[:space:]]|\{)/ {s+=$NF} END {printf "%.0f", s+0}' "$1" 2>/dev/null || echo 0
}

check_alloc_rate() {
  local before="$1" after="$2" win="$3"
  local b a rate gbs verdict
  b=$(sum_alloc_bytes "$before")
  a=$(sum_alloc_bytes "$after")
  if [ "$b" = "0" ] || [ -z "$b" ]; then
    note "no go_memstats_alloc_bytes_total in $before — rate not computed."
    return 2
  fi
  rate=$(awk -v a="$a" -v b="$b" -v w="$win" 'BEGIN { if (w <= 0) { print "0"; exit } d = a - b; if (d < 0) d = 0; printf "%.0f", d / w }')
  gbs=$(awk -v r="$rate" 'BEGIN { printf "%.2f", r / 1000000000 }')
  verdict=$(awk -v g="$gbs" 'BEGIN { if (g >= 8.0) print "HIGH"; else if (g >= 6.0) print "WARN"; else print "OK" }')
  say "INFO  go_memstats_alloc_bytes_total delta over ${win}s = ${rate} B/s = ${gbs} GB/s (Go GC ceiling ≈ 6–8 GB/s) → ${verdict}"
  if [ "$verdict" = "HIGH" ]; then
    flag "allocation rate ${gbs} GB/s is at or above the ≈8 GB/s Go GC sweep ceiling — kube-apiserver write throughput is capped here."
  elif [ "$verdict" = "WARN" ]; then
    flag "allocation rate ${gbs} GB/s is inside the 6–8 GB/s ceiling band — near the point where bursts can tip into sticky degradation."
  else
    ok "allocation rate ${gbs} GB/s is below the 6–8 GB/s ceiling band."
  fi
  return 0
}

check_version_note() {
  local v="$1"
  case "$v" in
    v1.3[89]*|v1.4*|1.3[89]*|1.4*) note "version $v: v1.38+ has WatchCacheStallResume and ConsistentGetFromCache on by default." ;;
    *) note "version $v: before v1.38 — enabling WatchCacheStallResume / ConsistentGetFromCache explicitly is needed to get the write-path gains." ;;
  esac
}

# ---------------------------------------------------------------------------
# self-test
# ---------------------------------------------------------------------------
self_test() {
  local tmpd total pass
  tmpd=$(mktemp -d 2>/dev/null || echo "/tmp/k8s130_selftest_$$")
  mkdir -p "$tmpd"
  total=0; pass=0

  _st() { # name expected_exit
    local name="$1" exp="$2"; shift 2
    total=$((total + 1))
    "$@" >/dev/null 2>&1
    local rc=$?
    if [ "$rc" = "$exp" ]; then pass=$((pass + 1)); echo "  PASS  $name (exit $rc)"; else echo "  FAIL  $name (exit $rc, want $exp)"; fi
  }

  # 1. clean flags → 0
  printf -- '--feature-gates=WatchCacheStallResume=true,ConsistentGetFromCache=true\n--watch-cache=true\n' > "$tmpd/clean.txt"
  _st "clean flags exit 0" 0 bash "$0" --flags "$tmpd/clean.txt" --quiet

  # 2. WatchCacheStallResume=false → 1
  printf -- '--feature-gates=WatchCacheStallResume=false\n' > "$tmpd/stall.txt"
  _st "WatchCacheStallResume=false flagged" 1 bash "$0" --flags "$tmpd/stall.txt" --quiet

  # 3. ConsistentGetFromCache=false → 1
  printf -- '--feature-gates=ConsistentGetFromCache=false\n' > "$tmpd/cache.txt"
  _st "ConsistentGetFromCache=false flagged" 1 bash "$0" --flags "$tmpd/cache.txt" --quiet

  # 4. WatchList=false → 1
  printf -- '--feature-gates=WatchList=false\n' > "$tmpd/wl.txt"
  _st "WatchList=false flagged" 1 bash "$0" --flags "$tmpd/wl.txt" --quiet

  # 5. WatchListClient=false → 1
  printf -- '--feature-gates=WatchListClient=false\n' > "$tmpd/wlc.txt"
  _st "WatchListClient=false flagged" 1 bash "$0" --flags "$tmpd/wlc.txt" --quiet

  # 6. GOGC 400 in manifest → 1
  printf -- 'env:\n- name: GOGC\n  value: "400"\n' > "$tmpd/gogc.txt"
  _st "GOGC=400 flagged" 1 bash "$0" --flags "$tmpd/gogc.txt" --quiet

  # 7. GOGC 100 → 0
  printf -- 'env:\n- name: GOGC\n  value: "100"\n' > "$tmpd/gogc100.txt"
  _st "GOGC=100 accepted" 0 bash "$0" --flags "$tmpd/gogc100.txt" --quiet

  # 8. metrics rate 4.66 GB/s over 60s → 0
  echo 'go_memstats_alloc_bytes_total 100000000000' > "$tmpd/b.txt"
  awk 'BEGIN{printf "go_memstats_alloc_bytes_total %.0f\n", 100000000000 + 4.66e9*60}' > "$tmpd/a1.txt"
  _st "alloc rate 4.66 GB/s passes" 0 bash "$0" --metrics-before "$tmpd/b.txt" --metrics-after "$tmpd/a1.txt" --window-seconds 60 --quiet

  # 9. metrics rate 7.0 GB/s → 1 (WARN band)
  awk 'BEGIN{printf "go_memstats_alloc_bytes_total %.0f\n", 100000000000 + 7.0e9*60}' > "$tmpd/a2.txt"
  _st "alloc rate 7.0 GB/s flagged" 1 bash "$0" --metrics-before "$tmpd/b.txt" --metrics-after "$tmpd/a2.txt" --window-seconds 60 --quiet

  # 10. metrics rate 8.5 GB/s → 1 (HIGH)
  awk 'BEGIN{printf "go_memstats_alloc_bytes_total %.0f\n", 100000000000 + 8.5e9*60}' > "$tmpd/a3.txt"
  _st "alloc rate 8.5 GB/s flagged" 1 bash "$0" --metrics-before "$tmpd/b.txt" --metrics-after "$tmpd/a3.txt" --window-seconds 60 --quiet

  # 11. multiple series summed (two apiservers each 3.5 GB/s → 7.0 GB/s → flagged)
  echo 'go_memstats_alloc_bytes_total{instance="10.0.0.1:6443"} 100000000000' > "$tmpd/b2.txt"
  echo 'go_memstats_alloc_bytes_total{instance="10.0.0.2:6443"} 100000000000' >> "$tmpd/b2.txt"
  awk 'BEGIN{printf "go_memstats_alloc_bytes_total{instance=\"10.0.0.1:6443\"} %.0f\n", 100000000000 + 3.5e9*60; printf "go_memstats_alloc_bytes_total{instance=\"10.0.0.2:6443\"} %.0f\n", 100000000000 + 3.5e9*60}' > "$tmpd/a4.txt"
  _st "summed multi-series allocations flagged" 1 bash "$0" --metrics-before "$tmpd/b2.txt" --metrics-after "$tmpd/a4.txt" --window-seconds 60 --quiet

  # 12. metrics presence only → 0
  { echo 'go_memstats_alloc_bytes_total 1'; echo 'apiserver_registered_watchers{kind="Pod"} 42'; echo 'process_cpu_seconds_total 12.5'; } > "$tmpd/metrics.txt"
  _st "metrics presence check exit 0" 0 bash "$0" --metrics "$tmpd/metrics.txt" --quiet

  # 13. missing file → 0? no: nothing to check → exit 2
  _st "missing flags file exit 2" 2 bash "$0" --flags "$tmpd/does_not_exist.txt" --quiet

  # 14. no inputs at all → exit 2
  _st "no inputs exit 2" 2 bash "$0" --quiet

  # 15. json output parses (python3 optional)
  if command -v python3 >/dev/null 2>&1; then
    total=$((total + 1))
    out=$(bash "$0" --flags "$tmpd/stall.txt" --json 2>/dev/null)
    if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["findings"]>=1' 2>/dev/null; then
      pass=$((pass + 1)); echo "  PASS  json output valid (exit 1)"
    else
      echo "  FAIL  json output invalid"
    fi
  fi

  rm -rf "$tmpd"
  echo "self-test: $pass/$total passed"
  [ "$pass" = "$total" ] && return 0 || return 1
}

[ "$JSON" -eq 1 ] && QUIET=1

if [ "$SELFTEST" -eq 1 ]; then
  self_test
  exit $?
fi

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
ANY=0
if [ -n "$FLAGS_FILE" ]; then
  ANY=1
  if [ ! -f "$FLAGS_FILE" ]; then echo "flags file not found: $FLAGS_FILE" >&2; exit 2; fi
fi
if [ -n "$METRICS_FILE" ]; then
  ANY=1
  if [ ! -f "$METRICS_FILE" ]; then echo "metrics file not found: $METRICS_FILE" >&2; exit 2; fi
fi
if [ -n "$MBEFORE" ] || [ -n "$MAFTER" ]; then
  ANY=1
  if [ ! -f "$MBEFORE" ] || [ ! -f "$MAFTER" ]; then echo "metrics before/after file not found" >&2; exit 2; fi
  case "$WINDOW" in ''|*[!0-9]*) echo "--window-seconds must be a positive integer" >&2; exit 2 ;; esac
  [ "$WINDOW" -gt 0 ] || { echo "--window-seconds must be > 0" >&2; exit 2; }
fi
if [ "$ANY" -eq 0 ]; then
  echo "nothing to check — pass --flags FILE and/or --metrics FILE (or --self-test)" >&2
  exit 2
fi

[ -n "$KVER" ] && check_version_note "$KVER"
[ -n "$FLAGS_FILE" ] && check_flags_text "$FLAGS_FILE"
[ -n "$METRICS_FILE" ] && check_metrics_presence "$METRICS_FILE"
if [ -n "$MBEFORE" ] && [ -n "$MAFTER" ]; then
  check_alloc_rate "$MBEFORE" "$MAFTER" "$WINDOW" || true
fi

if [ "$JSON" -eq 1 ]; then
  printf '{"script":"check_k8s_apiserver_pressure.sh","version":"%s","findings":%d,"notes":%d,"result":"%s"}\n' \
    "$VERSION" "$FINDINGS" "$NOTES" "$([ "$FINDINGS" -gt 0 ] && echo flagged || echo clean)"
fi

if [ "$FINDINGS" -gt 0 ]; then
  say "RESULT: flagged ($FINDINGS finding(s))"
  exit 1
fi
say "RESULT: clean"
exit 0
