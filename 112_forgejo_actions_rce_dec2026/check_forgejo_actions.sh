#!/usr/bin/env bash
# check_forgejo_actions.sh — CVE-2026-159194 / GHSA-vvr4-4jjm-86rw
# Forgejo Actions: non-branch PR base -> pull_request_target workflow with repository secrets
#
# Read-only. Reads local package DB / app.ini / compose / workflow files under
# --root (or explicit paths). Makes NO network calls, changes NO files and
# writes NO files. The forgejo binary is never executed; the version comes from
# --forgejo-version, the dpkg status file, or --compose.
#
# Checks (mapped to the advisory)
#   A. Forgejo version (affected: < 15.0.15, and 16.0.0 .. 17.0.4; fixed: 15.0.15 LTS / 17.0.5 stable)
#       VER-VULN                   version is in the affected range for CVE-2026-159194
#       VER-EOL16                  16.x reached end of life (2026-10-29) and gets NO patch -> move to 17.0.5
#       VER-FIXED                  15.0.15+ (15.x LTS) or 17.0.5+ (stable)
#       VER-UNKNOWN                no version found (pass --forgejo-version / --compose / --root)
#   B. app.ini ([actions] / [service])
#       CFG-ACTIONS-ENABLED        Actions enabled (default true since Forgejo v1.21)
#       CFG-ACTIONS-DISABLED       [actions] ENABLED=false (temporary mitigation)
#       CFG-REGISTRATION-OPEN      self-registration open (DISABLE_REGISTRATION is not true)
#       CFG-REGISTRATION-CLOSED    [service] DISABLE_REGISTRATION=true
#       CFG-APPINI-NOT-FOUND       app.ini not found (defaults assumed: Actions ON, registration open)
#   C. Exposure verdict (only when the version is vulnerable)
#       EXPOSURE-OPEN-REGISTRATION HIGH: Actions ON + open registration -> anyone can register and exploit
#       EXPOSURE-ACCOUNT           WARN: Actions ON + closed registration -> any signed-in account can exploit
#       MITIGATION-ACTIONS-OFF     INFO: Actions OFF (temporary mitigation; re-enable only after upgrade)
#   D. Workflow files (--workflows DIR, optional)
#       WF-PULL-REQUEST-TARGET     workflow file uses pull_request_target (the event abused here)
#       WF-PRT-SECRETS              a pull_request_target workflow references secrets.*
#       WF-NONE                     no pull_request_target workflow found
#
# Exit codes: 0 = no HIGH/WARN finding, 1 = finding (HIGH/WARN), 2 = bad option / root not found
#
# Usage
#   bash check_forgejo_actions.sh
#   bash check_forgejo_actions.sh --root / --json
#   bash check_forgejo_actions.sh --forgejo-version 17.0.4
#   bash check_forgejo_actions.sh --app-ini /etc/forgejo/app.ini --compose /srv/forgejo/docker-compose.yml
#   bash check_forgejo_actions.sh --workflows /srv/git/repo/.forgejo/workflows
#   bash check_forgejo_actions.sh --quiet
#   bash check_forgejo_actions.sh --self-test
#
# References (verified 2026-12-27 KST)
#   GHSA-vvr4-4jjm-86rw  https://github.com/advisories/GHSA-vvr4-4jjm-86rw
#   CVE-2026-159194      https://www.cve.org/CVERecord?id=CVE-2026-159194
#   NVD                  https://nvd.nist.gov/vuln/detail/CVE-2026-159194
#   Forgejo advisory #66 https://codeberg.org/forgejo/security-announcements/issues/66
#   17.0.5 notes         https://codeberg.org/forgejo/forgejo/src/branch/forgejo/release-notes-published/17.0.5.md
#   15.0.15 notes        https://codeberg.org/forgejo/forgejo/src/branch/forgejo/release-notes-published/15.0.15.md
#   Releases             https://forgejo.org/releases/
#   Actions admin guide  https://forgejo.org/docs/latest/admin/actions/
#   CCB Belgium          https://ccb.belgium.be/advisories/warning-critical-vulnerability-forgejo-exploited-wild-patch-immediately
#   Companion CVEs       CVE-2026-159195 (6.3) · CVE-2026-159196 (3.7) · CVE-2026-159197 (4.2)

set -u

SCRIPT_VERSION="1.0.0"
FIXED_LTS="15.0.15"
FIXED_STABLE="17.0.5"
EOL_LINE="16.0.0"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="/"
OPT_APP_INI=""
OPT_FORGEJO_VERSION=""
OPT_COMPOSE=""
OPT_WORKFLOWS=""

FINDINGS=()
EXIT_CODE=0
VULN_FLAG=0
VERSION=""
VERSION_SRC="none"
APPINI_PATH=""

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\r' | tr '\n' ' '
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

die_usage() {
  echo "usage: $0 [--root DIR] [--app-ini FILE] [--forgejo-version VER] [--compose FILE] [--workflows DIR] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# strip leading v, epoch, then take the leading dotted numeric part:
# "v17.0.4-rootless" -> 17.0.4, "1:15.0.14-1" -> 15.0.14
extract_base() {
  local v="$1"
  v="${v#v}"
  v="${v#*:}"
  v="${v#*:}"
  printf '%s\n' "$v" | sed -nE 's/^([0-9]+(\.[0-9]+)*).*/\1/p'
}

num() {
  local n="${1:-0}"
  n="${n%%[!0-9]*}"
  [ -n "$n" ] || n=0
  printf '%s' "$((10#$n))"
}

vercmp() { # a b -> -1 | 0 | 1
  local a b i x y
  a="${1%%-*}"; b="${2%%-*}"
  a="${a%%+*}"; b="${b%%+*}"
  local -a A B
  IFS='.' read -r -a A <<< "$a"
  IFS='.' read -r -a B <<< "$b"
  for i in 0 1 2 3; do
    x=$(num "${A[$i]:-0}")
    y=$(num "${B[$i]:-0}")
    if [ "$x" -gt "$y" ]; then echo 1; return 0; fi
    if [ "$x" -lt "$y" ]; then echo -1; return 0; fi
  done
  echo 0
}

is_false() {
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')" in
    false|0|no|off) return 0 ;;
    *) return 1 ;;
  esac
}

is_true() {
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')" in
    true|1|yes|on) return 0 ;;
    *) return 1 ;;
  esac
}

# ---------------------------------------------------------------- version sources
read_dpkg_forgejo() {
  local f="$OPT_ROOT/var/lib/dpkg/status" name="" ver="" st="" line
  [ -r "$f" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      Package:*) name="${line#Package: }" ;;
      Version:*) ver="${line#Version: }" ;;
      Status:*) st="${line#Status: }" ;;
      "")
        if [ "$name" = "forgejo" ] && [ -n "$ver" ]; then
          case "$st" in
            *"install ok installed"*|"") printf '%s' "$ver"; return 0 ;;
          esac
        fi
        name=""; ver=""; st=""
        ;;
    esac
  done < "$f"
  if [ "$name" = "forgejo" ] && [ -n "$ver" ]; then
    case "$st" in
      *"install ok installed"*|"") printf '%s' "$ver"; return 0 ;;
    esac
  fi
  return 0
}

read_compose_forgejo() { # file -> prints tag
  local f="$1" tag=""
  [ -r "$f" ] || return 0
  tag=$(grep -E 'forgejo/forgejo:[^[:space:]"'"'"']+' "$f" 2>/dev/null | head -1 \
        | sed -nE 's/.*forgejo\/forgejo:([^[:space:]"'"'"']+).*/\1/p')
  if [ -z "$tag" ]; then
    tag=$(grep -E 'FORGEJO_VERSION[[:space:]]*[:=]' "$f" 2>/dev/null | head -1 \
          | sed -nE 's/.*FORGEJO_VERSION[[:space:]]*[:=][[:space:]]*"?([^"[:space:]]+).*/\1/p')
  fi
  printf '%s' "$tag"
}

pick_version() {
  local v=""
  if [ -n "$OPT_FORGEJO_VERSION" ]; then
    VERSION="$OPT_FORGEJO_VERSION"; VERSION_SRC="flag"; return 0
  fi
  v=$(read_dpkg_forgejo)
  if [ -n "$v" ]; then
    VERSION="$v"; VERSION_SRC="dpkg"; return 0
  fi
  if [ -n "$OPT_COMPOSE" ]; then
    v=$(read_compose_forgejo "$OPT_COMPOSE")
    if [ -n "$v" ]; then
      VERSION="$v"; VERSION_SRC="compose"; return 0
    fi
  fi
  return 0
}

# ---------------------------------------------------------------- app.ini
find_app_ini() {
  local c
  if [ -n "$OPT_APP_INI" ]; then
    [ -r "$OPT_APP_INI" ] && APPINI_PATH="$OPT_APP_INI"
    return 0
  fi
  for c in \
    "$OPT_ROOT/etc/forgejo/app.ini" \
    "$OPT_ROOT/etc/forgejo/custom/conf/app.ini" \
    "$OPT_ROOT/var/lib/forgejo/custom/conf/app.ini" \
    "$OPT_ROOT/opt/forgejo/custom/conf/app.ini" \
    "$OPT_ROOT/usr/local/etc/forgejo/app.ini"; do
    if [ -r "$c" ]; then APPINI_PATH="$c"; return 0; fi
  done
  return 0
}

ini_get() { # file section key  (prints value, exit 1 when key absent)
  awk -v want_sec="$2" -v want_key="$3" '
    BEGIN { sec=""; key=tolower(want_key); found=0 }
    /^[[:space:]]*[#;]/ { next }
    /^[[:space:]]*\[/ {
      line=$0
      sub(/^[[:space:]]*\[/, "", line)
      sub(/\].*$/, "", line)
      sec=tolower(line); gsub(/[[:space:]]/, "", sec)
      next
    }
    {
      line=$0
      pos=index(line, "=")
      if (pos == 0) next
      k=substr(line, 1, pos-1); v=substr(line, pos+1)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", k); k=tolower(k)
      if (sec == tolower(want_sec) && k == key) {
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
        sub(/[[:space:]]+[;#].*$/, "", v)
        gsub(/^"|"$/, "", v)
        print v
        found=1
        exit 0
      }
    }
    END { if (!found) exit 1 }
  ' "$1" 2>/dev/null
}

# ---------------------------------------------------------------- checks
check_version() {
  local base cmp
  VULN_FLAG=0
  if [ -z "$VERSION" ]; then
    add_finding "VER-UNKNOWN" "WARN" "Forgejo version could not be determined" \
      "pass --forgejo-version VER (e.g. 17.0.4), --compose FILE, or --root at the host (dpkg package 'forgejo')"
    return 0
  fi
  base=$(extract_base "$VERSION")
  if [ -z "$base" ]; then
    add_finding "VER-UNKNOWN" "WARN" "Could not parse Forgejo version '$VERSION'" \
      "expected a dotted version such as 17.0.4 or 15.0.14 (got '$VERSION' via $VERSION_SRC)"
    return 0
  fi

  if [ "$(vercmp "$base" "$FIXED_STABLE")" -ge 0 ]; then
    add_finding "VER-FIXED" "INFO" "Forgejo $base includes the CVE-2026-159194 fix" \
      "$base >= $FIXED_STABLE (stable) — PR base must be a named branch (PR #15767); source: $VERSION_SRC"
    return 0
  fi
  if [ "$(vercmp "$base" "$EOL_LINE")" -ge 0 ]; then
    VULN_FLAG=1
    add_finding "VER-VULN" "HIGH" "Forgejo $base is affected by CVE-2026-159194" \
      "$base is 16.0.0~17.0.4 — non-branch PR base runs pull_request_target workflows with repository secrets; fixed in $FIXED_STABLE (stable) or $FIXED_LTS (15.x LTS); source: $VERSION_SRC"
    case "$base" in
      16.*)
        add_finding "VER-EOL16" "HIGH" "Forgejo 16.x is end-of-life and gets no patch" \
          "16.x reached EOL on 2026-10-29 (forgejo.org/releases); move $base to $FIXED_STABLE (or $FIXED_LTS if you are on 15 LTS)" ;;
    esac
    return 0
  fi
  if [ "$(vercmp "$base" "$FIXED_LTS")" -ge 0 ]; then
    add_finding "VER-FIXED" "INFO" "Forgejo $base includes the CVE-2026-159194 fix (15.x LTS)" \
      "$base >= $FIXED_LTS (15.x LTS, supported until 2027-07-15) — PR base must be a named branch; source: $VERSION_SRC"
    return 0
  fi
  VULN_FLAG=1
  cmp="$base"
  add_finding "VER-VULN" "HIGH" "Forgejo $cmp is affected by CVE-2026-159194" \
    "$cmp < $FIXED_LTS — non-branch PR base runs pull_request_target workflows with repository secrets; upgrade to $FIXED_LTS (15.x LTS) or $FIXED_STABLE (stable); source: $VERSION_SRC"
}

check_config() {
  local actions_val reg_val actions_on=1 reg_open=1
  find_app_ini
  if [ -n "$APPINI_PATH" ]; then
    actions_val=$(ini_get "$APPINI_PATH" actions ENABLED) || actions_val=""
    reg_val=$(ini_get "$APPINI_PATH" service DISABLE_REGISTRATION) || reg_val=""
    if [ -z "$actions_val" ]; then
      actions_on=1
      add_finding "CFG-ACTIONS-ENABLED" "INFO" "Actions is enabled (default true since Forgejo v1.21)" \
        "$APPINI_PATH has no [actions] ENABLED=false — the default applies"
    elif is_false "$actions_val"; then
      actions_on=0
      add_finding "CFG-ACTIONS-DISABLED" "INFO" "Actions is disabled in app.ini" \
        "$APPINI_PATH: [actions] ENABLED=$actions_val"
    else
      actions_on=1
      add_finding "CFG-ACTIONS-ENABLED" "INFO" "Actions is enabled in app.ini" \
        "$APPINI_PATH: [actions] ENABLED=$actions_val"
    fi
    if [ -z "$reg_val" ] || is_false "$reg_val"; then
      reg_open=1
      add_finding "CFG-REGISTRATION-OPEN" "INFO" "Self-registration is open" \
        "$APPINI_PATH: [service] DISABLE_REGISTRATION is not true"
    else
      reg_open=0
      add_finding "CFG-REGISTRATION-CLOSED" "INFO" "Self-registration is closed" \
        "$APPINI_PATH: [service] DISABLE_REGISTRATION=$reg_val"
    fi
  else
    add_finding "CFG-APPINI-NOT-FOUND" "INFO" "app.ini not found under $OPT_ROOT" \
      "defaults assumed: Actions enabled (v1.21+), self-registration open — pass --app-ini PATH to check the real file"
    add_finding "CFG-ACTIONS-ENABLED" "INFO" "Actions is enabled (default true since Forgejo v1.21)" \
      "no app.ini read — default applies"
    add_finding "CFG-REGISTRATION-OPEN" "INFO" "Self-registration is treated as open" \
      "no app.ini read — default applies (DISABLE_REGISTRATION=false)"
  fi

  [ "$VULN_FLAG" -eq 1 ] || return 0
  if [ "$actions_on" -eq 0 ]; then
    add_finding "MITIGATION-ACTIONS-OFF" "INFO" "Actions is disabled — temporary mitigation in place" \
      "keep it off until upgraded to $FIXED_LTS or $FIXED_STABLE; then check PRs whose base is not a real branch and rotate reachable secrets"
  elif [ "$reg_open" -eq 1 ]; then
    add_finding "EXPOSURE-OPEN-REGISTRATION" "HIGH" "Exploitable now: vulnerable version + Actions enabled + open registration" \
      "anyone can register and open the two pull requests (CVE-2026-159194, CVSS 3.1 9.9) — upgrade now, or set [actions] ENABLED=false and restart"
  else
    add_finding "EXPOSURE-ACCOUNT" "WARN" "Vulnerable with Actions enabled; any signed-in account can exploit" \
      "closed registration narrows the attacker to existing accounts — upgrade now, or set [actions] ENABLED=false and restart"
  fi
}

check_workflows() {
  [ -n "$OPT_WORKFLOWS" ] || return 0
  local f list="" n=0 sec_list="" sec_n=0 shown=""
  for f in "$OPT_WORKFLOWS"/*.yml "$OPT_WORKFLOWS"/*.yaml; do
    [ -r "$f" ] || continue
    if grep -q 'pull_request_target' "$f" 2>/dev/null; then
      list="$list $f"; n=$((n + 1))
      if grep -Eq 'secrets\.' "$f" 2>/dev/null; then
        sec_list="$sec_list $f"; sec_n=$((sec_n + 1))
      fi
    fi
  done
  if [ "$n" -eq 0 ]; then
    add_finding "WF-NONE" "INFO" "No pull_request_target workflow found in $OPT_WORKFLOWS" \
      "CVE-2026-159194 is triggered through pull_request_target; pull_request workflows do not get repository secrets"
    return 0
  fi
  shown=$(printf '%s' "$list" | tr ' ' '\n' | grep -v '^$' | head -3 | tr '\n' ' ' | sed 's/ $//')
  if [ "$VULN_FLAG" -eq 1 ]; then
    add_finding "WF-PULL-REQUEST-TARGET" "WARN" "$n workflow file(s) use pull_request_target" \
      "$shown — reachable by a crafted PR base until upgraded to $FIXED_LTS / $FIXED_STABLE"
    if [ "$sec_n" -gt 0 ]; then
      add_finding "WF-PRT-SECRETS" "WARN" "$sec_n pull_request_target workflow(s) reference secrets.*" \
        "these are the secrets an attacker-supplied workflow gets on an affected version — rotate them after upgrading"
    fi
  else
    add_finding "WF-PULL-REQUEST-TARGET" "INFO" "$n workflow file(s) use pull_request_target" \
      "$shown — normal use once the PR base must be a named branch ($FIXED_LTS / $FIXED_STABLE)"
    if [ "$sec_n" -gt 0 ]; then
      add_finding "WF-PRT-SECRETS" "INFO" "$sec_n pull_request_target workflow(s) reference secrets.*" \
        "$(printf '%s' "$sec_list" | cut -c1-140)"
    fi
  fi
}

# ---------------------------------------------------------------- output
counts() { # severity
  local sev="$1" f n=0
  for f in "${FINDINGS[@]:-}"; do
    case "$f" in *"|$sev|"*) n=$((n + 1)) ;; esac
  done
  printf '%s' "$n"
}

print_human() {
  local f id sev title detail
  echo "check_forgejo_actions.sh v$SCRIPT_VERSION — CVE-2026-159194 read-only check (no network)"
  echo "root: $OPT_ROOT   version: ${VERSION:-none} ($VERSION_SRC)   app.ini: ${APPINI_PATH:-not found}"
  if [ "${#FINDINGS[@]}" -eq 0 ]; then
    echo "OK — no finding"
    return 0
  fi
  for f in "${FINDINGS[@]}"; do
    id=${f%%|*}; f=${f#*|}
    sev=${f%%|*}; f=${f#*|}
    title=${f%%|*}; detail=${f#*|}
    echo "[$sev] $id — $title"
    echo "        $detail"
  done
  echo "findings: HIGH=$(counts HIGH) WARN=$(counts WARN) INFO=$(counts INFO)"
}

print_json() {
  local f id sev title detail first=1
  printf '{"script":"check_forgejo_actions.sh","version":"%s","read_only":true,"network":false,"cve":"CVE-2026-159194","ghsa":"GHSA-vvr4-4jjm-86rw","root":"%s","forgejo_version":"%s","version_source":"%s","app_ini":"%s","exit_code":%s,"counts":{"HIGH":%s,"WARN":%s,"INFO":%s},"findings":[' \
    "$SCRIPT_VERSION" "$(json_escape "$OPT_ROOT")" "$(json_escape "$VERSION")" "$(json_escape "$VERSION_SRC")" "$(json_escape "$APPINI_PATH")" "$EXIT_CODE" "$(counts HIGH)" "$(counts WARN)" "$(counts INFO)"
  for f in "${FINDINGS[@]:-}"; do
    [ -n "$f" ] || continue
    id=${f%%|*}; f=${f#*|}
    sev=${f%%|*}; f=${f#*|}
    title=${f%%|*}; detail=${f#*|}
    [ "$first" -eq 1 ] || printf ','
    first=0
    printf '{"id":"%s","severity":"%s","title":"%s","detail":"%s"}' \
      "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$title")" "$(json_escape "$detail")"
  done
  printf ']}\n'
}

print_quiet() {
  local f
  for f in "${FINDINGS[@]:-}"; do
    [ -n "$f" ] || continue
    printf '%s\n' "${f%%|*}"
  done
}

run_checks() {
  FINDINGS=()
  EXIT_CODE=0
  VULN_FLAG=0
  VERSION=""
  VERSION_SRC="none"
  APPINI_PATH=""
  pick_version
  check_version
  check_config
  check_workflows
  return 0
}

# ---------------------------------------------------------------- self-test
st_pass=0
st_fail=0
st_ok() { # name cond
  if [ "$2" = "0" ]; then st_pass=$((st_pass + 1)); else st_fail=$((st_fail + 1)); echo "SELFTEST FAIL: $1"; fi
}

test_rc() { # name expected actual
  [ "$3" = "$2" ]; st_ok "$1 (rc expected $2 got $3)" "$?"
}

has_id() { # name out id
  printf '%s\n' "$2" | grep -qx "$3"; st_ok "$1 has $3" "$?"
}

hasnt_id() { # name out id
  printf '%s\n' "$2" | grep -qx "$3"; [ $? -ne 0 ]; st_ok "$1 lacks $3" "$?"
}

mk_ini() { # root content
  mkdir -p "$1/etc/forgejo"
  printf '%b' "$2" > "$1/etc/forgejo/app.ini"
}

mk_dpkg() { # root name version
  mkdir -p "$1/var/lib/dpkg"
  printf 'Package: %s\nStatus: install ok installed\nArchitecture: amd64\nVersion: %s\n\n' "$2" "$3" >> "$1/var/lib/dpkg/status"
}

selftest() {
  local tmp rc out
  tmp=$(mktemp -d 2>/dev/null || echo "/tmp/chk112_$$")
  mkdir -p "$tmp"
  trap 'rm -rf "$tmp"' RETURN

  # T1: empty root -> unknown version rc1
  mkdir -p "$tmp/t1/root"
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --quiet 2>/dev/null) || rc=$?
  test_rc "empty root rc1" 1 "$rc"
  has_id "empty root" "$out" "VER-UNKNOWN"
  has_id "empty root appini" "$out" "CFG-APPINI-NOT-FOUND"

  # T2: fixed boundaries
  mkdir -p "$tmp/t2/root"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 17.0.5 --quiet 2>/dev/null) || rc=$?
  test_rc "17.0.5 rc0" 0 "$rc"
  has_id "17.0.5" "$out" "VER-FIXED"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 17.0.6 --quiet 2>/dev/null) || rc=$?
  test_rc "17.0.6 rc0" 0 "$rc"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 15.0.15 --quiet 2>/dev/null) || rc=$?
  test_rc "15.0.15 rc0" 0 "$rc"
  has_id "15.0.15" "$out" "VER-FIXED"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 15.0.16 --quiet 2>/dev/null) || rc=$?
  test_rc "15.0.16 rc0" 0 "$rc"

  # T3: vulnerable boundaries
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 15.0.14 --quiet 2>/dev/null) || rc=$?
  test_rc "15.0.14 rc1" 1 "$rc"
  has_id "15.0.14" "$out" "VER-VULN"
  has_id "15.0.14 exposure" "$out" "EXPOSURE-OPEN-REGISTRATION"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 17.0.4 --quiet 2>/dev/null) || rc=$?
  test_rc "17.0.4 rc1" 1 "$rc"
  has_id "17.0.4" "$out" "VER-VULN"
  hasnt_id "17.0.4 not eol16" "$out" "VER-EOL16"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 17.0.0 --quiet 2>/dev/null) || rc=$?
  test_rc "17.0.0 rc1" 1 "$rc"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 15.0.0 --quiet 2>/dev/null) || rc=$?
  test_rc "15.0.0 rc1" 1 "$rc"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 14.0.3 --quiet 2>/dev/null) || rc=$?
  test_rc "14.0.3 rc1" 1 "$rc"

  # T4: 16.x EOL
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 16.0.7 --quiet 2>/dev/null) || rc=$?
  test_rc "16.0.7 rc1" 1 "$rc"
  has_id "16.0.7 vuln" "$out" "VER-VULN"
  has_id "16.0.7 eol" "$out" "VER-EOL16"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --forgejo-version 16.0.0 --quiet 2>/dev/null) || rc=$?
  has_id "16.0.0 eol" "$out" "VER-EOL16"

  # T5: dpkg detection
  mkdir -p "$tmp/t5/root"
  mk_dpkg "$tmp/t5/root" forgejo "17.0.4"
  rc=0; out=$(bash "$0" --root "$tmp/t5/root" --quiet 2>/dev/null) || rc=$?
  test_rc "dpkg 17.0.4 rc1" 1 "$rc"
  has_id "dpkg 17.0.4" "$out" "VER-VULN"
  mkdir -p "$tmp/t5b/root"
  mk_dpkg "$tmp/t5b/root" forgejo "1:15.0.15-1"
  rc=0; out=$(bash "$0" --root "$tmp/t5b/root" --quiet 2>/dev/null) || rc=$?
  test_rc "dpkg 15.0.15 rc0" 0 "$rc"
  has_id "dpkg 15.0.15" "$out" "VER-FIXED"

  # T6: compose detection
  mkdir -p "$tmp/t6/root"
  printf 'services:\n  forgejo:\n    image: codeberg.org/forgejo/forgejo:17.0.4-rootless\n' > "$tmp/t6/docker-compose.yml"
  rc=0; out=$(bash "$0" --root "$tmp/t6/root" --compose "$tmp/t6/docker-compose.yml" --quiet 2>/dev/null) || rc=$?
  test_rc "compose 17.0.4-rootless rc1" 1 "$rc"
  has_id "compose 17.0.4" "$out" "VER-VULN"
  printf 'services:\n  forgejo:\n    image: codeberg.org/forgejo/forgejo:17.0.5\n' > "$tmp/t6/docker-compose-fixed.yml"
  rc=0; out=$(bash "$0" --root "$tmp/t6/root" --compose "$tmp/t6/docker-compose-fixed.yml" --quiet 2>/dev/null) || rc=$?
  test_rc "compose 17.0.5 rc0" 0 "$rc"
  has_id "compose 17.0.5" "$out" "VER-FIXED"
  printf 'environment:\n  FORGEJO_VERSION: "15.0.14"\n' > "$tmp/t6/env.yml"
  rc=0; out=$(bash "$0" --root "$tmp/t6/root" --compose "$tmp/t6/env.yml" --quiet 2>/dev/null) || rc=$?
  test_rc "compose env 15.0.14 rc1" 1 "$rc"
  has_id "compose env vuln" "$out" "VER-VULN"

  # T7: app.ini [actions] ENABLED=false -> mitigated (still vuln rc1)
  mkdir -p "$tmp/t7/root"
  mk_ini "$tmp/t7/root" '[actions]\nENABLED = false\n'
  rc=0; out=$(bash "$0" --root "$tmp/t7/root" --forgejo-version 17.0.4 --quiet 2>/dev/null) || rc=$?
  test_rc "actions off rc1 (still vuln)" 1 "$rc"
  has_id "actions off" "$out" "CFG-ACTIONS-DISABLED"
  has_id "actions off mitig" "$out" "MITIGATION-ACTIONS-OFF"
  hasnt_id "actions off no open exposure" "$out" "EXPOSURE-OPEN-REGISTRATION"
  hasnt_id "actions off no account exposure" "$out" "EXPOSURE-ACCOUNT"

  # T8: app.ini [service] DISABLE_REGISTRATION=true -> account-only
  mkdir -p "$tmp/t8/root"
  mk_ini "$tmp/t8/root" '[service]\nDISABLE_REGISTRATION = true\n'
  rc=0; out=$(bash "$0" --root "$tmp/t8/root" --forgejo-version 17.0.4 --quiet 2>/dev/null) || rc=$?
  test_rc "reg closed rc1" 1 "$rc"
  has_id "reg closed" "$out" "CFG-REGISTRATION-CLOSED"
  has_id "reg closed exposure" "$out" "EXPOSURE-ACCOUNT"
  hasnt_id "reg closed no open exposure" "$out" "EXPOSURE-OPEN-REGISTRATION"
  has_id "reg closed actions default" "$out" "CFG-ACTIONS-ENABLED"

  # T9: explicit ENABLED=true + comments + case + order
  mkdir -p "$tmp/t9/root"
  mk_ini "$tmp/t9/root" '# comment\n[service]\n; x = y\nDISABLE_REGISTRATION=false\n[actions]\nenabled = TRUE  # inline\n'
  rc=0; out=$(bash "$0" --root "$tmp/t9/root" --forgejo-version 15.0.14 --quiet 2>/dev/null) || rc=$?
  test_rc "ini parse rc1" 1 "$rc"
  has_id "ini explicit enabled" "$out" "CFG-ACTIONS-ENABLED"
  has_id "ini explicit open exp" "$out" "EXPOSURE-OPEN-REGISTRATION"
  hasnt_id "ini explicit not disabled" "$out" "CFG-ACTIONS-DISABLED"

  # T10: auto-discovery of app.ini under var/lib/forgejo/custom/conf
  mkdir -p "$tmp/t10/root/var/lib/forgejo/custom/conf"
  printf '[actions]\nENABLED = false\n' > "$tmp/t10/root/var/lib/forgejo/custom/conf/app.ini"
  rc=0; out=$(bash "$0" --root "$tmp/t10/root" --forgejo-version 17.0.4 --quiet 2>/dev/null) || rc=$?
  has_id "autodiscover app.ini" "$out" "CFG-ACTIONS-DISABLED"

  # T11: explicit --app-ini path
  mkdir -p "$tmp/t11"
  printf '[actions]\nENABLED=false\n' > "$tmp/t11/custom.ini"
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --app-ini "$tmp/t11/custom.ini" --forgejo-version 17.0.4 --quiet 2>/dev/null) || rc=$?
  has_id "explicit app.ini" "$out" "CFG-ACTIONS-DISABLED"

  # T12: workflows
  mkdir -p "$tmp/t12/wf"
  printf 'on:\n  pull_request_target:\n    types: [opened]\njobs:\n  leak:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo ${{ secrets.DEPLOY_KEY }}\n' > "$tmp/t12/wf/leak.yml"
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --forgejo-version 17.0.4 --workflows "$tmp/t12/wf" --quiet 2>/dev/null) || rc=$?
  test_rc "wf vuln rc1" 1 "$rc"
  has_id "wf prt" "$out" "WF-PULL-REQUEST-TARGET"
  has_id "wf prt secrets" "$out" "WF-PRT-SECRETS"
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --forgejo-version 17.0.5 --workflows "$tmp/t12/wf" --quiet 2>/dev/null) || rc=$?
  test_rc "wf fixed rc0" 0 "$rc"
  has_id "wf prt info" "$out" "WF-PULL-REQUEST-TARGET"
  hasnt_id "wf fixed no secrets warn" "$out" "WF-PRT-SECRETS_WARN"
  mkdir -p "$tmp/t12b/wf"
  printf 'on:\n  pull_request:\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo ok\n' > "$tmp/t12b/wf/ci.yml"
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --forgejo-version 17.0.4 --workflows "$tmp/t12b/wf" --quiet 2>/dev/null) || rc=$?
  has_id "wf none" "$out" "WF-NONE"

  # T13: JSON shape
  out=$(bash "$0" --root "$tmp/t5/root" --json 2>/dev/null)
  printf '%s' "$out" | grep -q '"script":"check_forgejo_actions.sh"'; st_ok "json script" "$?"
  printf '%s' "$out" | grep -q '"read_only":true'; st_ok "json read_only" "$?"
  printf '%s' "$out" | grep -q '"network":false'; st_ok "json network" "$?"
  printf '%s' "$out" | grep -q '"cve":"CVE-2026-159194"'; st_ok "json cve" "$?"
  printf '%s' "$out" | grep -q '"ghsa":"GHSA-vvr4-4jjm-86rw"'; st_ok "json ghsa" "$?"
  printf '%s' "$out" | grep -q '"id":"VER-VULN"'; st_ok "json finding" "$?"
  printf '%s' "$out" | grep -q '"exit_code":1'; st_ok "json exit_code" "$?"
  printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["counts"]["HIGH"]>=1 and d["exit_code"]==1 and len(d["findings"])>=2' 2>/dev/null; st_ok "json parses" "$?"

  # T14: bad options / help
  rc=0; bash "$0" --nope >/dev/null 2>&1 || rc=$?
  test_rc "bad option rc2" 2 "$rc"
  rc=0; bash "$0" --root "$tmp/does-not-exist" >/dev/null 2>&1 || rc=$?
  test_rc "missing root rc2" 2 "$rc"
  rc=0; bash "$0" --root "$tmp/t1/root" --workflows "$tmp/nope-wf" >/dev/null 2>&1 || rc=$?
  test_rc "missing workflows rc2" 2 "$rc"
  rc=0; bash "$0" --help >/dev/null 2>&1 || rc=$?
  test_rc "help rc0" 0 "$rc"

  # T15: human + quiet output modes
  out=$(bash "$0" --root "$tmp/t5/root" 2>/dev/null)
  printf '%s' "$out" | grep -q 'findings: HIGH='; st_ok "human counts line" "$?"
  printf '%s' "$out" | grep -q 'VER-VULN'; st_ok "human finding line" "$?"
  out=$(bash "$0" --root "$tmp/t5/root" --quiet 2>/dev/null)
  [ "$(printf '%s\n' "$out" | head -1)" = "VER-VULN" ]; st_ok "quiet first id" "$?"

  # T16: unknown/invalid version
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --forgejo-version abc --quiet 2>/dev/null) || rc=$?
  test_rc "invalid version rc1" 1 "$rc"
  has_id "invalid version unknown" "$out" "VER-UNKNOWN"
  hasnt_id "unknown no exposure" "$out" "EXPOSURE-OPEN-REGISTRATION"

  # T17: static safety
  ! grep -Ev 'st_ok|^[[:space:]]*#|grep ' "$0" | grep -Eq '(^|[^a-z_])(curl|wget|nc|ncat|ssh|scp|telnet)([^a-z_]|$)'; st_ok "no network binaries" "$?"
  ! grep -Eq '(^|[[:space:]])(rm|mv|sed -i|tee|touch)[[:space:]]' "$0"; st_ok "no write commands" "$?"
  grep -q 'set -u' "$0"; st_ok "set -u" "$?"

  # T18: helpers
  [ "$(extract_base 'v17.0.4-rootless')" = "17.0.4" ]; st_ok "extract_base v + suffix" "$?"
  [ "$(extract_base '1:15.0.14-1')" = "15.0.14" ]; st_ok "extract_base epoch" "$?"
  [ "$(vercmp 15.0.15 15.0.15)" = "0" ]; st_ok "vercmp eq" "$?"
  [ "$(vercmp 17.0.5 17.0.4)" = "1" ]; st_ok "vercmp 17.0.5 > 17.0.4" "$?"
  [ "$(vercmp 15.0.15 15.0.9)" = "1" ]; st_ok "vercmp numeric segment" "$?"
  [ "$(vercmp 16.0.7 17.0.5)" = "-1" ]; st_ok "vercmp 16 < 17.0.5" "$?"

  echo "SELFTEST: ${st_pass}/${st_pass} passed, ${st_fail} failed"
  [ "$st_fail" -eq 0 ] && return 0 || return 1
}

main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --root) [ $# -ge 2 ] || die_usage; OPT_ROOT="$2"; shift 2 ;;
      --app-ini) [ $# -ge 2 ] || die_usage; OPT_APP_INI="$2"; shift 2 ;;
      --forgejo-version) [ $# -ge 2 ] || die_usage; OPT_FORGEJO_VERSION="$2"; shift 2 ;;
      --compose) [ $# -ge 2 ] || die_usage; OPT_COMPOSE="$2"; shift 2 ;;
      --workflows) [ $# -ge 2 ] || die_usage; OPT_WORKFLOWS="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '2,46p' "$0" 2>/dev/null || echo "usage: $0 [--root DIR] [--app-ini FILE] [--forgejo-version VER] [--compose FILE] [--workflows DIR] [--json] [--quiet] [--self-test] [--help]"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi

  if [ ! -d "$OPT_ROOT" ]; then echo "root not found: $OPT_ROOT" >&2; exit 2; fi
  if [ -n "$OPT_WORKFLOWS" ] && [ ! -d "$OPT_WORKFLOWS" ]; then echo "workflows dir not found: $OPT_WORKFLOWS" >&2; exit 2; fi

  run_checks
  local rc=$EXIT_CODE

  if [ "$MODE_JSON" -eq 1 ]; then
    print_json
  elif [ "$MODE_QUIET" -eq 1 ]; then
    print_quiet
  else
    print_human
  fi
  exit "$rc"
}

main "$@"
