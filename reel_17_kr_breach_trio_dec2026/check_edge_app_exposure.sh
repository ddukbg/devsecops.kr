#!/usr/bin/env bash
# check_edge_app_exposure.sh — 외부 접점(복지·예약) 웹앱 노출 상태 읽기 전용 점검
# 아무것도 변경하지 않습니다. 웹서버 설정 파일과 HTTP 응답 헤더를 읽고 판단만 출력합니다.
# 기준: 2026-12-06 국내 유출 3건(공소청 복지징검다리 · 이나인페이 · 골프존카운티 예약정보)
#       공통 지점은 "본업 시스템이 아닌 외부 접점"이었다는 것. 그 접점의 설정을 본다.
# 사용: bash check_edge_app_exposure.sh [--config DIR] [--headers FILE] [--strict] [--self-test]
set -u

CONFIG_DIR="/etc/nginx"
HEADERS_FILE=""
STRICT=0
SELF_TEST=0

usage() {
  cat <<'EOF'
사용법: bash check_edge_app_exposure.sh [옵션]

  --config DIR    nginx 설정 디렉터리 (기본: /etc/nginx)
  --headers FILE  실제 응답 헤더 캡처 파일 (curl -sSI https://host | tee headers.txt)
  --strict        경고가 1개 이상이면 종료 코드 1
  --self-test     파서 로직만 픽스처로 검증하고 종료
  -h, --help      이 도움말

읽기 전용입니다. 서비스를 재시작하거나 설정을 바꾸지 않고, 외부로 요청을 보내지 않습니다.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --config) CONFIG_DIR="${2:-}"; shift 2 ;;
    --headers) HEADERS_FILE="${2:-}"; shift 2 ;;
    --strict) STRICT=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 1 ;;
  esac
done

OK=0; WARN=0; INFO=0
ok()   { printf '  [OK]   %s\n' "$*"; OK=$((OK+1)); }
warn() { printf '  [WARN] %s\n' "$*"; WARN=$((WARN+1)); }
info() { printf '  [INFO] %s\n' "$*"; INFO=$((INFO+1)); }

# ---------------------------------------------------------------- parsers
# 모든 server 블록의 listen 지시자 (포트 + ssl 유무)
parse_listen() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local out
  out="$(grep -hE '^[[:space:]]*listen[[:space:]]' "$f" 2>/dev/null \
        | sed -E 's/#.*//' | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
  if [ -z "$out" ]; then echo "none"; return; fi
  printf '%s\n' "$out" | awk '
    {
      gsub(/;/, " ");
      port=$2; ssl="plain";
      for (i=3; i<=NF; i++) if ($i=="ssl") ssl="ssl";
      print port ":" ssl
    }' | sort -u | paste -sd, -
}

# Set-Cookie 의 Domain 속성 목록 (중복 제거)
parse_cookie_domains() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local out
  out="$(grep -iE '^[[:space:]]*set-cookie:' "$f" 2>/dev/null \
        | grep -ioE 'domain=[^;]*' | sed -E 's/[Dd]omain=//' | tr -d ' ' | sort -u | paste -sd, -)"
  [ -n "$out" ] && printf '%s' "$out" || echo "none"
}

# Set-Cookie 중 Secure / HttpOnly / SameSite 없는 개수
parse_cookie_flags() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  awk '{
      l=tolower($0);
      if (l ~ /^[ \t]*set-cookie:/) {
        n++;
        if (l !~ /secure/) ns++;
        if (l !~ /httponly/) nh++;
        if (l !~ /samesite/) nsame++;
      }
    }
    END{ printf "total=%d,no_secure=%d,no_httponly=%d,no_samesite=%d\n", n+0, ns+0, nh+0, nsame+0 }' "$f"
}

# HSTS max-age (초)
parse_hsts() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local v
  v="$(grep -iE '^[[:space:]]*strict-transport-security:' "$f" 2>/dev/null \
        | grep -ioE 'max-age=[0-9]+' | head -n 1 | cut -d= -f2)"
  [ -n "$v" ] && printf '%s' "$v" || echo "none"
}

# 서버 배너 노출
parse_banner() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local s p
  s="$(grep -iE '^[[:space:]]*server:' "$f" 2>/dev/null | head -n 1 | cut -d: -f2- | tr -d '\r' | sed -E 's/^ +//;s/ +$//')"
  p="$(grep -iE '^[[:space:]]*x-powered-by:' "$f" 2>/dev/null | head -n 1 | cut -d: -f2- | tr -d '\r' | sed -E 's/^ +//;s/ +$//')"
  printf 'server=%s;xpb=%s' "${s:-none}" "${p:-none}"
}

# location 블록 본문 추출 (중괄호 깊이 기준, 첫 블록만)
block_body() {
  local f="$1" needle="$2"
  [ -r "$f" ] || { echo "missing"; return; }
  awk -v needle="$needle" '
    BEGIN{depth=0; on=0}
    {
      line=$0
      if (!on && index(line, needle) > 0 && index(line, "{") > 0) { on=1 }
      if (on) {
        o=gsub(/\{/,"{"); c=gsub(/\}/,"}"); depth += o - c
        print line
        if (depth <= 0 && (o>0 || c>0)) { exit }
      }
    }' "$f"
}

# location 블록에 접근 통제(allow/deny/auth_basic/limit_except)가 있는지
parse_guard() {
  local f="$1" needle="$2"
  local body
  body="$(block_body "$f" "$needle")"
  if [ "$body" = "missing" ]; then echo "missing"; return; fi
  if [ -z "$body" ]; then echo "absent"; return; fi
  if printf '%s\n' "$body" | grep -qE '^[[:space:]]*(allow|deny|auth_basic|limit_except)[[:space:]]'; then
    echo "guarded"
  else
    echo "open"
  fi
}

# location 블록에 요청 제한(limit_req/limit_conn)이 있는지
parse_limit() {
  local f="$1" needle="$2"
  local body
  body="$(block_body "$f" "$needle")"
  if [ "$body" = "missing" ]; then echo "missing"; return; fi
  if [ -z "$body" ]; then echo "absent"; return; fi
  if printf '%s\n' "$body" | grep -qE '^[[:space:]]*limit_(req|conn)[[:space:]]'; then
    echo "limited"
  else
    echo "unlimited"
  fi
}

# ---------------------------------------------------------------- self-test
if [ "$SELF_TEST" -eq 1 ]; then
  TMPD="$(mktemp -d)"
  trap 'rm -rf "$TMPD"' EXIT
  fail=0
  expect() { if [ "$2" != "$3" ]; then echo "FAIL $1: got '$2' want '$3'"; fail=1; fi; }

  cat > "$TMPD/app.conf" <<'EOF'
server {
    listen 443 ssl;
    listen 80;
    server_name welfare.example.go.kr;

    location /admin {
        proxy_pass http://10.0.0.11:8080;
    }

    location /api/reserve/ {
        limit_req zone=reserve burst=5 nodelay;
        proxy_pass http://10.0.0.12:8080;
    }

    location /internal {
        allow 10.0.0.0/8;
        deny all;
        proxy_pass http://10.0.0.13:8080;
    }
}
EOF
  cat > "$TMPD/headers.txt" <<'EOF'
HTTP/2 200
server: nginx/1.24.0
x-powered-by: Express
strict-transport-security: max-age=31536000; includeSubDomains
set-cookie: WELFARE_SID=abc123; Path=/; Domain=.example.go.kr; Secure; HttpOnly; SameSite=Lax
set-cookie: LEGACY=1; Path=/
EOF
  printf 'HTTP/2 200\nset-cookie: a=1; Path=/\n' > "$TMPD/headers_min.txt"

  expect "listen 목록" "$(parse_listen "$TMPD/app.conf")" "443:ssl,80:plain"
  expect "listen 없음" "$(parse_listen "$TMPD/headers.txt")" "none"
  expect "cookie domain" "$(parse_cookie_domains "$TMPD/headers.txt")" ".example.go.kr"
  expect "cookie domain 없음" "$(parse_cookie_domains "$TMPD/headers_min.txt")" "none"
  expect "cookie flags" "$(parse_cookie_flags "$TMPD/headers.txt")" \
         "total=2,no_secure=1,no_httponly=1,no_samesite=1"
  expect "hsts" "$(parse_hsts "$TMPD/headers.txt")" "31536000"
  expect "hsts 없음" "$(parse_hsts "$TMPD/headers_min.txt")" "none"
  expect "banner" "$(parse_banner "$TMPD/headers.txt")" "server=nginx/1.24.0;xpb=Express"
  expect "admin 통제 없음" "$(parse_guard "$TMPD/app.conf" "location /admin")" "open"
  expect "internal 통제 있음" "$(parse_guard "$TMPD/app.conf" "location /internal")" "guarded"
  expect "예약 API 제한 있음" "$(parse_limit "$TMPD/app.conf" "location /api/reserve/")" "limited"
  expect "admin 제한 없음" "$(parse_limit "$TMPD/app.conf" "location /admin")" "unlimited"
  expect "없는 파일" "$(parse_hsts "$TMPD/none.txt")" "missing"

  if [ "$fail" -eq 0 ]; then echo "self-test OK (13/13)"; exit 0; fi
  exit 1
fi

# ---------------------------------------------------------------- run
echo "외부 접점 웹앱 노출 점검 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "설정: $CONFIG_DIR"
[ -n "$HEADERS_FILE" ] && echo "헤더 캡처: $HEADERS_FILE"
echo

CONF=""
if [ -d "$CONFIG_DIR" ]; then
  CONF="$(mktemp)"
  find "$CONFIG_DIR" -type f \( -name '*.conf' \) -exec cat {} + > "$CONF" 2>/dev/null
  [ -s "$CONF" ] || { info "$CONFIG_DIR 에서 *.conf 를 찾지 못했습니다"; }
else
  info "$CONFIG_DIR 디렉터리가 없습니다 (--config 로 경로 지정)"
fi

echo "1. 공개 포트 / TLS"
if [ -n "$CONF" ]; then
  LS="$(parse_listen "$CONF")"
  case "$LS" in
    none|missing) info "listen 지시자를 찾지 못했습니다" ;;
    *)
      case ",$LS," in
        *,443:plain,*) warn "443 포트에 ssl 이 붙지 않은 listen 이 있습니다 — 평문으로 열려 있는지 확인 ($LS)" ;;
      esac
      case ",$LS," in
        *,80:plain,*) info "80 평문 listen 이 있습니다 — 301/308 로 443 리다이렉트되는지 확인" ;;
      esac
      info "listen: $LS" ;;
  esac
else
  info "설정을 읽지 못해 건너뜁니다"
fi
echo

echo "2. 세션 쿠키 범위"
if [ -n "$HEADERS_FILE" ]; then
  DM="$(parse_cookie_domains "$HEADERS_FILE")"
  case "$DM" in
    none) ok "Set-Cookie 에 Domain 속성이 없습니다 — 호스트 전용 쿠키" ;;
    missing) info "헤더 파일을 읽지 못했습니다 ($HEADERS_FILE)" ;;
    .*)
      warn "쿠키 Domain=$DM — 상위 도메인 공유. 내부 업무 시스템이 같은 도메인이면 세션 하나로 함께 열립니다" ;;
    *) info "쿠키 Domain=$DM 확인 필요" ;;
  esac
  CF="$(parse_cookie_flags "$HEADERS_FILE")"
  case "$CF" in
    missing) : ;;
    *)
      NS="$(printf '%s' "$CF" | sed -E 's/.*no_secure=([0-9]+).*/\1/')"
      NH="$(printf '%s' "$CF" | sed -E 's/.*no_httponly=([0-9]+).*/\1/')"
      NSAME="$(printf '%s' "$CF" | sed -E 's/.*no_samesite=([0-9]+).*/\1/')"
      [ "${NS:-0}" -gt 0 ] && warn "Secure 없는 쿠키 ${NS}개 — 평문 구간에서 세션이 그대로 나갑니다" \
        || ok "모든 Set-Cookie 에 Secure"
      [ "${NH:-0}" -gt 0 ] && warn "HttpOnly 없는 쿠키 ${NH}개 — 스크립트로 읽힐 수 있습니다" \
        || ok "모든 Set-Cookie 에 HttpOnly"
      [ "${NSAME:-0}" -gt 0 ] && warn "SameSite 없는 쿠키 ${NSAME}개 — 외부 사이트 요청에 실립니다" \
        || ok "모든 Set-Cookie 에 SameSite" ;;
  esac
  HS="$(parse_hsts "$HEADERS_FILE")"
  case "$HS" in
    none) warn "Strict-Transport-Security 없음 — 첫 요청이 평문으로 나갈 수 있습니다" ;;
    missing) : ;;
    *) [ "$HS" -ge 15552000 ] 2>/dev/null && ok "HSTS max-age=$HS" \
         || warn "HSTS max-age=$HS (6개월 미만)" ;;
  esac
  BN="$(parse_banner "$HEADERS_FILE")"
  case "$BN" in
    "server=none;xpb=none") ok "서버 배너 없음" ;;
    *) warn "서버 배너 노출: $BN — server_tokens off, X-Powered-By 제거 검토" ;;
  esac
else
  info "--headers 로 실제 응답 헤더 캡처를 넘기면 쿠키·HSTS·배너를 점검합니다"
fi
echo

echo "3. 관리·조회 엔드포인트"
if [ -n "$CONF" ]; then
  for path in "/admin" "/api/" "/reserve"; do
    G="$(parse_guard "$CONF" "location $path")"
    case "$G" in
      open) warn "$path 블록에 allow/deny/auth_basic 이 없습니다 — 외부에서 그대로 열립니다" ;;
      guarded) ok "$path 접근 통제 있음" ;;
      absent) info "$path 블록 없음" ;;
      missing) : ;;
    esac
    L="$(parse_limit "$CONF" "location $path")"
    case "$L" in
      unlimited) warn "$path 블록에 limit_req/limit_conn 이 없습니다 — 조회 반복 호출을 막지 못합니다" ;;
      limited) ok "$path 요청 제한 있음" ;;
      *) : ;;
    esac
  done
else
  info "설정을 읽지 못해 건너뜁니다"
fi
echo

echo "요약: OK $OK · WARN $WARN · INFO $INFO"
echo "이 스크립트는 읽기 전용입니다. 실제 조치(계정 분리·MFA·IP 제한·필드 최소화)는 조직 정책에 따라 적용하세요."
[ -n "$CONF" ] && rm -f "$CONF"

if [ "$STRICT" -eq 1 ] && [ "$WARN" -gt 0 ]; then exit 1; fi
exit 0
