#!/usr/bin/env bash
# check_popup_maker_wp.sh — Popup Maker 알림 피드 공급망 공격(2026-12-13) 읽기 전용 점검
#
# Wordfence PSA(2026-12-13)와 BleepingComputer(2026-12-14)가 정리한 내용을 기준으로,
# 이 서버의 WordPress 설치가 영향 버전인지, 그리고 침해 흔적(IoC)이 남아 있는지 봅니다.
#
# 핵심: 점검 자체가 플러그인을 로드하면 안 됩니다. 악성 알림 피드 요청은 플러그인이
#       wp-admin 안에서 로드될 때 나가므로, 모든 wp-cli 호출에 --skip-plugins
#       --skip-themes 를 붙입니다. 이 스크립트는 아무것도 쓰지 않고 아무것도 바꾸지
#       않습니다(읽기 전용). 격리·삭제·업데이트는 하지 않습니다.
#
# 사용법
#   bash check_popup_maker_wp.sh                     # 현재 디렉터리에서 WordPress 루트 탐색
#   bash check_popup_maker_wp.sh --path /var/www/html
#   bash check_popup_maker_wp.sh --path /var/www/html --json
#   bash check_popup_maker_wp.sh --self-test         # 판정 규칙 자체 점검 (임시 폴더만 사용)
#
# 종료 코드: 0 = HIGH 없음, 1 = HIGH 있음, 2 = 사용법/환경 오류
#
# 참고
#   https://www.wordfence.com/blog/2026/12/popup-maker-supply-chain-compromise/
#   https://www.bleepingcomputer.com/news/security/hackers-poison-popup-maker-plugin-feed-to-backdoor-wordpress-websites/

set -uo pipefail

WP_PATH=""
AS_JSON=0
SELF_TEST=0
AFFECTED_MIN="1.17.1"
AFFECTED_MAX="1.24.0"
FIXED="1.25.0"

while [ $# -gt 0 ]; do
  case "$1" in
    --path) WP_PATH="${2:-}"; shift 2 ;;
    --path=*) WP_PATH="${1#*=}"; shift ;;
    --json) AS_JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

HIGH=0; MED=0; INFO=0; OUT=""

emit() {
  local level="$1" code="$2" detail="$3"
  case "$level" in
    HIGH) HIGH=$((HIGH+1)) ;;
    MED)  MED=$((MED+1)) ;;
    INFO) INFO=$((INFO+1)) ;;
  esac
  OUT="${OUT}${level}|${code}|${detail}"$'\n'
  if [ "$AS_JSON" -eq 0 ]; then
    printf '%-6s %-20s %s\n' "[$level]" "$code" "$detail"
  fi
}

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

# ─── 판정 규칙 (self-test 대상) ──────────────────────────────────────────────

# 플러그인 헤더에서 Version 값만 뽑는다. 입력: 파일 경로
plugin_version() {
  local f="$1"
  [ -r "$f" ] || return 1
  sed -n 's/^[[:space:]]*[Vv]ersion:[[:space:]]*\([0-9][0-9A-Za-z._-]*\).*/\1/p' "$f" | head -n 1
}

# 버전 비교: a < b 이면 0
ver_lt() {
  [ "$1" = "$2" ] && return 1
  [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1)" = "$1" ]
}

# 영향 판정: "AFFECTED" | "PRE_FILTER" | "FIXED" | "UNKNOWN"
#   AFFECTED  1.17.1 이상 1.25.0 미만 (이 캠페인의 악성 script가 그대로 통과)
#   PRE_FILTER 1.17.1 미만 (피드는 받지만 이 캠페인 script는 걸러짐, 구버전이라 교체 권고)
#   FIXED      1.25.0 이상 (원격 커뮤니티 알림 요청 제거)
version_state() {
  local v="$1"
  [ -n "$v" ] || { echo "UNKNOWN"; return; }
  if ver_lt "$v" "$AFFECTED_MIN"; then echo "PRE_FILTER"; return; fi
  if ver_lt "$v" "$FIXED"; then echo "AFFECTED"; return; fi
  echo "FIXED"
}

# 업로드 폴더의 PHP 프로브 이름: fz + 영숫자 6자 + .php
is_probe_name() {
  case "$1" in
    fz??????.php) return 0 ;;
    *) return 1 ;;
  esac
}

# 백도어 플러그인이 심는 파일 이름: xjox-*.php
is_xjox_name() {
  case "$1" in
    xjox-*.php) return 0 ;;
    *) return 1 ;;
  esac
}

# 알림 캐시 트랜지언트 본문에 캠페인 마커가 있는지
notice_marked() {
  local body="$1"
  case "$body" in
    *491648*|*FZ_N10*|*pum-cache-repair-js*|*wpopupmakerr*) return 0 ;;
    *) return 1 ;;
  esac
}

# ─── 탐색 ──────────────────────────────────────────────────────────────────

find_wp_root() {
  local d="${1:-$PWD}"
  local i=0
  while [ "$i" -lt 6 ]; do
    if [ -f "$d/wp-config.php" ] || [ -d "$d/wp-content" ]; then
      printf '%s' "$d"
      return 0
    fi
    d="$(dirname "$d")"
    i=$((i+1))
  done
  return 1
}

wp_cli_ok() {
  command -v wp >/dev/null 2>&1 || return 1
  [ -n "${WPCLI_ROOT:-}" ] || return 1
  return 0
}

# wp-cli 호출: 플러그인·테마를 절대 로드하지 않는다
wpq() {
  wp --skip-plugins --skip-themes --path="$WPCLI_ROOT" --allow-root "$@" 2>/dev/null
}

scan_tree() {
  local root="$1"
  local pdir="$root/wp-content/plugins"
  local udir="$root/wp-content/uploads"

  # 1) Popup Maker 버전
  local main="" cand
  for cand in "$pdir/popup-maker/popup-maker.php" "$pdir/popup-maker/plugin.php"; do
    [ -r "$cand" ] && { main="$cand"; break; }
  done
  if [ -n "$main" ]; then
    local ver; ver="$(plugin_version "$main")"
    case "$(version_state "$ver")" in
      AFFECTED)   emit HIGH PM_AFFECTED "Popup Maker Core ${ver:-unknown} — 영향 범위(${AFFECTED_MIN} ~ ${AFFECTED_MAX}). wp-admin 을 열지 말고 호스팅 패널이나 wp-cli 로 ${FIXED} 업데이트" ;;
      PRE_FILTER) emit MED  PM_PRE_FILTER "Popup Maker Core ${ver} — 이 캠페인 script 는 필터에서 걸러지지만 구버전이고 원격 피드 신뢰 경로가 남아 있음. ${FIXED} 로 교체 권고" ;;
      FIXED)      emit INFO PM_FIXED "Popup Maker Core ${ver} — 이 유통 경로에서는 제외(원격 커뮤니티 알림 요청 제거됨)" ;;
      *)          emit MED  PM_VERSION_UNKNOWN "Popup Maker 는 있으나 헤더에서 Version 을 읽지 못함 — 플러그인 목록에서 직접 확인" ;;
    esac
  else
    emit INFO PM_ABSENT "popup-maker 플러그인 디렉터리를 찾지 못함(${pdir}) — 경로가 다르면 --path 로 지정"
  fi

  # 2) 가짜 플러그인
  if [ -d "$pdir/wp-uploads-manager" ]; then
    emit HIGH BACKDOOR_PLUGIN "wp-content/plugins/wp-uploads-manager 가 있음 — 이 캠페인이 심는 가짜 플러그인. 격리하고 침해 대응 절차를 시작"
  fi

  # 3) xjox-*.php
  local hits
  hits="$(find "$root/wp-content" -maxdepth 4 -type f -name 'xjox-*.php' 2>/dev/null | head -n 10)"
  if [ -n "$hits" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] && emit HIGH XJOX_FILE "${f#${root}/}"
    done <<< "$hits"
  fi

  # 4) 업로드 폴더의 fz****** 프로브
  if [ -d "$udir" ]; then
    local f base
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      base="$(basename "$f")"
      is_probe_name "$base" && emit HIGH UPLOAD_PROBE "${f#${root}/}"
    done <<< "$(find "$udir" -maxdepth 3 -type f -name 'fz*.php' 2>/dev/null | head -n 20)"
  fi

  # 5) 관리자 계정 (wp-cli 있을 때만)
  if wp_cli_ok; then
    local admins
    admins="$(wpq user list --role=administrator --field=user_login 2>/dev/null)"
    if [ -n "$admins" ]; then
      local n; n="$(printf '%s\n' "$admins" | wc -l | tr -d ' ')"
      emit INFO ADMIN_LIST "관리자 ${n}명: $(printf '%s' "$admins" | tr '\n' ' ')"
    fi

    # 6) 예약 작업 xjox_hb
    if wpq cron event list --fields=hook 2>/dev/null | grep -qx 'xjox_hb'; then
      emit HIGH CRON_XJOX "예약 작업 xjox_hb 가 등록돼 있음 — 영속성 흔적"
    fi

    # 7) 옵션 xjox_*_cfg
    local opts
    opts="$(wpq option list --search='xjox_*_cfg' --fields=option_name 2>/dev/null | tr -d '\r')"
    if [ -n "$opts" ]; then
      while IFS= read -r o; do
        case "$o" in xjox_*_cfg) emit HIGH OPTION_XJOX "wp_options ${o}" ;; esac
      done <<< "$opts"
    fi

    # 8) 캐시된 알림
    local notice
    notice="$(wpq transient get pum_plugin_notices 2>/dev/null)"
    if [ -n "$notice" ]; then
      if notice_marked "$notice"; then
        emit MED NOTICE_CACHE "pum_plugin_notices 에 캠페인 마커(491648·FZ_N10·wpopupmakerr)가 있음 — 피드가 이 사이트까지 왔다는 뜻(실행됐다는 뜻은 아님). 업데이트 후 삭제"
      else
        emit INFO NOTICE_CACHE_CLEAN "pum_plugin_notices 는 있으나 캠페인 마커 없음"
      fi
    else
      emit INFO NOTICE_CACHE_NONE "pum_plugin_notices 트랜지언트 없음 — 이 사이트에서 악성 알림이 캐시되지 않았거나 이미 비워짐"
    fi

    # 9) 스캐너가 없으면 사람이 봐야 한다는 안내
    local core_ver; core_ver="$(wpq core version 2>/dev/null)"
    [ -n "$core_ver" ] && emit INFO CORE_VERSION "WordPress core ${core_ver}"
  else
    emit INFO WPCLI_MISSING "wp 명령이 없어 DB 쪽 확인(관리자·cron·option·transient)은 건너뜀 — README 의 수동 확인 항목을 보세요"
  fi
}

# ─── self-test ─────────────────────────────────────────────────────────────

selftest() {
  local ok=0 fail=0 line
  t() {
    local desc="$1" got="$2" want="$3"
    if [ "$got" = "$want" ]; then
      ok=$((ok+1)); printf '  ok   %s\n' "$desc"
    else
      fail=$((fail+1)); printf '  FAIL %s (got=%s want=%s)\n' "$desc" "$got" "$want"
    fi
  }

  # 버전 판정
  t "1.17.0 은 필터 이전" "$(version_state 1.17.0)" "PRE_FILTER"
  t "1.17.1 은 영향" "$(version_state 1.17.1)" "AFFECTED"
  t "1.20.5 는 영향" "$(version_state 1.20.5)" "AFFECTED"
  t "1.24.0 은 영향" "$(version_state 1.24.0)" "AFFECTED"
  t "1.25.0 은 수정" "$(version_state 1.25.0)" "FIXED"
  t "1.26.1 은 수정" "$(version_state 1.26.1)" "FIXED"
  t "빈 값은 UNKNOWN" "$(version_state '')" "UNKNOWN"

  # 이름 판정
  t "fzabc123.php 는 프로브" "$(is_probe_name fzabc123.php && echo yes || echo no)" "yes"
  t "fz+6자 아님(fzabc.php)은 프로브 아님" "$(is_probe_name fzabc.php && echo yes || echo no)" "no"
  t "xjox-abc123.php 는 백도어 이름" "$(is_xjox_name xjox-abc123.php && echo yes || echo no)" "yes"
  t "xjox_hb.php 는 이름 규칙 아님" "$(is_xjox_name xjox_hb.php && echo yes || echo no)" "no"

  # 알림 마커
  t "491648 마커 탐지" "$(notice_marked '{"id":491648}' && echo yes || echo no)" "yes"
  t "wpopupmakerr 마커 탐지" "$(notice_marked 'src=//wpopupmakerr[.]com/x.js' && echo yes || echo no)" "yes"
  t "정상 알림은 미탐지" "$(notice_marked '{"id":412001,"title":"Hello"}' && echo yes || echo no)" "no"

  # 파일 탐색 (임시 폴더에서만)
  local tmp; tmp="$(mktemp -d)"
  mkdir -p "$tmp/wp-content/plugins/popup-maker" "$tmp/wp-content/plugins/wp-uploads-manager" "$tmp/wp-content/uploads/2026/12"
  printf '<?php\n/*\nPlugin Name: Popup Maker\nVersion: 1.20.5\n*/\n' > "$tmp/wp-content/plugins/popup-maker/popup-maker.php"
  printf '<?php // probe\n' > "$tmp/wp-content/uploads/2026/12/fzabc123.php"
  printf '<?php // marker\n' > "$tmp/wp-content/plugins/xjox-deadbe.php"
  touch "$tmp/wp-config.php"

  t "플러그인 헤더 Version 파싱" "$(plugin_version "$tmp/wp-content/plugins/popup-maker/popup-maker.php")" "1.20.5"
  t "WP 루트 탐색" "$(find_wp_root "$tmp/wp-content/uploads/2026/12")" "$tmp"

  HIGH=0; MED=0; INFO=0; OUT=""
  AS_JSON=1
  scan_tree "$tmp"
  t "백도어 플러그인 탐지" "$(printf '%s' "$OUT" | grep -c 'BACKDOOR_PLUGIN')" "1"
  t "xjox 파일 탐지" "$(printf '%s' "$OUT" | grep -c 'XJOX_FILE')" "1"
  t "업로드 프로브 탐지" "$(printf '%s' "$OUT" | grep -c 'UPLOAD_PROBE')" "1"
  t "영향 버전 탐지" "$(printf '%s' "$OUT" | grep -c 'PM_AFFECTED')" "1"
  t "HIGH 4건 집계(영향 버전 포함)" "$HIGH" "4"

  # 깨끗한 트리
  local tmp2; tmp2="$(mktemp -d)"
  mkdir -p "$tmp2/wp-content/plugins/popup-maker"
  printf '<?php\n/*\nPlugin Name: Popup Maker\nVersion: 1.25.0\n*/\n' > "$tmp2/wp-content/plugins/popup-maker/popup-maker.php"
  touch "$tmp2/wp-config.php"
  HIGH=0; MED=0; INFO=0; OUT=""
  scan_tree "$tmp2"
  t "깨끗한 트리 HIGH 0" "$HIGH" "0"
  t "깨끗한 트리 수정 판정" "$(printf '%s' "$OUT" | grep -c 'PM_FIXED')" "1"

  AS_JSON=0
  rm -rf "$tmp" "$tmp2"

  printf '\n%d ok, %d fail\n' "$ok" "$fail"
  [ "$fail" -eq 0 ] || exit 2
  exit 0
}

# ─── main ──────────────────────────────────────────────────────────────────

if [ "$SELF_TEST" -eq 1 ]; then
  echo "self-test: 판정 규칙"
  selftest
fi

if [ -z "$WP_PATH" ]; then
  WP_PATH="$(find_wp_root "$PWD")" || {
    echo "WordPress 루트(wp-config.php 또는 wp-content)를 찾지 못했습니다. --path 로 지정하세요." >&2
    exit 2
  }
fi
[ -d "$WP_PATH" ] || { echo "없는 경로: $WP_PATH" >&2; exit 2; }

WPCLI_ROOT="$WP_PATH"

if [ "$AS_JSON" -eq 0 ]; then
  echo "Popup Maker 알림 피드 공급망 공격 점검 (읽기 전용) — $WP_PATH"
  echo "──────────────────────────────────────────────────────────────"
fi

scan_tree "$WP_PATH"

if [ "$AS_JSON" -eq 1 ]; then
  printf '{"path":"%s","high":%d,"med":%d,"info":%d,"findings":[' \
    "$(json_escape "$WP_PATH")" "$HIGH" "$MED" "$INFO"
  first=1
  while IFS='|' read -r level code detail; do
    [ -n "${level:-}" ] || continue
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '{"level":"%s","code":"%s","detail":"%s"}' "$level" "$code" "$(json_escape "$detail")"
  done <<< "$OUT"
  printf ']}\n'
else
  echo "──────────────────────────────────────────────────────────────"
  printf 'HIGH %d · MED %d · INFO %d\n' "$HIGH" "$MED" "$INFO"
  if [ "$HIGH" -gt 0 ]; then
    cat <<'EOS'

다음 순서를 권합니다(이 스크립트는 아무것도 바꾸지 않았습니다).
  1. 이 서버의 wp-admin 탭을 닫고, 호스팅 패널이나 SSH 에서만 작업합니다.
  2. Popup Maker Core 를 1.25.0 으로 올립니다.
       wp --skip-plugins --skip-themes plugin update popup-maker --version=1.25.0
  3. 캐시된 악성 알림을 지웁니다(오브젝트 캐시도 함께 비웁니다).
       wp --skip-plugins --skip-themes transient delete pum_plugin_notices
  4. 증거를 보존한 뒤 흔적을 제거하고 자격증명을 교체합니다.
       WordPress·호스팅 비밀번호, wp-config.php 인증 키/솔트, 활성 세션 전부
EOS
  fi
fi

[ "$HIGH" -gt 0 ] && exit 1
exit 0
