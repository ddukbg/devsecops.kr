#!/usr/bin/env bash
# check_node_rabbitmq_mcp.sh — 49편(Node.js undici · RabbitMQ OAuth2 · MCP 서버 3종) 읽기 전용 점검
# 아무것도 바꾸지 않습니다. 찾은 값과 판단만 출력합니다.
# 기준: 2026-12-05 확인분
#   undici      CVE-2026-141996 (7.4) / CVE-2026-139829 (7.5)  → 6.29.2 · 7.30.4 · 8.14.1
#   rabbitmq    CVE-2026-144233 (CVSS 4.0 9.1)                 → 4.2.13 · 4.3.8 · 4.4.1
#   MCP         mcp-server-git 2026.11.18(LFS 2026.11.27) / aws-api-mcp-server 1.6.0 / ruflo 3.71.4
# 사용: bash check_node_rabbitmq_mcp.sh [--path DIR] [--verbose] [--self-test]
set -u

TARGET="."
SELF_TEST=0
VERBOSE=0

usage() {
  cat <<'EOF'
사용법: bash check_node_rabbitmq_mcp.sh [옵션]

  --path DIR   점검할 디렉터리 (기본: 현재 디렉터리)
  --verbose    확인한 파일을 모두 출력
  --self-test  버전 비교·탐지 로직을 임시 픽스처로 자체 검증하고 종료
  -h, --help   이 도움말
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --path) TARGET="${2:-}"; shift 2 ;;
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

# ver_cmp A B → A<B면 1, 같으면 0, A>B면 2, 해석 불가면 9
ver_cmp() {
  local a="${1#v}" b="${2#v}"
  local a1 a2 a3 b1 b2 b3
  a1=${a%%.*}; a=${a#*.}; a2=${a%%.*}; a=${a#*.}; a3=${a%%[!0-9]*}
  b1=${b%%.*}; b=${b#*.}; b2=${b%%.*}; b=${b#*.}; b3=${b%%[!0-9]*}
  [ -z "$a2" ] && a2=0; [ -z "$a3" ] && a3=0
  [ -z "$b2" ] && b2=0; [ -z "$b3" ] && b3=0
  case "$a1$a2$a3$b1$b2$b3" in *[!0-9]*) echo 9; return ;; esac
  if [ "$a1" -ne "$b1" ]; then [ "$a1" -lt "$b1" ] && echo 1 || echo 2; return; fi
  if [ "$a2" -ne "$b2" ]; then [ "$a2" -lt "$b2" ] && echo 1 || echo 2; return; fi
  if [ "$a3" -ne "$b3" ]; then [ "$a3" -lt "$b3" ] && echo 1 || echo 2; return; fi
  echo 0
}

# 범위 문자열("^7.30.3", ">=6.8.0 <6.29.2", "~8.14")에서 첫 숫자 버전만 뽑는다
first_ver() {
  printf '%s' "$1" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1
}

undici_fixed() {
  # major별 수정 버전. 6 미만은 대상 아님(빈 문자열)
  local major="${1%%.*}"
  case "$major" in
    6) echo "6.29.2" ;;
    7) echo "7.30.4" ;;
    8|9|10) echo "8.14.1" ;;
    *) echo "" ;;
  esac
}

check_undici() {
  local root="$1" found=0 pkg lock ver fixed major cmp
  while IFS= read -r pkg; do
    [ -z "$pkg" ] && continue
    ver=$(grep -oE '"undici"[[:space:]]*:[[:space:]]*"[^"]+"' "$pkg" 2>/dev/null \
          | head -n 1 | sed -E 's/.*:[[:space:]]*"([^"]+)"/\1/')
    ver=$(first_ver "$ver")
    [ -z "$ver" ] && continue
    found=1; vlog "$pkg → undici $ver"
    major="${ver%%.*}"
    fixed=$(undici_fixed "$ver")
    if [ -z "$fixed" ]; then
      info "undici $ver ($pkg) — 이번 두 CVE의 영향 범위(6.8.0 이상) 밖"
      continue
    fi
    cmp=$(ver_cmp "$ver" "$fixed")
    if [ "$cmp" = "1" ]; then
      warn "undici $ver ($pkg) → $fixed 이상으로 올리세요 (CVE-2026-141996 7.4 / CVE-2026-139829 7.5)"
    else
      ok "undici $ver ($pkg)"
    fi
  done < <(find "$root" -maxdepth 5 -name package.json -not -path '*/node_modules/*' 2>/dev/null)

  while IFS= read -r lock; do
    [ -z "$lock" ] && continue
    case "$lock" in
      *package-lock.json)
        ver=$(grep -A3 '"node_modules/undici": {' "$lock" 2>/dev/null \
              | grep -oE '"version"[[:space:]]*:[[:space:]]*"[^"]+"' | head -n 1 \
              | sed -E 's/.*"([^"]+)"$/\1/') ;;
      *yarn.lock)
        ver=$(grep -A1 -E '^"?undici@' "$lock" 2>/dev/null \
              | grep -oE 'version "?[0-9]+\.[0-9]+\.[0-9]+"?' | head -n 1 \
              | grep -oE '[0-9]+\.[0-9]+\.[0-9]+') ;;
      *pnpm-lock.yaml)
        ver=$(grep -oE '/?undici@[0-9]+\.[0-9]+\.[0-9]+' "$lock" 2>/dev/null \
              | head -n 1 | sed 's/.*@//') ;;
      *) continue ;;
    esac
    [ -z "$ver" ] && continue
    found=1; vlog "$lock → undici $ver"
    fixed=$(undici_fixed "$ver")
    if [ -z "$fixed" ]; then
      info "undici $ver ($lock) — 영향 범위 밖"
      continue
    fi
    cmp=$(ver_cmp "$ver" "$fixed")
    if [ "$cmp" = "1" ]; then
      warn "undici $ver ($lock) → $fixed 이상으로 올리세요"
    else
      ok "undici $ver ($lock)"
    fi
  done < <(find "$root" -maxdepth 5 \( -name 'package-lock.json' -o -name 'yarn.lock' -o -name 'pnpm-lock.yaml' \) \
             -not -path '*/node_modules/*' 2>/dev/null)

  [ "$found" -eq 0 ] && info "undici: package.json·lockfile에서 의존성을 찾지 못했습니다"
  return 0
}

check_rabbitmq() {
  local root="$1" found=0 conf oauth secret compose img
  while IFS= read -r conf; do
    [ -z "$conf" ] && continue
    grep -qE '^[[:space:]]*management\.oauth' "$conf" 2>/dev/null || continue
    found=1; vlog "$conf"
    oauth=$(grep -E '^[[:space:]]*management\.oauth_enabled' "$conf" | grep -ci 'true')
    secret=$(grep -cE '^[[:space:]]*management\.oauth_client_secret' "$conf")
    if [ "$oauth" -gt 0 ] && [ "$secret" -gt 0 ]; then
      warn "$conf — OAuth2 관리 UI + client_secret 설정. 4.2.13/4.3.8/4.4.1 미만이면 무인증 토큰 발급에 노출(CVE-2026-144233, 9.1)"
      info "  임시 완화: management.oauth_client_secret 제거 또는 관리 포트(15672) 앞에 인증 두기"
    elif [ "$oauth" -gt 0 ]; then
      info "$conf — OAuth2 관리 UI 사용, client_secret 미설정(토큰 프록시 영향 없음)"
    fi
  done < <(find "$root" -maxdepth 5 -name '*.conf' -not -path '*/node_modules/*' 2>/dev/null)

  while IFS= read -r compose; do
    [ -z "$compose" ] && continue
    img=$(grep -oE 'rabbitmq:[0-9]+\.[0-9]+\.[0-9]+[a-z0-9-]*' "$compose" 2>/dev/null | head -n 1)
    [ -z "$img" ] && continue
    found=1
    ver="${img#rabbitmq:}"; ver="${ver%%-*}"
    major="${ver%%.*}"
    case "$major" in
      4) cmp=$(ver_cmp "$ver" "4.4.1")
         if [ "$cmp" = "1" ]; then
           warn "$compose — 이미지 $img (4.4.1 미만 후보). 4.4.0이면 무인증 토큰 프록시 대상"
         else
           ok "$compose — 이미지 $img"
         fi ;;
      *) info "$compose — 이미지 $img (4.x 이전 라인은 별도 패치 확인)" ;;
    esac
  done < <(find "$root" -maxdepth 5 \( -name 'docker-compose*.yml' -o -name 'docker-compose*.yaml' \
             -o -name '*.deployment.yaml' \) -not -path '*/node_modules/*' 2>/dev/null)

  [ "$found" -eq 0 ] && info "RabbitMQ: 설정·compose에서 OAuth2 구성이나 이미지 태그를 찾지 못했습니다"
  return 0
}

pip_ver() {
  local name="$1" out
  command -v pip3 >/dev/null 2>&1 || command -v pip >/dev/null 2>&1 || return 1
  out=$(pip3 show "$name" 2>/dev/null || pip show "$name" 2>/dev/null) || return 1
  [ -z "$out" ] && return 1
  printf '%s\n' "$out" | grep -E '^Version:' | head -n 1 | sed -E 's/^Version:[[:space:]]*//'
}

check_mcp() {
  local root="$1" ver pkg found=0 cmp
  ver=$(pip_ver mcp-server-git)
  if [ -n "$ver" ]; then
    found=1; vlog "pip: mcp-server-git $ver"
    cmp=$(ver_cmp "$ver" "2026.11.18")
    if [ "$cmp" = "1" ] || [ "$cmp" = "9" ]; then
      warn "mcp-server-git $ver → 2026.11.18 이상으로 (LFS 필터까지 막으려면 2026.11.27)"
    else
      cmp=$(ver_cmp "$ver" "2026.11.27")
      if [ "$cmp" = "1" ]; then
        info "mcp-server-git $ver — 읽기 도구 우회는 막혔지만 LFS 필터 경로는 2026.11.27에서 막힘"
      else
        ok "mcp-server-git $ver"
      fi
    fi
  fi

  ver=$(pip_ver awslabs.aws-api-mcp-server)
  if [ -n "$ver" ]; then
    found=1; vlog "pip: awslabs.aws-api-mcp-server $ver"
    cmp=$(ver_cmp "$ver" "1.6.0")
    if [ "$cmp" = "1" ]; then
      warn "awslabs.aws-api-mcp-server $ver → 1.6.0 이상으로 (CVE-2026-115413, 7.3)"
      info "  streamable-http + OAuth 구성이면 AUTH_AUDIENCE(Cognito는 AUTH_CLIENT_ID)를 함께 설정"
    else
      ok "awslabs.aws-api-mcp-server $ver"
      if [ "${AUTH_TYPE:-}" = "oauth" ] && [ -z "${AUTH_AUDIENCE:-}${AUTH_CLIENT_ID:-}" ]; then
        warn "AUTH_TYPE=oauth인데 AUTH_AUDIENCE/AUTH_CLIENT_ID가 비어 있습니다 — 토큰 audience 검증이 꺼진 상태"
      fi
    fi
  fi

  while IFS= read -r pkg; do
    [ -z "$pkg" ] && continue
    ver=$(grep -oE '"ruflo"[[:space:]]*:[[:space:]]*"[^"]+"' "$pkg" 2>/dev/null \
          | head -n 1 | sed -E 's/.*:[[:space:]]*"([^"]+)"/\1/')
    ver=$(first_ver "$ver")
    [ -z "$ver" ] && continue
    found=1; vlog "$pkg → ruflo $ver"
    cmp=$(ver_cmp "$ver" "3.71.4")
    if [ "$cmp" = "1" ] || [ "$cmp" = "0" ] && [ "$ver" = "3.71.3" ]; then
      warn "ruflo $ver ($pkg) → 3.71.4 이상으로 (ruvocal SSRF, 로그인 꺼진 공개 인스턴스)"
    else
      ok "ruflo $ver ($pkg)"
    fi
  done < <(find "$root" -maxdepth 5 -name package.json -not -path '*/node_modules/*' 2>/dev/null)

  if command -v npm >/dev/null 2>&1; then
    ver=$(npm ls -g --depth=0 ruflo 2>/dev/null | grep -oE 'ruflo@[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 | sed 's/.*@//')
    if [ -n "$ver" ]; then
      found=1; vlog "npm -g: ruflo $ver"
      cmp=$(ver_cmp "$ver" "3.71.4")
      if [ "$cmp" = "1" ]; then
        warn "ruflo $ver (전역 npm) → 3.71.4 이상으로"
      else
        ok "ruflo $ver (전역 npm)"
      fi
    fi
  fi

  [ "$found" -eq 0 ] && info "MCP: mcp-server-git·aws-api-mcp-server·ruflo 설치를 찾지 못했습니다"
  return 0
}

run_scan() {
  local root="$1"
  echo "== undici (Node.js) =============================================="
  check_undici "$root"
  echo "== RabbitMQ Management OAuth2 ==================================="
  check_rabbitmq "$root"
  echo "== MCP 서버 3종 ================================================="
  check_mcp "$root"
  echo
  printf '결과: OK %d · WARN %d · INFO %d\n' "$OK" "$WARN" "$INFO"
  [ "$WARN" -gt 0 ] && echo "WARN 항목은 수정 버전으로 올리거나 임시 완화를 적용하세요."
  return 0
}

self_test() {
  local tmp fail=0 got total=0
  echo "[self-test] 버전 비교"
  for c in "8.14.0 8.14.1 1" "8.14.1 8.14.1 0" "7.30.4 7.30.4 0" "6.29.1 6.29.2 1" \
           "2026.11.18 2026.11.18 0" "2026.11.10 2026.11.18 1" "3.71.3 3.71.4 1" "1.6.0 1.6.0 0"; do
    set -- $c
    got=$(ver_cmp "$1" "$2"); total=$((total+1))
    if [ "$got" != "$3" ]; then echo "  FAIL ver_cmp $1 $2 → $got (기대 $3)"; fail=$((fail+1));
    else echo "  ok   ver_cmp $1 $2 → $got"; fi
  done

  echo "[self-test] 취약/안전 판정 픽스처"
  total=$((total + 5))   # 아래 픽스처 검사 5건
  tmp=$(mktemp -d) || { echo "  FAIL 임시 디렉터리 생성"; return 1; }
  mkdir -p "$tmp/vuln" "$tmp/safe"
  printf '%s\n' '{"dependencies":{"undici":"^8.14.0","ruflo":"^3.71.3"}}' > "$tmp/vuln/package.json"
  printf '%s\n' 'management.oauth_enabled = true' 'management.oauth_client_secret = s3cr3t' \
    > "$tmp/vuln/rabbitmq.conf"
  printf '%s\n' '{"dependencies":{"undici":"8.14.1","ruflo":"3.71.4"}}' > "$tmp/safe/package.json"
  printf '%s\n' 'management.oauth_enabled = false' > "$tmp/safe/rabbitmq.conf"

  OK=0; WARN=0; INFO=0
  out=$(check_undici "$tmp/vuln" 2>&1)
  case "$out" in
    *undici\ 8.14.0*8.14.1*) echo "  ok   취약 undici 8.14.0 탐지";;
    *) echo "  FAIL 취약 undici 8.14.0 미탐지: $out"; fail=$((fail+1));;
  esac
  out=$(check_undici "$tmp/safe" 2>&1)
  case "$out" in
    *"[OK]"*undici\ 8.14.1*) echo "  ok   안전 undici 8.14.1 통과";;
    *) echo "  FAIL 안전 undici 8.14.1 오탐: $out"; fail=$((fail+1));;
  esac
  out=$(check_rabbitmq "$tmp/vuln" 2>&1)
  case "$out" in
    *"[WARN]"*) echo "  ok   OAuth2 + client_secret 탐지";;
    *) echo "  FAIL OAuth2 설정 미탐지: $out"; fail=$((fail+1));;
  esac
  out=$(check_rabbitmq "$tmp/safe" 2>&1)
  case "$out" in
    *"[WARN]"*) echo "  FAIL oauth_enabled=false를 WARN으로 오탐: $out"; fail=$((fail+1));;
    *) echo "  ok   oauth_enabled=false 경고 없음";;
  esac
  out=$(check_mcp "$tmp/vuln" 2>&1)
  case "$out" in
    *ruflo\ 3.71.3*) echo "  ok   취약 ruflo 3.71.3 탐지";;
    *) echo "  FAIL 취약 ruflo 3.71.3 미탐지: $out"; fail=$((fail+1));;
  esac
  rm -rf "$tmp"

  echo
  if [ "$fail" -eq 0 ]; then echo "[self-test] $total/$total 통과"; return 0; fi
  echo "[self-test] 실패 $fail 건"; return 1
}

if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ ! -d "$TARGET" ]; then
  echo "디렉터리가 없습니다: $TARGET" >&2
  exit 1
fi

echo "49편 점검 — Node.js undici · RabbitMQ OAuth2 · MCP 서버 3종"
echo "대상: $TARGET (읽기 전용, 아무것도 변경하지 않습니다)"
echo "기준: 2026-12-05 · undici 6.29.2/7.30.4/8.14.1 · rabbitmq 4.2.13/4.3.8/4.4.1 · mcp-server-git 2026.11.18 · aws-api-mcp-server 1.6.0 · ruflo 3.71.4"
echo
run_scan "$TARGET"
