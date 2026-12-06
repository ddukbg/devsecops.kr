#!/usr/bin/env bash
# check_prom_317_readiness.sh — 51편(Prometheus v3.17.0-rc.0) 읽기 전용 점검
# Prometheus를 바꾸지 않습니다. HTTP GET과 설정 파일 읽기만 합니다.
# 기준: 2026-12-01 공개 v3.17.0-rc.0 릴리스 노트 + 태그 시점 docs/configuration.md
#   - remote_write.mode: none | stateless | stateless-st (EXPERIMENTAL, v2 Request에서만)
#   - stateless  : metadata-wal-records 또는 type-and-unit-labels 필요
#   - stateless-st: 위 조건 + st-storage 필요
#   - PromQL 점(.)·UTF-8 이름은 입력 기본 허용, 출력은 따옴표 기본
# 사용: bash check_prom_317_readiness.sh [--url http://localhost:9090] [--config prometheus.yml]
#                                     [--buildinfo FILE] [--flags FILE] [--verbose] [--self-test]
set -u

URL=""
CONFIG=""
BUILDINFO_FILE=""
FLAGS_FILE=""
VERBOSE=0
SELF_TEST=0

usage() {
  cat <<'EOF'
사용법: bash check_prom_317_readiness.sh [옵션]

  --url URL         실행 중인 Prometheus 주소 (기본 http://localhost:9090)
                    /api/v1/status/buildinfo, /flags, /config 를 GET만 합니다
  --config FILE     prometheus.yml 직접 지정 (URL 대신 또는 함께)
  --buildinfo FILE  buildinfo JSON 파일 사용 (네트워크 없이 검사)
  --flags FILE      flags JSON 파일 사용 (네트워크 없이 검사)
  --verbose         확인한 값을 모두 출력
  --self-test       판정 로직을 픽스처로 자체 검증하고 종료
  -h, --help        이 도움말
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --url) URL="${2:-}"; shift 2 ;;
    --config) CONFIG="${2:-}"; shift 2 ;;
    --buildinfo) BUILDINFO_FILE="${2:-}"; shift 2 ;;
    --flags) FLAGS_FILE="${2:-}"; shift 2 ;;
    --verbose|-v) VERBOSE=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 1 ;;
  esac
done

OK=0; WARN=0; INFO=0
ok()   { printf '  [OK]   %s\n' "$*"; OK=$((OK+1)); }
warn() { printf '  [WARN] %s\n' "$*"; WARN=$((WARN+1)); }
info() { printf '  [INFO] %s\n' "$*"; INFO=$((INFO+1)); }
vlog() { [ "$VERBOSE" -eq 1 ] && printf '         %s\n' "$*"; return 0; }

# ---------------------------------------------------------------- helpers
# JSON에서 "key":"value" 추출 (공백 허용)
json_str() {
  grep -o "\"$2\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" "$1" 2>/dev/null \
    | head -n 1 | sed -E 's/.*:[[:space:]]*"([^"]*)"/\1/'
}

# 설정에서 key: value 의 값들 (주석·따옴표 제거, 앞뒤 공백 제거)
cfg_values() {
  sed -E 's/#.*$//' "$1" 2>/dev/null \
    | grep -E "^[[:space:]]*(-[[:space:]]*)?$2[[:space:]]*:" \
    | sed -E "s/^[[:space:]]*(-[[:space:]]*)?$2[[:space:]]*:[[:space:]]*//" \
    | sed -E 's/[[:space:]]+$//' | tr -d '"' | tr -d "'"
}

cfg_has_key() {
  sed -E 's/#.*$//' "$1" 2>/dev/null \
    | grep -qE "^[[:space:]]*(-[[:space:]]*)?$2[[:space:]]*:" && return 0 || return 1
}

flag_on() {
  # flags JSON: "name":"true"
  local v
  v=$(json_str "$1" "$2")
  [ "$v" = "true" ] && return 0 || return 1
}

# ---------------------------------------------------------------- checks
check_version() {
  local f="$1" ver major minor
  if [ ! -s "$f" ]; then
    warn "buildinfo를 읽지 못했습니다: $f"
    return
  fi
  ver=$(json_str "$f" version)
  [ -z "$ver" ] && ver=$(grep -o '"version"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" | head -n1 | sed -E 's/.*"([^"]*)"$/\1/')
  if [ -z "$ver" ]; then
    warn "buildinfo에서 version을 찾지 못했습니다."
    return
  fi
  vlog "version = $ver"
  major=$(printf '%s' "$ver" | cut -d. -f1 | tr -dc '0-9')
  minor=$(printf '%s' "$ver" | cut -d. -f2 | tr -dc '0-9')
  if [ -z "$major" ] || [ -z "$minor" ]; then
    info "버전 형식을 해석하지 못했습니다: $ver"
    return
  fi
  case "$ver" in
    *-rc*|*-RC*|*-beta*|*-alpha*)
      info "$ver — pre-release 빌드입니다. 프로덕션 대신 스테이징에서 확인하세요." ;;
    *) : ;;
  esac
  if [ "$major" -gt 3 ] || { [ "$major" -eq 3 ] && [ "$minor" -ge 17 ]; }; then
    ok "$ver — 3.17 이상"
  else
    info "$ver — 3.17 미만입니다. 이 릴리스의 remote_write.mode·메타데이터·UTC 이름 변경은 없습니다."
  fi
}

check_flags() {
  local f="$1"
  if [ ! -s "$f" ]; then
    warn "flags를 읽지 못했습니다: $f"
    return
  fi
  local name
  for name in metadata-relabeling metadata-wal-records type-and-unit-labels st-storage \
              promql-native-histograms-as-classic promql-unquoted-utf8-names openmetrics2 \
              auto-recording-metadata; do
    if flag_on "$f" "$name"; then
      ok "--enable-feature=$name 켜짐"
    else
      vlog "--enable-feature=$name 꺼짐"
    fi
  done
  if flag_on "$f" "promql-unquoted-utf8-names"; then
    info "promql-unquoted-utf8-names는 출력 방식만 바꿉니다(입력 허용과 무관)."
  fi
  if flag_on "$f" "metadata-relabeling" && ! flag_on "$f" "type-and-unit-labels"; then
    info "metadata-relabeling만 켜면 __type__·__unit__·__help__는 relabel 단계에서만 보이고 시리즈 라벨로 저장되지 않습니다."
  fi
}

check_remote_write() {
  local cfg="$1" flags="$2"
  if [ ! -s "$cfg" ]; then
    warn "설정을 읽지 못했습니다: $cfg"
    return
  fi
  if ! grep -qE '^[[:space:]]*remote_write[[:space:]]*:' "$cfg"; then
    info "remote_write 블록이 없습니다 — 이 릴리스의 mode 변경은 해당 없음."
    return
  fi
  local modes mode rc=0
  modes=$(cfg_values "$cfg" mode)
  if [ -z "$modes" ]; then
    ok "remote_write에 mode가 없습니다(= none). 기본 동작 그대로입니다."
  fi
  for mode in $modes; do
    case "$mode" in
      stateless|stateless-st)
        ok "remote_write.mode = $mode"
        rc=1 ;;
      none) ok "remote_write.mode = none" ;;
      *) warn "알 수 없는 mode 값: $mode (none|stateless|stateless-st)" ;;
    esac
  done
  [ "$rc" -eq 0 ] && return

  # v2 Request 여부
  if cfg_has_key "$cfg" protobuf_message; then
    if cfg_values "$cfg" protobuf_message | grep -q 'io.prometheus.write.v2.Request'; then
      vlog "protobuf_message = v2"
    else
      warn "mode는 protobuf_message: io.prometheus.write.v2.Request 에서만 동작합니다."
    fi
  else
    warn "protobuf_message가 없습니다(기본 prometheus.WriteRequest). mode를 쓰려면 v2로 바꿔야 합니다."
  fi

  # stateless 요구 플래그
  local have_meta=0
  flag_on "$flags" "metadata-wal-records" && have_meta=1
  flag_on "$flags" "type-and-unit-labels" && have_meta=1
  if [ "$have_meta" -eq 0 ]; then
    warn "stateless 모드는 metadata-wal-records 또는 type-and-unit-labels가 필요합니다."
  fi
  if printf '%s\n' $modes | grep -q 'stateless-st'; then
    if flag_on "$flags" "st-storage"; then
      vlog "st-storage 켜짐"
    else
      warn "stateless-st는 --enable-feature=st-storage가 필요합니다."
    fi
    info "stateless-st는 시작 타임스탬프가 없는 누적(counter/histogram/summary) 시리즈를 버립니다."
  fi
  if printf '%s\n' $modes | grep -q '^stateless$'; then
    info "stateless는 클래식 히스토그램 float 시리즈·타입 미지정 시리즈·짝 없는 exemplar를 버립니다."
  fi
}

check_ingest_names() {
  local cfg="$1" scheme
  if [ ! -s "$cfg" ]; then return; fi
  scheme=$(cfg_values "$cfg" metric_name_validation_scheme | head -n 1)
  [ -z "$scheme" ] && scheme=$(cfg_values "$cfg" metric_name_validation_scheme | head -n 1)
  if [ -z "$scheme" ]; then
    vlog "metric_name_validation_scheme 미지정(기본 utf8)"
    return
  fi
  case "$scheme" in
    legacy)
      warn "metric_name_validation_scheme: legacy — 점(.)·UTF-8 이름이 그대로 저장되지 않습니다. 수집 단계 에스케이프를 확인하세요." ;;
    utf8|'')
      ok "metric_name_validation_scheme: utf8 — 점·UTF-8 이름을 그대로 받습니다." ;;
    *) info "metric_name_validation_scheme: $scheme" ;;
  esac
}

run_scan() {
  local cfg="$1" binfo="$2" flags="$3"
  echo "== 버전 ======================================================="
  check_version "$binfo"
  echo "== 관련 feature flag ========================================="
  check_flags "$flags"
  echo "== remote_write.mode ========================================="
  check_remote_write "$cfg" "$flags"
  echo "== 수집 이름 검증 ============================================"
  check_ingest_names "$cfg"
  echo
  printf '결과: OK %d · WARN %d · INFO %d\n' "$OK" "$WARN" "$INFO"
  [ "$WARN" -gt 0 ] && echo "WARN은 켜기 전에 고치거나, mode를 none으로 두고 확인하세요."
  return 0
}

# ---------------------------------------------------------------- self-test
self_test() {
  local tmp total=0 fail=0 out got
  tmp=$(mktemp -d) || { echo "  FAIL 임시 디렉터리 생성"; return 1; }

  printf '%s\n' '{"status":"success","data":{"version":"3.16.1","revision":"abc"}}' > "$tmp/bi316.json"
  printf '%s\n' '{"data":{"version":"3.17.0-rc.0"}}' > "$tmp/birc.json"
  printf '%s\n' '{"data":{"version":"3.17.0"}}' > "$tmp/bi317.json"

  printf '%s\n' '{"data":{"metadata-relabeling":"true","metadata-wal-records":"false","type-and-unit-labels":"false","st-storage":"false","promql-unquoted-utf8-names":"true"}}' > "$tmp/flags_weak.json"
  printf '%s\n' '{"data":{"metadata-relabeling":"true","metadata-wal-records":"true","type-and-unit-labels":"false","st-storage":"true"}}' > "$tmp/flags_ok.json"

  cat > "$tmp/cfg_bad.yml" <<'YML'
global:
  metric_name_validation_scheme: legacy
remote_write:
  - url: https://receiver.example/api/v1/write
    mode: stateless-st
YML

  cat > "$tmp/cfg_ok.yml" <<'YML'
remote_write:
  - url: https://receiver.example/api/v1/write
    protobuf_message: io.prometheus.write.v2.Request
    mode: stateless
YML

  cat > "$tmp/cfg_none.yml" <<'YML'
scrape_configs:
  - job_name: prometheus
YML

  echo "[self-test] json_str·flag_on"
  total=$((total+1))
  got=$(json_str "$tmp/bi317.json" version)
  if [ "$got" = "3.17.0" ]; then echo "  ok   json_str version → 3.17.0"; else echo "  FAIL json_str → '$got'"; fail=$((fail+1)); fi
  total=$((total+1))
  if flag_on "$tmp/flags_weak.json" metadata-relabeling; then echo "  ok   flag_on true"; else echo "  FAIL flag_on true"; fail=$((fail+1)); fi
  total=$((total+1))
  if flag_on "$tmp/flags_weak.json" st-storage; then echo "  FAIL flag_on false 오탐"; fail=$((fail+1)); else echo "  ok   flag_on false"; fi

  echo "[self-test] 버전 판정"
  total=$((total+1))
  out=$(check_version "$tmp/bi316.json")
  case "$out" in *"3.17 미만"*) echo "  ok   3.16.1 → 3.17 미만";; *) echo "  FAIL 3.16.1 판정: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  out=$(check_version "$tmp/birc.json")
  case "$out" in *"pre-release"*) echo "  ok   rc → pre-release 경고";; *) echo "  FAIL rc 판정: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  out=$(check_version "$tmp/bi317.json")
  case "$out" in *"3.17 이상"*) echo "  ok   3.17.0 → 이상";; *) echo "  FAIL 3.17.0 판정: $out"; fail=$((fail+1));; esac

  echo "[self-test] 설정 판정"
  total=$((total+1))
  out=$(check_remote_write "$tmp/cfg_bad.yml" "$tmp/flags_weak.json")
  case "$out" in *"protobuf_message가 없습니다"*) echo "  ok   v2 아님 경고";; *) echo "  FAIL v2 경고: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  case "$out" in *"st-storage가 필요"*) echo "  ok   stateless-st 플래그 경고";; *) echo "  FAIL stateless-st 경고: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  case "$out" in *"metadata-wal-records 또는 type-and-unit-labels"*) echo "  ok   메타데이터 플래그 경고";; *) echo "  FAIL 메타데이터 경고: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  out=$(check_remote_write "$tmp/cfg_ok.yml" "$tmp/flags_ok.json")
  case "$out" in *WARN*) echo "  FAIL 정상 설정에서 WARN: $out"; fail=$((fail+1));; *) echo "  ok   v2 + metadata-wal-records 통과";; esac
  total=$((total+1))
  out=$(check_remote_write "$tmp/cfg_none.yml" "$tmp/flags_ok.json")
  case "$out" in *"remote_write 블록이 없습니다"*) echo "  ok   remote_write 없음 통과";; *) echo "  FAIL remote_write 없음: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  out=$(check_ingest_names "$tmp/cfg_bad.yml")
  case "$out" in *legacy*) echo "  ok   legacy 경고";; *) echo "  FAIL legacy 경고: $out"; fail=$((fail+1));; esac
  total=$((total+1))
  out=$(check_flags "$tmp/flags_ok.json")
  case "$out" in *metadata-wal-records*) echo "  ok   flags 목록 출력";; *) echo "  FAIL flags 목록: $out"; fail=$((fail+1));; esac

  rm -rf "$tmp"
  echo
  if [ "$fail" -eq 0 ]; then echo "[self-test] $total/$total 통과"; return 0; fi
  echo "[self-test] 실패 $fail 건 / $total"; return 1
}

if [ "$SELF_TEST" -eq 1 ]; then
  OK=0; WARN=0; INFO=0
  self_test
  exit $?
fi

# ---------------------------------------------------------------- inputs
TMPD=$(mktemp -d) || { echo "임시 디렉터리를 만들지 못했습니다." >&2; exit 1; }
trap 'rm -rf "$TMPD"' EXIT

BINFO="$TMPD/buildinfo.json"
FLAGS="$TMPD/flags.json"
CFG="$TMPD/config.yml"

if [ -n "$BUILDINFO_FILE" ]; then cp "$BUILDINFO_FILE" "$BINFO" 2>/dev/null || true; fi
if [ -n "$FLAGS_FILE" ]; then cp "$FLAGS_FILE" "$FLAGS" 2>/dev/null || true; fi
if [ -n "$CONFIG" ]; then cp "$CONFIG" "$CFG" 2>/dev/null || true; fi

if [ -z "$BUILDINFO_FILE" ] && [ -z "$FLAGS_FILE" ]; then
  [ -z "$URL" ] && URL="http://localhost:9090"
  echo "Prometheus: $URL (GET만, 읽기 전용)"
  if ! curl -fsS --max-time 5 "$URL/api/v1/status/buildinfo" -o "$BINFO" 2>/dev/null; then
    echo "  /api/v1/status/buildinfo 를 읽지 못했습니다. 주소·방화벽·인증을 확인하거나 --buildinfo FILE 로 넘기세요." >&2
  fi
  curl -fsS --max-time 5 "$URL/api/v1/status/flags" -o "$FLAGS" 2>/dev/null || true
  if [ -z "$CONFIG" ]; then
    if curl -fsS --max-time 8 "$URL/api/v1/status/config" -o "$TMPD/config.json" 2>/dev/null; then
      # {"status":"success","data":{"yaml":"...\n..."}} 의 yaml 문자열을 줄바꿈으로 복원
      sed -E 's/.*"yaml"[[:space:]]*:[[:space:]]*"//; s/"[[:space:]]*}[[:space:]]*}[[:space:]]*$//' "$TMPD/config.json" \
        | sed -E 's/\\n/\n/g; s/\\"/"/g; s/\\\\/\\/g' > "$CFG" || true
    fi
  fi
fi

if [ ! -s "$CFG" ]; then
  # 로컬 기본 경로 후보
  for cand in ./prometheus.yml ./prometheus.yaml /etc/prometheus/prometheus.yml; do
    if [ -s "$cand" ]; then cp "$cand" "$CFG"; echo "설정 파일 사용: $cand"; break; fi
  done
fi

echo "51편 점검 — Prometheus v3.17.0-rc.0 준비 상태 (읽기 전용, 아무것도 변경하지 않습니다)"
echo "기준: 2026-12-01 릴리스 노트 · docs/configuration.md의 remote_write.mode 주석"
echo
run_scan "$CFG" "$BINFO" "$FLAGS"
