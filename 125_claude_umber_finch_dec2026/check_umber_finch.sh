#!/usr/bin/env bash
# check_umber_finch.sh — read-only local check for Claude Desktop "umber-finch" artifacts (v1.0.0)
# Part of ddukbg/devsecops.kr · 125_claude_umber_finch_dec2026 (Post 125, 2026-12-29)
#
# What it does — READ ONLY, no network, no admin, changes nothing:
#   1. Finds Claude Desktop's resources folder (umber-finch.bin sits next to app.asar)
#   2. Reports whether resources/umber-finch.bin exists and its size
#   3. Counts umber-finch identifiers inside app.asar
#        umber-finch · umberFinch · sendUmberFinch · umberFinchAsk · device_check_token · 4002574122
#   4. Lists local trace files (umber-finch*.json) in the Claude user data folder and
#      "[umber-finch] worker forked" lines in its logs/
#
# Exit codes: 0 = no umber-finch artifacts found
#             1 = something was found (file, app.asar string, or trace file/log line)
#             2 = could not locate a Claude Desktop folder
#
# Env overrides (for custom installs or testing):
#   CLAUDE_RESOURCES_DIR   one dir, or several separated by ':'
#   CLAUDE_USER_DATA_DIR   one dir, or several separated by ':'
# Usage:
#   bash check_umber_finch.sh            # check this computer
#   bash check_umber_finch.sh --quiet    # exit code only
#   bash check_umber_finch.sh --self-test
#
# Note: having umber-finch.json (or even umber-finch.bin) does NOT by itself prove a report
# was collected — Anthropic's FAQ says the file is created before anything is collected, and
# Team/Enterprise plans never ran the check. A missing file is not proof either (logs rotate).
set -u

VERSION="1.0.0"
NEEDLES="umber-finch umberFinch sendUmberFinch umberFinchAsk device_check_token 4002574122"
QUIET=0
SELF_TEST=0

for a in "$@"; do
  case "$a" in
    --self-test) SELF_TEST=1 ;;
    --quiet|-q) QUIET=1 ;;
    --version) echo "check_umber_finch.sh $VERSION"; exit 0 ;;
    -h|--help) sed -n '2,28p' "$0"; exit 0 ;;
    *) echo "unknown option: $a (try --help)" >&2; exit 2 ;;
  esac
done

say() { [ "$QUIET" -eq 1 ] || printf '%s\n' "$*"; }

OS_NAME="$(uname -s 2>/dev/null || echo unknown)"

file_size() {
  if stat -c%s "$1" >/dev/null 2>&1; then stat -c%s "$1"
  elif stat -f%z "$1" >/dev/null 2>&1; then stat -f%z "$1"
  else wc -c < "$1" 2>/dev/null | tr -d ' '
  fi
}

count_in_file() { # needle file -> occurrences (0 if none)
  grep -a -o -F -- "$1" "$2" 2>/dev/null | wc -l | tr -d ' '
}

to_unix_path() { # best effort for Git Bash on Windows
  if command -v cygpath >/dev/null 2>&1; then cygpath -u "$1" 2>/dev/null || printf '%s' "$1"; else printf '%s' "$1"; fi
}

find_resources() {
  if [ -n "${CLAUDE_RESOURCES_DIR:-}" ]; then
    printf '%s\n' "$CLAUDE_RESOURCES_DIR" | tr ':' '\n'
    return 0
  fi
  case "$OS_NAME" in
    Darwin)
      printf '%s\n' "/Applications/Claude.app/Contents/Resources"
      printf '%s\n' "$HOME/Applications/Claude.app/Contents/Resources"
      ;;
    Linux)
      printf '%s\n' "/usr/lib/claude-desktop/resources"
      printf '%s\n' "/usr/share/claude-desktop/resources"
      printf '%s\n' "/opt/Claude/resources"
      printf '%s\n' "/opt/claude-desktop/resources"
      ;;
    MINGW*|MSYS*|CYGWIN*)
      if [ -n "${LOCALAPPDATA:-}" ]; then
        lap="$(to_unix_path "$LOCALAPPDATA")"
        for d in "$lap"/AnthropicClaude/app-*/resources "$lap"/Programs/Claude/resources "$lap"/Claude/resources; do
          [ -d "$d" ] && printf '%s\n' "$d"
        done
      fi
      ;;
  esac
}

find_userdata() {
  if [ -n "${CLAUDE_USER_DATA_DIR:-}" ]; then
    printf '%s\n' "$CLAUDE_USER_DATA_DIR" | tr ':' '\n'
    return 0
  fi
  case "$OS_NAME" in
    Darwin) printf '%s\n' "$HOME/Library/Application Support/Claude" ;;
    Linux) printf '%s\n' "$HOME/.config/Claude" ;;
    MINGW*|MSYS*|CYGWIN*)
      if [ -n "${APPDATA:-}" ]; then printf '%s\n' "$(to_unix_path "$APPDATA")/Claude"; fi
      ;;
  esac
}

FOUND=0
SCANNED=0
UD_SCANNED=0
TOTAL_HITS=0

scan_resources_dir() {
  res="$1"
  [ -d "$res" ] || return 0
  # recognise only a Claude Desktop resources folder
  if [ ! -f "$res/app.asar" ] && [ ! -f "$res/umber-finch.bin" ] && [ ! -f "$res/ion-dist.asar" ]; then
    return 0
  fi
  SCANNED=$((SCANNED + 1))
  folder="$(basename "$(dirname "$res")")"
  say "== resources: $res  [$folder]"

  bin="$res/umber-finch.bin"
  if [ -f "$bin" ]; then
    FOUND=1
    say "  [FOUND] umber-finch.bin  ($(file_size "$bin") bytes)"
  else
    say "  [ ok ]  umber-finch.bin not present"
  fi

  asar="$res/app.asar"
  if [ -f "$asar" ]; then
    say "  app.asar ($(file_size "$asar") bytes)"
    for n in $NEEDLES; do
      c="$(count_in_file "$n" "$asar")"
      TOTAL_HITS=$((TOTAL_HITS + c))
      if [ "$c" -gt 0 ]; then
        FOUND=1
        say "  [FOUND] $n x $c"
      else
        say "  [ ok ]  $n x 0"
      fi
    done
  else
    say "  [ -- ]  app.asar not found next to $res"
  fi
}

scan_userdata_dir() {
  du="$1"
  [ -d "$du" ] || return 0
  UD_SCANNED=$((UD_SCANNED + 1))
  say "== user data: $du"
  for f in umber-finch.json umber-finch-2.json umber-finch-3.json; do
    if [ -f "$du/$f" ]; then
      FOUND=1
      say "  [FOUND] $f ($(file_size "$du/$f") bytes)"
    else
      say "  [ ok ]  $f not present"
    fi
  done
  if [ -d "$du/logs" ]; then
    logs="$(grep -r -l -F -- "[umber-finch] worker forked" "$du/logs" 2>/dev/null | head -n 5)"
    if [ -n "$logs" ]; then
      FOUND=1
      say "  [FOUND] log line '[umber-finch] worker forked' in:"
      printf '%s\n' "$logs" | sed 's/^/           /'
      [ "$QUIET" -eq 1 ] || true
    else
      say "  [ ok ]  no '[umber-finch] worker forked' line under logs/"
    fi
  else
    say "  [ -- ]  no logs/ folder under $du"
  fi
}

run_check() {
  FOUND=0; SCANNED=0; UD_SCANNED=0; TOTAL_HITS=0
  say "Claude Desktop umber-finch check (read-only) · $VERSION"
  say "OS: $OS_NAME"

  RES_LIST="$(find_resources)"
  if [ -n "$RES_LIST" ]; then
    while IFS= read -r res; do
      [ -n "$res" ] || continue
      scan_resources_dir "$res"
    done <<EOF_RES
$RES_LIST
EOF_RES
  fi

  UD_LIST="$(find_userdata)"
  if [ -n "$UD_LIST" ]; then
    while IFS= read -r du; do
      [ -n "$du" ] || continue
      scan_userdata_dir "$du"
    done <<EOF_UD
$UD_LIST
EOF_UD
  fi

  if [ "$SCANNED" -eq 0 ] && [ "$UD_SCANNED" -eq 0 ]; then
    say "Could not locate Claude Desktop (no resources folder, no user data folder)."
    say "If it is installed elsewhere, set CLAUDE_RESOURCES_DIR=/path/to/resources and rerun."
    return 2
  fi

  say "----------------------------------------------------------------"
  say "scanned: resources=$SCANNED  user_data=$UD_SCANNED  app.asar string hits=$TOTAL_HITS"
  if [ "$FOUND" -eq 1 ]; then
    say "RESULT: umber-finch artifacts FOUND on this machine."
    say "  · Update Claude Desktop (20.3155.2+ stable; 20.9373.0+ latest; 19.39161.8+ staggered) to remove the inactive code."
    say "  · Seeing umber-finch.json or the file does not prove a report was collected (Anthropic Help Center FAQ)."
    return 1
  fi
  say "RESULT: no umber-finch file, app.asar string, or local trace found."
  say "  (Absence is not proof nothing ever ran: logs rotate and older builds may differ.)"
  return 0
}

if [ "$SELF_TEST" -eq 1 ]; then
  PASS=0; FAIL=0
  TMP="$(mktemp -d "${TMPDIR:-/tmp}/umber-finch-selftest.XXXXXX")" || { echo "mktemp failed" >&2; exit 2; }
  SELF="$0"
  check() { # name expected actual
    if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1";
    else FAIL=$((FAIL + 1)); printf 'FAIL  %s (expected %s, got %s)\n' "$1" "$2" "$3"; fi
  }

  # 1) clean synthetic install
  mkdir -p "$TMP/clean/resources" "$TMP/clean/userdata/logs"
  printf 'clean placeholder for app.asar\n' > "$TMP/clean/resources/app.asar"
  printf 'normal log line\n' > "$TMP/clean/userdata/logs/main.log"
  out="$(CLAUDE_RESOURCES_DIR="$TMP/clean/resources" CLAUDE_USER_DATA_DIR="$TMP/clean/userdata" bash "$SELF" 2>&1)"; rc=$?
  check "clean install exit 0" 0 "$rc"
  case "$out" in *"[FOUND]"*) r=found ;; *) r=none ;; esac
  check "clean install has no FOUND line" none "$r"

  # 2) hit synthetic install
  mkdir -p "$TMP/hit/resources" "$TMP/hit/userdata/logs"
  printf 'aa umber-finch bb umberFinch cc sendUmberFinch dd umberFinchAsk ee device_check_token ff 4002574122\n' > "$TMP/hit/resources/app.asar"
  printf '0123456789abcdef' > "$TMP/hit/resources/umber-finch.bin"
  printf '{}' > "$TMP/hit/userdata/umber-finch.json"
  printf 'x [umber-finch] worker forked y\n' > "$TMP/hit/userdata/logs/main.log"
  out="$(CLAUDE_RESOURCES_DIR="$TMP/hit/resources" CLAUDE_USER_DATA_DIR="$TMP/hit/userdata" bash "$SELF" 2>&1)"; rc=$?
  check "hit install exit 1" 1 "$rc"
  case "$out" in *"[FOUND] umber-finch.bin"*) r=y ;; *) r=n ;; esac
  check "hit reports umber-finch.bin" y "$r"
  case "$out" in *"[FOUND] device_check_token x 1"*) r=y ;; *) r=n ;; esac
  check "hit counts device_check_token" y "$r"
  case "$out" in *"[FOUND] umber-finch.json"*) r=y ;; *) r=n ;; esac
  check "hit reports umber-finch.json" y "$r"
  case "$out" in *"worker forked"*) r=y ;; *) r=n ;; esac
  check "hit reports log line" y "$r"

  # 3) only user-data trace, no resources folder
  mkdir -p "$TMP/ud/userdata"
  printf '{}' > "$TMP/ud/userdata/umber-finch.json"
  out="$(CLAUDE_RESOURCES_DIR="$TMP/ud/none" CLAUDE_USER_DATA_DIR="$TMP/ud/userdata" bash "$SELF" --quiet 2>&1)"; rc=$?
  check "userdata-only hit exit 1" 1 "$rc"

  # 4) nothing found at all -> exit 2
  CLAUDE_RESOURCES_DIR="$TMP/nope/resources" CLAUDE_USER_DATA_DIR="$TMP/nope/userdata" bash "$SELF" --quiet >/dev/null 2>&1; rc=$?
  check "no Claude folder exit 2" 2 "$rc"

  # 5) app.asar string-only hit (file removed in 20.3155.2)
  mkdir -p "$TMP/str/resources" "$TMP/str/userdata"
  printf '... "device_check_token" ...' > "$TMP/str/resources/app.asar"
  CLAUDE_RESOURCES_DIR="$TMP/str/resources" CLAUDE_USER_DATA_DIR="$TMP/str/userdata" bash "$SELF" --quiet >/dev/null 2>&1; rc=$?
  check "app.asar string-only exit 1" 1 "$rc"

  # 6) --version
  out="$(bash "$SELF" --version 2>&1)"
  case "$out" in *"$VERSION"*) r=y ;; *) r=n ;; esac
  check "--version prints version" y "$r"

  rm -rf "$TMP"
  echo "----------------------------------------------------------------"
  echo "self-test: $PASS passed, $FAIL failed"
  [ "$FAIL" -eq 0 ] && exit 0 || exit 1
fi

run_check
exit $?
