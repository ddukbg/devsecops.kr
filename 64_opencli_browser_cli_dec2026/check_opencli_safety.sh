#!/usr/bin/env bash
# check_opencli_safety.sh — OpenCLI 안전 점검 (읽기 전용)
#
# OpenCLI(jackwener/OpenCLI)를 이미 쓰고 있거나 쓰기 전에, 이 컴퓨터에서
# 무엇이 열려 있는지 확인한다. 설치·변경·전송은 하지 않는다.
#
#   bash check_opencli_safety.sh              사람이 읽는 출력
#   bash check_opencli_safety.sh --json       기계용 JSON
#   bash check_opencli_safety.sh --self-test  검사 로직만 자체 시험
#
# 종료 코드: 0 발견 사항 없음 / 1 점검 필요 / 2 점검 불가(CLI·크롬 없음)
# 작성 기준: 2026-12-12, OpenCLI v2.1.0 / 확장 1.0.28 / 데몬 기본 포트 19825

set -u

VERSION="1.0"
DAEMON_PORT="${OPENCLI_DAEMON_PORT:-19825}"
EXIT_FINDING=0
JSON=0
declare -a MESSAGES=()

say()  { MESSAGES+=("$1"); [ "$JSON" -eq 1 ] || printf '%s\n' "$1"; }
ok()   { say "[OK]   $1"; }
warn() { say "[WARN] $1"; EXIT_FINDING=1; }
info() { say "[INFO] $1"; }
bad()  { say "[FAIL] $1"; EXIT_FINDING=1; }

usage() {
  sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

# ------------------------------------------------------------------ node
version_ge() {  # version_ge 20.18.0 20.18.1 -> 1
  local have="$1" need="$2"
  have="${have#v}"; need="${need#v}"
  local i
  for i in 1 2 3; do
    local a b
    a="$(printf '%s' "$have" | cut -d. -f"$i")"; a="${a:-0}"
    b="$(printf '%s' "$need" | cut -d. -f"$i")"; b="${b:-0}"
    if [ "$a" -gt "$b" ] 2>/dev/null; then return 0; fi
    if [ "$a" -lt "$b" ] 2>/dev/null; then return 1; fi
  done
  return 0
}

check_node() {
  local v
  if ! command -v node >/dev/null 2>&1; then
    if command -v opencli >/dev/null 2>&1; then
      warn "node 없음 — opencli가 있어도 실행되지 않습니다 (>= 20.18.1 필요)"
    else
      info "node 없음 (OpenCLI 미설치 상태라면 정상)"
    fi
    return
  fi
  v="$(node --version 2>/dev/null)"
  if version_ge "$v" "20.18.1"; then
    ok "node $v (요구사항 >= 20.18.1 충족)"
  else
    warn "node $v — OpenCLI 요구사항은 >= 20.18.1 입니다"
  fi
}

check_cli() {
  if command -v opencli >/dev/null 2>&1; then
    ok "opencli 실행 파일: $(command -v opencli)"
    # 확장·데몬 상태는 도구 자체 점검이 더 정확하다
    info "자세한 연결 상태는 'opencli doctor'로 확인하십시오"
  else
    info "opencli 실행 파일이 PATH에 없습니다 (설치하지 않았다면 정상)"
  fi
  if command -v npm >/dev/null 2>&1; then
    local g
    g="$(npm ls -g --depth=0 @jackwener/opencli 2>/dev/null | grep -c '@jackwener/opencli')"
    if [ "${g:-0}" -gt 0 ]; then
      ok "전역 npm 패키지 @jackwener/opencli 설치됨"
    else
      info "전역 npm 패키지 @jackwener/opencli 미설치"
    fi
  fi
}

# ------------------------------------------------------------------ daemon
check_port() {
  local out=""
  if command -v lsof >/dev/null 2>&1; then
    out="$(lsof -nP -iTCP:"$DAEMON_PORT" -sTCP:LISTEN 2>/dev/null)"
  fi
  if [ -z "$out" ] && command -v ss >/dev/null 2>&1; then
    out="$(ss -ltnp 2>/dev/null | grep ":$DAEMON_PORT ")"
  fi
  if [ -z "$out" ] && command -v netstat >/dev/null 2>&1; then
    out="$(netstat -an 2>/dev/null | grep -E "[.:]$DAEMON_PORT .*LISTEN")"
  fi

  if [ -z "$out" ]; then
    ok "포트 $DAEMON_PORT 에 리스닝 중인 데몬 없음 (사용 중이 아니라면 정상)"
    return
  fi

  if printf '%s' "$out" | grep -qE '127\.0\.0\.1[:.]'"$DAEMON_PORT"'|\[::1\][:.]'"$DAEMON_PORT"'|localhost[:.]'"$DAEMON_PORT"'|::1[:.]'"$DAEMON_PORT"'| 127\.0\.0\.1:|  \[::1\]'; then
    ok "데몬이 루프백에만 리스닝 (포트 $DAEMON_PORT)"
  elif printf '%s' "$out" | grep -qE '\*:'"$DAEMON_PORT"'|0\.0\.0\.0[:.]'"$DAEMON_PORT"'|\[::\][:.]'"$DAEMON_PORT"''; then
    bad "데몬이 모든 인터페이스에 열려 있습니다 (포트 $DAEMON_PORT) — 방화벽에서 로컬만 허용하십시오"
  else
    warn "포트 $DAEMON_PORT 리스닝 주소를 판별하지 못했습니다: $(printf '%s' "$out" | head -1)"
  fi
}

check_ping() {
  command -v curl >/dev/null 2>&1 || { info "curl 없음 — /ping 확인 생략"; return; }
  local body
  body="$(curl -s -m 2 "http://127.0.0.1:$DAEMON_PORT/ping" 2>/dev/null)"
  if [ -n "$body" ]; then
    ok "데몬 /ping 응답: $body"
    info "인증 값은 없습니다. 이 PC의 다른 프로세스도 같은 포트로 명령을 넣을 수 있습니다"
  else
    info "데몬 /ping 무응답 (꺼져 있거나 다른 포트)"
  fi
}

# ------------------------------------------------------------------ chrome
chrome_roots() {
  local r
  for r in \
    "$HOME/Library/Application Support/Google/Chrome" \
    "$HOME/Library/Application Support/Microsoft Edge" \
    "$HOME/Library/Application Support/BraveSoftware/Brave-Browser" \
    "$HOME/Library/Application Support/Chromium" \
    "$HOME/.config/google-chrome" \
    "$HOME/.config/chromium" \
    "$HOME/.config/microsoft-edge" \
    "$HOME/.config/BraveSoftware/Brave-Browser"
  do
    [ -d "$r" ] && printf '%s\n' "$r"
  done
}

count_profiles() {  # count_profiles <chrome_root>
  find "$1" -maxdepth 1 -type d \( -name 'Default' -o -name 'Profile *' \) 2>/dev/null | wc -l | tr -d ' '
}

has_extension() {  # has_extension <chrome_root> -> yes|no
  local root="$1"
  [ -d "$root" ] || { printf 'no'; return; }
  if grep -rlsE '"name"[[:space:]]*:[[:space:]]*"OpenCLI"[[:space:]]*[,}]' \
        "$root"/Default/Extensions "$root"/Profile*/Extensions 2>/dev/null | head -1 | grep -q .; then
    printf 'yes'
  else
    printf 'no'
  fi
}

check_chrome() {
  local roots
  roots="$(chrome_roots)"
  if [ -z "$roots" ]; then
    info "크롬 계열 프로필을 찾지 못했습니다 (다른 브라우저이거나 경로가 다를 수 있음)"
    return 1
  fi
  local root profiles ext
  while IFS= read -r root; do
    profiles="$(count_profiles "$root")"
    ext="$(has_extension "$root")"
    if [ "$ext" = "yes" ]; then
      warn "OpenCLI 확장 설치됨: $root (프로필 ${profiles}개) — 이 프로필에 로그인된 계정이 모두 자동화 범위입니다"
      if [ "${profiles:-0}" -le 1 ]; then
        warn "  프로필이 1개뿐입니다. 전용 프로필을 따로 만들어 쓰십시오"
      else
        ok "  프로필 ${profiles}개 — 전용 프로필이 분리돼 있는지 확인하십시오"
      fi
    else
      info "확장 없음: $root (프로필 ${profiles}개)"
    fi
  done <<< "$roots"
  return 0
}

# ------------------------------------------------------------------ extras
check_adapters() {
  local d="$HOME/.opencli/clis"
  if [ -d "$d" ]; then
    local n
    n="$(find "$d" -mindepth 1 -maxdepth 2 -type d 2>/dev/null | wc -l | tr -d ' ')"
    info "사용자 어댑터 디렉터리 $d (항목 ${n}개) — 직접 만든 어댑터도 같은 세션 권한으로 실행됩니다"
  else
    info "사용자 어댑터 디렉터리 없음 (~/.opencli/clis)"
  fi
}

check_env() {
  local found
  found="$(env 2>/dev/null | grep '^OPENCLI_' | cut -d= -f1 | sort | tr '\n' ' ')"
  if [ -n "$found" ]; then
    info "셸에 남은 OpenCLI 환경변수: $found"
    case " $found " in
      *" OPENCLI_DAEMON_PORT "*) info "  데몬 포트를 바꿨습니다 — 방화벽에서 로컬만 허용되는지 확인하십시오" ;;
    esac
  else
    info "OpenCLI 환경변수 없음"
  fi
}

# ------------------------------------------------------------------ self test
self_test() {
  local fails=0 total=0
  ST_TMP="$(mktemp -d)"
  trap 'rm -rf "${ST_TMP:-}"' EXIT
  tmp="$ST_TMP"

  t() { total=$((total + 1)); }

  # 1. 프로필 2개 세기
  t
  mkdir -p "$tmp/chrome/Default" "$tmp/chrome/Profile 1"
  [ "$(count_profiles "$tmp/chrome")" = "2" ] || { echo "FAIL profile count"; fails=$((fails+1)); }

  # 2. 확장 없음
  t
  [ "$(has_extension "$tmp/chrome")" = "no" ] || { echo "FAIL ext absent"; fails=$((fails+1)); }

  # 3. 확장 있음
  t
  mkdir -p "$tmp/chrome/Default/Extensions/abcdefgh/1.0.28"
  printf '{"manifest_version":3,"name":"OpenCLI","version":"1.0.28"}\n' \
    > "$tmp/chrome/Default/Extensions/abcdefgh/1.0.28/manifest.json"
  [ "$(has_extension "$tmp/chrome")" = "yes" ] || { echo "FAIL ext present"; fails=$((fails+1)); }

  # 4. 이름이 다른 확장은 걸리지 않는다
  t
  mkdir -p "$tmp/other/Default/Extensions/zzz/1.0"
  printf '{"name":"OpenCLI Helper"}\n' > "$tmp/other/Default/Extensions/zzz/1.0/manifest.json"
  [ "$(has_extension "$tmp/other")" = "no" ] || { echo "FAIL name prefix match"; fails=$((fails+1)); }

  # 5~7. 버전 비교
  t; version_ge "v20.18.0" "20.18.1" && { echo "FAIL 20.18.0 < 20.18.1"; fails=$((fails+1)); }
  t; version_ge "v20.18.1" "20.18.1" || { echo "FAIL equal version"; fails=$((fails+1)); }
  t; version_ge "v22.3.0" "20.18.1"  || { echo "FAIL higher version"; fails=$((fails+1)); }

  # 8. 빈 디렉터리 프로필 0
  t
  mkdir -p "$tmp/empty"
  [ "$(count_profiles "$tmp/empty")" = "0" ] || { echo "FAIL empty profiles"; fails=$((fails+1)); }

  # 9. 확장 경로가 깨져도 죽지 않는다
  t
  [ "$(has_extension "$tmp/nonexistent")" = "no" ] || { echo "FAIL missing root"; fails=$((fails+1)); }

  echo "self-test: $((total - fails))/$total passed"
  [ "$fails" -eq 0 ] || return 1
}

# ------------------------------------------------------------------ main
case "${1:-}" in
  --help|-h) usage ;;
  --self-test) self_test; exit $? ;;
  --json) JSON=1 ;;
  "") : ;;
  *) echo "unknown option: $1 (use --help)" >&2; exit 2 ;;
esac

if [ "$JSON" -eq 0 ]; then
  echo "OpenCLI 안전 점검 v$VERSION (읽기 전용) — $(date '+%Y-%m-%d %H:%M')"
  echo "------------------------------------------------------------"
fi

check_node
check_cli
check_port
check_ping
chrome_ok=0
check_chrome && chrome_ok=1
check_adapters
check_env

if [ "$JSON" -eq 1 ]; then
  printf '{"ok": %s, "version": "%s", "port": %s, "chrome_found": %s, "findings": %s, "messages": [' \
    "$([ "$EXIT_FINDING" -eq 0 ] && echo true || echo false)" "$VERSION" "$DAEMON_PORT" \
    "$([ "$chrome_ok" -eq 1 ] && echo true || echo false)" "$([ "$EXIT_FINDING" -eq 0 ] && echo 0 || echo 1)"
  first=1
  for m in "${MESSAGES[@]}"; do
    esc="$(printf '%s' "$m" | sed 's/\\/\\\\/g; s/"/\\"/g')"
    [ "$first" -eq 1 ] || printf ', '
    printf '"%s"' "$esc"
    first=0
  done
  printf ']}\n'
else
  echo "------------------------------------------------------------"
  if [ "$EXIT_FINDING" -eq 0 ]; then
    echo "결과: 발견 사항 없음"
  else
    echo "결과: 점검 필요 항목이 있습니다 ([WARN]/[FAIL] 줄 참고)"
  fi
  echo "참고: 이 스크립트는 설치·변경·전송을 하지 않습니다. OpenCLI의 연결 상태는 'opencli doctor'가 더 정확합니다."
fi

if [ "$EXIT_FINDING" -eq 0 ] && [ "$chrome_ok" -eq 0 ] && ! command -v opencli >/dev/null 2>&1; then
  exit 2
fi
exit "$EXIT_FINDING"
