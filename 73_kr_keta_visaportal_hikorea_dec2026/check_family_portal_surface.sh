#!/usr/bin/env bash
# check_family_portal_surface.sh
#
# 공공 대민 포털 "패밀리 사이트"의 표면(surface)을 읽기 전용으로 비교하는 점검 스크립트.
# 2026-12-13 법무부 K-ETA 유출 + 비자포털·하이코리아 동일 유형 공격 사건에서
# "한 기관이 운영하는 포털 여러 곳을 같은 날 함께 본다"는 점검 순서를 도구로 옮긴 것입니다.
#
# 안전 범위
#   - GET/HEAD 요청만 사용합니다. 로그인·폼 제출·파일 업로드·경로 열거를 하지 않습니다.
#   - 사이트당 요청은 기본 2회(루트 1회 + robots.txt 1회)입니다.
#   - 서버에 아무것도 쓰지 않습니다.
#   - 본인 소유이거나 점검 권한을 받은 사이트에만 사용하세요.
#
# 사용법
#   ./check_family_portal_surface.sh --self-test
#   ./check_family_portal_surface.sh https://www.k-eta.go.kr https://www.visa.go.kr https://www.hikorea.go.kr
#   ./check_family_portal_surface.sh --file targets.txt
#   ./check_family_portal_surface.sh --json https://example.go.kr
#
# 종료 코드
#   0 정상 종료, 1 사용법 오류, 2 curl 없음, 3 --self-test 실패

set -u

VERSION="1.0"
TIMEOUT="${SURFACE_TIMEOUT:-12}"
JSON=0
TARGETS=()

usage() {
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

need_curl() {
  command -v curl >/dev/null 2>&1 || { echo "curl이 필요합니다." >&2; exit 2; }
}

# ---------------------------------------------------------------- 순수 함수 (self-test 대상)

# norm_url: 앞뒤 공백과 끝 슬래시를 정리하고 스킴을 붙인다.
norm_url() {
  local u
  u="$(printf '%s' "${1:-}" | tr -d '[:space:]')"
  case "$u" in
    "") printf ''; return 0 ;;
  esac
  case "$u" in
    http://*|https://*) : ;;
    *) u="https://$u" ;;
  esac
  while [ "${u%/}" != "$u" ]; do u="${u%/}"; done
  printf '%s' "$u"
}

# host_of: URL에서 호스트만 뽑는다.
host_of() {
  local u="${1:-}"
  u="${u#http://}"
  u="${u#https://}"
  printf '%s' "${u%%/*}"
}

# status_class: HTTP 코드를 계열로 바꾼다.
status_class() {
  case "${1:-}" in
    ""|000|000000) printf -- '---' ;;
    2??) printf '2xx' ;;
    3??) printf '3xx' ;;
    4??) printf '4xx' ;;
    5??) printf '5xx' ;;
    *) printf '???' ;;
  esac
}

# hdr_value <file> <name>: 헤더 파일에서 첫 값을 꺼낸다(없으면 빈 문자열).
hdr_value() {
  local f="${1:-}" name="${2:-}"
  [ -f "$f" ] || { printf ''; return 0; }
  awk -v want="$name" '
    BEGIN { IGNORECASE = 1 }
    index($0, ":") > 0 {
      h = substr($0, 1, index($0, ":") - 1)
      gsub(/^[ \t]+|[ \t]+$/, "", h)
      if (tolower(h) == tolower(want)) {
        v = substr($0, index($0, ":") + 1)
        gsub(/^[ \t]+|[ \t]+$/, "", v)
        gsub(/\r$/, "", v)
        print v
        exit
      }
    }' "$f"
}

# has_header <file> <name> : 있으면 1, 없으면 0
has_header() {
  local v
  v="$(hdr_value "${1:-}" "${2:-}")"
  if [ -n "$v" ]; then printf '1'; else printf '0'; fi
}

# cookie_missing <headers 파일> : Set-Cookie 중 Secure/HttpOnly/SameSite 누락 개수
cookie_missing() {
  local f="${1:-}" line missing=0
  [ -f "$f" ] || { printf '0'; return 0; }
  while IFS= read -r line; do
    case "$line" in
      [Ss][Ee][Tt]-[Cc][Oo][Oo][Kk][Ii][Ee]:*)
        case "$line" in *[Ss]ecure*) : ;; *) missing=$((missing + 1)); continue ;; esac
        case "$line" in *[Hh]ttp[Oo]nly*) : ;; *) missing=$((missing + 1)); continue ;; esac
        case "$line" in *[Ss]ame[Ss]ite*) : ;; *) missing=$((missing + 1)); continue ;; esac
        ;;
    esac
  done < "$f"
  printf '%s' "$missing"
}

# cookie_total <headers 파일>
cookie_total() {
  local f="${1:-}" n=0
  [ -f "$f" ] || { printf '0'; return 0; }
  n="$(grep -c -i '^set-cookie:' "$f" 2>/dev/null || true)"
  printf '%s' "${n:-0}"
}

# fingerprint <server> <powered> : 스택을 한 줄로 요약(같은 값이면 같은 스택 후보)
fingerprint() {
  local s p
  s="$(printf '%s' "${1:-}" | tr 'A-Z' 'a-z' | cut -d'/' -f1 | tr -d ' ')"
  p="$(printf '%s' "${2:-}" | tr 'A-Z' 'a-z' | cut -d'/' -f1 | tr -d ' ')"
  [ -z "$s" ] && s="unknown"
  printf '%s|%s' "$s" "${p:-none}"
}

# json_esc: 따옴표·역슬래시 이스케이프
json_esc() {
  printf '%s' "${1:-}" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

# ---------------------------------------------------------------- self-test

run_self_tests() {
  local pass=0 fail=0 got want name
  check() {
    name="$1"; want="$2"; got="$3"
    if [ "$got" = "$want" ]; then
      pass=$((pass + 1)); printf '  PASS  %-42s %s\n' "$name" "$got"
    else
      fail=$((fail + 1)); printf '  FAIL  %-42s got=%s want=%s\n' "$name" "$got" "$want"
    fi
  }

  echo "check_family_portal_surface.sh --self-test (v$VERSION)"
  echo "네트워크를 쓰지 않고 판정 함수만 검사합니다."
  echo

  check "norm_url trailing slash"      "https://a.go.kr"        "$(norm_url 'https://a.go.kr/')"
  check "norm_url add scheme"          "https://a.go.kr"        "$(norm_url ' a.go.kr ')"
  check "norm_url keep http"           "http://a.go.kr"         "$(norm_url 'http://a.go.kr')"
  check "norm_url path preserved"      "https://a.go.kr/x"      "$(norm_url 'https://a.go.kr/x/')"
  check "host_of"                      "www.visa.go.kr"         "$(host_of 'https://www.visa.go.kr/main')"
  check "status_class 200"             "2xx"                    "$(status_class 200)"
  check "status_class 403"             "4xx"                    "$(status_class 403)"
  check "status_class 503"             "5xx"                    "$(status_class 503)"
  check "status_class timeout"         "---"                    "$(status_class 000)"

  local tmp
  tmp="$(mktemp)"
  {
    printf 'HTTP/1.1 200 OK\r\n'
    printf 'Server: nginx/1.24.0\r\n'
    printf 'X-Powered-By: Express\r\n'
    printf 'Strict-Transport-Security: max-age=31536000\r\n'
    printf 'Set-Cookie: SESSION=abc; Path=/; Secure; HttpOnly; SameSite=Lax\r\n'
    printf 'Set-Cookie: LANG=ko; Path=/\r\n'
  } > "$tmp"

  check "hdr_value Server"             "nginx/1.24.0"           "$(hdr_value "$tmp" 'server')"
  check "hdr_value missing"            ""                       "$(hdr_value "$tmp" 'content-security-policy')"
  check "has_header HSTS"              "1"                      "$(has_header "$tmp" 'Strict-Transport-Security')"
  check "has_header CSP absent"        "0"                      "$(has_header "$tmp" 'Content-Security-Policy')"
  check "cookie_total"                 "2"                      "$(cookie_total "$tmp")"
  check "cookie_missing (1 of 2)"      "1"                      "$(cookie_missing "$tmp")"
  check "fingerprint nginx|express"    "nginx|express"          "$(fingerprint 'nginx/1.24.0' 'Express')"
  check "fingerprint empty->unknown"   "unknown|none"           "$(fingerprint '' '')"
  check "json_esc quote"               'a\"b'                   "$(json_esc 'a"b')"
  rm -f "$tmp"

  echo
  echo "결과: PASS $pass / FAIL $fail"
  [ "$fail" -eq 0 ] || return 3
  return 0
}

# ---------------------------------------------------------------- 본 점검

SEC_HEADERS="strict-transport-security content-security-policy x-content-type-options x-frame-options"

scan_one() {
  local url hfile code server powered socks missing total robots fp
  url="$1"
  hfile="$(mktemp)"
  code="$(curl -sS -o /dev/null -D "$hfile" -w '%{http_code}' --max-time "$TIMEOUT" "$url" 2>/dev/null || printf '000')"
  server="$(hdr_value "$hfile" 'Server')"
  powered="$(hdr_value "$hfile" 'X-Powered-By')"
  missing="$(cookie_missing "$hfile")"
  total="$(cookie_total "$hfile")"

  socks=""
  local h v
  for h in $SEC_HEADERS; do
    v="$(has_header "$hfile" "$h")"
    if [ "$v" = "1" ]; then socks="${socks}+"; else socks="${socks}-"; fi
  done

  robots="$(curl -sS -o /dev/null -w '%{http_code}' --max-time "$TIMEOUT" "${url}/robots.txt" 2>/dev/null || printf '000')"
  fp="$(fingerprint "$server" "$powered")"

  if [ "$JSON" -eq 1 ]; then
    printf '  {"url":"%s","host":"%s","status":%s,"class":"%s","server":"%s","powered_by":"%s","security_headers":"%s","cookies_total":%s,"cookies_missing_flags":%s,"robots_status":%s,"fingerprint":"%s"}\n' \
      "$(json_esc "$url")" "$(json_esc "$(host_of "$url")")" \
      "$( [ "$code" = "000" ] && printf 'null' || printf '%s' "$code" )" \
      "$(status_class "$code")" "$(json_esc "$server")" "$(json_esc "$powered")" \
      "$socks" "$total" "$missing" \
      "$( [ "$robots" = "000" ] && printf 'null' || printf '%s' "$robots" )" \
      "$(json_esc "$fp")"
  else
    printf '%-34s %-4s %-6s %-18s %-16s %-6s %-8s %s\n' \
      "$(host_of "$url")" "$code" "$(status_class "$code")" \
      "${server:--}" "${powered:--}" "$socks" "${missing}/${total}" "$(status_class "$robots")"
  fi
  rm -f "$hfile"
}

main() {
  need_curl

  if [ "${#TARGETS[@]}" -eq 0 ]; then
    echo "대상 URL이 없습니다. 사용법:" >&2
    usage 1
  fi

  if [ "$JSON" -eq 1 ]; then
    echo '['
    local i=0
    for t in "${TARGETS[@]}"; do
      i=$((i + 1))
      scan_one "$(norm_url "$t")"
      [ "$i" -lt "${#TARGETS[@]}" ] && printf ',\n'
    done
    echo ']'
    return 0
  fi

  echo "family portal surface check (v$VERSION) — 읽기 전용, 사이트당 2회 요청"
  echo "$(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo
  printf '%-34s %-4s %-6s %-18s %-16s %-6s %-8s %s\n' \
    "HOST" "CODE" "CLASS" "SERVER" "X-POWERED-BY" "SEC" "COOKIE" "ROBOTS"
  printf '%s\n' "--------------------------------------------------------------------------------------------------------------"

  local t
  for t in "${TARGETS[@]}"; do
    scan_one "$(norm_url "$t")"
  done

  echo
  echo "SEC    = HSTS/CSP/X-Content-Type-Options/X-Frame-Options ( + 있음, - 없음 )"
  echo "COOKIE = Set-Cookie 중 Secure/HttpOnly/SameSite 플래그가 하나라도 빠진 개수 / 전체"
  echo
  echo "판정 기준"
  echo "  - 같은 SERVER·X-POWERED-BY 조합이 여러 사이트에서 나오면 같은 스택일 가능성이 있습니다."
  echo "  - COOKIE 누락이 1건 이상이면 세션 쿠키 속성을 그 사이트에서 다시 확인하세요."
  echo "  - SEC에 -가 2개 이상이면 보안 헤더 적용 범위를 사이트 간에 맞출 필요가 있습니다."
  echo "  - 이 결과는 표면 신호이며, 취약점 존재 여부를 판정하지 않습니다."
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --self-test) run_self_tests; exit $? ;;
    --json) JSON=1; shift ;;
    --file)
      [ "$#" -ge 2 ] || { echo "--file 뒤에 경로가 필요합니다." >&2; exit 1; }
      [ -r "$2" ] || { echo "파일을 읽을 수 없습니다: $2" >&2; exit 1; }
      while IFS= read -r line; do
        case "$line" in
          ''|\#*) continue ;;
        esac
        TARGETS+=("$line")
      done < "$2"
      shift 2
      ;;
    -h|--help) usage 0 ;;
    --version) echo "$VERSION"; exit 0 ;;
    -*) echo "알 수 없는 옵션: $1" >&2; usage 1 ;;
    *) TARGETS+=("$1"); shift ;;
  esac
done

main
