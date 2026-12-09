#!/usr/bin/env bash
# check_board_api_hygiene.sh
# 2026-12 KG모바일(문의 게시판 브루트 포스) · SOOP(제휴 관리 SQL 인젝션) · LG CNS(VDI 관리 서버)
# 사건에서 뽑은 읽기 전용 점검. 파일만 읽고, 네트워크 요청도 보내지 않는다.
#
#   1) 접근 로그: 한 IP가 같은 조회 경로를 대량 호출(열거)했는지
#   2) 접근 로그: 조회 경로의 4xx/5xx 비율이 비정상적으로 높은지
#   3) 접근 로그: 한 IP가 서로 다른 숫자 ID를 연속으로 조회했는지
#   4) 소스: SQL을 문자열 연결(+)/f-string으로 만드는지
#   5) 소스: 외부 연동 refresh 토큰 수명이 긴지
#   6) nginx: 조회 location에 limit_req가 없는지
#   7) nginx: limit_req_zone 선언이 없는지
#   8) 요약: 위 항목 중 발견 건수
#
# 사용법
#   ./check_board_api_hygiene.sh --log access.log
#   ./check_board_api_hygiene.sh --src ./app
#   ./check_board_api_hygiene.sh --nginx nginx.conf
#   ./check_board_api_hygiene.sh --self-test
#
# 입력 형식
#   --log   : common/combined 로그 한 줄에 요청 하나. IP, 상태코드, 요청 경로만 쓰면 된다.
#   --src   : 디렉터리(또는 파일). .py .js .ts .java .go .php .rb .sql 확장자만 본다.
#   --nginx : nginx 설정 파일(include된 파일은 직접 지정).

set -uo pipefail

LOOKUP_RE='(inquir|qna|board|lookup|search|order|member|user|partner|admin)'
SRC_EXT_RE='\.(py|js|ts|java|go|php|rb|sql|kt)$'
findings=0
declare -a ITEMS=()

add() { findings=$((findings + 1)); ITEMS+=("$1"); printf '  ! %s\n' "$1"; }
ok()  { printf '  - %s\n' "$1"; }
sec() { printf '\n[%s]\n' "$1"; }

usage() { sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

# ---------------------------------------------------------------- 1-3) log
check_log() {
  local f="$1"
  if [[ ! -r "$f" ]]; then ok "로그 파일을 읽을 수 없음: $f"; return; fi
  sec "접근 로그  $(basename "$f")"

  # 형식: IP ... "METHOD PATH HTTP" STATUS ...  (따옴표 안 요청만 사용)
  local top
  top=$(awk -v re="$LOOKUP_RE" '
    $0 ~ /"/ {
      ip=$1;
      line=$0;
      n=split(line,q,"\"");
      if (n < 2) next;
      split(q[2],r," ");
      path=r[2];
      if (path == "") next;
      if (tolower(path) !~ re) next;
      key=ip" "path;
      cnt[key]++;
    }
    END { for (k in cnt) if (cnt[k] >= 100) print cnt[k] " " k }
  ' "$f" | sort -rn | head -3)

  if [[ -n "$top" ]]; then
    while read -r c ip path; do
      [[ -z "${ip:-}" ]] && continue
      add "열거 의심: ${ip} 가 ${path} 를 ${c}회 호출 (조회 경로 단일 IP 100회 이상)"
    done <<< "$top"
  else
    ok "단일 IP가 조회 경로를 100회 이상 호출한 기록 없음"
  fi

  # 4xx/5xx 비율
  local errline
  errline=$(awk -v re="$LOOKUP_RE" '
    $0 ~ /"/ {
      ip=$1; line=$0; n=split(line,q,"\"");
      if (n < 3) next;
      split(q[2],r," "); path=r[2];
      if (path == "") next;
      sub(/\?.*/, "", path);
      if (tolower(path) !~ re) next;
      st=0;
      if (match(line, /" [0-9][0-9][0-9] /)) st=substr(line, RSTART+2, 3)+0;
      k=ip" "path;
      total[k]++;
      bad[k] += (st == 401 || st == 403 || st == 404 || st >= 500) ? 1 : 0;
    }
    END { for (k in total) if (total[k] >= 50 && bad[k]*100/total[k] >= 50)
            printf "%d %d %s\n", bad[k], total[k], k }
  ' "$f")
  if [[ -n "$errline" ]]; then
    read -r bad total <<< "$errline"
    add "조회 경로 오류 응답 과다: ${bad}/${total} (50% 이상) — 실패한 추측이 그대로 쌓였는지 확인"
  else
    ok "조회 경로의 오류 응답 비율 정상 범위"
  fi

  # 숫자 ID 연속 조회
  local idline
  idline=$(awk -v re="$LOOKUP_RE" '
    $0 ~ /"/ {
      ip=$1; line=$0; n=split(line,q,"\"");
      if (n < 2) next;
      split(q[2],r," "); path=r[2];
      if (path == "") next;
      if (tolower(path) !~ re) next;
      if (match(path, /[?&\/][a-zA-Z_]*[Ii][Dd]?=[0-9]+/)) {
        v=path; sub(/.*=/, "", v); seen[ip" "v]=1;
      } else if (match(path, /\/[0-9]{1,9}$/)) {
        v=path; sub(/.*\//, "", v); seen[ip" "v]=1;
      }
    }
    END { for (k in seen) { split(k,a," "); c[a[1]]++ }
          for (ip in c) if (c[ip] >= 50) print c[ip] " " ip }
  ' "$f" | sort -rn | head -3)
  if [[ -n "$idline" ]]; then
    while read -r c ip; do
      [[ -z "${ip:-}" ]] && continue
      add "ID 열거 의심: ${ip} 가 서로 다른 숫자 ID ${c}개를 조회 (50개 이상)"
    done <<< "$idline"
  else
    ok "한 IP가 서로 다른 숫자 ID를 50개 이상 조회한 기록 없음"
  fi
}

# ---------------------------------------------------------------- 4-5) source
check_src() {
  local target="$1"
  if [[ ! -e "$target" ]]; then ok "경로 없음: $target"; return; fi
  sec "소스  $target"

  local files
  if [[ -d "$target" ]]; then
    files=$(find "$target" -type f -regextype posix-extended -regex ".*${SRC_EXT_RE}" 2>/dev/null | head -2000)
  else
    files="$target"
  fi
  if [[ -z "$files" ]]; then ok "검사할 소스 파일 없음"; return; fi

  # SQL 문자열 연결
  local concat
  concat=$(grep -nE "(execute|executemany|query|raw)\s*\(\s*[\"'][^\"']*(select|insert|update|delete)[^\"']*[\"']?\s*\+|\"[^\"]*(SELECT|INSERT|UPDATE|DELETE)[^\"]*\"\s*\+|\bformat\s*\(\s*[\"'][^\"']*(SELECT|WHERE)" \
           $files 2>/dev/null | grep -viE "^\s*#|--" | head -6)
  if [[ -n "$concat" ]]; then
    add "SQL 문자열 연결 의심 $(printf '%s\n' "$concat" | wc -l)곳 — 파라미터 바인딩으로 교체"
    printf '%s\n' "$concat" | sed 's/^/      /'
  else
    ok "쿼리 문자열을 +/format 으로 붙이는 패턴 없음"
  fi

  # f-string / 템플릿 리터럴 SQL
  local fstr
  fstr=$(grep -nE "f[\"'][^\"']*(SELECT|INSERT|UPDATE|DELETE)[^\"']*\{|\`[^\`]*(SELECT|INSERT|UPDATE|DELETE)[^\`]*\\\$\{" \
         $files 2>/dev/null | head -6)
  if [[ -n "$fstr" ]]; then
    add "f-string/템플릿 리터럴 SQL 의심 $(printf '%s\n' "$fstr" | wc -l)곳 — 값이 쿼리에 직접 들어감"
    printf '%s\n' "$fstr" | sed 's/^/      /'
  else
    ok "f-string·템플릿 리터럴로 만든 SQL 없음"
  fi

  # refresh 토큰 수명
  local ttl days
  ttl=$(grep -nEi "(refresh[_ -]?token|refreshToken)[^\n]{0,60}(ttl|expir|lifetime|maxAge|expiresIn)[^\n]{0,30}([0-9]+[dDhH]|[0-9]{4,})" \
        $files 2>/dev/null | head -4)
  if [[ -n "$ttl" ]]; then
    days=$(printf '%s\n' "$ttl" | sed 's/^[^:]*:[0-9]*://' | grep -oiE "[0-9]+d" | head -1 | tr -d 'dD')
    if [[ -n "${days:-}" && "$days" -ge 7 ]]; then
      add "refresh 토큰 수명 ${days}일 — 즉시 폐기(revoke) 경로와 노출 창을 함께 검토"
    else
      add "refresh 토큰 수명 설정 발견 — 즉시 폐기(revoke) 경로와 함께 검토"
    fi
    printf '%s\n' "$ttl" | sed 's/^/      /'
  else
    ok "refresh 토큰 수명 설정을 찾지 못함(코드 밖 설정·시크릿 매니저 확인)"
  fi
}

# ---------------------------------------------------------------- 6-7) nginx
check_nginx() {
  local f="$1"
  if [[ ! -r "$f" ]]; then ok "설정 파일을 읽을 수 없음: $f"; return; fi
  sec "nginx  $(basename "$f")"

  if grep -qE "limit_req_zone" "$f"; then
    ok "limit_req_zone 선언 있음"
  else
    add "limit_req_zone 선언 없음 — 조회 경로에 호출 제한을 걸 수 없는 상태"
  fi

  local locs
  locs=$(grep -nE "location[[:space:]]+[~^]*[[:space:]]*[^ {]*($LOOKUP_RE)" "$f" | head -10)
  if [[ -z "$locs" ]]; then
    ok "조회로 보이는 location 블록 없음(경로 이름이 다르면 직접 확인)"
  else
    local no_limit
    no_limit=$(awk -v re="$LOOKUP_RE" '
      /location[[:space:]]/ { inblk=1; depth=0; has=0; name=$0; next }
      inblk { if ($0 ~ /limit_req/) has=1;
              if ($0 ~ /\{/) depth++;
              if ($0 ~ /\}/) { depth--; if (depth <= 0) { if (!has && name ~ re) print name; inblk=0 } } }
    ' "$f" | head -5)
    if [[ -n "$no_limit" ]]; then
      while read -r l; do
        add "조회 location 에 limit_req 없음: $(echo "$l" | tr -s ' ')"
      done <<< "$no_limit"
    else
      ok "조회 location 블록에 limit_req 적용됨"
    fi
  fi
}

# ---------------------------------------------------------------- self-test
self_test() {
  local d; d=$(mktemp -d)
  trap 'rm -rf "$d"' RETURN

  # 로그 픽스처: 150회 동일 경로(IP 1.1.1.1), 4xx 과다, 숫자 ID 60개(IP 2.2.2.2)
  local i
  for i in $(seq 1 120); do
    echo "1.1.1.1 - - [09/Dec/2026:10:00:00 +0900] \"POST /qna/lookup HTTP/1.1\" 200 1200"
  done > "$d/access.log"
  for i in $(seq 1 40); do
    echo "3.3.3.3 - - [09/Dec/2026:10:01:00 +0900] \"GET /board/inquiry?name=kim HTTP/1.1\" 404 0"
  done >> "$d/access.log"
  for i in $(seq 1 25); do
    echo "3.3.3.3 - - [09/Dec/2026:10:01:30 +0900] \"GET /board/inquiry?name=lee HTTP/1.1\" 200 500"
  done >> "$d/access.log"
  for i in $(seq 1 60); do
    echo "2.2.2.2 - - [09/Dec/2026:10:02:00 +0900] \"GET /qna/lookup?id=${i} HTTP/1.1\" 200 900"
  done >> "$d/access.log"

  # 소스 픽스처
  mkdir -p "$d/app"
  cat > "$d/app/db.py" <<'PY'
cur.execute("SELECT * FROM q WHERE uid='" + uid + "'")
PY
  cat > "$d/app/repo.js" <<'JS'
const q = `SELECT * FROM orders WHERE id=${orderId}`;
JS
  cat > "$d/app/auth.py" <<'PY'
REFRESH_TOKEN_TTL = "30d"
PY

  # nginx 픽스처: limit_req_zone 없음 + 조회 location 에 limit_req 없음
  cat > "$d/nginx.conf" <<'NG'
server {
    listen 80;
    location /qna/ {
        proxy_pass http://app;
    }
}
NG

  printf '자체 점검 픽스처: %s\n' "$d"
  check_log "$d/access.log"
  check_src "$d/app"
  check_nginx "$d/nginx.conf"

  printf '\n발견 %d건\n' "$findings"
  if [[ "$findings" -eq 8 ]]; then
    printf 'SELF-TEST PASS 8/8\n'; exit 0
  fi
  printf 'SELF-TEST FAIL: expected 8 findings, got %d\n' "$findings"; exit 1
}

# ---------------------------------------------------------------- main
if [[ $# -eq 0 ]]; then usage; fi
while [[ $# -gt 0 ]]; do
  case "$1" in
    --log) shift; check_log "${1:-}";;
    --src) shift; check_src "${1:-}";;
    --nginx) shift; check_nginx "${1:-}";;
    --self-test) self_test;;
    -h|--help) usage;;
    *) echo "알 수 없는 인자: $1" >&2; usage;;
  esac
  shift || true
done

if [[ $(printf '%s\n' "${ITEMS[@]:-}" | grep -c .) -gt 0 ]]; then
  printf '\n요약: %d건 — 위 항목은 모두 읽기 전용 확인이며 아무것도 변경하지 않았다.\n' "$findings"
  printf '조치 우선순위: 1) 조회 API 시도 제한 2) 쿼리 파라미터 바인딩 3) 토큰 폐기 경로·VDI 권한 분리\n'
else
  printf '\n요약: 자동 점검에서 걸린 항목 없음. 로그 보존 기간과 경로 이름은 직접 확인할 것.\n'
fi
