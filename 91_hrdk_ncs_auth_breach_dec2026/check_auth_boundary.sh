#!/usr/bin/env bash
# check_auth_boundary.sh — member PII web auth boundary review (read-only)
#
# 91편 「한국산업인력공단 NCS·직무능력은행 — 인증 절차를 거치지 않은 외부 접근으로 고객 80,839명 개인정보 유출」 (HRDK80K)
# - 2026-12-18 09:42 KST 외부 접근 정황 확인, 2026-12-20 유출 확인·80,839명 개별 통지.
# - 공단은 "정상적인 인증 절차를 거치지 않고 고객 개인정보에 접근을 시도한 정황"(안내문: "외부의 비정상적인 접속")으로
#   설명했고, 취약점의 구체적 유형·우회 기법·공격자 정체는 공개하지 않았다(미확인).
# - 그래서 이 스크립트는 사건 재현이 아니라, 회원(개인) 정보를 다루는 인터넷 웹·API에서 먼저 볼
#   "인증 경계" 흔적만 읽기 전용으로 검사한다:
#   (1) nginx auth_basic off / satisfy any / autoindex on
#   (2) 회원·마이페이지·계정 경로 location 블록에 auth_request·auth_basic·internal·deny 가 없는 경우
#   (3) 회원 경로 + 경로 파라미터 라우트에 인증 가드가 25줄 안에 없는 경우
#   (4) 요청값(user_no·member_id·mno·seq 등)을 그대로 조회 조건에 쓰는 객체 참조 의심 패턴
#   (5) 한 줄에 이름·생년월일·주소·연락처 등 개인정보 필드를 함께 반환하는 대량 필드 패턴
#   (6) SELECT * FROM member/user 계열, 개인정보 컬럼을 한 번에 나열하는 SELECT, 디버그 모드
#   (7) --webroot 를 주면 웹 루트의 .git·.svn·.sql·.bak·.zip·.env 노출
# - 아무것도 수정하지 않으며, 어디에도 전송하지 않는다. 파일 내용은 120자까지만 출력한다.
#
# 사용법:
#   bash check_auth_boundary.sh --dir /etc/nginx --dir ./app ...   (기본값: .)
#   bash check_auth_boundary.sh --dir ./app --webroot /var/www --json
#   bash check_auth_boundary.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

DIR="."
WEBROOT=""
JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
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
# scan_file ABSFILE RELNAME — print hits for one text file
scan_file() {
  local f="$1" rel="$2" out

  # (1) nginx auth_basic off / satisfy any / autoindex on
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    tolower($0) ~ /auth_basic[[:space:]]+["]?off/ { printf "WARN|auth.nginx_basic_off|%s:%d: %s\n", rel, NR, substr($0,1,120) }
    tolower($0) ~ /satisfy[[:space:]]+any/ { printf "WARN|auth.satisfy_any|%s:%d: %s\n", rel, NR, substr($0,1,120) }
    tolower($0) ~ /autoindex[[:space:]]+on/ { printf "WARN|web.autoindex_on|%s:%d: %s\n", rel, NR, substr($0,1,120) }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (2) member/mypage location without auth guard
  nginx_location_no_auth "$f" "$rel"

  # (3) member route with path parameter and no guard within 25 lines
  route_guard_scan "$f" "$rel"

  # (4) client-supplied identifier used directly as a lookup key
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    { L=tolower($0) }
    L ~ /(request\.|req\.|request\.args|request\.query|\$_get|\$request|@requestparam|ctx\.query|params\[)/ && L ~ /(user_no|userno|user_id|userid|member_id|memberid|member_no|memberno|mno|member_seq|seq|idx)/ {
      printf "WARN|auth.idor_request_id|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (5) bulk personal fields returned together on one line (skip SQL SELECT projections and comments)
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    { L=tolower($0) }
    L !~ /select[[:space:]]/ && (L ~ /(name|성명|이름)/ && (L ~ /(birth|birthday|dob|생년월일)/ || L ~ /(addr|주소)/) && (L ~ /(phone|mobile|tel|휴대|연락처)/ || L ~ /(email|이메일)/)) {
      printf "WARN|data.bulk_person_fields|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (6) SELECT * FROM member table / SELECT listing many PII columns / debug mode
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    { L=tolower($0) }
    L ~ /select[[:space:]]+\*[[:space:]]+from[[:space:]]+(member|members|user|users|account|accounts|customer|customers|employee|emp|staff)/ {
      printf "WARN|data.select_star_member|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
    L ~ /select[[:space:]]/ && L ~ /(birth|birthday|dob)/ && L ~ /(addr|address)/ && (L ~ /(phone|mobile)/ || L ~ /email/) {
      printf "WARN|data.select_person_columns|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
    L ~ /(debug[[:space:]]*=[[:space:]]*true|app_debug[[:space:]]*=[[:space:]]*true|debug[[:space:]]*=[[:space:]]*1)/ {
      printf "WARN|web.debug_enabled|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"
  return 0
}

nginx_location_no_auth() {
  local f="$1" rel="$2"
  awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*)/ { next }
    /^[[:space:]]*location[[:space:]]+[^[:space:]]+/ {
      line=$0
      match(line, /location[[:space:]]+[^[:space:]]+/)
      p=substr(line, RSTART, RLENGTH)
      sub(/location[[:space:]]+/, "", p)
      inloc=1; loc=p; depth=0
      pl=tolower(p)
      sensit=(pl ~ /(member|mypage|my_page|profile|account|user)/)
      if (pl ~ /(static|assets?|css|js|img|images|fonts?|health|login|signin|signup|join)/) sensit=0
      guarded=0
    }
    inloc {
      ob=gsub(/\{/, "{"); cb=gsub(/\}/, "}")
      depth += ob - cb
      if (tolower($0) ~ /(auth_request|auth_jwt|internal;|deny[[:space:]]+all|allow[[:space:]]+[0-9])/ || tolower($0) ~ /auth_basic[[:space:]]+[^o]/) guarded=1
      if (index($0, "}") > 0 && depth <= 0) {
        if (sensit && !guarded) printf "WARN|auth.nginx_location_no_auth|%s: location %s has no auth_request/auth_basic/internal/deny\n", rel, loc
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
        if (lines[i] ~ /^[[:space:]]*(#|\/\/|\*)/) continue
        L=tolower(lines[i])
        if (L ~ /(get|post|put|patch|delete|route|getmapping|postmapping|requestmapping)/ && L ~ /(member|mypage|my[-_]?page|profile|account|user)/ && L ~ /([{][a-z_]+[}]|:[a-z_]|<[a-z_]+>)/) {
          guarded=0
          for (j=i; j<=i+25 && j<=NR; j++) {
            if (tolower(lines[j]) ~ /(require_auth|requireauth|require_login|login_required|isauthenticated|authenticated|@preauthorize|@secured|jwt_required|ensure_auth|verify_token|auth_required|passport\.authenticate|@loginrequired|@authguard)/) { guarded=1; break }
          }
          if (!guarded) printf "WARN|auth.route_no_guard|%s:%d: %s\n", rel, i, substr(lines[i],1,120)
        }
      }
    }
  ' "$f" 2>/dev/null || true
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
  location /mypage/ {
    proxy_pass http://127.0.0.1:8080;
  }
  location /member/info/ {
    auth_request /_auth;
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
@app.get("/api/member/{user_no}")
def member_detail(user_no):
    return db.query("SELECT * FROM member WHERE user_no = :no").fetchone()

@app.route("/member/<seq>")
def get_member(seq):
    target = request.args.get("user_no")
    return target

q = "SELECT name, birth, addr, phone, email FROM member WHERE seq = :id"
print(f"{name},{birth},{addr},{phone},{email}")
app.run(debug=True)
PY

  cat > "$tmp/app/guarded.py" <<'PY'
@app.get("/member/{user_no}")
@login_required
def member_detail(user_no):
    return db.query("SELECT name FROM member WHERE user_no = :id").fetchone()
PY

  echo "<html>ok</html>" > "$tmp/clean/index.html"
  echo "body{}" > "$tmp/webroot/assets/site.css"
  echo "SELECT 1;" > "$tmp/webroot/dump.sql"

  # --- direct function checks
  hits="$(nginx_location_no_auth "$tmp/nginx/site.conf" "site.conf")"
  assert_contains "loc-mypage" "$hits" "location /mypage/"
  assert_not_contains "loc-member-guarded" "$hits" "location /member/info/"

  hits="$(route_guard_scan "$tmp/app/main.py" "main.py")"
  assert_contains "route-unguarded" "$hits" "auth.route_no_guard"
  assert_contains "route-member" "$hits" "/api/member/{user_no}"

  hits="$(route_guard_scan "$tmp/app/guarded.py" "guarded.py")"
  assert_not_contains "route-guarded" "$hits" "auth.route_no_guard"

  # --- end-to-end json run
  out="$(bash "$0" --dir "$tmp/nginx" --dir "$tmp/app" --webroot "$tmp/webroot" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-on-warn" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "auth_basic_off" "$out" "auth.nginx_basic_off"
  assert_contains "satisfy_any" "$out" "auth.satisfy_any"
  assert_contains "autoindex_on" "$out" "web.autoindex_on"
  assert_contains "loc_no_auth" "$out" "auth.nginx_location_no_auth"
  assert_contains "route_no_guard" "$out" "auth.route_no_guard"
  assert_not_contains "guarded-file-clean" "$out" "guarded.py"
  assert_contains "idor_request_id" "$out" "auth.idor_request_id"
  assert_contains "bulk_fields" "$out" "data.bulk_person_fields"
  assert_contains "select_star" "$out" "data.select_star_member"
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
