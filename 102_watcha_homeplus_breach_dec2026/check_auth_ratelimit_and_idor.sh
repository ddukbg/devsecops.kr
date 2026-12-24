#!/usr/bin/env bash
# check_auth_ratelimit_and_idor.sh — read-only check for OTP brute-force defenses,
# object-lookup authorization (IDOR), intranet access control and password hashing.
#
# 102편 「왓챠 개인정보 유출(695명) · 홈플러스 사내 정보시스템 해킹(임직원 8,700~8,800명)」
# - 왓챠(공지 2026-12-23): 12.21 TV 로그인용 인증번호를 무작위로 수백만 번 입력해 회원 1명 계정 접속,
#   개별구매 선물하기 조회 기능 취약점으로 회원 694명 선물 정보 1,289건 열람.
# - 홈플러스(임직원 안내 12.23): 12.20 16:30 외부 공격자가 사내 정보시스템(인트라넷)에 불법 접근,
#   성명·생년월일·휴대전화번호·해시 처리된 UID·암호화된 비밀번호 유출.
# - 이 스크립트는 로컬 코드·설정 파일을 읽기만 한다. 아무것도 실행·수정·전송하지 않고
#   네트워크·외부 API를 호출하지 않는다.
#
# 검사 항목 (WARN = 사람이 확인):
#   (1) otp_no_rate_limit         — TV·로그인 인증번호(OTP) 핸들러가 있는데 속도 제한 키워드가 없음
#   (2) otp_no_lockout            — 인증번호 핸들러가 있는데 시도 횟수 제한·잠금 키워드가 없음
#   (3) idor_object_lookup        — :id / req.params.id 로 객체를 직접 조회하고 소유자·요청자 확인이 없음
#   (4) geo_only_access_control   — allow/deny(IP 허용목록)만 있고 인증(auth_request·MFA 등)이 없음
#   (5) weak_password_hash        — 비밀번호를 md5/sha1/sha256 같은 빠른 단일 해시로 처리
#   (6) intranet_no_mfa           — 인트라넷·VPN·관리자 설정에 로그인이 있는데 MFA 관련 키워드가 없음
#   INFO(양호): otp_rate_limit_present · otp_lockout_present · owner_check_present ·
#               geo_with_auth · password_hash_ok · scan.files
#
# 사용법:
#   bash check_auth_ratelimit_and_idor.sh
#   bash check_auth_ratelimit_and_idor.sh --dir ./app --dir ./deploy/nginx
#   bash check_auth_ratelimit_and_idor.sh --dir . --json
#   bash check_auth_ratelimit_and_idor.sh --self-test
#
# 종료 코드: 0 = WARN 없음(INFO만), 1 = WARN 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
DIRS=()
HAVE_DIR_ARG=0

usage() {
  sed -n '2,35p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); HAVE_DIR_ARG=1; [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
TEST_PASS=0
TEST_FAIL=0

# ---- keyword sets ---------------------------------------------------------
OTP_KW='otp|one[_-]?time[_-]?code|verification[_-]?code|verify[_-]?code|auth[_-]?code|login[_-]?code|tv[_-]?login|login/verify|device[_-]?code'
ROUTE_KW='(router|app|api|server|Route|Path)\s*\.\s*(get|post|put|patch|delete)\s*\(|@(app|router|GetMapping|PostMapping|RequestMapping|Post|Get)\b|(def|func)\s+[a-z_]*\s*\(.*(request|req)'
RATE_KW='rate[_-]?limit|ratelimit|limit_req|max[_-]?attempts|max[_-]?tries|maxAttempts|throttle|slowapi|Limiter|limiter'
LOCK_KW='lock[_-]?out|lockout|locked|lockUntil|lock_until|attempts[[:space:]]*[<>=]|max[_-]?attempts|maxAttempts|failed[_-]?attempts|login[_-]?attempts'
ID_PARAM_KW=':id\b|\{id\}|req\.params\.id|req\.params\[.id.\]|request\.path_params|@PathVariable|params\[:id\]|Path\(.*id'
LOOKUP_KW='findById|find_by_id|findOne|findUnique|findByPk|get_object_or_404|get_or_404|Select\(|\.get\(id|SELECT .*WHERE .*id[[:space:]]*=|queryOne|find_by\('
OWNER_KW='req\.user|current_user|currentUser|request\.user|owner|requester|sender[_-]?id|senderId|user_id|userId|session\[.user|request\.session|getCurrentUser|principal|authz|authorize|canAccess|isOwner'
AUTH_KW='auth_request|auth_basic|oauth2|jwt|verify_jwt|ssl_verify_client|mTLS|client_certificate|sso|authentik|oauth-proxy|forward-auth|forward_auth'
GEO_KW='^[[:space:]]*allow[[:space:]]+|^[[:space:]]*deny[[:space:]]+'
HASH_WEAK_KW='(md5|sha1|sha224|sha256|sha512)[^a-z].*(password|passwd|pwd)|(password|passwd|pwd).*(md5|sha1|sha224|sha256|sha512)'
HASH_OK_KW='argon2|bcrypt|scrypt|pbkdf2|password_hash\(|make_password|hashpw|gensalt'
MFA_KW='mfa|2fa|two[_-]?factor|totp|otp|authenticator|webauthn|passkey|duo'
INTRANET_KW='intranet|vpn|admin|console|internal'
LOGIN_KW='login|sign[_-]?in'

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '
}

record() {
  local level="$1" check="$2" detail="$3"
  case "$level" in
    WARN|FAIL) FINDINGS=$((FINDINGS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    local comma=","
    [ -z "$JSON_ITEMS" ] && comma=""
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"${check}\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-28s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

# ------------------------------------------------------------------ scanners
scan_code() {
  local f="$1"
  local base; base="$(basename "$f")"

  # (1)(2) OTP / login code brute-force
  if grep -Eq "$OTP_KW" "$f" && grep -Eq "$ROUTE_KW" "$f"; then
    if grep -Eq "$RATE_KW" "$f"; then
      record INFO otp_rate_limit_present "$base: rate-limit keyword present"
    else
      record WARN otp_no_rate_limit "$base: OTP/login-code handler with no rate limit (rateLimit/maxAttempts/limit_req)"
    fi
    if grep -Eq "$LOCK_KW" "$f"; then
      record INFO otp_lockout_present "$base: attempt limit / lockout keyword present"
    else
      record WARN otp_no_lockout "$base: OTP/login-code handler with no attempt limit or lockout"
    fi
  fi

  # (3) IDOR: object lookup by :id with no ownership check
  if grep -Eq "$ID_PARAM_KW" "$f" && grep -Eq "$LOOKUP_KW" "$f"; then
    if grep -Eq "$OWNER_KW" "$f"; then
      record INFO owner_check_present "$base: object lookup by id with owner/requester check keyword"
    else
      record WARN idor_object_lookup "$base: lookup by :id/req.params.id without owner check (req.user/owner/senderId)"
    fi
  fi

  # (5) weak password hashing
  local hit_weak=0 hit_ok=0
  while IFS= read -r ln; do
    case "$ln" in
      *\#*) : ;;
    esac
    if printf '%s' "$ln" | grep -Eqi 'password|passwd|pwd'; then
      if printf '%s' "$ln" | grep -Eqi 'md5|sha1|sha224|sha256|sha512'; then hit_weak=1; fi
      if printf '%s' "$ln" | grep -Eqi 'argon2|bcrypt|scrypt|pbkdf2|hashpw|gensalt|password_hash\(|make_password'; then hit_ok=1; fi
    fi
  done < "$f"
  if [ "$hit_weak" -eq 1 ]; then
    record WARN weak_password_hash "$base: fast single hash (md5/sha*) used for password"
  fi
  if [ "$hit_ok" -eq 1 ] && [ "$hit_weak" -eq 0 ]; then
    record INFO password_hash_ok "$base: slow password hash (argon2/bcrypt/scrypt/pbkdf2) present"
  fi
}

scan_config() {
  local f="$1"
  local base; base="$(basename "$f")"

  # (4) geo/IP allowlist only, no authentication
  if grep -Eq "$GEO_KW" "$f" && grep -Eq 'deny[[:space:]]+all' "$f"; then
    if grep -Eqi "$AUTH_KW" "$f"; then
      record INFO geo_with_auth "$base: allow/deny present with an auth layer (auth_request/oauth2/jwt/mTLS)"
    else
      record WARN geo_only_access_control "$base: allow/deny (geo/IP) only, no auth_request/oauth2/jwt/mTLS in file"
    fi
  fi

  # (6) intranet/admin/VPN login config without MFA keyword
  if grep -Eqi "$INTRANET_KW" "$f" && grep -Eqi "$LOGIN_KW" "$f"; then
    if grep -Eqi "$MFA_KW" "$f"; then
      record INFO mfa_present "$base: intranet/admin login config mentions MFA/OTP"
    else
      record WARN intranet_no_mfa "$base: intranet/admin/vpn login config with no MFA/OTP keyword"
    fi
  fi
}

scan_file() {
  local f="$1"
  SCANNED=$((SCANNED + 1))
  case "$f" in
    *.conf|*.config|*.yaml|*.yml|*.ini|*.env|*.toml|*.properties)
      scan_config "$f" ;;
    *)
      scan_code "$f" ;;
  esac
}

collect_files() {
  local d
  for d in "${DIRS[@]}"; do
    find "$d" \
      \( -name .git -o -name node_modules -o -name vendor -o -name dist -o -name build -o -name .venv \) -prune -o \
      -type f \( -name '*.js' -o -name '*.ts' -o -name '*.jsx' -o -name '*.tsx' -o -name '*.mjs' -o -name '*.cjs' \
                 -o -name '*.py' -o -name '*.java' -o -name '*.kt' -o -name '*.go' -o -name '*.rb' -o -name '*.php' \
                 -o -name '*.cs' -o -name '*.conf' -o -name '*.config' -o -name '*.yaml' -o -name '*.yml' \
                 -o -name '*.ini' -o -name '*.env' -o -name '*.toml' -o -name '*.properties' \) \
      -size -512k -print 2>/dev/null
  done | sort -u | while IFS= read -r f; do
    # skip empty/binary files
    if [ -s "$f" ] && grep -Iq . "$f" 2>/dev/null; then printf '%s\n' "$f"; fi
  done
}

self_test() {
  local tmp ok=0 fail=0
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN

  mkdir -p "$tmp/otp_bad" "$tmp/otp_ok" "$tmp/idor_bad" "$tmp/idor_ok" \
           "$tmp/geo_only" "$tmp/geo_ok" "$tmp/hash_bad" "$tmp/hash_ok" "$tmp/clean" \
           "$tmp/admin_bad" "$tmp/admin_ok"

  cat > "$tmp/otp_bad/app.js" <<'JS'
router.post('/tv/login/verify', async (req, res) => {
  const ok = await verifyOtp(req.body.code);
  res.json({ ok });
});
JS

  cat > "$tmp/otp_ok/app.js" <<'JS'
const limiter = rateLimit({ windowMs: 60000, max: 5 });
router.post('/tv/login/verify', limiter, async (req, res) => {
  // maxAttempts: 5, then lockout 10 min
  res.json({ ok: true });
});
JS

  cat > "$tmp/idor_bad/app.js" <<'JS'
router.get('/gifts/:id', async (req, res) => {
  const gift = await Gift.findById(req.params.id);
  res.json(gift);
});
JS

  cat > "$tmp/idor_ok/app.js" <<'JS'
router.get('/gifts/:id', requireAuth, async (req, res) => {
  const gift = await Gift.findById(req.params.id);
  if (gift.senderId !== req.user.id) return res.sendStatus(404);
  res.json({ message: gift.message, status: gift.status });
});
JS

  cat > "$tmp/geo_only/nginx.conf" <<'CONF'
location /intranet/ {
  allow 10.0.0.0/8;
  deny all;
  proxy_pass http://intranet;
}
CONF

  cat > "$tmp/geo_ok/nginx.conf" <<'CONF'
location /intranet/ {
  allow 10.0.0.0/8;
  deny all;
  auth_request /oauth2/auth;
  proxy_pass http://intranet;
}
CONF

  cat > "$tmp/hash_bad/app.py" <<'PY'
import hashlib
def set_password(password):
    return hashlib.sha256(password.encode()).hexdigest()
PY

  cat > "$tmp/hash_ok/app.py" <<'PY'
import bcrypt
def set_password(password):
    return bcrypt.hashpw(password.encode(), bcrypt.gensalt(rounds=12))
PY

  cat > "$tmp/admin_bad/auth.yaml" <<'YAML'
intranet_login:
  path: /login
  provider: ldap
YAML

  cat > "$tmp/admin_ok/auth.yaml" <<'YAML'
intranet_login:
  path: /login
  provider: ldap
  mfa: totp
YAML

  echo '# nothing here' > "$tmp/clean/README.md"
  echo '{"name":"demo","version":"1.0.0"}' > "$tmp/clean/package.json"

  expect() {
    local label="$1" file="$2" pattern="$3"
    if grep -q -E "$pattern" "$file"; then ok=$((ok + 1)); else fail=$((fail + 1)); printf 'FAIL: %s (want %s)\n' "$label" "$pattern"; fi
  }
  expect_not() {
    local label="$1" file="$2" pattern="$3"
    if grep -q -E "$pattern" "$file"; then fail=$((fail + 1)); printf 'FAIL: %s (unwanted %s)\n' "$label" "$pattern"; else ok=$((ok + 1)); fi
  }

  local o
  o="$(bash "$0" --dir "$tmp/otp_bad" 2>&1)"; echo "$o" > "$tmp/o1"
  expect "otp no rate limit" "$tmp/o1" '\[WARN\] otp_no_rate_limit'
  expect "otp no lockout" "$tmp/o1" '\[WARN\] otp_no_lockout'

  o="$(bash "$0" --dir "$tmp/otp_ok" 2>&1)"; echo "$o" > "$tmp/o2"
  expect "otp rate limit present" "$tmp/o2" '\[INFO\] otp_rate_limit_present'
  expect "otp lockout present" "$tmp/o2" '\[INFO\] otp_lockout_present'
  expect_not "otp ok no warn" "$tmp/o2" '\[WARN\]'

  o="$(bash "$0" --dir "$tmp/idor_bad" 2>&1)"; echo "$o" > "$tmp/o3"
  expect "idor object lookup" "$tmp/o3" '\[WARN\] idor_object_lookup'

  o="$(bash "$0" --dir "$tmp/idor_ok" 2>&1)"; echo "$o" > "$tmp/o4"
  expect "owner check present" "$tmp/o4" '\[INFO\] owner_check_present'
  expect_not "idor ok no warn" "$tmp/o4" '\[WARN\]'

  o="$(bash "$0" --dir "$tmp/geo_only" 2>&1)"; echo "$o" > "$tmp/o5"
  expect "geo only warn" "$tmp/o5" '\[WARN\] geo_only_access_control'

  o="$(bash "$0" --dir "$tmp/geo_ok" 2>&1)"; echo "$o" > "$tmp/o6"
  expect "geo with auth info" "$tmp/o6" '\[INFO\] geo_with_auth'
  expect_not "geo ok no warn" "$tmp/o6" '\[WARN\]'

  o="$(bash "$0" --dir "$tmp/hash_bad" 2>&1)"; echo "$o" > "$tmp/o7"
  expect "weak password hash" "$tmp/o7" '\[WARN\] weak_password_hash'

  o="$(bash "$0" --dir "$tmp/hash_ok" 2>&1)"; echo "$o" > "$tmp/o8"
  expect "password hash ok" "$tmp/o8" '\[INFO\] password_hash_ok'
  expect_not "hash ok no warn" "$tmp/o8" '\[WARN\]'

  o="$(bash "$0" --dir "$tmp/admin_bad" 2>&1)"; echo "$o" > "$tmp/o10"
  expect "intranet no mfa" "$tmp/o10" '\[WARN\] intranet_no_mfa'

  o="$(bash "$0" --dir "$tmp/admin_ok" 2>&1)"; echo "$o" > "$tmp/o11"
  expect "mfa present info" "$tmp/o11" '\[INFO\] mfa_present'
  expect_not "admin ok no warn" "$tmp/o11" '\[WARN\]'

  o="$(bash "$0" --dir "$tmp/clean" 2>&1)"; echo "$o" > "$tmp/o9"
  expect "clean scan.files" "$tmp/o9" '\[INFO\] scan\.files'
  expect_not "clean no warn" "$tmp/o9" '\[WARN\]'

  # exit codes
  bash "$0" --dir "$tmp/clean" >/dev/null 2>&1; [ $? -eq 0 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: clean exit 0"; }
  bash "$0" --dir "$tmp/otp_bad" >/dev/null 2>&1; [ $? -eq 1 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: warn exit 1"; }
  bash "$0" --dir "$tmp/idor_bad" >/dev/null 2>&1; [ $? -eq 1 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: idor warn exit 1"; }
  bash "$0" --dir /no/such/path >/dev/null 2>&1; [ $? -eq 2 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: missing path exit 2"; }
  bash "$0" --dir >/dev/null 2>&1; [ $? -eq 2 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: --dir no arg exit 2"; }
  bash "$0" --help >/dev/null 2>&1; [ $? -eq 0 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: help exit 0"; }
  bash "$0" --bogus >/dev/null 2>&1; [ $? -eq 2 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: unknown option exit 2"; }

  # json output
  o="$(bash "$0" --dir "$tmp/otp_bad" --json 2>&1)"; echo "$o" > "$tmp/j1"
  expect "json tool name" "$tmp/j1" '"tool":"check_auth_ratelimit_and_idor"'
  expect "json warnings 2" "$tmp/j1" '"warnings":2'
  if printf '%s' "$o" | python3 -c 'import sys,json; json.load(sys.stdin)' 2>/dev/null; then ok=$((ok + 1)); else fail=$((fail + 1)); echo "FAIL: json parse"; fi

  o="$(bash "$0" --dir "$tmp/clean" --json 2>&1)"; echo "$o" > "$tmp/j2"
  expect "json clean warnings 0" "$tmp/j2" '"warnings":0'

  TEST_PASS=$ok
  TEST_FAIL=$fail
  printf 'self-test: %d/%d passed\n' "$ok" "$((ok + fail))"
  [ "$fail" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ "$HAVE_DIR_ARG" -eq 0 ]; then
  DIRS=(".")
fi

for d in "${DIRS[@]}"; do
  if [ ! -e "$d" ]; then echo "path not found: $d" >&2; exit 2; fi
done

while IFS= read -r f; do
  [ -n "$f" ] || continue
  scan_file "$f"
done < <(collect_files)

record INFO scan.files "files scanned: ${SCANNED}"

if [ "$JSON" -eq 1 ]; then
  printf '{"tool":"check_auth_ratelimit_and_idor","version":"1.0","warnings":%d,"infos":%d,"scanned":%d,"findings":[%s]}\n' \
    "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf '\nsummary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
