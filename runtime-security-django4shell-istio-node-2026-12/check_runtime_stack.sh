#!/usr/bin/env bash
# check_runtime_stack.sh
# 런타임 보안 3건 점검: Django4Shell(CVE-2026-124827) · Istio 1.30.9 · Node.js 12/9 예고
#
# 읽기 전용입니다. 설치·수정·삭제·클러스터 변경을 하지 않고 현재 상태만 출력합니다.
# 사용법:
#   bash check_runtime_stack.sh
#   bash check_runtime_stack.sh --path /srv/app
#   bash check_runtime_stack.sh --path /srv/app --csv
#
# 기준일: 2026-12-03 (KST)
#   Django 수정본 6.1.4 / 6.0.11 / 5.2.20
#   Istio  수정본 1.30.9 / 1.31.5 / 1.32.1
#   Node.js 12월 9일 보안 릴리스 예고 (26.x / 24.x / 22.x, HIGH)

set -u

SCAN_PATH="."
CSV=0

while [ $# -gt 0 ]; do
  case "$1" in
    --path) SCAN_PATH="${2:-.}"; shift 2 ;;
    --path=*) SCAN_PATH="${1#--path=}"; shift ;;
    --csv) CSV=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

have() { command -v "$1" >/dev/null 2>&1; }

# 출력: CSV 모드면 한 줄 요약, 아니면 사람이 읽는 형식
emit() {
  # $1=item $2=status $3=detail
  if [ "$CSV" -eq 1 ]; then
    printf '%s,%s,%s\n' "$1" "$2" "$3"
  else
    printf '  %-6s %-26s %s\n' "$2" "$1" "$3"
  fi
}

section() {
  [ "$CSV" -eq 1 ] && return 0
  printf '\n[%s]\n' "$1"
}

# 버전 비교: $1 < $2 이면 0
ver_lt() {
  [ "$1" = "$2" ] && return 1
  first=$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1)
  [ "$first" = "$1" ]
}

[ "$CSV" -eq 0 ] && {
  echo "runtime stack check (read-only)  path=$SCAN_PATH  $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "기준: Django 6.1.4 / 6.0.11 / 5.2.20 · Istio 1.30.9 / 1.31.5 / 1.32.1 · Node.js 12/9 예고"
}

# ------------------------------------------------------------------ Django
section "DJANGO / CVE-2026-124827"

PY=""
for c in python3 python; do
  have "$c" && PY="$c" && break
done

DJ_VER=""
if [ -n "$PY" ]; then
  DJ_VER=$("$PY" -c 'import django; print(django.get_version())' 2>/dev/null || true)
fi

if [ -z "$DJ_VER" ]; then
  emit "django version" "SKIP" "이 인터프리터에서 django를 찾지 못했습니다 (venv 경로를 확인하세요)"
else
  BRANCH="${DJ_VER%.*}"
  case "$BRANCH" in
    6.1) FIX="6.1.4" ;;
    6.0) FIX="6.0.11" ;;
    5.2) FIX="5.2.20" ;;
    *)   FIX="" ;;
  esac
  if [ -z "$FIX" ]; then
    emit "django $DJ_VER" "INFO" "이 브랜치는 이번 릴리스의 수정 대상이 아닙니다 (영향: main/6.1/6.0/5.2)"
  elif ver_lt "$DJ_VER" "$FIX"; then
    emit "django $DJ_VER" "WARN" "수정본 $FIX 미만입니다. RasterField 모델이 있으면 지금 올리세요"
  else
    emit "django $DJ_VER" "OK" "수정본 $FIX 이상"
  fi
fi

if [ -d "$SCAN_PATH" ]; then
  HITS=$(grep -rIn --include='*.py' -E '\bRasterField\b' "$SCAN_PATH" 2>/dev/null | head -n 20 || true)
  if [ -z "$HITS" ]; then
    emit "RasterField usage" "OK" "$SCAN_PATH 안에 RasterField 사용이 보이지 않습니다"
  else
    COUNT=$(printf '%s\n' "$HITS" | wc -l | tr -d ' ')
    emit "RasterField usage" "WARN" "$COUNT곳 이상에서 발견. 아래 목록을 확인하세요"
    [ "$CSV" -eq 0 ] && printf '%s\n' "$HITS" | sed 's/^/         /'
  fi

  # RasterField를 쓰는 모델 클래스 이름을 뽑아, admin·form·serializer에서 참조하는지 본다
  MODELS=$(printf '%s\n' "$HITS" | cut -d: -f1 | sort -u \
            | xargs -r grep -hoE '^[[:space:]]*class[[:space:]]+[A-Za-z_][A-Za-z0-9_]*' 2>/dev/null \
            | sed -E 's/.*class[[:space:]]+//' | sort -u || true)
  EXPOSED=""
  for M in $MODELS; do
    F=$(grep -rIl --include='admin.py' --include='forms.py' --include='serializers.py' \
          -E "(^|[^A-Za-z0-9_])${M}([^A-Za-z0-9_]|$)" "$SCAN_PATH" 2>/dev/null | head -n 5 || true)
    [ -n "$F" ] && EXPOSED="$EXPOSED$M: $F\n"
  done
  if [ -n "$EXPOSED" ]; then
    emit "form/admin exposure" "WARN" "RasterField 모델이 admin·form·serializer에 올라가 있습니다. editable=False 확인"
    [ "$CSV" -eq 0 ] && printf '%b' "$EXPOSED" | sed 's/^/         /'
  elif [ -n "$MODELS" ]; then
    emit "form/admin exposure" "OK" "RasterField 모델($(printf '%s' "$MODELS" | tr '\n' ' '))이 admin·form·serializer에 없음"
  else
    emit "form/admin exposure" "SKIP" "RasterField 모델 클래스를 찾지 못했습니다"
  fi

  if [ -w "$SCAN_PATH" ]; then
    emit "app dir writable" "WARN" "웹 사용자 기준 $SCAN_PATH 쓰기 가능. sitecustomize.py 낙하 지점이 됩니다"
  else
    emit "app dir writable" "OK" "현재 사용자로 $SCAN_PATH 쓰기 불가"
  fi
else
  emit "path scan" "SKIP" "$SCAN_PATH 가 없습니다"
fi

# ------------------------------------------------------------------ Istio
section "ISTIO / ISTIO-SECURITY-2026-010"

ISTIO_TAG=""
if have istioctl; then
  ISTIO_TAG=$(istioctl version --remote=false 2>/dev/null | grep -iE '^version|control plane version' | head -n 1 | awk '{print $NF}')
  [ -z "$ISTIO_TAG" ] && ISTIO_TAG=$(istioctl version --remote=false 2>/dev/null | head -n 1 | awk '{print $NF}')
  emit "istioctl" "INFO" "client ${ISTIO_TAG:-unknown}"
fi

if have kubectl; then
  IMG=$(kubectl -n istio-system get deploy istiod -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true)
  if [ -n "$IMG" ]; then
    TAG="${IMG##*:}"
    emit "istiod image" "INFO" "$TAG"
    case "$TAG" in
      1.30.*) if ver_lt "$TAG" "1.30.9"; then
                emit "istiod $TAG" "WARN" "1.30.9 미만. GHSA-r567-vfff-9c27(8.6) 영향 범위"
              else emit "istiod $TAG" "OK" "1.30.9 이상"; fi ;;
      1.31.*) if ver_lt "$TAG" "1.31.5"; then
                emit "istiod $TAG" "WARN" "1.31.5 미만입니다"
              else emit "istiod $TAG" "OK" "1.31.5 이상"; fi ;;
      1.32.*) if ver_lt "$TAG" "1.32.1"; then
                emit "istiod $TAG" "WARN" "1.32.1 미만입니다"
              else emit "istiod $TAG" "OK" "1.32.1 이상"; fi ;;
      *) emit "istiod $TAG" "INFO" "1.30~1.32 계열이 아니면 이번 권고 대상이 아닙니다" ;;
    esac
  else
    emit "istiod image" "SKIP" "istio-system의 istiod를 읽지 못했습니다 (권한 또는 미설치)"
  fi

  AP=$(kubectl get authorizationpolicy -A -o yaml 2>/dev/null | grep -nE 'trustDomains|notTrustDomains|principals|source:' | head -n 20 || true)
  if [ -n "$AP" ]; then
    emit "ambient policy fields" "WARN" "trustDomains·principals 사용 정책이 있습니다. 1.30.9 매칭 변경 확인"
    [ "$CSV" -eq 0 ] && printf '%s\n' "$AP" | sed 's/^/         /'
  else
    emit "ambient policy fields" "OK" "AuthorizationPolicy에서 trustDomains·principals 미사용(또는 조회 불가)"
  fi

  ANN=$(kubectl get virtualservice,gateway,destinationrule,serviceentry,authorizationpolicy,peerauthentication,requestauthentication,sidecar,envoyfilter -A -o yaml 2>/dev/null | grep -n 'internal\.istio\.io/' | head -n 20 || true)
  if [ -n "$ANN" ]; then
    emit "internal annotations" "WARN" "internal.istio.io/* 주석이 남아 있습니다. 다음 업데이트 때 검증 실패"
    [ "$CSV" -eq 0 ] && printf '%s\n' "$ANN" | sed 's/^/         /'
  else
    emit "internal annotations" "OK" "internal.istio.io/* 주석 없음(또는 조회 불가)"
  fi
else
  emit "kubectl" "SKIP" "kubectl이 없어 클러스터 항목을 건너뜁니다"
fi

# ------------------------------------------------------------------ Node.js
section "NODE.JS / 2026-12-09 예고"

if have node; then
  NODE_V=$(node -v 2>/dev/null | sed 's/^v//')
  MAJOR=$(printf '%s' "$NODE_V" | cut -d. -f1)
  case "$MAJOR" in
    26|24|22) emit "node $NODE_V" "WARN" "12월 9일 보안 릴리스 대상 라인입니다. 패치본 확인" ;;
    *) if [ "${MAJOR:-0}" -le 20 ] 2>/dev/null; then
         emit "node $NODE_V" "WARN" "EOL 라인입니다. 보안 릴리스 때 항상 영향"
       else
         emit "node $NODE_V" "INFO" "12월 9일 예고 라인(22/24/26)이 아닙니다"
       fi ;;
  esac
else
  emit "node" "SKIP" "이 환경에 node가 없습니다 (이미지 태그·런타임 버전을 직접 확인)"
fi

# 컨테이너 이미지 태그로 쓰는 경우를 위한 힌트
if [ -f "$SCAN_PATH/Dockerfile" ]; then
  DF=$(grep -nE '^FROM .*node:' "$SCAN_PATH/Dockerfile" 2>/dev/null | head -n 10 || true)
  if [ -n "$DF" ]; then
    emit "Dockerfile base" "WARN" "node 베이스 이미지 태그를 9일 릴리스 뒤에 갱신하세요"
    [ "$CSV" -eq 0 ] && printf '%s\n' "$DF" | sed 's/^/         /'
  fi
fi

[ "$CSV" -eq 0 ] && {
  echo
  echo "요약: WARN은 확인 후 조치, SKIP은 이 환경에서 읽지 못한 항목입니다."
  echo "이 스크립트는 아무것도 바꾸지 않습니다. 패치 적용은 조직 정책과 변경 절차를 따르세요."
}

exit 0
