#!/usr/bin/env bash
# check_ecommerce_saas_hygiene.sh  —  읽기 전용 점검 스크립트
#
# 65편(기아샵 90만 명 · NHN클라우드 연쇄 유출) 기준 점검.
# 아무것도 바꾸지 않습니다. 파일을 읽고 판정만 합니다.
#
# 점검 항목
#   1) NHN클라우드 공지에 적힌 IP 2개와 통신한 흔적 (네트워크 로그)
#   2) 위탁사·클라우드 운영 계정 목록: 공유 계정, 90일 이상 미사용 계정
#   3) 설정 파일에 평문으로 남은 자격증명·관리 API 엔드포인트
#
# 사용법
#   bash check_ecommerce_saas_hygiene.sh --self-test
#   bash check_ecommerce_saas_hygiene.sh --log access.log
#   bash check_ecommerce_saas_hygiene.sh --accounts accounts.csv
#   bash check_ecommerce_saas_hygiene.sh --config ./config
#   bash check_ecommerce_saas_hygiene.sh --log a.log --accounts a.csv --config ./config --csv
#
# 종료 코드: 0 = 발견 없음, 1 = 확인 필요 항목 있음, 2 = 사용법/입력 오류

set -u

IOC_IPS=("84.32.70.155" "66.165.226.43")
SINCE_HINT="2026-11-29"
STALE_DAYS=90
FINDINGS=0
OUT_CSV=0
LOG_FILE=""
ACC_FILE=""
CFG_PATH=""
SELF_TEST=0
TODAY_OVERRIDE=""

usage() {
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
}

say() { printf '%s\n' "$*"; }
finding() { FINDINGS=$((FINDINGS + 1)); say "  [확인] $*"; }
ok() { say "  [정상] $*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) SELF_TEST=1 ;;
    --csv) OUT_CSV=1 ;;
    --log) shift; LOG_FILE="${1:-}" ;;
    --log=*) LOG_FILE="${1#*=}" ;;
    --accounts) shift; ACC_FILE="${1:-}" ;;
    --accounts=*) ACC_FILE="${1#*=}" ;;
    --config) shift; CFG_PATH="${1:-}" ;;
    --config=*) CFG_PATH="${1#*=}" ;;
    --today) shift; TODAY_OVERRIDE="${1:-}" ;;
    --today=*) TODAY_OVERRIDE="${1#*=}" ;;
    -h|--help) usage ;;
    *) say "알 수 없는 인자: $1"; usage ;;
  esac
  shift
done

today_epoch() {
  if [ -n "$TODAY_OVERRIDE" ]; then
    date -u -d "$TODAY_OVERRIDE" +%s 2>/dev/null || echo 0
  else
    date -u +%s
  fi
}

# ---------------------------------------------------------------- 1) IoC IP
check_log() {
  local f="$1"
  say "[1] 통신 흔적 — $f"
  if [ ! -r "$f" ]; then
    say "  [오류] 파일을 읽을 수 없습니다: $f"
    return 2
  fi
  local ip hits=0 n
  for ip in "${IOC_IPS[@]}"; do
    n=$(grep -c -F "$ip" "$f" 2>/dev/null || true)
    n=${n:-0}
    if [ "$n" -gt 0 ]; then
      finding "$ip 가 $n 줄에서 발견됐습니다. 해당 시각·출발지·목적지를 전부 뽑아 두세요."
      hits=$((hits + n))
    else
      ok "$ip 없음"
    fi
  done
  if [ "$hits" -eq 0 ]; then
    say "  참고: 로그 보존 기간이 $SINCE_HINT 이후를 덮는지 먼저 확인하세요."
  fi
}

# ---------------------------------------------------------------- 2) accounts
# CSV: id,role,last_used,type  (헤더 1줄 허용, last_used 는 YYYY-MM-DD 또는 비움)
classify_account() {
  local id="$1" role="$2" last="$3" type="$4"
  local base lower
  lower=$(printf '%s' "$id" | tr '[:upper:]' '[:lower:]')
  base="$lower"
  case "$lower" in
    *admin*|*root*|*master*|*vendor*|*partner*|*agency*|*ops*) echo "SHARED_OR_VENDOR" ; return ;;
  esac
  case "$(printf '%s' "$role" | tr '[:upper:]' '[:lower:]')" in
    *vendor*|*partner*|*agency*|*contractor*|*outsourc*) echo "SHARED_OR_VENDOR" ; return ;;
  esac
  case "$(printf '%s' "$type" | tr '[:upper:]' '[:lower:]')" in
    service|shared|vendor|partner) echo "SHARED_OR_VENDOR" ; return ;;
  esac
  if [ -z "$last" ] || [ "$last" = "-" ] || [ "$last" = "null" ]; then
    echo "NO_RECORD" ; return
  fi
  local le te days
  le=$(date -u -d "$last" +%s 2>/dev/null) || { echo "BAD_DATE" ; return; }
  te=$(today_epoch)
  days=$(( (te - le) / 86400 ))
  if [ "$days" -gt "$STALE_DAYS" ]; then
    echo "STALE:$days"
  else
    echo "FRESH:$days"
  fi
}

check_accounts() {
  local f="$1"
  say "[2] 위탁·운영 계정 — $f"
  if [ ! -r "$f" ]; then
    say "  [오류] 파일을 읽을 수 없습니다: $f"
    return 2
  fi
  local line id role last type verdict n=0
  while IFS= read -r line; do
    case "$line" in
      ""|\#*) continue ;;
      id,*|ID,*|"id "*) continue ;;
    esac
    id=$(printf '%s' "$line" | cut -d, -f1)
    role=$(printf '%s' "$line" | cut -d, -f2)
    last=$(printf '%s' "$line" | cut -d, -f3)
    type=$(printf '%s' "$line" | cut -d, -f4)
    [ -z "$id" ] && continue
    verdict=$(classify_account "$id" "$role" "$last" "$type")
    n=$((n + 1))
    case "$verdict" in
      SHARED_OR_VENDOR) finding "$id — 공유·위탁 계정 이름/역할입니다. 개인 계정으로 쪼개고 사용 이력을 남기세요." ;;
      NO_RECORD) finding "$id — 마지막 사용일 기록이 없습니다." ;;
      BAD_DATE) finding "$id — 마지막 사용일 형식을 읽을 수 없습니다: $last" ;;
      STALE:*) finding "$id — $STALE_DAYS 일 넘게 미사용(${verdict#STALE:}일). 비활성화 대상인지 확인하세요." ;;
      FRESH:*) : ;;
      *) : ;;
    esac
  done < "$f"
  if [ "$n" -eq 0 ]; then
    say "  [오류] 계정 줄을 찾지 못했습니다. 형식: id,role,last_used,type"
    return 2
  fi
  say "  계정 $n 개 검사"
}

# ---------------------------------------------------------------- 3) config
CONFIG_PATTERNS=(
  "AKIA"
  "aws_secret_access_key"
  "PRIVATE KEY"
  "api_key"
  "apikey"
  "secret_key"
  "password="
  ":19825"
)
check_config() {
  local p="$1"
  say "[3] 설정 파일 자격증명·관리 API — $p"
  if [ ! -e "$p" ]; then
    say "  [오류] 경로가 없습니다: $p"
    return 2
  fi
  local files list
  if [ -d "$p" ]; then
    list=$(find "$p" -maxdepth 3 -type f \( -name '*.env' -o -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.conf' -o -name '*.ini' -o -name '*.properties' \) 2>/dev/null)
  else
    list="$p"
  fi
  if [ -z "$list" ]; then
    say "  [정상] 검사할 설정 파일이 없습니다."
    return 0
  fi
  files=$(printf '%s\n' "$list" | wc -l | tr -d ' ')
  local f pat hits
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    for pat in "${CONFIG_PATTERNS[@]}"; do
      hits=$(grep -c -F "$pat" "$f" 2>/dev/null || true)
      hits=${hits:-0}
      if [ "$hits" -gt 0 ]; then
        case "$pat" in
          ":19825") finding "$f — 로컬 데몬 포트 흔적($pat). 외부에서 닿는지 확인하세요." ;;
          *) finding "$f — '$pat' 문자열 $hits 줄. 시크릿 관리로 옮기고 로테이션 이력을 남기세요." ;;
        esac
      fi
    done
  done <<EOF
$list
EOF
  say "  파일 $files 개 검사"
}

# ---------------------------------------------------------------- self test
run_self_test() {
  local tmp pass=0 fail=0 got want
  tmp=$(mktemp -d 2>/dev/null) || { say "self-test: mktemp 실패"; return 1; }
  trap 'rm -rf "$tmp"' RETURN

  # 1) classify_account
  got=$(classify_account "db-admin" "dba" "2026-12-01" "human"); want="SHARED_OR_VENDOR"
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); say "  fail: admin id -> $got"; fi

  got=$(classify_account "svc_shopby" "app" "2026-12-01" "service"); want="SHARED_OR_VENDOR"
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); say "  fail: service type -> $got"; fi

  got=$(TODAY_OVERRIDE="2026-12-12" classify_account "kim.jh" "developer" "2026-12-10" "human")
  case "$got" in FRESH:*) pass=$((pass+1)) ;; *) fail=$((fail+1)); say "  fail: fresh -> $got" ;; esac

  TODAY_OVERRIDE="2026-12-12" got=$(TODAY_OVERRIDE="2026-12-12" classify_account "lee.old" "developer" "2026-08-01" "human")
  case "$got" in STALE:*) pass=$((pass+1)) ;; *) fail=$((fail+1)); say "  fail: stale -> $got" ;; esac

  got=$(classify_account "park" "developer" "" "human"); want="NO_RECORD"
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); say "  fail: no date -> $got"; fi

  got=$(classify_account "choi" "developer" "어제" "human"); want="BAD_DATE"
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else fail=$((fail+1)); say "  fail: bad date -> $got"; fi

  # 2) log check
  printf '10.0.0.1 - - [04/Dec/2026:19:16:01] "GET / HTTP/1.1" 200\n10.0.0.2 - - [05/Dec/2026:03:00:00] -> 84.32.70.155:443\n' > "$tmp/hit.log"
  printf '10.0.0.1 - - [05/Dec/2026:03:00:00] "GET / HTTP/1.1" 200\n' > "$tmp/clean.log"

  FINDINGS=0; check_log "$tmp/hit.log" >/dev/null; [ "$FINDINGS" -eq 1 ] && pass=$((pass+1)) || { fail=$((fail+1)); say "  fail: hit log findings=$FINDINGS"; }
  FINDINGS=0; check_log "$tmp/clean.log" >/dev/null; [ "$FINDINGS" -eq 0 ] && pass=$((pass+1)) || { fail=$((fail+1)); say "  fail: clean log findings=$FINDINGS"; }

  # 3) accounts file
  printf 'id,role,last_used,type\ndb-admin,dba,2026-12-01,human\nkim.jh,developer,2026-12-10,human\n' > "$tmp/acc.csv"
  FINDINGS=0; check_accounts "$tmp/acc.csv" >/dev/null; [ "$FINDINGS" -ge 1 ] && pass=$((pass+1)) || { fail=$((fail+1)); say "  fail: acc findings=$FINDINGS"; }

  # 4) config check
  mkdir -p "$tmp/cfg"
  printf 'AWS_ACCESS_KEY_ID=AKIAEXAMPLE\nDB_PASSWORD=hunter2\n' > "$tmp/cfg/app.env"
  printf 'port: 8080\n' > "$tmp/cfg/clean.yaml"
  FINDINGS=0; check_config "$tmp/cfg/app.env" >/dev/null; [ "$FINDINGS" -ge 1 ] && pass=$((pass+1)) || { fail=$((fail+1)); say "  fail: cfg findings=$FINDINGS"; }
  FINDINGS=0; check_config "$tmp/cfg/clean.yaml" >/dev/null; [ "$FINDINGS" -eq 0 ] && pass=$((pass+1)) || { fail=$((fail+1)); say "  fail: clean cfg findings=$FINDINGS"; }

  say "self-test: $pass 통과 / $fail 실패"
  [ "$fail" -eq 0 ] && return 0 || return 1
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

if [ -z "$LOG_FILE" ] && [ -z "$ACC_FILE" ] && [ -z "$CFG_PATH" ]; then
  say "점검할 대상을 하나 이상 지정하세요."
  usage
fi

say "읽기 전용 점검 — 아무것도 변경하지 않습니다."
say "기준 IP: ${IOC_IPS[*]} (NHN클라우드 공지 10363, 2026-12-06)"
say ""

rc=0
[ -n "$LOG_FILE" ] && { check_log "$LOG_FILE" || rc=2; say ""; }
[ -n "$ACC_FILE" ] && { check_accounts "$ACC_FILE" || rc=2; say ""; }
[ -n "$CFG_PATH" ] && { check_config "$CFG_PATH" || rc=2; say ""; }

[ "$OUT_CSV" -eq 1 ] && say "summary,findings=$FINDINGS"
if [ "$rc" -ne 0 ]; then
  say "입력 오류가 있어 나머지 점검 결과만 표시했습니다."
  exit 2
fi
if [ "$FINDINGS" -gt 0 ]; then
  say "확인 필요 $FINDINGS 건."
  exit 1
fi
say "발견 없음."
exit 0
