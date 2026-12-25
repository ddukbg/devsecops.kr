#!/usr/bin/env bash
# check_anacron_backdoor.sh — anacron upstream backdoor exposure check (CVE-2026-159651, GHSA-C8JF-MR46-QV4X)
#
# Read-only. Reads the local dpkg database (dpkg-query, or a dpkg status file under --root),
# the anacron binary, /tmp/anacron-* files and dpkg.log only.
# Makes NO network calls, changes NO files, does not run anacron.
#
# What it checks
#   1. Installed anacron version vs. the backdoor range (2.3-46 through 2.3-53, incl. 2.3-50ubuntu1)
#        affected : 2.3-46 .. 2.3-52, 2.3-53, 2.3-50ubuntu1
#        fixed    : 2.3-53.1 (Debian, 2026-12-24 revert), 2.3-53.1ubuntu1 (Ubuntu 27.04 proposed),
#                   2.3-50ubuntu1.1 (Ubuntu 26.10, in progress)
#        clear    : 2.3-45ubuntu1 and older (Ubuntu 26.04 LTS, 24.04, 22.04; Debian 12/13)
#   2. Binary marker: the base64 hash hidden in the err_msgs[] string inside the anacron binary
#      (AAAAAAABKCDX8... — see oss-security 2026/12/24/12). Version numbers can be backported, so
#      the binary is checked as well.
#   3. /tmp/anacron-* files:
#        contains "Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=" -> payload ran as root (HIGH)
#        exactly 4096 bytes -> trigger candidate (WARN)
#   4. dpkg.log history: whether an affected version was ever installed (informational)
#
# Exit codes: 0 = no action found, 1 = action needed (HIGH/WARN finding), 2 = cannot determine
#
# Usage
#   bash check_anacron_backdoor.sh
#   bash check_anacron_backdoor.sh --json
#   bash check_anacron_backdoor.sh --root /mnt/disk      # inspect a mounted disk
#   bash check_anacron_backdoor.sh --dpkg-version 2.3-50ubuntu1 --bin ./anacron --tmp ./tmp
#   bash check_anacron_backdoor.sh --self-test
#
# References (verified 2026-12-25 KST)
#   CVE.org / NVD CVE-2026-159651   https://www.cve.org/CVERecord?id=CVE-2026-159651
#   oss-security 2026/12/24/12      https://www.openwall.com/lists/oss-security/2026/12/24/12
#   oss-security follow-up 12/24/24 https://www.openwall.com/lists/oss-security/2026/12/24/24
#   Debian changelog 2.3-53.1      https://tracker.debian.org/media/packages/a/anacron/changelog-2.3-53.1
#   Launchpad #2194102              https://bugs.launchpad.net/ubuntu/+source/anacron/+bug/2194102

set -u

SCRIPT_VERSION="1.0.0"
CVE_ID="CVE-2026-159651"
MARKER_B64="AAAAAAABKCDX8"
MSGID_MARKER="Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0="

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0

OPT_ROOT=""
OPT_BIN=""
OPT_TMP=""
OPT_DPKG_LOG=""
OPT_DPKG_VERSION=""

FINDINGS=()
EXIT_CODE=0
DETERMINED=0

VERSION=""
VERSION_SOURCE=""
VERSION_STATUS="missing"
BIN_PATH=""
BIN_STATE="missing"
TMP_COUNT=0
TMP_MARKED=0
HISTORY_HITS=0
TARGET="/"

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' | tr -d '\r' | tr '\n' ' '
}

add_finding() { # id severity title detail
  local f="$1|$2|$3|$4" e
  for e in "${FINDINGS[@]:-}"; do [ "$e" = "$f" ] && return 0; done
  FINDINGS+=("$f")
  case "$2" in
    HIGH|WARN) if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=1; fi ;;
    INFO) : ;;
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
  echo "usage: $0 [--root DIR] [--bin PATH] [--tmp DIR] [--dpkg-log FILE] [--dpkg-version VER] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# ---------------------------------------------------------------- version logic
# Returns: vuln | fixed | not-affected | unknown
classify_version() {
  local raw="$1" up deb base
  raw="$(printf '%s' "$raw" | tr -d '[:space:]')"
  raw="${raw#*:}"                       # drop epoch
  up="${raw%-*}"
  deb="${raw##*-}"
  case "$up" in
    2.3) : ;;
    ""|"$raw") echo "unknown"; return ;;
    *) echo "unknown"; return ;;
  esac
  base="$(printf '%s' "$deb" | sed -E 's/^([0-9]+).*$/\1/')"
  case "$base" in ""|*[!0-9]*) echo "unknown"; return ;; esac
  if [ "$base" -lt 46 ]; then echo "not-affected"; return; fi
  if [ "$base" -gt 53 ]; then echo "fixed"; return; fi
  if [ "$base" -eq 53 ]; then
    case "$deb" in
      53.*) echo "fixed" ;;
      *) echo "vuln" ;;
    esac
    return
  fi
  if [ "$base" -eq 50 ]; then
    case "$deb" in
      50ubuntu1.*) echo "fixed" ;;
      *) echo "vuln" ;;
    esac
    return
  fi
  echo "vuln"
}

# ---------------------------------------------------------------- checks
read_version() { # sets VERSION, VERSION_SOURCE
  if [ -n "$OPT_DPKG_VERSION" ]; then
    VERSION="$OPT_DPKG_VERSION"; VERSION_SOURCE="option"; return 0
  fi
  if [ -n "$OPT_ROOT" ]; then
    local st="$OPT_ROOT/var/lib/dpkg/status"
    if [ -r "$st" ]; then
      VERSION="$(awk '
        /^Package: / { p = $2 }
        /^Status: /  { s = $0 }
        /^Version: / { if (p == "anacron" && s ~ /install ok installed/) print $2 }
      ' "$st" | head -n 1)"
      VERSION_SOURCE="status file"
      return 0
    fi
    return 0
  fi
  if command -v dpkg-query >/dev/null 2>&1; then
    local out
    out="$(dpkg-query -W -f='${Status}\t${Version}\n' anacron 2>/dev/null || true)"
    if printf '%s' "$out" | grep -q 'install ok installed'; then
      VERSION="$(printf '%s\n' "$out" | awk -F'\t' '{print $2}' | head -n 1)"
      VERSION_SOURCE="dpkg-query"
    fi
  fi
}

run_checks() {
  FINDINGS=()
  EXIT_CODE=0
  DETERMINED=0
  VERSION=""
  VERSION_SOURCE=""
  VERSION_STATUS="missing"
  BIN_STATE="missing"
  TMP_COUNT=0
  TMP_MARKED=0
  HISTORY_HITS=0

  # 1. package version
  read_version
  local bin tmpd log
  if [ -n "$OPT_BIN" ]; then bin="$OPT_BIN"; elif [ -n "$OPT_ROOT" ]; then bin="$OPT_ROOT/usr/sbin/anacron"; else bin="/usr/sbin/anacron"; fi
  if [ -n "$OPT_TMP" ]; then tmpd="$OPT_TMP"; elif [ -n "$OPT_ROOT" ]; then tmpd="$OPT_ROOT/tmp"; else tmpd="/tmp"; fi
  if [ -n "$OPT_DPKG_LOG" ]; then log="$OPT_DPKG_LOG"; else log="${OPT_ROOT}/var/log/dpkg.log"; fi

  if [ -n "$VERSION" ]; then
    DETERMINED=1
    VERSION_STATUS="$(classify_version "$VERSION")"
    case "$VERSION_STATUS" in
      vuln)
        add_finding "ANACRON-VULN-159651" "HIGH" \
          "anacron $VERSION contains the CVE-2026-159651 backdoor" \
          "Affected range 2.3-46 through 2.3-53 (incl. 2.3-50ubuntu1). Fixed: 2.3-53.1 (Debian), 2.3-53.1ubuntu1 (Ubuntu 27.04 proposed), 2.3-50ubuntu1.1 (Ubuntu 26.10, in progress). Checked via $VERSION_SOURCE."
        ;;
      fixed)
        add_finding "ANACRON-VERSION-FIXED" "INFO" \
          "anacron $VERSION is a fixed build" \
          "Checked via $VERSION_SOURCE."
        ;;
      not-affected)
        add_finding "ANACRON-VERSION-NOT-AFFECTED" "INFO" \
          "anacron $VERSION predates the backdoor" \
          "The backdoor arrived in 2.3-46 (2025-12-18). Checked via $VERSION_SOURCE."
        ;;
      *)
        add_finding "ANACRON-VERSION-UNKNOWN" "INFO" \
          "anacron version '$VERSION' could not be classified" \
          "Compare with 2.3-46 .. 2.3-53 (affected) and 2.3-53.1 (fixed) manually."
        if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=2; fi
        ;;
    esac
  fi

  # 2. binary marker
  if [ -e "$bin" ]; then
    DETERMINED=1
    BIN_PATH="$bin"
    if [ -r "$bin" ]; then
      if grep -aqF "$MARKER_B64" "$bin" 2>/dev/null; then
        BIN_STATE="marker found"
        add_finding "ANACRON-BACKDOOR-CODE" "HIGH" \
          "backdoor hash marker found in $bin" \
          "The binary contains the base64-encoded SHA-256 hash string from the backdoor. Even if the package version looks older or newer, this binary carries the backdoor code."
      else
        BIN_STATE="marker absent"
        add_finding "ANACRON-BINARY-CLEAN" "INFO" \
          "no backdoor marker in $bin" \
          "Searched for the literal prefix $MARKER_B64."
      fi
    else
      BIN_STATE="unreadable"
      add_finding "ANACRON-BINARY-UNREADABLE" "INFO" \
        "cannot read $bin" \
        "Re-run as root to read the anacron binary."
      if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=2; fi
    fi
  fi

  # 3. /tmp/anacron-* files
  local f size
  for f in "$tmpd"/anacron-*; do
    [ -e "$f" ] || continue
    TMP_COUNT=$((TMP_COUNT + 1))
    DETERMINED=1
    if grep -aqF "$MSGID_MARKER" "$f" 2>/dev/null; then
      TMP_MARKED=$((TMP_MARKED + 1))
      add_finding "ANACRON-TRIGGER-RAN" "HIGH" \
        "payload marker found in $f" \
        "This file holds the post-execution Message-ID marker the backdoor appends after the hash matches. Treat the host as compromised: isolate it, keep the file, rebuild. Removing the backdoor does not undo what the payload already ran."
    else
      size="$(wc -c < "$f" 2>/dev/null | tr -d ' ')"
      if [ "${size:-0}" = "4096" ]; then
        add_finding "ANACRON-TRIGGER-FILE" "WARN" \
          "4096-byte trigger candidate: $f" \
          "The backdoor looks for a /tmp/anacron-XXXXXXX file of exactly 4096 bytes. Hash it (sha256sum) and keep it for investigation; an attacker can delete the file, so a missing file does not rule out use."
      else
        add_finding "ANACRON-TMP-LEFTOVER" "INFO" \
          "anacron temp file present: $f (${size:-0} bytes)" \
          "Not 4096 bytes and no Message-ID marker. Normal anacron temp leftovers look like this."
      fi
    fi
  done

  # 4. dpkg.log history (informational only)
  if [ -r "$log" ]; then
    local line lver lstat
    while IFS= read -r line; do
      case "$line" in
        *" install anacron"*|*" upgrade anacron"*)
          lver="$(printf '%s\n' "$line" | awk '{print $NF}')"
          lstat="$(classify_version "${lver%%:*}")"
          if [ "$lstat" = "vuln" ] || [ "$lstat" = "unknown" ]; then
            if [ "$lstat" = "vuln" ]; then
              HISTORY_HITS=$((HISTORY_HITS + 1))
              if [ "$HISTORY_HITS" -eq 1 ]; then
                add_finding "ANACRON-HISTORY-AFFECTED" "INFO" \
                  "dpkg.log shows an affected version was installed ($lver)" \
                  "Look for /tmp/anacron-* markers and check whether the host was exposed while that version was installed. Rotating logs may not cover the whole period."
              fi
            fi
          fi
          ;;
      esac
    done < "$log"
  fi

  if [ "$TMP_COUNT" -eq 0 ] && [ "$VERSION_STATUS" = "missing" ] && [ "$BIN_STATE" = "missing" ]; then
    add_finding "ANACRON-NOT-FOUND" "INFO" \
      "anacron was not found on this system" \
      "No package version, no binary and no /tmp/anacron-* files, so there is nothing to act on. If you expected anacron here, point --root / --bin / --tmp at the right place."
  fi
}

# ---------------------------------------------------------------- output
result_word() {
  case "$EXIT_CODE" in
    0) echo "NO ACTION FOUND" ;;
    1) echo "ACTION NEEDED" ;;
    2) echo "CANNOT DETERMINE" ;;
    *) echo "UNKNOWN" ;;
  esac
}

print_text() {
  echo "check_anacron_backdoor.sh $SCRIPT_VERSION  —  $CVE_ID (anacron backdoor)"
  echo "target: ${TARGET}"
  if [ "$VERSION_STATUS" = "missing" ]; then
    echo "  anacron version : not found"
  else
    echo "  anacron version : $VERSION  [$VERSION_STATUS, $VERSION_SOURCE]"
  fi
  echo "  binary          : ${BIN_PATH:-not found}  (${BIN_STATE})"
  echo "  /tmp/anacron-*  : $TMP_COUNT file(s), $TMP_MARKED with payload marker"
  echo "  dpkg history    : $HISTORY_HITS affected install/upgrade line(s)"
  echo "findings:"
  if [ "${#FINDINGS[@]}" -eq 0 ]; then
    echo "  (none)"
  else
    local f id sev title detail
    for f in "${FINDINGS[@]}"; do
      IFS='|' read -r id sev title detail <<EOF
$f
EOF
      echo "  [$sev] $id  $title"
      echo "    $detail"
    done
  fi
  echo "RESULT: $(result_word) (exit $EXIT_CODE)"
}

print_json() {
  local first=1 f id sev title detail
  printf '{"tool":"check_anacron_backdoor.sh","version":"%s","cve":"%s","target":"%s",' \
    "$SCRIPT_VERSION" "$CVE_ID" "$(json_escape "$TARGET")"
  printf '"anacron_version":"%s","version_status":"%s","version_source":"%s",' \
    "$(json_escape "$VERSION")" "$VERSION_STATUS" "$(json_escape "$VERSION_SOURCE")"
  printf '"binary":"%s","binary_state":"%s","tmp_files":%s,"tmp_marked":%s,"history_hits":%s,"exit_code":%s,"findings":[' \
    "$(json_escape "$BIN_PATH")" "$BIN_STATE" "$TMP_COUNT" "$TMP_MARKED" "$HISTORY_HITS" "$EXIT_CODE"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev title detail <<EOF
$f
EOF
    if [ "$first" -eq 0 ]; then printf ','; fi
    first=0
    printf '{"id":"%s","severity":"%s","title":"%s","detail":"%s"}' \
      "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$title")" "$(json_escape "$detail")"
  done
  printf ']}\n'
}

# ---------------------------------------------------------------- self-test
selftest() {
  local pass=0 fail=0 tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t anacronx)"
  _t() { # name expected actual
    if [ "$2" = "$3" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: $1 (expected '$2', got '$3')"; fi
  }
  _has() { # id -> 1/0
    if has_finding "$1"; then echo 1; else echo 0; fi
  }
  _run() {
    FINDINGS=(); EXIT_CODE=0; DETERMINED=0
    run_checks
  }

  # version classification
  _t "2.3-46 vuln" vuln "$(classify_version 2.3-46)"
  _t "2.3-50ubuntu1 vuln" vuln "$(classify_version 2.3-50ubuntu1)"
  _t "2.3-53 vuln" vuln "$(classify_version 2.3-53)"
  _t "2.3-53.1 fixed" fixed "$(classify_version 2.3-53.1)"
  _t "2.3-53.1ubuntu1 fixed" fixed "$(classify_version 2.3-53.1ubuntu1)"
  _t "2.3-50ubuntu1.1 fixed" fixed "$(classify_version 2.3-50ubuntu1.1)"
  _t "2.3-45ubuntu1 not-affected" not-affected "$(classify_version 2.3-45ubuntu1)"
  _t "2.3-45 not-affected" not-affected "$(classify_version 2.3-45)"
  _t "2.3-43 not-affected" not-affected "$(classify_version 2.3-43)"
  _t "2.3-36 not-affected" not-affected "$(classify_version 2.3-36)"
  _t "2.3-54 fixed" fixed "$(classify_version 2.3-54)"
  _t "2.3-52 vuln" vuln "$(classify_version 2.3-52)"
  _t "epoch 1:2.3-53 vuln" vuln "$(classify_version 1:2.3-53)"
  _t "garbage unknown" unknown "$(classify_version not-a-version)"
  _t "other upstream unknown" unknown "$(classify_version 2.4-46)"
  _t "empty unknown" unknown "$(classify_version '')"

  # fixture 1: vulnerable version + marker binary + 4096-byte candidate
  mkdir -p "$tmp/f1/usr/sbin" "$tmp/f1/tmp"
  printf 'xxxx%syyyy' "$MARKER_B64" > "$tmp/f1/usr/sbin/anacron"
  head -c 4096 /dev/zero > "$tmp/f1/tmp/anacron-AbC1234"
  OPT_ROOT="$tmp/f1"; OPT_BIN=""; OPT_TMP=""; OPT_DPKG_LOG=""; OPT_DPKG_VERSION="2.3-53"; TARGET="$tmp/f1"
  _run
  _t "f1 exit 1" 1 "$EXIT_CODE"
  _t "f1 vuln finding" 1 "$(_has ANACRON-VULN-159651)"
  _t "f1 backdoor code" 1 "$(_has ANACRON-BACKDOOR-CODE)"
  _t "f1 trigger candidate" 1 "$(_has ANACRON-TRIGGER-FILE)"
  _t "f1 binary marker state" "marker found" "$BIN_STATE"

  # fixture 2: fixed version, clean binary, no tmp files -> exit 0
  mkdir -p "$tmp/f2/usr/sbin" "$tmp/f2/tmp"
  printf 'clean binary' > "$tmp/f2/usr/sbin/anacron"
  OPT_ROOT="$tmp/f2"; OPT_DPKG_VERSION="2.3-53.1"
  _run
  _t "f2 exit 0" 0 "$EXIT_CODE"
  _t "f2 version fixed" 1 "$(_has ANACRON-VERSION-FIXED)"
  _t "f2 binary clean" 1 "$(_has ANACRON-BINARY-CLEAN)"
  _t "f2 no vuln" 0 "$(_has ANACRON-VULN-159651)"

  # fixture 3: payload marker in /tmp/anacron-* -> HIGH
  mkdir -p "$tmp/f3/usr/sbin" "$tmp/f3/tmp"
  printf 'clean' > "$tmp/f3/usr/sbin/anacron"
  printf 'To: root\n%s\npayload\n' "$MSGID_MARKER" > "$tmp/f3/tmp/anacron-Zz9Qw8E"
  OPT_ROOT="$tmp/f3"; OPT_DPKG_VERSION="2.3-53.1"
  _run
  _t "f3 exit 1" 1 "$EXIT_CODE"
  _t "f3 trigger ran" 1 "$(_has ANACRON-TRIGGER-RAN)"
  _t "f3 tmp marked count" 1 "$TMP_MARKED"

  # fixture 4: Ubuntu 26.10 affected version, Ubuntu 27.04 fixed, 26.04 not affected
  mkdir -p "$tmp/f4/usr/sbin" "$tmp/f4/tmp"
  printf 'clean' > "$tmp/f4/usr/sbin/anacron"
  OPT_ROOT="$tmp/f4"; OPT_DPKG_VERSION="2.3-50ubuntu1"
  _run
  _t "f4 2.3-50ubuntu1 vuln" 1 "$(_has ANACRON-VULN-159651)"
  OPT_DPKG_VERSION="2.3-50ubuntu1.1"
  _run
  _t "f4 2.3-50ubuntu1.1 fixed" 1 "$(_has ANACRON-VERSION-FIXED)"
  OPT_DPKG_VERSION="2.3-45ubuntu1"
  _run
  _t "f4 2.3-45ubuntu1 not affected" 1 "$(_has ANACRON-VERSION-NOT-AFFECTED)"
  _t "f4 2.3-45ubuntu1 exit 0" 0 "$EXIT_CODE"

  # fixture 5: nothing found -> exit 0 (nothing to act on), unknown version -> exit 2
  mkdir -p "$tmp/f5/tmp"
  OPT_ROOT="$tmp/f5"; OPT_DPKG_VERSION=""
  _run
  _t "f5 exit 0" 0 "$EXIT_CODE"
  _t "f5 not found" 1 "$(_has ANACRON-NOT-FOUND)"
  OPT_DPKG_VERSION="not-a-version"
  _run
  _t "f5b unknown version exit 2" 2 "$EXIT_CODE"
  _t "f5b unknown version finding" 1 "$(_has ANACRON-VERSION-UNKNOWN)"
  OPT_DPKG_VERSION=""

  # fixture 6: dpkg status file under --root + dpkg.log history
  mkdir -p "$tmp/f6/var/lib/dpkg" "$tmp/f6/usr/sbin" "$tmp/f6/tmp" "$tmp/f6/var/log"
  cat > "$tmp/f6/var/lib/dpkg/status" <<'STATUS'
Package: anacron
Status: install ok installed
Version: 2.3-53
Description: cron-like program that doesn't go by time
STATUS
  printf 'clean' > "$tmp/f6/usr/sbin/anacron"
  printf '2025-12-19 10:00:00 install anacron:amd64 <none> 2.3-46\n2026-12-24 09:00:00 upgrade anacron:amd64 2.3-46 2.3-53.1\n' > "$tmp/f6/var/log/dpkg.log"
  OPT_ROOT="$tmp/f6"; OPT_DPKG_VERSION=""
  _run
  _t "f6 status version" "2.3-53" "$VERSION"
  _t "f6 status source" "status file" "$VERSION_SOURCE"
  _t "f6 history finding" 1 "$(_has ANACRON-HISTORY-AFFECTED)"
  _t "f6 history hits" 1 "$HISTORY_HITS"

  # fixture 7: explicit --bin/--tmp/--dpkg-version overrides
  mkdir -p "$tmp/f7"
  printf 'xx%s' "$MARKER_B64" > "$tmp/f7/anacron"
  head -c 4096 /dev/zero > "$tmp/f7/anacron-Qw12Er3"
  OPT_ROOT=""; OPT_BIN="$tmp/f7/anacron"; OPT_TMP="$tmp/f7"; OPT_DPKG_VERSION="2.3-53.1"
  _run
  _t "f7 override bin marker" 1 "$(_has ANACRON-BACKDOOR-CODE)"
  _t "f7 override tmp candidate" 1 "$(_has ANACRON-TRIGGER-FILE)"
  _t "f7 exit 1" 1 "$EXIT_CODE"
  OPT_BIN=""; OPT_TMP=""; OPT_DPKG_LOG=""; OPT_DPKG_VERSION=""

  # json output
  OPT_ROOT="$tmp/f1"; OPT_DPKG_VERSION="2.3-53"
  FINDINGS=(); EXIT_CODE=0; DETERMINED=0; run_checks
  local js
  js="$(print_json)"
  case "$js" in *'"findings"'*) pass=$((pass + 1)) ;; *) fail=$((fail + 1)); echo "  FAIL: json has findings key" ;; esac
  case "$js" in *'"exit_code":1'*) pass=$((pass + 1)) ;; *) fail=$((fail + 1)); echo "  FAIL: json exit_code" ;; esac
  if command -v python3 >/dev/null 2>&1; then
    if printf '%s' "$js" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["cve"]=="CVE-2026-159651"' >/dev/null 2>&1; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: json parses"; fi
  else
    pass=$((pass + 1))
  fi

  # script itself must not reference network tools
  if grep -qE '(^|[^a-zA-Z0-9_])(curl|wget|nc|ncat|socat|ssh|scp|ftp)[[:space:]]' "$0" 2>/dev/null; then
    fail=$((fail + 1)); echo "  FAIL: script mentions a network tool"
  else
    pass=$((pass + 1))
  fi

  rm -rf "$tmp" 2>/dev/null
  echo "SELFTEST: $pass passed, $fail failed ($((pass + fail)) checks)"
  [ "$fail" -eq 0 ]
}

# ---------------------------------------------------------------- main
main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --root) [ $# -ge 2 ] || die_usage; OPT_ROOT="$2"; shift 2 ;;
      --root=*) OPT_ROOT="${1#--root=}"; shift ;;
      --bin) [ $# -ge 2 ] || die_usage; OPT_BIN="$2"; shift 2 ;;
      --bin=*) OPT_BIN="${1#--bin=}"; shift ;;
      --tmp) [ $# -ge 2 ] || die_usage; OPT_TMP="$2"; shift 2 ;;
      --tmp=*) OPT_TMP="${1#--tmp=}"; shift ;;
      --dpkg-log) [ $# -ge 2 ] || die_usage; OPT_DPKG_LOG="$2"; shift 2 ;;
      --dpkg-log=*) OPT_DPKG_LOG="${1#--dpkg-log=}"; shift ;;
      --dpkg-version) [ $# -ge 2 ] || die_usage; OPT_DPKG_VERSION="$2"; shift 2 ;;
      --dpkg-version=*) OPT_DPKG_VERSION="${1#--dpkg-version=}"; shift ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '1,38p' "$0"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi

  if [ -n "$OPT_ROOT" ]; then TARGET="$OPT_ROOT"; elif [ -n "$OPT_BIN" ] || [ -n "$OPT_TMP" ]; then TARGET="(override)"; else TARGET="/"; fi

  run_checks
  if [ "$MODE_JSON" -eq 1 ]; then print_json
  elif [ "$MODE_QUIET" -eq 0 ]; then print_text; fi
  exit "$EXIT_CODE"
}

main "$@"
