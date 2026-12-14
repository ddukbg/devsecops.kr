#!/usr/bin/env bash
# check_gke_granular_nat.sh — GKE granular NAT(Preview) 준비 상태 읽기 전용 점검
#
# 이 스크립트는 아무것도 바꾸지 않습니다. gcloud/kubectl 조회만 하고 종료합니다.
#   - 클러스터 버전이 1.37.1-gke.2611000 이상인지
#   - Dataplane V2(ADVANCED_DATAPATH)가 켜져 있는지
#   - CloudNATGateway / TrafficSelector CRD 가 설치·생성돼 있는지
#   - TrafficSelector 의 cloud.google.com/cloud-nat annotation 이 규칙을 갖고 있는지
#   - 매니지드 ip-masq-agent DaemonSet 상태(granular NAT 를 켜면 GKE 가 이 DaemonSet 을 끕니다)
#
# 사용법:
#   bash check_gke_granular_nat.sh                  # 현재 kubeconfig 컨텍스트로 점검
#   bash check_gke_granular_nat.sh --project P --location R --cluster C
#   bash check_gke_granular_nat.sh --json
#   bash check_gke_granular_nat.sh --self-test      # 네트워크 없이 로직만 검증
#
# 종료 코드: 0 = 조건 충족, 1 = 확인 필요(경고), 2 = 사전 조건 미달 또는 도구 없음
#
# 근거: GKE 문서 「Configure GKE Granular NAT」·「About GKE Granular NAT」(2026-12-03, Preview),
#       Google Cloud Blog 「GKE granular NAT」(2026-12-14), GKE release notes(2026-11-18)

MIN_VERSION="1.37.1"
MIN_VERSION_FULL="1.37.1-gke.2611000"

PROJECT=""
LOCATION=""
CLUSTER=""
JSON=0
SELF_TEST=0

while [ $# -gt 0 ]; do
  case "$1" in
    --project)   PROJECT="${2:-}"; shift 2 ;;
    --location)  LOCATION="${2:-}"; shift 2 ;;
    --cluster)   CLUSTER="${2:-}"; shift 2 ;;
    --json)      JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help)
      sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

WARN_COUNT=0
FAIL_COUNT=0
OK_COUNT=0
RESULTS=""   # "status|item|detail" 줄 단위

note() { RESULTS="${RESULTS}$1|$2|$3
"; }

ok()   { OK_COUNT=$((OK_COUNT + 1));       note "ok"   "$1" "$2"; }
warn() { WARN_COUNT=$((WARN_COUNT + 1));   note "warn" "$1" "$2"; }
fail() { FAIL_COUNT=$((FAIL_COUNT + 1));   note "fail" "$1" "$2"; }

# ---------------------------------------------------------------- helpers
# version_ge A B  →  A >= B 이면 0
# 접미사(-gke.xxxx)는 떼고 숫자 부분만 비교합니다. 1.37.10 > 1.37.2 를 정확히 처리합니다.
version_ge() {
  local a="${1%%-*}" b="${2%%-*}"
  local i=1 x y
  while [ $i -le 4 ]; do
    x="$(printf '%s' "$a" | cut -d. -f$i)"
    y="$(printf '%s' "$b" | cut -d. -f$i)"
    [ -z "$x" ] && x=0
    [ -z "$y" ] && y=0
    x="${x%%[!0-9]*}"; y="${y%%[!0-9]*}"
    [ -z "$x" ] && x=0
    [ -z "$y" ] && y=0
    if [ "$x" -gt "$y" ]; then return 0; fi
    if [ "$x" -lt "$y" ]; then return 1; fi
    i=$((i + 1))
  done
  return 0
}

# annotation_ok '{"nat-external-ips":"nat-ip-payments"}'  → 0
annotation_ok() {
  case "$1" in
    *nat-external-ips*|*nat-subnet*) return 0 ;;
    *) return 1 ;;
  esac
}

# datapath_ok ADVANCED_DATAPATH  → 0
datapath_ok() {
  [ "$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')" = "ADVANCED_DATAPATH" ]
}

# cidr_ok 'text containing cidrs'  → 0 if at least one a.b.c.d/n token exists
cidr_ok() {
  printf '%s' "$1" | grep -Eq '([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}'
}

# ---------------------------------------------------------------- self-test
self_test() {
  local pass=0 all=0
  t() { all=$((all + 1)); if eval "$2"; then pass=$((pass + 1)); else echo "FAIL: $1"; fi; }

  t "1.37.1-gke.2611000 >= 1.37.1"      'version_ge "1.37.1-gke.2611000" "$MIN_VERSION"'
  t "1.37.2-gke.1 >= 1.37.1"            'version_ge "1.37.2-gke.1" "$MIN_VERSION"'
  t "1.38.0-gke.1 >= 1.37.1"            'version_ge "1.38.0-gke.1" "$MIN_VERSION"'
  t "1.37.10 >= 1.37.2 (numeric)"       'version_ge "1.37.10" "1.37.2"'
  t "1.37.0-gke.5 < 1.37.1"             '! version_ge "1.37.0-gke.5" "$MIN_VERSION"'
  t "1.36.9-gke.9 < 1.37.1"             '! version_ge "1.36.9-gke.9" "$MIN_VERSION"'
  t "1.37 < 1.37.1"                     '! version_ge "1.37" "$MIN_VERSION"'
  t "annotation nat-external-ips"       'annotation_ok "{\"nat-external-ips\":\"nat-ip-payments\"}"'
  t "annotation nat-subnet"             'annotation_ok "{\"nat-subnet\":\"nat-subnet-a\"}"'
  t "annotation 없음 → 실패"            '! annotation_ok ""'
  t "annotation 무관 값 → 실패"          '! annotation_ok "{\"foo\":\"bar\"}"'
  t "datapath ADVANCED_DATAPATH"        'datapath_ok "ADVANCED_DATAPATH"'
  t "datapath 소문자도 통과"             'datapath_ok "advanced_datapath"'
  t "datapath LEGACY → 실패"            '! datapath_ok "LEGACY_DATAPATH"'
  t "cidr 0.0.0.0/0"                    'cidr_ok "- 0.0.0.0/0"'
  t "cidr 10.200.0.0/24"                'cidr_ok "cidrs:\n- 10.200.0.0/24"'
  t "cidr 없음 → 실패"                  '! cidr_ok "cidrs:"'

  echo "self-test: ${pass}/${all}"
  [ "$pass" -eq "$all" ] || return 1
  return 0
}

if [ "$SELF_TEST" -eq 1 ]; then
  self_test || exit 2
  exit 0
fi

# ---------------------------------------------------------------- tool checks
HAS_GCLOUD=0
HAS_KUBECTL=0
command -v gcloud  >/dev/null 2>&1 && HAS_GCLOUD=1
command -v kubectl >/dev/null 2>&1 && HAS_KUBECTL=1

if [ "$HAS_GCLOUD" -eq 0 ] && [ "$HAS_KUBECTL" -eq 0 ]; then
  echo "gcloud 와 kubectl 이 모두 없습니다. Cloud Shell 이나 GKE 인증이 된 환경에서 실행하세요." >&2
  exit 2
fi

# ---------------------------------------------------------------- 1. cluster version
VERSION=""
DATAPATH=""
if [ "$HAS_GCLOUD" -eq 1 ] && [ -n "$CLUSTER" ] && [ -n "$LOCATION" ]; then
  DESC_CMD="gcloud container clusters describe ${CLUSTER} --location=${LOCATION} --format=value(currentMasterVersion,networkConfig.datapathProvider)"
  [ -n "$PROJECT" ] && DESC_CMD="gcloud container clusters describe ${CLUSTER} --location=${LOCATION} --project=${PROJECT} --format=value(currentMasterVersion,networkConfig.datapathProvider)"
  RAW="$($DESC_CMD 2>/dev/null)"
  VERSION="$(printf '%s' "$RAW" | tr '\t' '\n' | sed -n '1p' | tr -d '[:space:]')"
  DATAPATH="$(printf '%s' "$RAW" | tr '\t' '\n' | sed -n '2p' | tr -d '[:space:]')"
fi
if [ -z "$VERSION" ] && [ "$HAS_KUBECTL" -eq 1 ]; then
  VERSION="$(kubectl version -o json 2>/dev/null | tr -d ' \n' \
    | sed -n 's/.*"serverVersion":{[^}]*"gitVersion":"v\([^"]*\)".*/\1/p' | head -1)"
  [ -z "$VERSION" ] && VERSION="$(kubectl version --short 2>/dev/null | sed -n 's/^Server Version: *v\([0-9.]*\).*/\1/p' | head -1)"
fi

if [ -z "$VERSION" ]; then
  warn "cluster version" "확인하지 못했습니다. --cluster/--location 또는 kubectl 컨텍스트를 지정하세요."
elif version_ge "$VERSION" "$MIN_VERSION"; then
  ok "cluster version" "${VERSION} (요구 ${MIN_VERSION_FULL} 이상)"
else
  fail "cluster version" "${VERSION} — ${MIN_VERSION_FULL} 이상이 필요합니다"
fi

if [ -z "$DATAPATH" ]; then
  warn "Dataplane V2" "datapathProvider 를 읽지 못했습니다. 콘솔 네트워크 탭에서 직접 확인하세요."
elif datapath_ok "$DATAPATH"; then
  ok "Dataplane V2" "${DATAPATH}"
else
  fail "Dataplane V2" "${DATAPATH} — granular NAT 는 Dataplane V2 가 필수입니다"
fi

# ---------------------------------------------------------------- 2. CRDs
if [ "$HAS_KUBECTL" -eq 0 ]; then
  warn "CRD" "kubectl 이 없어 CRD 상태를 확인하지 못했습니다."
else
  if kubectl get crd cloudnatgateways.networking.gke.io >/dev/null 2>&1; then
    ok "CRD CloudNATGateway" "cloudnatgateways.networking.gke.io 설치됨"
  else
    warn "CRD CloudNATGateway" "설치되지 않았습니다 — 기능을 켠 뒤 생성됩니다"
  fi
  if kubectl get crd trafficselectors.networking.gke.io >/dev/null 2>&1; then
    ok "CRD TrafficSelector" "trafficselectors.networking.gke.io 설치됨"
  else
    warn "CRD TrafficSelector" "설치되지 않았습니다 — 기능을 켠 뒤 생성됩니다"
  fi

  GW_COUNT="$(kubectl get cloudnatgateway.networking.gke.io -A --no-headers 2>/dev/null | wc -l | tr -d ' ')"
  [ -z "$GW_COUNT" ] && GW_COUNT=0
  if [ "$GW_COUNT" -gt 0 ]; then
    ok "CloudNATGateway 리소스" "${GW_COUNT}개"
  else
    warn "CloudNATGateway 리소스" "없음 — 게이트웨이를 만들지 않으면 네임스페이스 IP 가 바뀌지 않습니다"
  fi

  TS_NAMES="$(kubectl get trafficselector.networking.gke.io -A --no-headers 2>/dev/null | awk '{print $1}')"
  if [ -z "$TS_NAMES" ]; then
    warn "TrafficSelector 리소스" "없음 — 네임스페이스별 egress 규칙이 아직 없습니다"
  else
    while IFS= read -r ts; do
      [ -z "$ts" ] && continue
      ANN="$(kubectl get trafficselector.networking.gke.io "$ts" -o jsonpath='{.metadata.annotations.cloud\.google\.com/cloud-nat}' 2>/dev/null)"
      if annotation_ok "$ANN"; then
        ok "TrafficSelector/${ts} annotation" "$ANN"
      else
        fail "TrafficSelector/${ts} annotation" "cloud.google.com/cloud-nat 가 없거나 비었습니다"
      fi
      CIDS="$(kubectl get trafficselector.networking.gke.io "$ts" -o jsonpath='{.spec.egress.to.ipBlock.cidrs}' 2>/dev/null)"
      if cidr_ok "$CIDS"; then
        ok "TrafficSelector/${ts} 목적지 CIDR" "$CIDS"
      else
        fail "TrafficSelector/${ts} 목적지 CIDR" "spec.egress.to.ipBlock.cidrs 가 비었습니다"
      fi
    done <<EOF
$TS_NAMES
EOF
  fi

  # 3. managed ip-masq-agent — granular NAT 를 켜면 GKE 가 이 DaemonSet 을 멈춥니다
  MASQ="$(kubectl get daemonset -n kube-system --no-headers 2>/dev/null | grep -c 'ip-masq-agent')"
  [ -z "$MASQ" ] && MASQ=0
  if [ "$MASQ" -gt 0 ]; then
    DESIRED="$(kubectl get daemonset -n kube-system -o wide --no-headers 2>/dev/null | grep 'ip-masq-agent' | awk '{print $2}')"
    warn "ip-masq-agent" "DaemonSet 이 있습니다(desired=${DESIRED:-?}). granular NAT 를 켜면 GKE 가 이 DaemonSet 을 끕니다"
  else
    ok "ip-masq-agent" "매니지드 DaemonSet 이 없습니다(granular NAT 가 켜진 상태와 일치)"
  fi
fi

# ---------------------------------------------------------------- output
print_human() {
  printf '%s\n' "$RESULTS" | while IFS='|' read -r st item detail; do
    [ -z "$st" ] && continue
    case "$st" in
      ok)   printf '  [ OK ] %-34s %s\n' "$item" "$detail" ;;
      warn) printf '  [WARN] %-34s %s\n' "$item" "$detail" ;;
      fail) printf '  [FAIL] %-34s %s\n' "$item" "$detail" ;;
    esac
  done
  echo
  echo "요약: OK ${OK_COUNT} · WARN ${WARN_COUNT} · FAIL ${FAIL_COUNT}"
  echo "요구 사항: GKE ${MIN_VERSION_FULL} 이상 + Dataplane V2 + 최소 1.37.1"
  echo "주의: 그 밖에 Cloud Router 직접 생성, 링크로컬 169.254.32.0/20 방화벽 허용,"
  echo "      public NAT CIDR 의 기본 인터넷 게이트웨이 정적 경로, 게이트웨이당 NAT 규칙 128개 한도가 있습니다."
  echo "      기존 클러스터에 기능을 켜면 모든 노드풀이 재생성됩니다(Preview)."
}

if [ "$JSON" -eq 1 ]; then
  printf '{\n'
  printf '  "min_version": "%s",\n' "$MIN_VERSION_FULL"
  printf '  "ok": %d,\n  "warn": %d,\n  "fail": %d,\n' "$OK_COUNT" "$WARN_COUNT" "$FAIL_COUNT"
  printf '  "checks": [\n'
  first=1
  printf '%s' "$RESULTS" | while IFS='|' read -r st item detail; do
    [ -z "$st" ] && continue
    if [ "$first" -eq 0 ]; then printf ',\n'; fi
    first=0
    itemj="$(printf '%s' "$item"   | sed 's/\\/\\\\/g; s/"/\\"/g')"
    detailj="$(printf '%s' "$detail" | sed 's/\\/\\\\/g; s/"/\\"/g')"
    printf '    {"status": "%s", "item": "%s", "detail": "%s"}' "$st" "$itemj" "$detailj"
  done
  printf '\n  ]\n}\n'
else
  echo "GKE granular NAT 준비 점검 (읽기 전용)"
  echo "--------------------------------------------------------------------"
  print_human
fi

if [ "$FAIL_COUNT" -gt 0 ]; then exit 2; fi
if [ "$WARN_COUNT" -gt 0 ]; then exit 1; fi
exit 0
