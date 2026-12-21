#!/usr/bin/env bash
# check_noauth_endpoints.sh — non-login / admin lookup endpoint review (read-only)
#
# 93편 「국내 '비로그인 쪽문' 3건 — 현대차증권 19,225명 · SC제일은행 236명 · 호스팅케이알 API」 (NOAUTH)
# - 2026-12-21 하루에 공개된 3건 모두 "로그인·권한 확인 없이 응답하는 조회 창구"에서 시작했다.
#   · 현대차증권: 모바일 홈페이지 '비로그인 조회 서비스'에 단시간 반복 비정상 접속 → 19,225명·11개 항목
#   · SC제일은행: 로그인 없이 열린 관리자용 서비스 → 메인프레임 출금 계좌정보조회를 요청자 확인 없이 반환 → 236명
#   · 호스팅케이알: '계정 변경 조회 API' 무단 호출 → 이름·이메일·도메인명 수집(추정), 규모 미공개
# - 상세 취약점 유형·공격자 정체는 공개되지 않았으므로(미확인), 이 스크립트는 사건 재현이 아니라
#   비로그인 조회·관리자용 창구를 둔 웹·API에서 먼저 볼 "인증 경계" 흔적만 읽기 전용으로 검사한다:
#   (1) nginx auth_basic off / satisfy any / autoindex on
#   (2) admin·manage·internal·lookup·search·query·api location 블록에 auth_request·auth_basic·internal·deny 부재
#   (3) 같은 location 블록에 limit_req 부재 (호출량 제한 없음)
#   (4) lookup·admin·search·query 라우트에 인증 가드가 위아래 30줄 안에 없는 경우
#   (5) 민감 경로 라우트에 AllowAny·permitAll·@public·auth:false 같은 명시적 무인증 표시
#   (6) acct_no·account_no·user_no·member_id·seq 등 요청값을 그대로 조회 키로 쓰는 패턴 (BOLA/IDOR)
#   (7) 한 줄에 계좌번호·성명·생년월일·연락처 등 여러 개인/계좌 필드가 함께 반환되는 패턴
#   (8) SELECT * FROM account/member/user 계열, 개인정보 컬럼을 나열하는 SELECT, 디버그 모드
#   (9) --webroot 를 주면 웹 루트의 .git·.svn·.sql·.bak·.zip·.env 노출
# - 아무것도 수정하지 않으며, 어디에도 전송하지 않는다. 파일 내용은 120자까지만 출력한다.
#
# 사용법:
#   bash check_noauth_endpoints.sh --dir /etc/nginx --dir ./app ...   (기본값: .)
#   bash check_noauth_endpoints.sh --dir ./app --webroot /var/www --json
#   bash check_noauth_endpoints.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

DIR="."
WEBROOT=""
JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'
}

DIRS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --webroot) WEBROOT="${2:-}"; [ -n "$WEBROOT" ] || { echo "--webroot needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "${#DIRS[@]}" -eq 0 ]; then
  DIRS=("$DIR")
fi

# ------------------------------------------------------------------ globals
FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
TEST_PASS=0
TEST_FAIL=0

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
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"$(json_escape "$check")\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-32s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

emit_hits() {
  local text="$1" hit level rest check detail
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    level="${hit%%|*}"
    rest="${hit#*|}"
    check="${rest%%|*}"
    detail="${rest#*|}"
    record "$level" "$check" "$detail"
  done <<< "$text"
}

# ------------------------------------------------------------------ scanners
nginx_sensitive_locations() {
  local f="$1" rel="$2"
  awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    /^[[:space:]]*location[[:space:]]+/ {
      line=$0
      match(line, /location[[:space:]]+[^[:space:]]+/)
      p=substr(line, RSTART, RLENGTH)
      sub(/location[[:space:]]+/, "", p)
      inloc=1; loc=p; depth=0; pl=tolower(p)
      sensit=(pl ~ /(admin|manage|manager|internal|lookup|search|query|api|backoffice|console)/)
      if (pl ~ /(static|assets?|css|js|img|images|fonts?|health|login|signin|signup|join|favicon)/) sensit=0
      guarded=0; limited=0
    }
    inloc {
      ob=gsub(/\{/, "{"); cb=gsub(/\}/, "}")
      depth += ob - cb
      low=tolower($0)
      if (low ~ /(auth_request|auth_jwt|auth_basic[[:space:]]+[^o]|internal;|deny[[:space:]]+all|allow[[:space:]]+[0-9])/) guarded=1
      if (low ~ /limit_req/) limited=1
      if (index($0, "}") > 0 && depth <= 0) {
        if (sensit && !guarded) printf "WARN|auth.nginx_location_no_auth|%s: location %s has no auth_request/auth_basic/internal/deny\n", rel, loc
        if (sensit && !limited) printf "WARN|api.nginx_location_no_limit|%s: location %s has no limit_req\n", rel, loc
        inloc=0
      }
    }
  ' "$f" 2>/dev/null || true
}

route_guard_scan() {
  local f="$1" rel="$2"
  awk -v rel="$rel" '
    { lines[NR]=$0 }
    END {
      for (i=1; i<=NR; i++) {
        line=lines[i]
        if (line ~ /^[[:space:]]*(#|\/\/|\*)/) continue
        L=tolower(line)
        if (L ~ /(get|post|put|patch|delete|route|getmapping|postmapping|requestmapping|handler|http\.handle)/ && L ~ /(lookup|admin|manage|internal|search|query|backoffice)/ && L ~ /(["'\''][[:space:]]*\/|path[[:space:]]*=)/) {
          guarded=0; public=0
          for (j=i-5; j<=i+30 && j<=NR; j++) {
            if (j < 1) continue
            Lj=tolower(lines[j])
            if (Lj ~ /(require_auth|requireauth|require_login|login_required|isauthenticated|authenticated|@preauthorize|@secured|jwt_required|ensure_auth|verify_token|auth_required|passport\.authenticate|@loginrequired|@authguard|authguard|@roles|depends\(.*auth)/) guarded=1
            if (Lj ~ /(allowany|permitall|@public|public_route|skip_auth|no_auth|@anonymous|auth[[:space:]]*:[[:space:]]*false)/) public=1
          }
          if (public) printf "WARN|auth.public_marker_on_sensitive|%s:%d: %s\n", rel, i, substr(lines[i],1,120)
          if (!guarded) printf "WARN|auth.sensitive_route_no_guard|%s:%d: %s\n", rel, i, substr(lines[i],1,120)
        }
      }
    }
  ' "$f" 2>/dev/null || true
}

scan_file() {
  local f="$1" rel="$2" out

  # (1) nginx auth_basic off / satisfy any / autoindex on
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    tolower($0) ~ /auth_basic[[:space:]]+["'\'']?off/ { printf "WARN|auth.nginx_basic_off|%s:%d: %s\n", rel, NR, substr($0,1,120) }
    tolower($0) ~ /satisfy[[:space:]]+any/ { printf "WARN|auth.satisfy_any|%s:%d: %s\n", rel, NR, substr($0,1,120) }
    tolower($0) ~ /autoindex[[:space:]]+on/ { printf "WARN|web.autoindex_on|%s:%d: %s\n", rel, NR, substr($0,1,120) }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (2)+(3) sensitive location blocks without auth guard / without limit_req
  nginx_sensitive_locations "$f" "$rel"

  # (4)+(5) sensitive routes without guard / explicit public marker
  route_guard_scan "$f" "$rel"

  # (6) client-supplied identifier used directly as a lookup key (BOLA/IDOR)
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    { L=tolower($0) }
    L ~ /(request\.|req\.|request\.args|request\.query|\$_get|@requestparam|ctx\.query|params\[|request\.getparameter|query\.get)/ && L ~ /(acct_no|acctno|account_no|accountno|acct|account_id|user_no|userno|user_id|userid|member_id|memberid|member_no|memberno|mno|member_seq|seq|idx|domain|domain_name|domainname)/ {
      printf "WARN|api.idor_request_id|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (7) bulk account/personal fields returned together on one line
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    { L=tolower($0) }
    L !~ /select[[:space:]]/ && L ~ /(acct_no|acctno|account_no|accountno|계좌번호)/ && (L ~ /(name|성명|이름)/ || L ~ /(birth|birthday|dob|생년월일)/) && (L ~ /(phone|mobile|tel|휴대|연락처)/ || L ~ /(email|이메일)/ || L ~ /(addr|주소)/) {
      printf "WARN|api.bulk_account_fields|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (8) SELECT * FROM account/member table / PII columns listed / debug mode
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    { L=tolower($0) }
    L ~ /select[[:space:]]+\*[[:space:]]+from[[:space:]]+(account|accounts|acct|accts|member|members|user|users|customer|customers|domain|domains|client|clients)/ {
      printf "WARN|data.select_star_account|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
    L ~ /select[[:space:]]/ && L ~ /(birth|birthday|dob)/ && (L ~ /(phone|mobile|hp_no)/ || L ~ /email/) && (L ~ /(name|acct|account)/) {
      printf "WARN|data.select_person_columns|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
    L ~ /(debug[[:space:]]*=[[:space:]]*true|app_debug[[:space:]]*=[[:space:]]*true|debug[[:space:]]*=[[:space:]]*1)/ {
      printf "WARN|web.debug_enabled|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"
  return 0
}

scan_webroot() {
  local root="$1" x
  [ -n "$root" ] || return 0
  [ -d "$root" ] || return 0
  if [ -e "$root/.git" ] || [ -e "$root/.svn" ] || [ -e "$root/.hg" ]; then
    echo "WARN|web.dot_git_exposed|${root}: VCS metadata (.git/.svn/.hg) reachable under web root"
  fi
  while IFS= read -r x; do
    [ -n "$x" ] || continue
    echo "WARN|web.webroot_dump|exposed file under web root: ${x#"$root"/}"
  done <<< "$(find "$root" -maxdepth 3 -type f \( -name '*.sql' -o -name '*.bak' -o -name '*.zip' -o -name '*.tar.gz' -o -name '.env' -o -name '*.env' \) 2>/dev/null | head -20)"
}

scan_one_path() {
  local p="$1" f sz rel
  if [ -f "$p" ]; then
    sz="$(stat -c %s "$p" 2>/dev/null || echo 0)"
    if [ "$sz" -le 524288 ] && grep -Iq . "$p" 2>/dev/null; then
      scan_file "$p" "$(basename "$p")"
    fi
    return 0
  fi
  [ -d "$p" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sz="$(stat -c %s "$f" 2>/dev/null || echo 0)"
    [ "$sz" -le 524288 ] || continue
    grep -Iq . "$f" 2>/dev/null || continue
    rel="${f#"$p"/}"
    scan_file "$f" "$rel"
  done <<< "$(find "$p" -type f -not -path '*/.git/*' 2>/dev/null | sort)"
}

count_text_files() {
  local p f sz n=0
  for p in "${DIRS[@]}"; do
    if [ -f "$p" ]; then
      n=$((n + 1))
    elif [ -d "$p" ]; then
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        sz="$(stat -c %s "$f" 2>/dev/null || echo 0)"
        [ "$sz" -le 524288 ] || continue
        grep -Iq . "$f" 2>/dev/null || continue
        n=$((n + 1))
      done <<< "$(find "$p" -type f -not -path '*/.git/*' 2>/dev/null | sort)"
    fi
  done
  echo "$n"
}

scan_all() {
  local p
  for p in "${DIRS[@]}"; do
    scan_one_path "$p"
  done
  scan_webroot "$WEBROOT"
}

# ------------------------------------------------------------------ self-test
assert_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;;
    *) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: missing [%s]\n' "$name" "$needle" ;;
  esac
}

assert_not_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: unexpected [%s]\n' "$name" "$needle" ;;
    *) TEST_PASS=$((TEST_PASS + 1)) ;;
  esac
}

assert_eq() {
  local name="$1" got="$2" want="$3"
  if [ "$got" = "$want" ]; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1))
    printf 'FAIL %s: got [%s] want [%s]\n' "$name" "$got" "$want"
  fi
}

run_self_test() {
  local tmp out hits rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/nginx" "$tmp/app" "$tmp/clean" "$tmp/webroot/.git" "$tmp/webroot/assets"

  cat > "$tmp/nginx/site.conf" <<'CONF'
server {
  listen 443 ssl;
  location /admin/lookup {
    proxy_pass http://127.0.0.1:8080;
  }
  location /api/search/ {
    limit_req zone=lu burst=5 nodelay;
    proxy_pass http://127.0.0.1:8080;
  }
  location /admin/manage/ {
    auth_request /_auth;
    limit_req zone=lu burst=5 nodelay;
    proxy_pass http://127.0.0.1:8080;
  }
  location /static/ {
    autoindex on;
  }
  auth_basic off;
  satisfy any;
}
CONF

  cat > "$tmp/app/main.py" <<'PY'
@app.get("/api/lookup/{acct_no}")
def lookup(acct_no):
    return db.query("SELECT * FROM account WHERE acct_no = :no").fetchall()

@app.route("/admin/search")
@AllowAny
def admin_search():
    q = request.args.get("acct_no")
    return {"name": name, "acct_no": acct_no, "birth": birth, "phone": phone, "email": email}

q = "SELECT name, birth, phone, email FROM customer WHERE seq = :id"
print(f"{name},{acct_no},{birth},{phone}")
app.run(debug=True)
PY

  cat > "$tmp/app/guarded.py" <<'PY'
@app.get("/api/lookup/{acct_no}")
@login_required
def lookup(acct_no):
    return db.query("SELECT name FROM account WHERE acct_no = :no").fetchone()
PY

  echo "<html>ok</html>" > "$tmp/clean/index.html"
  echo "body{}" > "$tmp/webroot/assets/site.css"
  echo "SELECT 1;" > "$tmp/webroot/dump.sql"

  # --- direct function checks
  hits="$(nginx_sensitive_locations "$tmp/nginx/site.conf" "site.conf")"
  assert_contains "loc-admin-lookup-noauth" "$hits" "auth.nginx_location_no_auth"
  assert_contains "loc-admin-lookup-nolimit" "$hits" "api.nginx_location_no_limit"
  assert_not_contains "loc-admin-manage-guarded" "$hits" "location /admin/manage/"

  hits="$(route_guard_scan "$tmp/app/main.py" "main.py")"
  assert_contains "route-unguarded" "$hits" "auth.sensitive_route_no_guard"
  assert_contains "route-lookup" "$hits" "/api/lookup/{acct_no}"
  assert_contains "route-public" "$hits" "auth.public_marker_on_sensitive"

  hits="$(route_guard_scan "$tmp/app/guarded.py" "guarded.py")"
  assert_not_contains "route-guarded" "$hits" "auth.sensitive_route_no_guard"

  # --- end-to-end json run
  out="$(bash "$0" --dir "$tmp/nginx" --dir "$tmp/app" --webroot "$tmp/webroot" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-on-warn" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "auth_basic_off" "$out" "auth.nginx_basic_off"
  assert_contains "satisfy_any" "$out" "auth.satisfy_any"
  assert_contains "autoindex_on" "$out" "web.autoindex_on"
  assert_contains "loc_no_auth" "$out" "auth.nginx_location_no_auth"
  assert_contains "loc_no_limit" "$out" "api.nginx_location_no_limit"
  assert_contains "route_no_guard" "$out" "auth.sensitive_route_no_guard"
  assert_contains "public_marker" "$out" "auth.public_marker_on_sensitive"
  assert_not_contains "guarded-file-clean" "$out" "guarded.py"
  assert_contains "idor_request_id" "$out" "api.idor_request_id"
  assert_contains "bulk_fields" "$out" "api.bulk_account_fields"
  assert_contains "select_star" "$out" "data.select_star_account"
  assert_contains "select_person" "$out" "data.select_person_columns"
  assert_contains "debug_enabled" "$out" "web.debug_enabled"
  assert_contains "dot_git" "$out" "web.dot_git_exposed"
  assert_contains "webroot_dump" "$out" "web.webroot_dump"

  # --- clean run
  out="$(bash "$0" --dir "$tmp/clean" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-0-clean" "$rc" "0"
  assert_contains "json-ok-true" "$out" '"ok":true'
  assert_not_contains "clean-no-warn" "$out" '"level":"WARN"'

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ live checks
for p in "${DIRS[@]}"; do
  if [ ! -d "$p" ] && [ ! -f "$p" ]; then
    echo "not a directory or file: $p" >&2
    exit 2
  fi
done

HITS="$(scan_all)"
emit_hits "$HITS"
SCANNED="$(count_text_files)"
record INFO "scan.files" "$SCANNED text file(s) scanned under: ${DIRS[*]}"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
