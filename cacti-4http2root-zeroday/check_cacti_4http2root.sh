#!/usr/bin/env bash
# check_cacti_4http2root.sh — Cacti 4HTTP2ROOT / 4HTTP2SHELL 제로데이 점검 (읽기 전용)
#
# 배경:
#   `auth_profile.php?action=update_data` 는 사용자 설정 값을 검증 없이 저장합니다. 게스트가
#   `preview_graphs_per_page` 에 SQL 문자열을 넣으면, 그 값이 graph_view.php 의 LIMIT 절에 그대로
#   붙어(요청 필터는 요청값에만 적용) 다중 구문이 실행되고, `poller_item.arg1` 이 셸 명령으로 바뀐 뒤
#   `graph_realtime.php` 가 그 명령을 popen() 으로 실행합니다.
#     영향: Cacti Core <= 1.2.31 (게스트 활성 시 비인증 / 게스트 비활성이어도 기본 Normal User)
#     상태: CVE 미부여 · CISA KEV 미등재 · 1.2.32 미출시 (1.2.31 브랜치 패치 커밋 8910e2a)
#     근거: GHSA-5x85-g4vc-gq53 (2026-11-29), watchTowr 4HTTP2ROOT FAQ, BleepingComputer 2026-11-27/28
#
# 이 스크립트가 하는 일 (모두 읽기 전용):
#   1. 설치된 Cacti 버전 판별 (include/cacti_version)
#   2. guest 계정 활성 여부 (user_auth)
#   3. 수치 설정(settings_user)에 문자열이 저장된 흔적
#   4. poller_item.arg1 에 셸 메타문자가 섞인 흔적
#   5. 웹 접근 로그의 4단계 연쇄(update_data → preview → realtime)
#   6. PHP 로그의 non-numeric 경고
#   쓰기·재시작·패키지 변경은 하지 않습니다.
#
# 사용법:
#   bash check_cacti_4http2root.sh
#   bash check_cacti_4http2root.sh --csv
#   bash check_cacti_4http2root.sh --strict          # 흔적이 있으면 종료코드 1
#   bash check_cacti_4http2root.sh --web /var/www/html/cacti --db cacti --root /mnt/root
#
# 종료코드: 0 흔적 없음 · 1 --strict 조건 충족(흔적 있음) · 2 인자·환경 오류

set -uo pipefail

CSV=0
STRICT=0
ROOT="/"
WEB=""
DB="cacti"

usage() {
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
    --csv) CSV=1; shift ;;
    --strict) STRICT=1; shift ;;
    --root) ROOT="${2:-/}"; shift 2 ;;
    --web) WEB="${2:-}"; shift 2 ;;
    --db) DB="${2:-cacti}"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

FINDINGS=0
SKIPS=0
ROWS=""

row() { # id result detail
  local id="$1" result="$2" detail="$3"
  [ "$result" = "HIT" ] && FINDINGS=$((FINDINGS + 1))
  [ "$result" = "SKIP" ] && SKIPS=$((SKIPS + 1))
  ROWS="${ROWS}${id}|${result}|${detail}
"
}

say() { [ "$CSV" -eq 1 ] || printf '%s\n' "$*"; }

# ---------------------------------------------------------------- 1. 버전
WEB_CANDIDATES=()
[ -n "$WEB" ] && WEB_CANDIDATES+=("$WEB")
WEB_CANDIDATES+=("${ROOT%/}/var/www/html/cacti" "${ROOT%/}/usr/share/cacti" "${ROOT%/}/var/www/cacti")
VER=""
VERFILE=""
for d in "${WEB_CANDIDATES[@]}"; do
  if [ -f "$d/include/cacti_version" ]; then
    VERFILE="$d/include/cacti_version"
    VER="$(tr -d ' \t\r\n' < "$VERFILE" | head -1)"
    break
  fi
done

if [ -z "$VER" ]; then
  row version SKIP "Cacti 설치 경로를 찾지 못했습니다 (--web 로 include/cacti_version 위치 지정)"
  VER_HIT=0
else
  case "$VER" in
    0.*|1.0.*|1.1.*|1.2.0|1.2.1|1.2.2|1.2.3|1.2.4|1.2.5|1.2.6|1.2.7|1.2.8|1.2.9|1.2.1[0-9]|1.2.2[0-9]|1.2.30|1.2.31)
      row version HIT "$VER ($VERFILE) — 영향 범위(<= 1.2.31)" ;;
    1.2.32*|1.3.*)
      row version OK "$VER ($VERFILE) — 영향 범위 밖" ;;
    *)
      row version UNKNOWN "$VER ($VERFILE) — 영향 범위는 1.2.31 이하" ;;
  esac
  case "$VER" in
    0.*|1.0.*|1.1.*|1.2.0|1.2.1|1.2.2|1.2.3|1.2.4|1.2.5|1.2.6|1.2.7|1.2.8|1.2.9|1.2.1[0-9]|1.2.2[0-9]|1.2.30|1.2.31) VER_HIT=1 ;;
    *) VER_HIT=0 ;;
  esac
fi

# ---------------------------------------------------------------- DB
MYSQL_ARGS=()
[ "$ROOT" != "/" ] && [ -S "${ROOT%/}/var/lib/mysql/mysql.sock" ] && MYSQL_ARGS+=("--socket=${ROOT%/}/var/lib/mysql/mysql.sock")

db_query() { # sql
  command -v mysql >/dev/null 2>&1 || return 127
  mysql -N -B "${MYSQL_ARGS[@]}" "$DB" -e "$1" 2>/dev/null
}

if ! command -v mysql >/dev/null 2>&1; then
  row guest SKIP "mysql 클라이언트가 없습니다 — 아래 수동 쿼리로 확인하세요"
  row settings SKIP "mysql 클라이언트가 없습니다"
  row poller SKIP "mysql 클라이언트가 없습니다"
else
  GUEST="$(db_query "SELECT enabled FROM user_auth WHERE username='guest' LIMIT 1;")"
  if [ -z "$GUEST" ]; then
    row guest SKIP "user_auth 를 읽지 못했습니다 (권한·DB 이름 확인: --db)"
  elif [ "$GUEST" = "1" ]; then
    row guest HIT "guest 계정이 활성 상태 — 이 체인이 비인증으로 동작합니다"
  else
    row guest OK "guest 계정 비활성"
  fi

  SETTINGS="$(db_query "SELECT user_id, name, LEFT(value,60) FROM settings_user WHERE name IN ('preview_graphs_per_page','treeview_graphs_per_page','realtime_interval','min_tree_width','max_tree_width','page_refresh') AND value NOT REGEXP '^[0-9]+$' LIMIT 20;")"
  if [ -z "$SETTINGS" ]; then
    row settings OK "수치 설정에 문자열이 없습니다"
  else
    row settings HIT "수치 설정에 문자열이 저장됨: $(printf '%s' "$SETTINGS" | tr '\n' ' ' | cut -c1-160)"
  fi

  POLLER="$(db_query "SELECT local_data_id, LEFT(arg1,60) FROM poller_item WHERE arg1 REGEXP '[;&|\$]|/bin/|bash|curl|wget|nc ' LIMIT 20;")"
  if [ -z "$POLLER" ]; then
    row poller OK "poller_item.arg1 에 셸 메타문자가 없습니다"
  else
    row poller HIT "poller_item.arg1 변조 의심: $(printf '%s' "$POLLER" | tr '\n' ' ' | cut -c1-160)"
  fi
fi

# ---------------------------------------------------------------- 로그
ACCESS_LOGS=()
for p in "${ROOT%/}/var/log/httpd/"*access* "${ROOT%/}/var/log/nginx/"*access* "${ROOT%/}/var/log/apache2/"*access*; do
  [ -f "$p" ] && ACCESS_LOGS+=("$p")
done

if [ ${#ACCESS_LOGS[@]} -eq 0 ]; then
  row accesslog SKIP "웹 접근 로그를 찾지 못했습니다"
else
  CHAIN="$(grep -hE "auth_profile\.php.*update_data|graph_realtime\.php\?action=init" "${ACCESS_LOGS[@]}" 2>/dev/null | tail -n 20)"
  if [ -z "$CHAIN" ]; then
    row accesslog OK "4단계 연쇄 흔적 없음 (${#ACCESS_LOGS[@]} 개 로그)"
  else
    row accesslog HIT "update_data·realtime 요청 흔적 $(printf '%s\n' "$CHAIN" | wc -l | tr -d ' ')줄"
  fi
fi

PHP_LOGS=()
for p in "${ROOT%/}/var/log/php"* "${ROOT%/}/var/log/httpd/"*error* "${ROOT%/}/var/log/apache2/"*error* "${ROOT%/}/var/log/nginx/"*error*; do
  [ -f "$p" ] && PHP_LOGS+=("$p")
done

if [ ${#PHP_LOGS[@]} -eq 0 ]; then
  row phplog SKIP "PHP/웹 오류 로그를 찾지 못했습니다"
else
  NN="$(grep -hi "non-numeric" "${PHP_LOGS[@]}" 2>/dev/null | tail -n 10)"
  if [ -z "$NN" ]; then
    row phplog OK "non-numeric 경고 없음"
  else
    row phplog HIT "non-numeric 경고 $(printf '%s\n' "$NN" | wc -l | tr -d ' ')줄 — 요청은 200으로 끝납니다"
  fi
fi

# ---------------------------------------------------------------- 출력
if [ "$CSV" -eq 1 ]; then
  printf 'check,result,detail\n'
  printf '%s' "$ROWS" | while IFS='|' read -r id res det; do
    [ -n "$id" ] && printf '%s,%s,"%s"\n' "$id" "$res" "$det"
  done
else
  say "Cacti 4HTTP2ROOT / 4HTTP2SHELL 점검 (읽기 전용)"
  say "----------------------------------------------------------------"
  printf '%s' "$ROWS" | while IFS='|' read -r id res det; do
    [ -z "$id" ] && continue
    printf '  %-10s %-8s %s\n' "$id" "$res" "$det"
  done
  say "----------------------------------------------------------------"
fi

if [ "$CSV" -eq 0 ]; then
  say ""
  if [ "$FINDINGS" -eq 0 ] && [ "$SKIPS" -gt 0 ]; then
    say "판정: 흔적은 보이지 않았지만 확인하지 못한 항목이 ${SKIPS}개 있습니다."
    say "      mysql 클라이언트·로그 경로를 --db·--root 로 지정해 다시 돌리세요. 흔적은 성공한 뒤에만 남습니다."
  elif [ "$FINDINGS" -eq 0 ]; then
    say "판정: 이 호스트에서 이 체인의 흔적은 보이지 않습니다."
    say "      그래도 guest 계정과 웹 노출면은 오늘 확인하세요 — 흔적은 성공한 뒤에만 남습니다."
  else
    say "판정: 확인이 필요한 항목이 ${FINDINGS}개 있습니다."
    say "  1) Guest User -> No User (Console > Configuration > Settings > Authentication)"
    say "  2) 웹 UI를 관제망·VPN 으로 제한 (cacti.conf 의 Require all granted 제거)"
    say "  3) 1.2.31 이면 유지보수 패치 적용:"
    say "     curl -fsSLO https://github.com/Cacti/cacti/commit/8910e2aa42bf30d313bdce91c562cb377f3442eb.patch"
    say "     patch -p1 < 8910e2aa42bf30d313bdce91c562cb377f3442eb.patch"
    say "  4) poller_item 원복 · 서버 격리 · SNMP v2c/v3 문자열·장비 SSH 키·config.php DB 비밀번호 교체"
  fi
  say ""
  say "참고: GHSA-5x85-g4vc-gq53 · watchTowr 4HTTP2ROOT FAQ (2026-11-29 갱신) · BleepingComputer 2026-11-27/28"
fi

if [ "$STRICT" -eq 1 ] && [ "$FINDINGS" -gt 0 ]; then
  exit 1
fi
exit 0
