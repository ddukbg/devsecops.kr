#!/usr/bin/env bash
# check_papercut_exposure.sh — PaperCut NG/MF AI multi-step zero-day (2026-12-24 notice) exposure check
#
# Read-only. Reads local PaperCut install files and local listening socket tables only.
# Makes NO network calls, changes NO files, does not restart or stop any service.
#
# Checks
#   1. PaperCut NG/MF install path (default candidates or --path)
#   2. Application Server version (server/version.txt) vs 26.0.8 / 25.0.15 / 24 or earlier
#   3. server/lib-ext/ plugin files that are not standard DB drivers / payment gateway files (manual review)
#   4. server/logs/server.log missing, empty, cut short, no trailing newline, timestamps out of order
#   5. Local LISTEN sockets on 9191/9192/9193/9195 (wildcard bind = reachable from the network)
#
# Exit codes: 0 = no action found, 1 = action needed (unpatched version or WARN/HIGH finding), 2 = cannot determine
#
# Usage:
#   bash check_papercut_exposure.sh                  # auto-detect default install path
#   bash check_papercut_exposure.sh --path "/opt/PaperCut NG"
#   bash check_papercut_exposure.sh --json
#   bash check_papercut_exposure.sh --self-test
#
# Reference: PaperCut advance notice, 2026-12-24
#   https://www.papercut.com/kb/Main/advance-notice-papercut-ng-mf-security-update-scheduled-for-tuesday-29-december-2026/

set -u

SCRIPT_VERSION="1.0.0"
MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
PC_PATH=""
PATCH_DATE_KST="2026-12-29 08:00 KST (2026-12-28 23:00 UTC)"
PROC_TCP="${PC_PROC_TCP:-/proc/net/tcp}"
PROC_TCP6="${PC_PROC_TCP6:-/proc/net/tcp6}"

FINDINGS=()
LISTEN_SOCKETS=()
EXIT_CODE=0
PRODUCT=""
VERSION=""
VERSION_STATUS="unknown"
VERSION_SOURCE=""
PORT_SOURCE="none"

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' | tr -d '\r'
}

add_finding() { # id severity title detail
  FINDINGS+=("$1|$2|$3|$4")
  case "$2" in
    HIGH|WARN) if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=1; fi ;;
  esac
}

has_finding() { # id
  local f
  for f in "${FINDINGS[@]:-}"; do
    case "$f" in "$1|"*) return 0 ;; esac
  done
  return 1
}

die_usage() {
  echo "usage: $0 [--path DIR] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# ---------------------------------------------------------------- version logic
classify_version() { # version -> status token
  local v="$1"
  local ma mi pa rest
  ma="$(printf '%s' "$v" | awk -F. '{print $1}')"
  mi="$(printf '%s' "$v" | awk -F. '{print $2}')"
  pa="$(printf '%s' "$v" | awk -F. '{print $3}' | sed 's/[^0-9].*$//')"
  case "$ma$mi$pa" in *[!0-9]*|"") echo "unknown"; return ;; esac
  [ -z "$ma" ] && ma=0; [ -z "$mi" ] && mi=0; [ -z "$pa" ] && pa=0
  if [ "$ma" -gt 26 ]; then echo "patched"; return; fi
  if [ "$ma" -eq 26 ]; then
    if [ "$mi" -gt 0 ] || [ "$pa" -ge 8 ]; then echo "patched"; else echo "needs-26.0.8"; fi
    return
  fi
  if [ "$ma" -eq 25 ]; then
    if [ "$mi" -gt 0 ] || [ "$pa" -ge 15 ]; then echo "patched"; else echo "needs-25.0.15"; fi
    return
  fi
  echo "legacy-24"
}

parse_version_txt() { # file -> "product|version"
  local f="$1" major minor patch name nwv
  name="$(grep -m1 '^name=' "$f" 2>/dev/null | cut -d= -f2-)"
  nwv="$(grep -m1 '^name-with-version=' "$f" 2>/dev/null | cut -d= -f2-)"
  major="$(grep -m1 '^version-major=' "$f" 2>/dev/null | cut -d= -f2- | tr -d ' ')"
  minor="$(grep -m1 '^version-minor=' "$f" 2>/dev/null | cut -d= -f2- | tr -d ' ')"
  patch="$(grep -m1 '^version-patch=' "$f" 2>/dev/null | cut -d= -f2- | tr -d ' ' | sed 's/[^0-9].*$//')"
  if [ -n "$major" ] && [ -n "$minor" ] && [ -n "$patch" ]; then
    [ -z "$name" ] && name="$nwv"
    echo "$name|$major.$minor.$patch"
    return
  fi
  # fallback: first x.y.z in name-with-version
  local v
  v="$(printf '%s' "$nwv" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
  [ -z "$name" ] && name="PaperCut"
  echo "$name|$v"
}

find_install_path() { # optional explicit path
  local explicit="$1" c
  if [ -n "$explicit" ]; then
    if [ -d "$explicit/server" ] || [ -f "$explicit/server/version.txt" ]; then
      printf '%s\n' "$explicit"; return 0
    fi
    if [ "$(basename "$explicit")" = "server" ] && [ -f "$explicit/version.txt" ]; then
      printf '%s\n' "$(dirname "$explicit")"; return 0
    fi
    return 1
  fi
  for c in \
    "/opt/PaperCut NG" "/opt/PaperCut MF" \
    "/usr/local/PaperCut NG" "/usr/local/PaperCut MF" \
    "/Applications/PaperCut NG" "/Applications/PaperCut MF" \
    "/usr/local/papercut/server" "/opt/papercut/server" \
    "${HOME:-/nonexistent}/PaperCut NG" "${HOME:-/nonexistent}/PaperCut MF" \
    "/c/Program Files/PaperCut NG" "/c/Program Files/PaperCut MF" \
    "/mnt/c/Program Files/PaperCut NG" "/mnt/c/Program Files/PaperCut MF"; do
    if [ -d "$c/server" ] || [ -f "$c/server/version.txt" ] || [ -f "$c/server/logs/server.log" ]; then
      printf '%s\n' "$c"; return 0
    fi
  done
  return 1
}

# ---------------------------------------------------------------- checks
check_version() { # path
  local path="$1" vf="" out prod ver status
  for vf in "$path/server/version.txt" "$path/server/version" "$path/version.txt"; do
    [ -f "$vf" ] && break
    vf=""
  done
  if [ -z "$vf" ]; then
    VERSION_STATUS="unknown"
    EXIT_CODE=2
    add_finding "PC-VERSION-UNKNOWN" "WARN" "버전을 확인하지 못함" \
      "server/version.txt를 찾지 못했습니다. 관리 화면 About > Version info에서 버전을 확인하세요."
    return
  fi
  out="$(parse_version_txt "$vf")"
  prod="${out%%|*}"; ver="${out##*|}"
  PRODUCT="${prod:-PaperCut}"
  VERSION="$ver"
  VERSION_SOURCE="$vf"
  if [ -z "$ver" ]; then
    VERSION_STATUS="unknown"; EXIT_CODE=2
    add_finding "PC-VERSION-UNKNOWN" "WARN" "버전 문자열을 해석하지 못함" "$vf 에서 x.y.z 버전을 찾지 못했습니다."
    return
  fi
  status="$(classify_version "$ver")"
  VERSION_STATUS="$status"
  case "$status" in
    patched)
      add_finding "PC-VERSION-PATCHED" "OK" "패치 대상 버전" "$ver — 26.0.8 / 25.0.15 기준 충족(또는 이후 분기)" ;;
    needs-26.0.8)
      add_finding "PC-VERSION-UNPATCHED-26" "HIGH" "26.x 패치 필요" \
        "$ver 는 이번 공격 체인 패치(26.0.8)에 포함되지 않습니다. $PATCH_DATE_KST 배포 후 26.0.8로 업그레이드하세요. 그 전까지 인터넷 접근을 차단하세요." ;;
    needs-25.0.15)
      add_finding "PC-VERSION-UNPATCHED-25" "HIGH" "25.x 패치 필요" \
        "$ver 는 25.0.15에 포함되지 않습니다. $PATCH_DATE_KST 배포 후 25.0.15로 업그레이드하세요. 그 전까지 인터넷 접근을 차단하세요." ;;
    legacy-24)
      add_finding "PC-VERSION-LEGACY-24" "HIGH" "24 이하 — 백포트 불가" \
        "$ver 는 24 이하로 이번 수정을 백포트할 수 없습니다. 26.x로 먼저 업그레이드한 뒤 26.0.8 패치를 적용하세요." ;;
    *)
      add_finding "PC-VERSION-UNKNOWN" "WARN" "버전 상태를 판정하지 못함" "$ver" ;;
  esac
}

libext_review_files() { # dir -> one "filename|mtime(days-ish)" per unrecognized file
  local dir="$1" f base
  [ -d "$dir" ] || return 0
  for f in "$dir"/*; do
    [ -e "$f" ] || continue
    [ -d "$f" ] && continue
    base="$(basename "$f")"
    case "$base" in
      ext-payment-gateway-version.txt|README*|readme*|.gitkeep) continue ;;
      mssql-jdbc-*.jar|postgresql-*.jar|mysql-connector*.jar|mariadb-java-client*.jar|ojdbc*.jar|sqlite-jdbc*.jar) continue ;;
      *) printf '%s\n' "$base" ;;
    esac
  done
}

check_libext() { # path
  local path="$1" dir="$1/server/lib-ext" f list count=0 known=0
  if [ ! -d "$dir" ]; then
    add_finding "PC-LIBEXT-ABSENT" "INFO" "server/lib-ext 폴더 없음" "설치한 플러그인이 없는 환경이면 정상입니다."
    return
  fi
  for f in "$dir"/*; do
    [ -e "$f" ] || continue
    [ -d "$f" ] && continue
    count=$((count + 1))
  done
  local review=()
  while IFS= read -r f; do
    [ -n "$f" ] && review+=("$f")
  done < <(libext_review_files "$dir")
  if [ "${#review[@]}" -gt 0 ]; then
    add_finding "PC-LIBEXT-REVIEW" "WARN" "server/lib-ext 수동 확인 필요 파일 ${#review[@]}개" \
      "설치하지 않은 플러그인은 공지 IoC입니다: ${review[*]:0:6} — 직접 설치한 것인지 담당자에게 확인하세요."
  else
    add_finding "PC-LIBEXT-OK" "OK" "server/lib-ext 기본 외 파일 없음" "파일 ${count}개 (DB 드라이버·결제 게이트웨이 기본 파일만 존재)"
  fi
}

check_server_log() { # path
  local path="$1" log="" f size last_byte first_ts last_ts line_count
  for f in "$path/server/logs/server.log" "$path/server/logs/server.log.0" "$path/server/server.log"; do
    [ -f "$f" ] && log="$f" && break
  done
  if [ -z "$log" ]; then
    add_finding "PC-LOG-MISSING" "WARN" "server.log 없음" \
      "공지 IoC: server.log가 누락·잘림·수정됐을 수 있습니다. server/logs/ 디렉터리와 로그 설정을 확인하세요."
    return
  fi
  size="$(wc -c < "$log" 2>/dev/null | tr -d ' ')"
  [ -z "$size" ] && size=0
  line_count="$(wc -l < "$log" 2>/dev/null | tr -d ' ')"
  if [ "$size" -eq 0 ]; then
    add_finding "PC-LOG-EMPTY" "WARN" "server.log가 0바이트" "누락·잘림 IoC입니다. 서비스 상태와 로그 설정을 확인하세요."
    return
  fi
  if [ "$size" -lt 1024 ]; then
    add_finding "PC-LOG-SHORT" "WARN" "server.log가 1KB 미만 (${size} bytes)" \
      "로그가 잘렸거나 재시작 직후일 수 있습니다. 최근 재시작·삭제 이력을 확인하세요."
  fi
  last_byte="$(tail -c 1 "$log" 2>/dev/null | od -An -t u1 | tr -d ' \n')"
  if [ "$last_byte" != "10" ]; then
    add_finding "PC-LOG-TRUNCATED" "WARN" "server.log 마지막 줄이 끊김" \
      "파일 끝에 개행이 없습니다. 로그가 잘렸을 수 있습니다(공지 IoC)."
  fi
  first_ts="$(grep -m1 -oE '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}:[0-9]{2}' "$log" 2>/dev/null)"
  last_ts="$(grep -oE '^[0-9]{4}-[0-9]{2}-[0-9]{2}[ T][0-9]{2}:[0-9]{2}:[0-9]{2}' "$log" 2>/dev/null | tail -1)"
  if [ -n "$first_ts" ] && [ -n "$last_ts" ]; then
    if [ "$(printf '%s' "$last_ts" | tr 'T' ' ')" \< "$(printf '%s' "$first_ts" | tr 'T' ' ')" ]; then
      add_finding "PC-LOG-EDITED" "WARN" "server.log 타임스탬프 역행" \
        "첫 줄 $first_ts 이후에서 마지막 줄 $last_ts 가 더 이전입니다. 로그가 수정됐을 수 있습니다."
    else
      add_finding "PC-LOG-OK" "OK" "server.log 확인" \
        "${size} bytes · ${line_count} lines · $first_ts → $last_ts"
    fi
  elif [ "$size" -ge 1024 ]; then
    add_finding "PC-LOG-FORMAT" "INFO" "server.log 타임스탬프 줄 없음" \
      "일반 PaperCut 로그 형식(YYYY-MM-DD hh:mm:ss)을 찾지 못했습니다. 로그 위치·형식을 직접 확인하세요."
  fi
}

# ---------------------------------------------------------------- ports
parse_proc_tcp_file() { # file  (lines: port|addr|state)
  local file="$1" line local_addr state hexaddr hexport port addr
  [ -f "$file" ] || return 0
  while read -r line; do
    case "$line" in sl*|"") continue ;; esac
    local_addr="$(printf '%s' "$line" | awk '{print $2}')"
    state="$(printf '%s' "$line" | awk '{print $4}')"
    [ "$state" = "0A" ] || continue
    hexaddr="${local_addr%%:*}"
    hexport="${local_addr##*:}"
    case "$hexport" in ''|*[!0-9A-Fa-f]*) continue ;; esac
    port="$(( 16#$hexport ))"
    addr="$(format_addr "$hexaddr")"
    LISTEN_SOCKETS+=("$port|$addr")
  done < "$file"
}

format_addr() { # hex address (v4 or v6) -> label
  local h="$1"
  if [ "${#h}" -le 8 ]; then
    case "$h" in
      00000000) echo "0.0.0.0" ;;
      0100007F) echo "127.0.0.1" ;;
      *) echo "ipv4:$h" ;;
    esac
    return
  fi
  case "$h" in
    00000000000000000000000000000000) echo "::" ;;
    00000000000000000000000001000000) echo "::1" ;;
    *) echo "ipv6:$h" ;;
  esac
}

parse_lsof_listen() {
  local line name port addr
  while read -r line; do
    case "$line" in
      n*)
        name="${line#n}"
        port="${name##*:}"
        port="${port%% *}"
        addr="${name%:*}"
        addr="${addr#[}"
        addr="${addr%]}"
        case "$port" in ''|*[!0-9]*) continue ;; esac
        LISTEN_SOCKETS+=("$port|$addr")
        ;;
    esac
  done < <(lsof -nP -iTCP -sTCP:LISTEN -Fn 2>/dev/null)
}

collect_listen_sockets() {
  LISTEN_SOCKETS=()
  if [ -r "$PROC_TCP" ] || [ -r "$PROC_TCP6" ]; then
    PORT_SOURCE="proc"
    parse_proc_tcp_file "$PROC_TCP"
    parse_proc_tcp_file "$PROC_TCP6"
    return 0
  fi
  if command -v lsof >/dev/null 2>&1; then
    PORT_SOURCE="lsof"
    parse_lsof_listen
    return 0
  fi
  PORT_SOURCE="none"
  return 1
}

is_target_port() { case "$1" in 9191|9192|9193|9195) return 0 ;; *) return 1 ;; esac; }

evaluate_ports() {
  local entry port addr found_any=0
  for entry in "${LISTEN_SOCKETS[@]:-}"; do
    [ -z "$entry" ] && continue
    port="${entry%%|*}"; addr="${entry##*|}"
    is_target_port "$port" || continue
    found_any=1
    case "$addr" in
      0.0.0.0|::)
        add_finding "PC-PORT-EXPOSED" "HIGH" "포트 $port 모든 인터페이스에서 LISTEN" \
          "Application Server가 $addr:$port 로 수신 중입니다. 방화벽·포트포워딩·리버스프록시로 인터넷에서 닿는다면 지금 인바운드를 차단하세요(공지 권고)." ;;
      127.0.0.1|::1)
        add_finding "PC-PORT-LOOPBACK" "INFO" "포트 $port 로컬(루프백) 수신" "$addr:$port — 같은 호스트 안에서만 접근 가능" ;;
      *)
        add_finding "PC-PORT-LISTEN" "WARN" "포트 $port 특정 주소에서 LISTEN" \
          "$addr:$port — 내부망·외부에서 접근 가능한지 방화벽과 리버스프록시를 확인하세요." ;;
    esac
  done
  if [ "$found_any" -eq 0 ]; then
    add_finding "PC-PORT-NONE" "OK" "9191·9192·9193·9195 LISTEN 없음" "로컬 LISTEN 소켓 표에서 해당 포트를 찾지 못했습니다."
  fi
}

# ---------------------------------------------------------------- run
run_checks() { # path with_ports(1/0)
  local path="$1" with_ports="${2:-1}"
  FINDINGS=()
  EXIT_CODE=0
  PRODUCT=""; VERSION=""; VERSION_STATUS="unknown"; VERSION_SOURCE=""
  check_version "$path"
  check_libext "$path"
  check_server_log "$path"
  if [ "$with_ports" = "1" ]; then
    if collect_listen_sockets; then
      evaluate_ports
    else
      EXIT_CODE=2
      add_finding "PC-PORT-UNKNOWN" "WARN" "LISTEN 포트를 확인하지 못함" \
        "/proc/net/tcp 와 lsof 를 사용할 수 없습니다. 서버에서 ss -lntp 또는 netstat -ano | grep -E '9191|9192' 로 직접 확인하세요."
    fi
  fi
}

print_text() {
  local f id sev title detail
  echo "PaperCut NG/MF exposure check v${SCRIPT_VERSION} (read-only, no network calls)"
  echo "notice: AI-generated multi-step zero-day — patch 26.0.8 / 25.0.15 on $PATCH_DATE_KST"
  echo "path: ${PC_PATH:-<not found>}"
  [ -n "$PRODUCT" ] && echo "product: $PRODUCT"
  [ -n "$VERSION" ] && echo "version: $VERSION ($VERSION_STATUS)"
  echo "ports source: $PORT_SOURCE"
  echo "---"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    id="${f%%|*}"; f="${f#*|}"
    sev="${f%%|*}"; f="${f#*|}"
    title="${f%%|*}"; detail="${f##*|}"
    printf '[%-4s] %-26s %s\n        %s\n' "$sev" "$id" "$title" "$detail"
  done
  echo "---"
  case "$EXIT_CODE" in
    0) echo "result: OK (exit 0) — no action found by this local check" ;;
    1) echo "result: ACTION NEEDED (exit 1) — review HIGH/WARN findings above" ;;
    *) echo "result: CANNOT DETERMINE (exit 2) — see findings above" ;;
  esac
}

print_json() {
  local f id sev title detail first=1
  printf '{\n'
  printf '  "ok": %s,\n' "$([ "$EXIT_CODE" -eq 0 ] && echo true || echo false)"
  printf '  "exit_code": %s,\n' "$EXIT_CODE"
  printf '  "script_version": "%s",\n' "$SCRIPT_VERSION"
  printf '  "path": "%s",\n' "$(json_escape "${PC_PATH:-}")"
  printf '  "product": "%s",\n' "$(json_escape "${PRODUCT:-}")"
  printf '  "version": "%s",\n' "$(json_escape "${VERSION:-}")"
  printf '  "version_status": "%s",\n' "$(json_escape "${VERSION_STATUS:-}")"
  printf '  "version_source": "%s",\n' "$(json_escape "${VERSION_SOURCE:-}")"
  printf '  "patch_target": "%s",\n' "$(json_escape "26.0.8 / 25.0.15 on $PATCH_DATE_KST")"
  printf '  "port_source": "%s",\n' "$(json_escape "$PORT_SOURCE")"
  printf '  "findings": ['
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    id="${f%%|*}"; f="${f#*|}"
    sev="${f%%|*}"; f="${f#*|}"
    title="${f%%|*}"; detail="${f##*|}"
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '\n    {"id": "%s", "severity": "%s", "title": "%s", "detail": "%s"}' \
      "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$title")" "$(json_escape "$detail")"
  done
  printf '\n  ]\n}\n'
}

# ---------------------------------------------------------------- self test
selftest() {
  local pass=0 fail=0 tmp
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/pc103_selftest.XXXXXX")" || { echo "mktemp failed"; return 2; }
  ST_TMP="$tmp"
  trap 'rm -rf "$ST_TMP"' EXIT
  _t() { # name condition(status)
    if [ "$2" -eq 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $1"; fi
  }
  _eq() { [ "$2" = "$3" ]; }

  # --- version classification (10)
  _t "classify 26.0.7" "$(_eq x "$(classify_version 26.0.7)" needs-26.0.8; echo $?)"
  _t "classify 26.0.8" "$(_eq x "$(classify_version 26.0.8)" patched; echo $?)"
  _t "classify 26.0.6" "$(_eq x "$(classify_version 26.0.6)" needs-26.0.8; echo $?)"
  _t "classify 26.0.0" "$(_eq x "$(classify_version 26.0.0)" needs-26.0.8; echo $?)"
  _t "classify 25.0.14" "$(_eq x "$(classify_version 25.0.14)" needs-25.0.15; echo $?)"
  _t "classify 25.0.15" "$(_eq x "$(classify_version 25.0.15)" patched; echo $?)"
  _t "classify 25.0.13" "$(_eq x "$(classify_version 25.0.13)" needs-25.0.15; echo $?)"
  _t "classify 24.1.10" "$(_eq x "$(classify_version 24.1.10)" legacy-24; echo $?)"
  _t "classify 23.0.0" "$(_eq x "$(classify_version 23.0.0)" legacy-24; echo $?)"
  _t "classify 26.0.9" "$(_eq x "$(classify_version 26.0.9)" patched; echo $?)"

  # --- version.txt parser (2)
  mkdir -p "$tmp/v1/server"
  cat > "$tmp/v1/server/version.txt" <<'EOF'
[version]
name-with-version=PaperCut NG 26.0.7 (Build 77000)
name=PaperCut NG
version-major=26
version-minor=0
version-patch=7
version-suffix=
version-build=77000
EOF
  _t "parse version.txt" "$(_eq x "$(parse_version_txt "$tmp/v1/server/version.txt")" "PaperCut NG|26.0.7"; echo $?)"

  # --- lib-ext review (4)
  mkdir -p "$tmp/v1/server/lib-ext"
  touch "$tmp/v1/server/lib-ext/mssql-jdbc-12.10.0.jre8.jar"
  _t "libext known driver only" "$([ -z "$(libext_review_files "$tmp/v1/server/lib-ext")" ]; echo $?)"
  touch "$tmp/v1/server/lib-ext/ext-payment-gateway-version.txt"
  _t "libext payment gateway known" "$([ -z "$(libext_review_files "$tmp/v1/server/lib-ext")" ]; echo $?)"
  touch "$tmp/v1/server/lib-ext/strange-plugin.jar"
  _t "libext review catches plugin" "$(_eq x "$(libext_review_files "$tmp/v1/server/lib-ext")" "strange-plugin.jar"; echo $?)"
  rm -f "$tmp/v1/server/lib-ext/strange-plugin.jar"

  # --- log checks (6)
  mkdir -p "$tmp/v1/server/logs"
  printf '2026-12-24 10:00:00,000 INFO AppServer - start\n2026-12-24 10:01:00,000 INFO AppServer - ok\n' > "$tmp/v1/server/logs/server.log"
  _logtest() { FINDINGS=(); EXIT_CODE=0; check_server_log "$1"; }
  printf '2026-12-24 10:00:00,000 INFO AppServer - start\n2026-12-24 10:01:00,000 INFO AppServer - ok\n' > "$tmp/v1/server/logs/server.log"
  _logtest "$tmp/v1"
  _t "log normal ok" "$(has_finding PC-LOG-OK && ! has_finding PC-LOG-TRUNCATED; echo $?)"
  printf '2026-12-24 10:00:00,000 INFO AppServer - start\n' > "$tmp/v1/server/logs/server.log"
  _logtest "$tmp/v1"
  _t "log short warn" "$(has_finding PC-LOG-SHORT; echo $?)"
  : > "$tmp/v1/server/logs/server.log"
  _logtest "$tmp/v1"
  _t "log empty warn" "$(has_finding PC-LOG-EMPTY; echo $?)"
  head -c 2048 /dev/zero | tr '\0' 'a' > "$tmp/v1/server/logs/server.log"
  _logtest "$tmp/v1"
  _t "log no newline truncated" "$(has_finding PC-LOG-TRUNCATED; echo $?)"
  printf '2026-12-24 10:00:00,000 INFO AppServer - start\n2026-12-23 09:00:00,000 INFO AppServer - old\n' > "$tmp/v1/server/logs/server.log"
  _logtest "$tmp/v1"
  _t "log timestamp backwards edited" "$(has_finding PC-LOG-EDITED; echo $?)"
  rm -f "$tmp/v1/server/logs/server.log"
  _logtest "$tmp/v1"
  _t "log missing warn" "$(has_finding PC-LOG-MISSING; echo $?)"

  # --- proc socket parsing (5)
  mkdir -p "$tmp/p"
  cat > "$tmp/p/tcp" <<'EOF'
  sl  local_address rem_address   st tx_queue rx_queue tr tm->when retrnsmt   uid  timeout inode
   0: 00000000:23E7 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 10001 1 0000000000000000 100
   1: 00000000:23E8 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 10002 1 0000000000000000 100
   2: 0100007F:23E7 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 10003 1 0000000000000000 100
   3: 00000000:23EB 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 10004 1 0000000000000000 100
   4: 00000000:0050 00000000:0000 0A 00000000:00000000 00:00000000 00000000     0        0 10005 1 0000000000000000 100
   5: 00000000:23E7 0100007F:1F90 01 00000000:00000000 00:00000000 00000000     0        0 10006 1 0000000000000000 100
EOF
  LISTEN_SOCKETS=(); parse_proc_tcp_file "$tmp/p/tcp"
  _t "proc parse counts LISTEN on target ports" "$(_eq x "$(printf '%s\n' "${LISTEN_SOCKETS[@]}" | grep -cE '^(9191|9192|9193|9195)\|')" "4"; echo $?)"
  _t "proc wildcard 9191 detected" "$(printf '%s\n' "${LISTEN_SOCKETS[@]}" | grep -qx '9191|0.0.0.0'; echo $?)"
  _t "proc loopback 9191 detected" "$(printf '%s\n' "${LISTEN_SOCKETS[@]}" | grep -qx '9191|127.0.0.1'; echo $?)"
  _t "proc hex 23EB is 9195" "$(printf '%s\n' "${LISTEN_SOCKETS[@]}" | grep -qx '9195|0.0.0.0'; echo $?)"
  _t "proc counts only LISTEN (5 rows, state 01 skipped)" "$([ "${#LISTEN_SOCKETS[@]}" -eq 5 ] && [ "$(printf '%s\n' "${LISTEN_SOCKETS[@]}" | grep -cE '^9191\|0\.0\.0\.0$')" -eq 1 ] && [ "$(printf '%s\n' "${LISTEN_SOCKETS[@]}" | grep -cE '^9191\|127\.0\.0\.1$')" -eq 1 ]; echo $?)"

  # --- port evaluation (2)
  FINDINGS=(); EXIT_CODE=0; LISTEN_SOCKETS=("9191|0.0.0.0")
  evaluate_ports
  _t "evaluate wildcard raises HIGH" "$(has_finding PC-PORT-EXPOSED && [ "$EXIT_CODE" -eq 1 ]; echo $?)"
  FINDINGS=(); EXIT_CODE=0; LISTEN_SOCKETS=("9191|127.0.0.1")
  evaluate_ports
  _t "evaluate loopback stays INFO" "$(has_finding PC-PORT-LOOPBACK && [ "$EXIT_CODE" -eq 0 ]; echo $?)"

  # --- end-to-end exit codes (3)
  mkdir -p "$tmp/clean/server/lib-ext" "$tmp/clean/server/logs"
  cp "$tmp/v1/server/version.txt" "$tmp/clean/server/version.txt"
  sed -i 's/version-patch=7/version-patch=8/' "$tmp/clean/server/version.txt"
  : > "$tmp/clean/server/logs/server.log"
  local i
  for i in $(seq 1 60); do
    printf '2026-12-24 10:%02d:00,000 INFO AppServer - log line padding padding padding %02d\n' "$i" "$i" >> "$tmp/clean/server/logs/server.log"
  done
  run_checks "$tmp/clean" 0
  _t "clean patched fixture exit 0" "$([ "$EXIT_CODE" -eq 0 ] && [ "$VERSION_STATUS" = "patched" ]; echo $?)"
  run_checks "$tmp/v1" 0
  _t "unpatched 26.0.7 fixture exit 1" "$([ "$EXIT_CODE" -eq 1 ] && has_finding PC-VERSION-UNPATCHED-26; echo $?)"
  local rc=0
  find_install_path "$tmp/does-not-exist" >/dev/null 2>&1 || rc=1
  _t "missing path returns not found" "$([ "$rc" -eq 1 ]; echo $?)"

  # --- json shape (1)
  PC_PATH="$tmp/v1"; run_checks "$tmp/v1" 0
  local js; js="$(print_json)"
  _t "json has keys and parses if python3 exists" "$(printf '%s' "$js" | grep -q '"version_status"' && { ! command -v python3 >/dev/null 2>&1 || printf '%s' "$js" | python3 -c 'import json,sys; json.load(sys.stdin)' >/dev/null 2>&1; }; echo $?)"

  echo "SELFTEST: $pass passed, $fail failed ($((pass + fail)) checks)"
  [ "$fail" -eq 0 ]
}

# ---------------------------------------------------------------- main
main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --path) [ $# -ge 2 ] || die_usage; PC_PATH="$2"; shift 2 ;;
      --path=*) PC_PATH="${1#--path=}"; shift ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '1,30p' "$0"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then
    selftest
    exit $?
  fi

  local found
  if found="$(find_install_path "$PC_PATH")"; then
    PC_PATH="$found"
  else
    PC_PATH=""
    FINDINGS=()
    EXIT_CODE=2
    add_finding "PC-PATH-NOTFOUND" "WARN" "PaperCut NG/MF 설치 경로를 찾지 못함" \
      "기본 경로(/opt/PaperCut NG, C:\\Program Files\\PaperCut NG 등)에서 찾지 못했습니다. --path 로 설치 경로를 지정하거나 관리 화면 About > Version info로 버전을 확인하세요."
    if [ "$MODE_JSON" -eq 1 ]; then print_json; else print_text; fi
    exit 2
  fi

  run_checks "$PC_PATH" 1

  if [ "$MODE_JSON" -eq 1 ]; then
    print_json
  elif [ "$MODE_QUIET" -eq 0 ]; then
    print_text
  fi
  exit "$EXIT_CODE"
}

main "$@"
