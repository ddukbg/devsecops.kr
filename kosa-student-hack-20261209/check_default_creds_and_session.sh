#!/usr/bin/env bash
# check_default_creds_and_session.sh
# 한국과학영재학교 재학생 교내 서버 해킹(2026-12) 사건에서 뽑은 읽기 전용 점검.
#   1) 아이디와 같은 초기 비밀번호 계정
#   2) 세션 쿠키 플래그(Secure/HttpOnly/SameSite) 누락
#   3) 접근 로그에서 객체 ID(uid·userNo·sessionId 등) 대량 열거 흔적
# 아무것도 변경하지 않고, 네트워크 요청도 보내지 않는다. 파일만 읽는다.
#
# 사용법
#   ./check_default_creds_and_session.sh --accounts accounts.csv
#   ./check_default_creds_and_session.sh --headers response_headers.txt
#   ./check_default_creds_and_session.sh --log access.log
#   ./check_default_creds_and_session.sh --self-test
#
# 입력 형식
#   accounts.csv : 한 줄에 `아이디,비밀번호` (평문). 로컬에서만 쓰고 저장소에 올리지 말 것.
#                  비밀번호를 모르면 `아이디,` 처럼 비워 두면 '확인 필요'로만 집계한다.
#   headers.txt  : `curl -sD - -o /dev/null https://... ` 결과. 여러 응답은 `###` 줄로 구분.
#   access.log   : common/combined 로그 한 줄에 요청이 하나씩 있는 형식.

set -euo pipefail

findings=0
note() { printf '  - %s\n' "$*"; }
hit()  { printf '  ! %s\n' "$*"; findings=$((findings + 1)); }

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
}

# ---------------------------------------------------------------- 1) accounts
check_accounts() {
  local file="$1" total=0 same=0 blank=0 weak=0
  local weak_list='^(password|1234|12345|123456|admin|0000|1111|qwer1234|1q2w3e4r|welcome|letmein)$'
  printf '\n[1] 초기 비밀번호 점검  (%s)\n' "$file"
  while IFS=, read -r id pw _rest; do
    id="${id%$'\r'}"; pw="${pw%$'\r'}"
    id="${id#"${id%%[![:space:]]*}"}"; id="${id%"${id##*[![:space:]]}"}"
    pw="${pw#"${pw%%[![:space:]]*}"}"; pw="${pw%"${pw##*[![:space:]]}"}"
    [ -z "${id// /}" ] && continue
    case "$id" in \#*) continue ;; esac
    total=$((total + 1))
    if [ -z "$pw" ]; then
      blank=$((blank + 1))
    elif [ "$id" = "$pw" ]; then
      same=$((same + 1)); hit "아이디=비밀번호: $id"
    elif printf '%s' "$pw" | grep -Eqi "$weak_list"; then
      weak=$((weak + 1)); hit "흔한 비밀번호: $id"
    fi
  done < "$file"
  note "검사 $total개 · 아이디=비밀번호 $same개 · 흔한 비밀번호 $weak개 · 비밀번호 미확인 $blank개"
  if [ "$blank" -gt 0 ]; then
    note "비밀번호가 비어 있는 계정은 IdP 해시 대조 또는 본인 확인으로 별도 확인 필요"
  fi
}

# ---------------------------------------------------------------- 2) cookies
check_headers() {
  local file="$1" cookies=0
  printf '\n[2] 세션 쿠키 플래그 점검  (%s)\n' "$file"
  while IFS= read -r line; do
    line="${line%$'\r'}"
    case "$line" in
      [Ss]et-[Cc]ookie:*) ;;
      *) continue ;;
    esac
    cookies=$((cookies + 1))
    local name low
    name="$(printf '%s' "$line" | sed -E 's/^[Ss]et-[Cc]ookie:[[:space:]]*([^=;]+)=.*/\1/')"
    low="$(printf '%s' "$line" | tr '[:upper:]' '[:lower:]')"
    case "$low" in *secure*) ;; *) hit "Secure 없음: 쿠키 $name" ;; esac
    case "$low" in *httponly*) ;; *) hit "HttpOnly 없음: 쿠키 $name" ;; esac
    case "$low" in *samesite*) ;; *) hit "SameSite 없음: 쿠키 $name" ;; esac
  done < "$file"
  if [ "$cookies" -eq 0 ]; then
    note "Set-Cookie 헤더가 없습니다. 로그인 응답을 저장했는지 확인하세요"
  else
    note "Set-Cookie $cookies개 검사"
  fi
}

# ---------------------------------------------------------------- 3) logs
check_logs() {
  local file="$1"
  printf '\n[3] 객체 ID 열거 흔적  (%s)\n' "$file"
  awk '
    function qval(q, key,   a, n, i, kv) {
      n = split(q, a, "&")
      for (i = 1; i <= n; i++) {
        split(a[i], kv, "=")
        if (kv[1] == key) return kv[2]
      }
      return ""
    }
    {
      match($0, /"[A-Z]+ [^"]*"/)
      req = substr($0, RSTART + 1, RLENGTH - 2)
      split(req, parts, " ")
      url = parts[2]
      if (url !~ /\?/) next
      split(url, uq, "?")
      q = uq[2]
      n = split(q, a, "&")
      for (i = 1; i <= n; i++) {
        split(a[i], kv, "=")
        k = kv[1]
        if (k ~ /^(uid|userid|user_id|userNo|user_no|memberNo|member_no|studentNo|student_no|sessionId|session_id|sid|empNo|emp_no)$/) {
          if (kv[2] != "" && kv[2] != "null") {
            key = k
            total[key]++
            if (!(key SUBSEP kv[2] in seen)) { seen[key SUBSEP kv[2]] = 1; distinct[key]++ }
          }
        }
      }
    }
    END {
      found = 0
      for (key in total) {
        printf "  - %-12s 요청 %d건 · 서로 다른 값 %d개\n", key, total[key], distinct[key]
        if (distinct[key] >= 20) {
          printf "  ! %s: 서로 다른 값 %d개 — 자동화된 열거 가능성, 계정 전환·IDOR 여부 확인\n", key, distinct[key]
          found++
        }
        foundtotal[key] = 1
      }
      if (length(foundtotal) == 0) print "  - 객체 ID 쿼리 파라미터가 보이지 않습니다"
      exit (found > 0 ? 1 : 0)
    }
  ' "$file" || findings=$((findings + 1))
}

# ---------------------------------------------------------------- self test
self_test() {
  local tmp rc=0 pass=0 fail=0
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  cat > "$tmp/accounts.csv" <<'CSV'
# id,password
kim, kim
lee, Summer2026!
park, 1234
choi,
CSV
  cat > "$tmp/headers.txt" <<'HDR'
HTTP/1.1 200 OK
Set-Cookie: JSESSIONID=abc123; Path=/; HttpOnly
Set-Cookie: remember=1; Path=/; Secure; SameSite=Lax
HDR
  cat > "$tmp/access.log" <<'LOG'
10.0.0.5 - - [09/Dec/2026:09:00:00 +0900] "GET /org/chart?uid=1001 HTTP/1.1" 200 512
10.0.0.5 - - [09/Dec/2026:09:00:01 +0900] "GET /org/chart?uid=1002 HTTP/1.1" 200 512
10.0.0.5 - - [09/Dec/2026:09:00:02 +0900] "GET /org/chart?sessionId=s-77 HTTP/1.1" 200 512
LOG
  printf 'self-test: 아이디=비밀번호 1건, 흔한 비밀번호 1건, Secure 누락 1건, SameSite 누락 1건, uid 1건(임계 미만)\n'
  out="$(check_accounts "$tmp/accounts.csv")"
  printf '%s\n' "$out" | grep -q '아이디=비밀번호: kim' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL accounts same"; }
  printf '%s\n' "$out" | grep -q '흔한 비밀번호: park' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL accounts weak"; }
  out="$(check_headers "$tmp/headers.txt")"
  printf '%s\n' "$out" | grep -q 'Secure 없음: 쿠키 JSESSIONID' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL cookie secure"; }
  printf '%s\n' "$out" | grep -q 'SameSite 없음: 쿠키 JSESSIONID' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL cookie samesite"; }
  printf '%s\n' "$out" | grep -q 'HttpOnly 없음: 쿠키 remember' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL cookie httponly"; }
  out="$(check_logs "$tmp/access.log")"
  printf '%s\n' "$out" | grep -q 'uid .*서로 다른 값 2개' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL log uid"; }
  printf '%s\n' "$out" | grep -q 'sessionId' && pass=$((pass + 1)) || { fail=$((fail + 1)); echo "  FAIL log session"; }
  printf '\nself-test %d/%d\n' "$pass" "$((pass + fail))"
  [ "$fail" -eq 0 ] || rc=1
  return $rc
}

# ---------------------------------------------------------------- main
[ $# -ge 1 ] || usage
while [ $# -gt 0 ]; do
  case "$1" in
    --accounts) [ $# -ge 2 ] || usage; check_accounts "$2"; shift 2 ;;
    --headers)  [ $# -ge 2 ] || usage; check_headers "$2"; shift 2 ;;
    --log)      [ $# -ge 2 ] || usage; check_logs "$2"; shift 2 ;;
    --self-test) self_test; exit $? ;;
    -h|--help) usage ;;
    *) printf '알 수 없는 옵션: %s\n' "$1"; usage ;;
  esac
done

printf '\n발견 %d건\n' "$findings"
[ "$findings" -eq 0 ] || exit 1
exit 0
