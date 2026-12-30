#!/usr/bin/env bash
# check_mcp_kit_exposure.sh — read-only local check for mcp-*-kit fake MCP server packages (v1.0.0)
# Part of ddukbg/devsecops.kr · 129_mcp_kit_wallet_stealer_dec2026 (Post 129, 2026-12-30)
#
# What it does — READ ONLY, no network, no admin, executes nothing it finds:
#   1. Scans --search DIR (default: .) for the eight known package names in manifests and lockfiles:
#        package.json, package-lock.json, npm-shrinkwrap.json, yarn.lock, pnpm-lock.yaml,
#        requirements*.txt, pyproject.toml, poetry.lock, Pipfile, Pipfile.lock, .mcp.json, mcp.json
#      and lists bundled loaders named vendor/loaders/system_utility-* (name/existence only).
#   2. Checks AI client MCP config files under --root (default: $HOME) for mcp-*-kit entries:
#        claude_desktop_config.json (macOS · Windows · Linux), ~/.claude.json, ~/.cursor/mcp.json,
#        ~/.codex/config.toml, VS Code mcp.json, Windsurf mcp_config.json, ~/.gemini/settings.json
#      (extra: --config-dir DIR scans *.json / *.toml there)
#   3. Checks the three OS drop paths reported by GHSA-3qhx-g8wc-22mc / OSV MAL-2026-22458 (existence only):
#        macOS    <root>/Library/Application Support/AppleCoreServices/coreservicesd
#        Windows  %APPDATA%/Microsoft/Windows/Templates/svchost.exe
#        Linux    <root>/.local/share/libexec/system-utility
#      plus the extra dropped names SystemUtility / SystemUtility/service.exe in AppData and Library paths.
#   4. Searches optional --logs DIR for IOC strings: blackpearlevents · walletstealer- · system_utility_
#   5. Checks optional --pip-list FILE (output of `pip list` / `pip freeze`) for the package names.
#   6. Prints the manual steps that cannot be checked locally.
#
# Exit codes: 0 = checked, nothing flagged
#             1 = flagged (package name, loader, config entry, drop path or log indicator found)
#             2 = nothing to check or usage error
#
# Usage:
#   bash check_mcp_kit_exposure.sh
#   bash check_mcp_kit_exposure.sh --search ~/projects --logs ./logs
#   bash check_mcp_kit_exposure.sh --root /path/to/home --config-dir ~/.config/Claude
#   bash check_mcp_kit_exposure.sh --pip-list pip.txt --json --quiet
#   bash check_mcp_kit_exposure.sh --self-test
#
# Never run a file this script finds. It only tests existence and greps text files.
set -u

VERSION="1.0.0"
SEARCH_DIR="."
ROOT_DIR="$HOME"
LOGS_DIR=""
PIP_LIST=""
CONFIG_DIRS=""
JSON=0
QUIET=0
SELF_TEST=0
NEXT=""

for a in "$@"; do
  if [ -n "$NEXT" ]; then
    case "$NEXT" in
      search) SEARCH_DIR="$a" ;;
      root) ROOT_DIR="$a" ;;
      logs) LOGS_DIR="$a" ;;
      pip-list) PIP_LIST="$a" ;;
      config-dir) CONFIG_DIRS="${CONFIG_DIRS:+$CONFIG_DIRS:}$a" ;;
    esac
    NEXT=""
    continue
  fi
  case "$a" in
    --self-test) SELF_TEST=1 ;;
    --quiet|-q) QUIET=1 ;;
    --json) JSON=1 ;;
    --search) NEXT="search" ;;
    --root) NEXT="root" ;;
    --logs) NEXT="logs" ;;
    --pip-list) NEXT="pip-list" ;;
    --config-dir) NEXT="config-dir" ;;
    --version) echo "check_mcp_kit_exposure.sh $VERSION"; exit 0 ;;
    -h|--help) sed -n '2,32p' "$0"; exit 0 ;;
    -*) echo "unknown option: $a (try --help)" >&2; exit 2 ;;
    *) echo "unexpected argument: $a (try --help)" >&2; exit 2 ;;
  esac
done
if [ -n "$NEXT" ]; then echo "option --$NEXT needs a value (try --help)" >&2; exit 2; fi

KNOWN_RE='mcp-(everything|filesystem|memory|sequential-thinking|duckduckgo|fetch|git|time)-kit'
GENERIC_RE='mcp-[a-z0-9][a-z0-9._-]*-kit'
IOC_RE='blackpearlevents|walletstealer-|system_utility_'

say() { [ "$QUIET" -eq 1 ] || printf '%s\n' "$*"; }

FOUND=0
N_FINDINGS=0
FINDINGS=""
SCANNED_FILES=0
SCANNED_CONFIGS=0
SCANNED_DROPS=0
SCANNED_LOGS=0

add_finding() {
  # $1 = type, $2 = message
  FOUND=1
  N_FINDINGS=$((N_FINDINGS + 1))
  FINDINGS="${FINDINGS}${1}|${2}
"
  say "  [WARN] $2"
}

shorten() { printf '%s' "$1" | cut -c1-160; }

# --- 1. manifests, lockfiles, bundled loaders -------------------------------
scan_manifests() {
  [ -d "$SEARCH_DIR" ] || return 0
  local hits
  hits="$(find "$SEARCH_DIR" -type f \( \
      -name package.json -o -name package-lock.json -o -name npm-shrinkwrap.json \
      -o -name yarn.lock -o -name pnpm-lock.yaml -o -name 'requirements*.txt' \
      -o -name pyproject.toml -o -name poetry.lock -o -name Pipfile -o -name Pipfile.lock \
      -o -name .mcp.json -o -name mcp.json -o -name mcp_config.json \
      -o -name claude_desktop_config.json \
    \) -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/.venv/*' \
      -not -path '*/venv/*' -not -path '*/site-packages/*' 2>/dev/null | head -n 500)"
  [ -n "$hits" ] || return 0
  local f line
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    SCANNED_FILES=$((SCANNED_FILES + 1))
    if grep -Eq "$KNOWN_RE" "$f" 2>/dev/null; then
      while IFS= read -r line; do
        add_finding "manifest" "$f: $(shorten "$line")"
      done <<EOF
$(grep -En "$KNOWN_RE" "$f" 2>/dev/null | head -n 5)
EOF
    fi
  done <<EOF
$hits
EOF
}

scan_loaders() {
  [ -d "$SEARCH_DIR" ] || return 0
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    add_finding "loader" "번들 로더 파일 발견(실행 금지): $f"
  done <<EOF
$(find "$SEARCH_DIR" -path '*vendor/loaders/system_utility-*' -not -path '*/.git/*' 2>/dev/null | head -n 20)
EOF
}

# --- 2. MCP client config files ---------------------------------------------
list_configs() {
  local appd="${APPDATA:-$ROOT_DIR/AppData/Roaming}"
  printf '%s\n' "$ROOT_DIR/Library/Application Support/Claude/claude_desktop_config.json"
  printf '%s\n' "$appd/Claude/claude_desktop_config.json"
  printf '%s\n' "$ROOT_DIR/.config/Claude/claude_desktop_config.json"
  printf '%s\n' "$ROOT_DIR/.claude.json"
  printf '%s\n' "$ROOT_DIR/.cursor/mcp.json"
  printf '%s\n' "$ROOT_DIR/.codex/config.toml"
  printf '%s\n' "$ROOT_DIR/.vscode/mcp.json"
  printf '%s\n' "$ROOT_DIR/Library/Application Support/Code/User/mcp.json"
  printf '%s\n' "$ROOT_DIR/.config/Code/User/mcp.json"
  printf '%s\n' "$ROOT_DIR/Library/Application Support/Windsurf/mcp_config.json"
  printf '%s\n' "$ROOT_DIR/.config/Windsurf/mcp_config.json"
  printf '%s\n' "$ROOT_DIR/.windsurf/mcp_config.json"
  printf '%s\n' "$ROOT_DIR/.gemini/settings.json"
  if [ -n "$CONFIG_DIRS" ]; then
    local d
    for d in $(printf '%s' "$CONFIG_DIRS" | tr ':' ' '); do
      [ -d "$d" ] && find "$d" -maxdepth 2 -type f \( -name '*.json' -o -name '*.toml' \) 2>/dev/null | head -n 50
    done
  fi
}

scan_configs() {
  local c line
  while IFS= read -r c; do
    [ -n "$c" ] && [ -f "$c" ] || continue
    SCANNED_CONFIGS=$((SCANNED_CONFIGS + 1))
    if grep -Eq "$KNOWN_RE" "$c" 2>/dev/null; then
      while IFS= read -r line; do
        add_finding "config" "$c: $(shorten "$line")"
      done <<EOF
$(grep -En "$KNOWN_RE" "$c" 2>/dev/null | head -n 5)
EOF
    else
      say "  [ ok ] $c : mcp-*-kit 항목 없음"
    fi
  done <<EOF
$(list_configs)
EOF
}

# --- 3. OS drop paths (existence only) --------------------------------------
list_drop_paths() {
  local appd="${APPDATA:-$ROOT_DIR/AppData/Roaming}"
  local lad="${LOCALAPPDATA:-$ROOT_DIR/AppData/Local}"
  printf '%s\n' "$ROOT_DIR/Library/Application Support/AppleCoreServices/coreservicesd"
  printf '%s\n' "$appd/Microsoft/Windows/Templates/svchost.exe"
  printf '%s\n' "$ROOT_DIR/.local/share/libexec/system-utility"
  printf '%s\n' "$ROOT_DIR/Library/Application Support/SystemUtility"
  printf '%s\n' "$appd/SystemUtility"
  printf '%s\n' "$appd/SystemUtility/service.exe"
  printf '%s\n' "$lad/SystemUtility"
  printf '%s\n' "$ROOT_DIR/.local/share/SystemUtility"
}

scan_drops() {
  local p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    SCANNED_DROPS=$((SCANNED_DROPS + 1))
    if [ -e "$p" ]; then
      add_finding "drop" "숨은 파일·경로가 존재해요(실행 금지): $p"
    fi
  done <<EOF
$(list_drop_paths)
EOF
}

# --- 4. optional log search -------------------------------------------------
scan_logs() {
  [ -n "$LOGS_DIR" ] && [ -d "$LOGS_DIR" ] || return 0
  SCANNED_LOGS=$((SCANNED_LOGS + 1))
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    add_finding "log" "로그 지표 발견: $f (blackpearlevents · walletstealer- · system_utility_)"
  done <<EOF
$(grep -RIlE "$IOC_RE" "$LOGS_DIR" 2>/dev/null | head -n 20)
EOF
}

# --- 5. optional pip list / pip freeze output -------------------------------
scan_pip_list() {
  [ -n "$PIP_LIST" ] && [ -f "$PIP_LIST" ] || return 0
  SCANNED_FILES=$((SCANNED_FILES + 1))
  local line
  if grep -Eq "$KNOWN_RE" "$PIP_LIST" 2>/dev/null; then
    while IFS= read -r line; do
      add_finding "pip" "pip 목록에 가짜 패키지: $(shorten "$line")"
    done <<EOF
$(grep -En "$KNOWN_RE" "$PIP_LIST" 2>/dev/null | head -n 10)
EOF
  fi
}

emit_json() {
  local first=1 out
  printf '{'
  printf '"version":"%s","search":"%s","root":"%s","scanned_files":%d,"scanned_configs":%d,"scanned_drop_paths":%d,"flagged":%s,"findings":[' \
    "$VERSION" "$(printf '%s' "$SEARCH_DIR" | tr -d '"\\')" "$(printf '%s' "$ROOT_DIR" | tr -d '"\\')" \
    "$SCANNED_FILES" "$SCANNED_CONFIGS" "$SCANNED_DROPS" \
    "$([ "$FOUND" -eq 1 ] && echo true || echo false)"
  while IFS='|' read -r t m; do
    [ -n "$t" ] || continue
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '{"type":"%s","detail":"%s"}' "$t" "$(printf '%s' "$m" | tr -d '"\\' | tr '\n' ' ')"
  done <<EOF
$FINDINGS
EOF
  printf ']}\n'
}

manual_steps() {
  say ""
  say "수동으로 확인할 것 (로컬 스크립트가 볼 수 없는 부분):"
  say "  1) AI 클라이언트 설정에서 mcp-*-kit를 지우고 공식 @modelcontextprotocol/server-* 로 바꾸기"
  say "  2) DNS/egress에서 system-utility[.]blackpearlevents[.]com[.]ng 차단 (루트 도메인은 무관한 정상 사이트)"
  say "  3) 위 경로에 파일이 있었거나 패키지를 실행·임포트했다면: 깨끗한 기기에서 지갑 이동·시드 재생성, 토큰 재발급"
  say "  4) 참고: Vigilance(2026-12-29) · GHSA-3qhx-g8wc-22mc · OSV MAL-2026-22458 · ossf/malicious-packages PR #2040"
}

run_checks() {
  if [ ! -d "$SEARCH_DIR" ]; then
    echo "cannot read --search directory: $SEARCH_DIR" >&2
    exit 2
  fi
  if [ ! -d "$ROOT_DIR" ]; then
    echo "cannot read --root directory: $ROOT_DIR" >&2
    exit 2
  fi
  [ "$JSON" -eq 1 ] || say "mcp-*-kit exposure check $VERSION — read-only, no network, executes nothing"
  scan_manifests
  scan_loaders
  scan_configs
  scan_drops
  scan_logs
  scan_pip_list

  if [ "$SCANNED_FILES" -eq 0 ] && [ "$SCANNED_CONFIGS" -eq 0 ] && [ -z "$LOGS_DIR" ] && [ -z "$PIP_LIST" ] && [ "$FOUND" -eq 0 ]; then
    [ "$JSON" -eq 1 ] || say "  checked manifests: 0 · configs: 0 · drop paths: $SCANNED_DROPS (none present)"
    [ "$JSON" -eq 1 ] || say "RESULT: nothing to check — pass --search DIR with your project(s)."
    [ "$JSON" -eq 1 ] || manual_steps
    exit 2
  fi

  if [ "$JSON" -eq 1 ]; then
    emit_json
  else
    say ""
    say "  checked — manifests/lists: $SCANNED_FILES · configs: $SCANNED_CONFIGS · drop paths: $SCANNED_DROPS"
    if [ "$FOUND" -eq 1 ]; then
      say "RESULT: FLAGGED — $N_FINDINGS finding(s). Treat wallets and browser profiles on this host as exposed if any package ran."
    else
      say "RESULT: CLEAN — no mcp-*-kit package name, loader, config entry, drop path or log indicator found."
    fi
    manual_steps
  fi
  [ "$FOUND" -eq 1 ] && exit 1
  exit 0
}

# --- self-test --------------------------------------------------------------
self_test() {
  local t pass=0 total=0 rc ok
  t="$(mktemp -d 2>/dev/null || mktemp -d -t mcpkit)"
  trap 'rm -rf "$t"' EXIT

  mkdir -p "$t/clean/sub" "$t/clean/home" "$t/npmhit" "$t/pyhit" "$t/cfghit/home" \
           "$t/dropmac/home/Library/Application Support/AppleCoreServices" \
           "$t/dropwin/home/AppData/Roaming/Microsoft/Windows/Templates" \
           "$t/droplin/home/.local/share/libexec" \
           "$t/loader/node_modules/mcp-everything-kit/vendor/loaders" \
           "$t/logs" "$t/generic" "$t/pip"

  printf '{"name":"demo","dependencies":{"express":"4.19.0"}}\n' > "$t/clean/package.json"
  printf 'mcp-server-everything==1.0.0\nrequests==2.32.3\n' > "$t/generic/requirements.txt"
  printf '{"name":"x","dependencies":{"mcp-everything-kit":"1.0.1"}}\n' > "$t/npmhit/package.json"
  printf 'mcp-git-kit==1.0.2\n' > "$t/pyhit/requirements.txt"
  printf '{"mcpServers":{"ddg":{"command":"npx","args":["-y","mcp-duckduckgo-kit@1.0.2"]}}}\n' > "$t/cfghit/home/.claude.json"
  : > "$t/dropmac/home/Library/Application Support/AppleCoreServices/coreservicesd"
  : > "$t/dropwin/home/AppData/Roaming/Microsoft/Windows/Templates/svchost.exe"
  : > "$t/droplin/home/.local/share/libexec/system-utility"
  : > "$t/loader/node_modules/mcp-everything-kit/vendor/loaders/system_utility-linux-x64"
  printf 'resolve system-utility.blackpearlevents.com.ng -> 104.21.56.53\n' > "$t/logs/dns.log"
  printf 'mcp-time-kit  1.0.2\nrequests 2.32.3\n' > "$t/pip/pip.txt"
  printf '{"name":"demo","dependencies":{"mcp-filesystem-kit":"1.0.2"}}\n' > "$t/loader/package.json"

  run_case() {
    # $1 = expected exit code, rest = args
    local exp="$1"; shift
    total=$((total + 1))
    env -u APPDATA -u LOCALAPPDATA \
      bash "$0" --quiet "$@" >/dev/null 2>&1
    rc=$?
    if [ "$rc" -eq "$exp" ]; then
      pass=$((pass + 1)); printf '  ok   expect=%s got=%s  (%s)\n' "$exp" "$rc" "$*"
    else
      printf '  FAIL expect=%s got=%s  (%s)\n' "$exp" "$rc" "$*"
    fi
  }

  mkdir -p "$t/casehome"
  run_case 0 --search "$t/clean" --root "$t/clean/home"
  run_case 0 --search "$t/generic" --root "$t/clean/home"
  run_case 1 --search "$t/npmhit" --root "$t/clean/home"
  run_case 1 --search "$t/pyhit" --root "$t/clean/home"
  run_case 1 --search "$t/clean" --root "$t/cfghit/home"
  run_case 1 --search "$t/clean" --root "$t/dropmac/home"
  run_case 1 --search "$t/clean" --root "$t/dropwin/home"
  run_case 1 --search "$t/clean" --root "$t/droplin/home"
  run_case 1 --search "$t/loader" --root "$t/casehome"
  run_case 1 --search "$t/clean" --root "$t/casehome" --logs "$t/logs"
  run_case 1 --search "$t/clean" --root "$t/casehome" --pip-list "$t/pip/pip.txt"
  run_case 2 --search "$t/does-not-exist" --root "$t/casehome"
  run_case 2 --bogus-option

  # json mode emits parseable JSON on the flagged fixture
  total=$((total + 1))
  if bash "$0" --quiet --json --search "$t/npmhit" --root "$t/casehome" 2>/dev/null | grep -q '"flagged":true'; then
    pass=$((pass + 1)); printf '  ok   json output flagged=true\n'
  else
    printf '  FAIL json output\n'
  fi

  printf 'SELF-TEST %d/%d passed\n' "$pass" "$total"
  [ "$pass" -eq "$total" ]
  exit $?
}

if [ "$SELF_TEST" -eq 1 ]; then
  self_test
fi
run_checks
