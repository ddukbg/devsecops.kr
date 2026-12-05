#!/usr/bin/env bash
# check_obi_readiness.sh — OpenTelemetry OBI v1.0 도입 전 읽기 전용 점검
# 아무것도 변경하지 않습니다. 확인한 값과 판단만 출력합니다.
# 기준: OBI v1.0.0 (2026-10-30) · Config v2 · kernel 6.0+ (로그 상관 write 경로)
# 사용: bash check_obi_readiness.sh [--config PATH] [--obi PATH] [--kubectl] [--self-test]
set -u

CONFIG=""
OBI_BIN=""
USE_KUBECTL=0
SELF_TEST=0

usage() {
  cat <<'EOF'
사용법: bash check_obi_readiness.sh [옵션]

  --config PATH   OBI 설정 파일(Config v2) 경로
  --obi PATH      obi 바이너리 경로 (기본: PATH에서 찾기)
  --kubectl       Kubernetes DaemonSet 재시작 횟수 확인
  --self-test     버전 비교 로직만 자체 검증하고 종료
  -h, --help      이 도움말
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --config) CONFIG="${2:-}"; shift 2 ;;
    --obi) OBI_BIN="${2:-}"; shift 2 ;;
    --kubectl) USE_KUBECTL=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 1 ;;
  esac
done

OK=0; WARN=0; INFO=0
ok()   { printf '  [OK]   %s\n' "$*"; OK=$((OK+1)); }
warn() { printf '  [WARN] %s\n' "$*"; WARN=$((WARN+1)); }
info() { printf '  [INFO] %s\n' "$*"; INFO=$((INFO+1)); }

# kver_cmp A B → A<B면 1, 같으면 0, A>B면 2 출력 (major.minor만)
kver_cmp() {
  local a="$1" b="$2"
  local amaj=${a%%.*} amin=${a#*.}; amin=${amin%%.*}; amin=${amin%%-*}
  local bmaj=${b%%.*} bmin=${b#*.}; bmin=${bmin%%.*}; bmin=${bmin%%-*}
  case "$amaj$amin$bmaj$bmin" in *[!0-9]*) echo 9; return ;; esac
  if [ "$amaj" -lt "$bmaj" ] || { [ "$amaj" -eq "$bmaj" ] && [ "$amin" -lt "$bmin" ]; }; then
    echo 1
  elif [ "$amaj" -eq "$bmaj" ] && [ "$amin" -eq "$bmin" ]; then
    echo 0
  else
    echo 2
  fi
}

if [ "$SELF_TEST" -eq 1 ]; then
  fail=0
  check_case() {
    local got; got=$(kver_cmp "$1" "$2")
    if [ "$got" != "$3" ]; then
      echo "FAIL kver_cmp $1 $2 → $got (기대 $3)"; fail=1
    fi
  }
  check_case 5.10.274 6.0 1
  check_case 6.1.193 6.0 2
  check_case 6.0.0 6.0 0
  check_case 4.18.0 5.8 1
  check_case 7.4.0 6.0 2
  check_case 6.8 6.8.0 0
  check_case xx 6.0 9
  if [ "$fail" -eq 0 ]; then echo "self-test OK (7/7)"; exit 0; fi
  exit 1
fi

echo "OpenTelemetry OBI 준비 점검 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo

# ---------------------------------------------------------------- kernel
echo "1. 커널"
KREL="$(uname -r 2>/dev/null || echo unknown)"
case "$(kver_cmp "$KREL" 6.0)" in
  2|0) ok "커널 $KREL — 로그 상관 write() 경로(6.0+) 조건 충족" ;;
  1)
    if [ "$(kver_cmp "$KREL" 5.8)" = "2" ] || [ "$(kver_cmp "$KREL" 5.8)" = "0" ]; then
      warn "커널 $KREL — eBPF 기본은 되지만 로그 상관은 6.0+ 부터 write() 전체 경로를 덮습니다 (현재는 writev()만)"
    else
      warn "커널 $KREL — eBPF 계측에는 5.8+ 권장. 업그레이드 여부를 먼저 확인하세요"
    fi ;;
  *) info "커널 버전을 읽지 못했습니다 (uname -r: $KREL)" ;;
esac

if [ -e /sys/kernel/btf/vmlinux ]; then
  ok "BTF 존재 (/sys/kernel/btf/vmlinux) — CO-RE 기반 eBPF 로드 가능"
else
  warn "BTF 없음 — 커널 BTF(CONFIG_DEBUG_INFO_BTF)가 없으면 OBI eBPF 프로그램 로드가 실패할 수 있습니다"
fi

if [ -r /sys/kernel/security/lockdown ]; then
  LOCK="$(cat /sys/kernel/security/lockdown 2>/dev/null)"
  case "$LOCK" in
    *"[none]"*) ok "커널 lockdown none — CAP_SYS_ADMIN 기반 계측 가능" ;;
    *) warn "커널 lockdown 상태: $LOCK — integrity/confidentiality에서는 로그 상관 enricher가 동작하지 않습니다" ;;
  esac
else
  info "lockdown 상태 파일 없음 (/sys/kernel/security/lockdown) — 부팅 옵션에서 직접 확인"
fi
echo

# ---------------------------------------------------------------- obi binary
echo "2. OBI 바이너리"
if [ -z "$OBI_BIN" ]; then
  if command -v obi >/dev/null 2>&1; then OBI_BIN="$(command -v obi)"; fi
fi
if [ -n "$OBI_BIN" ] && [ -x "$OBI_BIN" ]; then
  VER="$("$OBI_BIN" --version 2>/dev/null | head -n 1)"
  [ -n "$VER" ] && ok "버전: $VER" || info "버전 문자열을 읽지 못했습니다: $OBI_BIN --version"
  if command -v getcap >/dev/null 2>&1; then
    CAP="$(getcap "$OBI_BIN" 2>/dev/null)"
    if [ -n "$CAP" ]; then
      ok "파일 capability: $CAP"
    elif [ "$(id -u 2>/dev/null || echo 1)" = "0" ]; then
      ok "파일 capability 없음 — root로 실행하는 구성입니다"
    else
      warn "파일 capability 없음 — 일반 사용자로 실행하면 권한 부족으로 실패합니다 (sudo 또는 cap_bpf·cap_sys_admin 부여 확인)"
    fi
  else
    info "getcap 없음 — 실행 계정(root 여부)과 capability 부여 방식을 직접 확인"
  fi
else
  warn "obi 바이너리를 찾지 못했습니다 — 컨테이너 이미지로 배포한다면 버전을 이미지 태그로 고정(v1.0.0)하세요"
fi
echo

# ---------------------------------------------------------------- config
echo "3. 설정 (Config v2)"
if [ -z "$CONFIG" ]; then
  info "--config 를 주면 Config v2·캡처 설정을 확인합니다"
elif [ ! -r "$CONFIG" ]; then
  warn "설정 파일을 읽을 수 없습니다: $CONFIG"
else
  if grep -Eq "^[[:space:]]*version:[[:space:]]*['\"]?2" "$CONFIG"; then
    ok "Config v2 표기 확인 (version: 2.x)"
  elif grep -Eq "^[[:space:]]*version:" "$CONFIG"; then
    warn "Config v1로 보입니다 — v1은 동결(수정·신규 기능 없음). obi config migrate 로 v2로 옮기세요"
  else
    warn "version 항목을 찾지 못했습니다 — OBI 1.0의 설정 계약은 Config v2입니다"
  fi

  if grep -Eq "traceparent|trace_context" "$CONFIG"; then
    ok "traceparent/전파 설정 항목 있음 — 켜면 요청당 CPU가 늘어납니다(실측 증가분의 약 2/3)"
  else
    info "traceparent 전파 설정 없음 — 기본 비활성 상태로 보입니다"
  fi

  if grep -Eq "log_trace_annotation|log_enricher" "$CONFIG"; then
    info "로그 상관 설정 있음 — CAP_SYS_ADMIN, 8KiB 초과 write 분할, NUL 자리표시자 필터를 함께 확인하세요"
  fi

  if grep -Eq "query" "$CONFIG"; then
    info "쿼리 관련 설정 있음 — URL 쿼리스트링에 세션 토큰이 있으면 Collector에서 저장 전 스트립하세요"
  else
    info "쿼리 스트립 설정을 찾지 못했습니다 — OBI는 쿼리스트링을 통째로 캡처합니다"
  fi
fi

if [ -n "$CONFIG" ] && [ -n "$OBI_BIN" ] && [ -x "$OBI_BIN" ]; then
  if "$OBI_BIN" config validate --config "$CONFIG" >/dev/null 2>&1; then
    ok "obi config validate 통과"
  else
    warn "obi config validate 실패 또는 명령 미지원 — 버전별 CLI 사용법을 확인하세요"
  fi
fi
echo

# ---------------------------------------------------------------- receiver
echo "4. Collector receiver"
if [ -f go.mod ] && grep -q "go.opentelemetry.io/obi/collector" go.mod 2>/dev/null; then
  RV="$(grep "go.opentelemetry.io/obi/collector" go.mod | awk '{print $2}' | head -n 1)"
  case "$RV" in
    v1.*) warn "collector $RV — receiver는 별도 v0 라인입니다. collector/v0.15.2 사용을 확인하세요" ;;
    *) ok "collector $RV — 별도 v0 라인 사용" ;;
  esac
elif grep -Rqs --include="*.go" "go.opentelemetry.io/obi/collector" . 2>/dev/null; then
  info "코드에서 collector 모듈 참조를 찾았습니다 — 코어 v1.0.0과 collector/v0.15.2를 함께 고정하세요"
else
  info "Collector receiver 참조를 찾지 못했습니다 (standalone/컨테이너 배포면 해당 없음)"
fi
echo

# ---------------------------------------------------------------- k8s
echo "5. Kubernetes"
if [ "$USE_KUBECTL" -eq 1 ]; then
  if ! command -v kubectl >/dev/null 2>&1; then
    warn "kubectl 없음 — DaemonSet 점검을 건너뜁니다"
  elif ! kubectl version --request-timeout=5s >/dev/null 2>&1; then
    warn "kubectl로 클러스터에 접근하지 못했습니다 (kubeconfig 확인)"
  else
    DS="$(kubectl get ds -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\n"}{end}' 2>/dev/null | grep -i obi || true)"
    if [ -n "$DS" ]; then
      ok "OBI DaemonSet: $(echo "$DS" | tr '\n' ' ')"
      while read -r nsname; do
        [ -z "$nsname" ] && continue
        ns="${nsname%%/*}"; name="${nsname##*/}"
        RESTART="$(kubectl -n "$ns" get pods -l "app.kubernetes.io/name=${name}" -o jsonpath='{range .items[*]}{.metadata.name}={.status.containerStatuses[*].restartCount}{" "}{end}' 2>/dev/null)"
        [ -n "$RESTART" ] && info "$ns/$name 재시작 횟수: $RESTART"
      done <<< "$DS"
      warn "Pod 재시작 뒤 메트릭 누락이 v1.0의 알려진 제약입니다 — 카나리에서 방출 여부를 직접 확인하세요"
    else
      info "OBI DaemonSet을 찾지 못했습니다 (레이블·이름 확인)"
    fi
  fi
else
  info "--kubectl 을 주면 OBI DaemonSet 재시작 횟수를 확인합니다"
fi
echo

# ---------------------------------------------------------------- summary
echo "요약: OK ${OK} · WARN ${WARN} · INFO ${INFO}"
echo "판단 기준"
echo "  - 고트래픽 코어 상시 적용은 실측 요청당 CPU 25% 증가를 감당할 근거가 있을 때만."
echo "  - 저트래픽 워크로드는 cgroup CPU 한도의 약 1% 수준(1주 스테이징 후)."
echo "  - 장애 때는 2시간 한시 확장, 쿼리스트링 스트립과 권한 범위를 먼저 정리."
echo "  - 업그레이드는 obi config validate → migrate → 카나리 비교 → 전체 반영."
exit 0
