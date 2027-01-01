#!/usr/bin/env bash
# check_session_token_hygiene.sh — 로그인 세션·인증 토큰 위생을 읽기 전용으로 점검한다.
#  - 네트워크를 쓰지 않는다. 파일을 쓰거나 지우지 않는다(스캔 대상 저장소 기준).
#  - 필요한 것: bash, find, grep, sed
#  - 패턴 검사는 휴리스틱이다. [HIGH]/[WARN] 결과는 사람이 원문을 열어 확인한다.
#
# 사용법:
#   bash check_session_token_hygiene.sh                  # 현재 디렉터리 스캔
#   bash check_session_token_hygiene.sh /경로/저장소
#   bash check_session_token_hygiene.sh --root /경로 --json
#   bash check_session_token_hygiene.sh --self-test      # 임시 픽스처로 자체 검증
#
# 종료 코드: 0 = HIGH 없음, 1 = HIGH 발견, 2 = 사용법 오류

set -u

VERSION="1.0.0"
ROOT="."
SELF_TEST=0
JSON=0

usage() {
  cat <<'EOF'
check_session_token_hygiene.sh — 로그인 세션·인증 토큰 위생 읽기 전용 점검

Usage:
  bash check_session_token_hygiene.sh [DIR]
  bash check_session_token_hygiene.sh --root DIR [--json]
  bash check_session_token_hygiene.sh --self-test

Options:
  --root DIR   스캔할 저장소 디렉터리 (기본: 현재 디렉터리; 위치 인자로도 가능)
  --json       결과를 JSON으로 출력
  --self-test  임시 폴더에서 픽스처를 만들어 점검 항목을 자체 검증
  --version    버전 출력
  -h, --help   이 도움말

Checks:
  hardcoded-token  소스·설정에 박힌 JWT(eyJ…)·Bearer 토큰 리터럴 (HIGH)
  storage-token    localStorage·sessionStorage에 토큰·인증값 저장 (WARN, XSS 노출)
  long-expiry      expiresIn '30d'·'365d', maxAge 7일 초과 등 장기 만료 설정 (WARN)
  cookie-flags     Set-Cookie·res.cookie 설정에 HttpOnly 또는 Secure 누락 (WARN)

출력 예:
  [HIGH] hardcoded-token  src/auth.js:12  eyJhbGciOi...
  [WARN] storage-token    web/app.js:44   localStorage.setItem('access_token'...
  [WARN] long-expiry      src/jwt.js:8    expiresIn '30d' (~30d)
  [WARN] cookie-flags     src/server.js:31 missing HttpOnly, Secure
  [PASS] cookie-flags     HttpOnly·Secure flags present

이 스크립트는 아무것도 수정·삭제하지 않는다. 조치 방법은 README를 따른다.
EOF
}

list_text_files() {
  local d
  d=$(cd "$1" 2>/dev/null && pwd) || return 0
  find "$d" \
    \( -path "$d/.git" -o -path "$d/node_modules" -o -path "$d/.venv" -o -path "$d/venv" \
       -o -path "$d/dist" -o -path "$d/build" -o -path "$d/vendor" -o -path "$d/coverage" \
       -o -path "$d/.next" \) -prune -o \
    -type f -size -512k \
    ! -name 'package-lock.json' ! -name 'yarn.lock' ! -name 'pnpm-lock.yaml' \
    ! -name '*.min.js' ! -name '*.map' -print0 2>/dev/null
}

mask_token() {
  local s="$1"
  if [ "${#s}" -gt 14 ]; then
    printf '%s...' "${s:0:12}"
  else
    printf '%s' "$s"
  fi
}

check_long_expiry_line() {
  # stdin: 한 줄. stdout: 초과하면 사람이 읽을 설명, 아니면 빈 문자열
  local low n u days
  low=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  if [[ $low =~ expiresin[^0-9]{0,8}([0-9]+)[[:space:]]*(days|day|weeks|week|months|month|years|year|mo|d|w|y) ]]; then
    n=${BASH_REMATCH[1]}; u=${BASH_REMATCH[2]}
    case "$u" in
      d|day|days) days=$n ;;
      w|week|weeks) days=$((n * 7)) ;;
      mo|month|months) days=$((n * 30)) ;;
      y|year|years) days=$((n * 365)) ;;
      *) days=0 ;;
    esac
    if [ "$days" -gt 7 ]; then
      printf "expiresIn '%s%s' (~%sd)" "$n" "$u" "$days"
      return 0
    fi
  fi
  if [[ $low =~ (maxage|max-age)[^0-9]{0,8}([0-9]{5,}) ]]; then
    n=${BASH_REMATCH[2]}
    # Express res.cookie / session cookies use milliseconds; Set-Cookie Max-Age uses seconds.
    case "$low" in
      *"res.cookie("*|*"express-session"*|*"session("*)
        if [ "$n" -gt 604800000 ]; then
          printf 'maxAge %sms (~%sd)' "$n" "$((n / 86400000))"
          return 0
        fi ;;
      *)
        if [ "$n" -gt 604800 ]; then
          printf 'maxAge %ss (~%sd)' "$n" "$((n / 86400))"
          return 0
        fi ;;
    esac
  fi
  if [[ $low =~ expiresin[^0-9]{0,8}([0-9]{6,}) ]]; then
    n=${BASH_REMATCH[1]}
    if [ "$n" -gt 604800 ]; then
      printf 'expiresIn %ss (~%sd)' "$n" "$((n / 86400))"
      return 0
    fi
  fi
  return 1
}

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g'
}

run_checks() {
  local root="$1"
  local ROOTABS HIGH=0 WARN=0 PASS=0
  local -a F_LEVEL=() F_CHECK=() F_MSG=() F_FILE=() F_LINE=()
  local -a PASSES=()
  local hit path rest line content rel re tok msg tmp

  if [ ! -d "$root" ]; then
    printf '[ERROR] root not found: %s\n' "$root" >&2
    exit 2
  fi
  ROOTABS=$(cd "$root" 2>/dev/null && pwd) || { printf '[ERROR] root not found: %s\n' "$root" >&2; exit 2; }

  add_finding() { # level check msg file line
    F_LEVEL+=("$1"); F_CHECK+=("$2"); F_MSG+=("$3"); F_FILE+=("$4"); F_LINE+=("$5")
    if [ "$1" = "HIGH" ]; then HIGH=$((HIGH + 1)); else WARN=$((WARN + 1)); fi
  }
  add_pass() { PASSES+=("$1"); PASS=$((PASS + 1)); }

  # ---------- 1) hardcoded-token (HIGH) ----------
  re='(eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{6,})|(Bearer[[:space:]]+[A-Za-z0-9_-]{24,})'
  local n_hard=0
  while IFS= read -r hit; do
    [ -z "$hit" ] && continue
    path=${hit%%:*}; rest=${hit#*:}; line=${rest%%:*}; content=${rest#*:}
    rel=${path#"$ROOTABS"/}
    tok=$(printf '%s' "$content" | grep -Eo -- "$re" 2>/dev/null | head -n 1)
    add_finding HIGH hardcoded-token "$(mask_token "${tok:-<match>}")" "$rel" "$line"
    n_hard=$((n_hard + 1))
  done < <(list_text_files "$root" | xargs -0 -r grep -IEnH -m1 -- "$re" 2>/dev/null || true)
  if [ "$n_hard" -eq 0 ]; then
    add_pass "hardcoded-token no literal JWT/Bearer token found"
  fi

  # ---------- 2) storage-token (WARN) ----------
  re='(localStorage|sessionStorage)[[:space:]]*\.[[:space:]]*setItem[[:space:]]*\([[:space:]]*['"'"'"][^'"'"'"]*(token|jwt|auth|session|credential)[^'"'"'"]*['"'"'"]|(localStorage|sessionStorage)[[:space:]]*\.[[:space:]]*(token|accessToken|refreshToken|idToken|authToken|jwt)[[:space:]]*=|(localStorage|sessionStorage)[[:space:]]*\[[[:space:]]*['"'"'"][^'"'"'"]*(token|jwt|auth)[^'"'"'"]*['"'"'"][[:space:]]*\]'
  local n_storage=0
  while IFS= read -r hit; do
    [ -z "$hit" ] && continue
    path=${hit%%:*}; rest=${hit#*:}; line=${rest%%:*}; content=${rest#*:}
    rel=${path#"$ROOTABS"/}
    msg=$(printf '%s' "$content" | sed -E 's/^[[:space:]]+//' | cut -c1-52)
    add_finding WARN storage-token "$msg" "$rel" "$line"
    n_storage=$((n_storage + 1))
  done < <(list_text_files "$root" | xargs -0 -r grep -IEnHi -m1 -- "$re" 2>/dev/null || true)
  if [ "$n_storage" -eq 0 ]; then
    add_pass "storage-token no token stored in localStorage/sessionStorage"
  fi

  # ---------- 3) long-expiry (WARN) ----------
  re='expiresIn[^0-9]{0,8}[0-9]+[[:space:]]*(d|w|y|mo|day|days|week|weeks|month|months|year|years)|(maxAge|max-age)[^0-9]{0,8}[0-9]{5,}|expiresIn[^0-9]{0,8}[0-9]{6,}'
  local n_expiry=0
  while IFS= read -r hit; do
    [ -z "$hit" ] && continue
    path=${hit%%:*}; rest=${hit#*:}; line=${rest%%:*}; content=${rest#*:}
    rel=${path#"$ROOTABS"/}
    if msg=$(check_long_expiry_line "$content"); then
      add_finding WARN long-expiry "$msg" "$rel" "$line"
      n_expiry=$((n_expiry + 1))
    fi
  done < <(list_text_files "$root" | xargs -0 -r grep -IEnHi -- "$re" 2>/dev/null || true)
  if [ "$n_expiry" -eq 0 ]; then
    add_pass "long-expiry no long-lived token/session expiry found"
  fi

  # ---------- 4) cookie-flags (WARN) ----------
  re='set-cookie|res\.cookie[[:space:]]*\(|cookies\.set[[:space:]]*\(|document\.cookie[[:space:]]*=|ctx\.cookies\.set|response\.setheader[[:space:]]*\([[:space:]]*['"'"'"]set-cookie'
  local n_cookie=0 n_cookie_lines=0
  while IFS= read -r hit; do
    [ -z "$hit" ] && continue
    path=${hit%%:*}; rest=${hit#*:}; line=${rest%%:*}; content=${rest#*:}
    rel=${path#"$ROOTABS"/}
    n_cookie_lines=$((n_cookie_lines + 1))
    # 3-line window around the cookie setter (covers multi-line options objects)
    tmp=$(sed -n "$((line > 1 ? line - 1 : 1)),$((line + 3))p" "$path" 2>/dev/null | tr '[:upper:]' '[:lower:]')
    local miss=""
    printf '%s' "$tmp" | grep -q 'httponly' || miss="HttpOnly"
    if ! printf '%s' "$tmp" | grep -q 'secure'; then
      if [ -n "$miss" ]; then miss="$miss, Secure"; else miss="Secure"; fi
    fi
    if [ -n "$miss" ]; then
      add_finding WARN cookie-flags "missing $miss" "$rel" "$line"
      n_cookie=$((n_cookie + 1))
    fi
  done < <(list_text_files "$root" | xargs -0 -r grep -IEnHi -- "$re" 2>/dev/null || true)
  if [ "$n_cookie_lines" -eq 0 ]; then
    add_pass "cookie-flags no cookie setter found"
  elif [ "$n_cookie" -eq 0 ]; then
    add_pass "cookie-flags HttpOnly and Secure flags present"
  fi

  # ---------- output ----------
  if [ "$JSON" = "1" ]; then
    printf '{\n'
    printf '  "script": "check_session_token_hygiene.sh",\n'
    printf '  "version": "%s",\n' "$VERSION"
    printf '  "root": "%s",\n' "$(json_escape "$ROOTABS")"
    printf '  "summary": {"high": %d, "warn": %d, "pass": %d},\n' "$HIGH" "$WARN" "$PASS"
    printf '  "findings": ['
    local i
    for ((i = 0; i < ${#F_LEVEL[@]}; i++)); do
      [ "$i" -gt 0 ] && printf ','
      printf '\n    {"level": "%s", "check": "%s", "message": "%s", "file": "%s", "line": %s}' \
        "${F_LEVEL[$i]}" "${F_CHECK[$i]}" "$(json_escape "${F_MSG[$i]}")" "$(json_escape "${F_FILE[$i]}")" "${F_LINE[$i]}"
    done
    [ "${#F_LEVEL[@]}" -gt 0 ] && printf '\n  '
    printf '],\n'
    printf '  "passes": ['
    for ((i = 0; i < ${#PASSES[@]}; i++)); do
      [ "$i" -gt 0 ] && printf ','
      printf '\n    "%s"' "$(json_escape "${PASSES[$i]}")"
    done
    [ "${#PASSES[@]}" -gt 0 ] && printf '\n  '
    printf ']\n}\n'
  else
    local i
    for ((i = 0; i < ${#F_LEVEL[@]}; i++)); do
      printf '[%s] %-15s %s:%s  %s\n' "${F_LEVEL[$i]}" "${F_CHECK[$i]}" "${F_FILE[$i]}" "${F_LINE[$i]}" "${F_MSG[$i]}"
    done
    for ((i = 0; i < ${#PASSES[@]}; i++)); do
      printf '[PASS] %-15s %s\n' "${PASSES[$i]%% *}" "${PASSES[$i]#* }"
    done
    printf 'summary: high=%d warn=%d pass=%d\n' "$HIGH" "$WARN" "$PASS"
  fi

  if [ "$HIGH" -gt 0 ]; then return 1; fi
  return 0
}

run_self_test() {
  local tmp fails=0 total=0 code out
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/check_tok_selftest.XXXXXX") || exit 2
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  local self="$0"

  t_ok() { total=$((total + 1)); if [ "$1" = "0" ]; then printf '[PASS] self-test %02d: %s\n' "$total" "$2"; else printf '[FAIL] self-test %02d: %s\n' "$total" "$2"; fails=$((fails + 1)); fi; }

  # T1 clean repo
  mkdir -p "$tmp/clean/src"
  printf '# clean app\n' > "$tmp/clean/README.md"
  cat > "$tmp/clean/src/auth.js" <<'JS'
const token = await login(user); // kept in memory only
res.cookie('sid', token, { httpOnly: true, secure: true, sameSite: 'lax', maxAge: 3600000 });
const opts = { expiresIn: '15m' };
JS
  bash "$self" --root "$tmp/clean" > "$tmp/o1" 2>&1; code=$?
  grep -q '^\[PASS\] hardcoded-token' "$tmp/o1" \
    && grep -q '^\[PASS\] storage-token' "$tmp/o1" \
    && grep -q '^\[PASS\] long-expiry' "$tmp/o1" \
    && grep -q '^\[PASS\] cookie-flags' "$tmp/o1" \
    && [ "$code" = "0" ]
  t_ok $? "clean repo → exit 0, all four checks PASS"

  # T2 hardcoded JWT
  mkdir -p "$tmp/jwt/src"
  cat > "$tmp/jwt/src/config.js" <<'JS'
const jwt = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIn0.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c";
JS
  bash "$self" --root "$tmp/jwt" > "$tmp/o2" 2>&1; code=$?
  grep -q '^\[HIGH\] hardcoded-token' "$tmp/o2" && grep -q 'eyJhbGciOi...' "$tmp/o2" && [ "$code" = "1" ]
  t_ok $? "hardcoded JWT literal → HIGH hardcoded-token, masked, exit 1"

  # T3 hardcoded Bearer token
  mkdir -p "$tmp/bearer/src"
  printf 'const headers = { Authorization: "Bearer abcdef1234567890abcdef1234567890" };\n' > "$tmp/bearer/src/api.ts"
  bash "$self" --root "$tmp/bearer" > "$tmp/o3" 2>&1; code=$?
  grep -q '^\[HIGH\] hardcoded-token' "$tmp/o3" && [ "$code" = "1" ]
  t_ok $? "hardcoded Bearer token → HIGH hardcoded-token, exit 1"

  # T4 token in localStorage
  mkdir -p "$tmp/storage/web"
  printf "localStorage.setItem('access_token', token);\n" > "$tmp/storage/web/app.js"
  bash "$self" --root "$tmp/storage" > "$tmp/o4" 2>&1; code=$?
  grep -q '^\[WARN\] storage-token' "$tmp/o4" && grep -q '^\[PASS\] hardcoded-token' "$tmp/o4" && [ "$code" = "0" ]
  t_ok $? "localStorage token → WARN storage-token, exit 0 (no HIGH)"

  # T5 long expiry
  mkdir -p "$tmp/expiry/src"
  cat > "$tmp/expiry/src/jwt.js" <<'JS'
jwt.sign(payload, secret, { expiresIn: '30d' });
res.cookie('sid', id, { httpOnly: true, secure: true, maxAge: 2592000000 });
const header = 'Set-Cookie: sid=abc; Max-Age=2592000; HttpOnly; Secure; Path=/';
JS
  bash "$self" --root "$tmp/expiry" > "$tmp/o5" 2>&1; code=$?
  grep -q '^\[WARN\] long-expiry' "$tmp/o5" \
    && grep -q "expiresIn '30d'" "$tmp/o5" \
    && grep -q 'maxAge 2592000000ms' "$tmp/o5" \
    && grep -q 'maxAge 2592000s' "$tmp/o5" \
    && [ "$code" = "0" ]
  t_ok $? "expiresIn '30d' + long maxAge(ms/s) → WARN long-expiry ×3, exit 0"

  # T6 cookie missing flags
  mkdir -p "$tmp/cookie/src"
  printf "res.cookie('sid', token, { path: '/' });\n" > "$tmp/cookie/src/server.js"
  bash "$self" --root "$tmp/cookie" > "$tmp/o6" 2>&1; code=$?
  grep -q '^\[WARN\] cookie-flags' "$tmp/o6" && grep -q 'missing HttpOnly, Secure' "$tmp/o6" && [ "$code" = "0" ]
  t_ok $? "res.cookie without flags → WARN cookie-flags missing HttpOnly, Secure"

  # T7 benign template strings / docs → no HIGH
  mkdir -p "$tmp/benign/docs"
  printf '# docs\nHeader: Authorization: Bearer <token>\nconst h = { Authorization: `Bearer ${token}` };\n' > "$tmp/benign/docs/README.md"
  bash "$self" --root "$tmp/benign" > "$tmp/o7" 2>&1; code=$?
  if ! grep -q '^\[HIGH\]' "$tmp/o7" && [ "$code" = "0" ]; then code=0; else code=9; fi
  t_ok $code "template literal Bearer \${token} and docs → no false HIGH"

  # T8 --json output + exit code
  bash "$self" --root "$tmp/jwt" --json > "$tmp/o8" 2>&1; code=$?
  grep -q '"high": 1' "$tmp/o8" && grep -q '"check": "hardcoded-token"' "$tmp/o8" && grep -q '"passes": \[' "$tmp/o8" && [ "$code" = "1" ]
  t_ok $? "--json → summary.high=1, finding check=hardcoded-token, exit 1"

  printf 'self-test: %d/%d passed\n' "$((total - fails))" "$total"
  [ "$fails" -eq 0 ] && return 0 || return 1
}

# ------------------------------ arg parsing ------------------------------
if [ $# -eq 0 ]; then
  run_checks "$ROOT"
  exit $?
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --root)
      [ $# -ge 2 ] || { echo "missing value for --root" >&2; exit 2; }
      ROOT="$2"; shift 2 ;;
    --root=*) ROOT="${1#*=}"; shift ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --version) echo "check_session_token_hygiene.sh $VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) ROOT="$1"; shift ;;
  esac
done

if [ "$SELF_TEST" = "1" ]; then
  run_self_test
  exit $?
fi

run_checks "$ROOT"
exit $?
