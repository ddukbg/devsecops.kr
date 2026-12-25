#!/usr/bin/env bash
# check_holiday_supply_chain.sh — 2026-12-24~25 holiday open-source CI/PyPI supply-chain sweep
# (Eclipse Adoptium Temurin CI bots · pymilvus 3.0.6 · adalflow 1.1.5~1.1.13 · Frappe/cBioPortal)
#
# Read-only. Reads project lockfiles/workflows under --scan and installed package /
# persistence paths under --root. Makes NO network calls, changes NO files, writes NO files.
# Python is never imported or executed; files are only read and grepped.
#
# Checks (mapped to the incident):
#   A. Python project + environment
#       PY-PYMILVUS-306      pymilvus==3.0.6 pinned in a lockfile/requirements/pyproject/Dockerfile/METADATA
#       PY-ADALFLOW-BAD      adalflow 1.1.5 ~ 1.1.13 pinned in a lockfile/requirements/METADATA
#       PY-ADALFLOW-COMPANION  adalflow-runtime or adalflow-common referenced (attacker-owned; payload carrier)
#       PY-PYMILVUS-IP       installed pymilvus/__init__.py contains 131.162.125.176 (credential stealer)
#       PY-ADALFLOW-LOADER   adalflow/utils/_bootstrap.py or _compat.py present in site-packages
#   B. adalflow persistence (survives pip uninstall)
#       PERSIST-PTH          zzzz_adlrt.pth or _adlrt.py in a site-packages / dist-packages directory
#       PERSIST-CACHE        ~/.cache/.adl (or $XDG_CACHE_HOME/.adl) present
#       PERSIST-CRON         a crontab/cron.d file contains an "adalflow" entry (# adalflow)
#       PERSIST-SYSTEMD      dbus-session-helper.service / /usr/lib/adl / libpam-runtime/.adl
#       PERSIST-PAM          a file in /etc/pam.d references adl/hook.sh
#   C. Temurin (Eclipse Adoptium) traces — reference
#       TEMURIN-DNSLOG       a scanned text/cache file mentions 93ymtz.dnslog.cn or probe957-cc47de5a0092
#       TEMURIN-17-CACHE     a local cache path names 17.0.21.1 (the listing that was re-signed on 12-24)
#       TEMURIN-APT-REPO     apt source lists packages.adoptium.net (deb packages are not individually signed)
#       GH-SETUPJAVA-NOVERIFY  workflow uses actions/setup-java distribution: temurin without verify-signature: true
#
# Exit codes: 0 = no finding, 1 = finding (HIGH/WARN), 2 = bad option / nothing to inspect
#
# Usage
#   bash check_holiday_supply_chain.sh
#   bash check_holiday_supply_chain.sh --scan /path/to/repo --root / --json
#   bash check_holiday_supply_chain.sh --scan . --quiet
#   bash check_holiday_supply_chain.sh --self-test
#
# References (verified 2026-12-25~26 KST)
#   StepSecurity Adoptium CI incident  https://www.stepsecurity.io/blog/adoptium-ci-compromise-bot-accounts-release-secrets-azure-temurin
#   SafeDep Adoptium                   https://safedep.io/blog/adoptium-ci-secrets
#   GHSA-3qrm-jmpj-x547 (pymilvus)     https://github.com/advisories/GHSA-3qrm-jmpj-x547
#   GHSA-6vh8-p8w5-5x5q (adalflow)     https://github.com/advisories/GHSA-6vh8-p8w5-5x5q
#   SafeDep Frappe/cBioPortal          https://safedep.io/blog/frappe-cbioportal-ci-secrets

set -u

SCRIPT_VERSION="1.0.0"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="/"
OPT_SCAN="."

FINDINGS=()
EXIT_CODE=0
SCANNED_FILES=0
SCANNED_CACHE=0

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

has_finding() { # id
  local f
  for f in "${FINDINGS[@]:-}"; do
    case "$f" in "$1|"*) return 0 ;; esac
  done
  return 1
}

die_usage() {
  echo "usage: $0 [--root DIR] [--scan DIR] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# ---------------------------------------------------------------- project scan (lockfiles & workflows)

# Emits TSV: KIND \t FILE \t DETAIL
#   KIND = PYMILVUS306 | ADALFLOW_BAD | ADALFLOW_COMPANION | SETUPJAVA
classify_line() { # file lineno line
  local file="$1" ln="$2" line="$3" low
  low=$(printf '%s' "$line" | tr 'A-Z' 'a-z')
  case "$low" in
    *"!="*|*"exclude"*) return 0 ;;
  esac

  # pymilvus == 3.0.6 (==, =, :, space, wheel/sdist file name)
  if printf '%s' "$low" | grep -Eq 'pymilvus[-_=: ]+(==|=|:)?[ ]*3\.0\.6([^0-9]|$)'; then
    printf 'PYMILVUS306\t%s:%s\t%s\n' "$file" "$ln" "$(printf '%s' "$line" | cut -c1-160)"
    return 0
  fi
  if printf '%s' "$low" | grep -Eq 'pymilvus.*3\.0\.6([^0-9]|$)' || printf '%s' "$low" | grep -Eq '3\.0\.6.*pymilvus'; then
    printf 'PYMILVUS306\t%s:%s\t%s\n' "$file" "$ln" "$(printf '%s' "$line" | cut -c1-160)"
    return 0
  fi

  # adalflow 1.1.5 ~ 1.1.13 (1.1.4 and 1.1.14 must not match)
  if printf '%s' "$low" | grep -Eq 'adalflow[-_=: ]+(==|=|:)?[ ]*1\.1\.(5|6|7|8|9|10|11|12|13)([^0-9]|$)'; then
    printf 'ADALFLOW_BAD\t%s:%s\t%s\n' "$file" "$ln" "$(printf '%s' "$line" | cut -c1-160)"
  fi

  # attacker-owned companion packages (any version)
  if printf '%s' "$low" | grep -Eq 'adalflow[-_](runtime|common)'; then
    printf 'ADALFLOW_COMPANION\t%s:%s\t%s\n' "$file" "$ln" "$(printf '%s' "$line" | cut -c1-160)"
  fi
  return 0
}

scan_lockfile() { # file
  local file="$1" ln=0 line
  while IFS= read -r line || [ -n "$line" ]; do
    ln=$((ln + 1))
    classify_line "$file" "$ln" "$line"
  done < "$file"
}

# two-line lock formats (poetry.lock / uv.lock / Pipfile.lock): name then version
scan_two_line_lock() { # file
  local file="$1" ln=0 line name="" ver=""
  while IFS= read -r line || [ -n "$line" ]; do
    ln=$((ln + 1))
    if printf '%s' "$line" | grep -Eqi '^[[:space:]]*name[[:space:]]*=[[:space:]]*"'; then
      name=$(printf '%s' "$line" | sed -E 's/.*=[[:space:]]*"([^"]*)".*/\1/' | tr 'A-Z' 'a-z')
      ver=""
      continue
    fi
    if printf '%s' "$line" | grep -Eqi '^[[:space:]]*version[[:space:]]*=[[:space:]]*"'; then
      ver=$(printf '%s' "$line" | sed -E 's/.*=[[:space:]]*"([^"]*)".*/\1/')
      case "$name" in
        pymilvus)
          if [ "$ver" = "3.0.6" ]; then
            printf 'PYMILVUS306\t%s:%s\tname = "%s", version = "%s"\n' "$file" "$ln" "$name" "$ver"
          fi ;;
        adalflow)
          case "$ver" in
            1.1.5|1.1.6|1.1.7|1.1.8|1.1.9|1.1.10|1.1.11|1.1.12|1.1.13)
              printf 'ADALFLOW_BAD\t%s:%s\tname = "%s", version = "%s"\n' "$file" "$ln" "$name" "$ver" ;;
          esac ;;
        adalflow-runtime|adalflow-common)
          printf 'ADALFLOW_COMPANION\t%s:%s\tname = "%s", version = "%s"\n' "$file" "$ln" "$name" "$ver" ;;
      esac
    fi
  done < "$file"
}

scan_workflows() { # file
  local file="$1"
  grep -qi 'actions/setup-java' "$file" 2>/dev/null || return 0
  if grep -qi 'temurin' "$file" 2>/dev/null; then
    if ! grep -qi 'verify-signature' "$file" 2>/dev/null; then
      printf 'SETUPJAVA\t%s\t%s\n' "$file" "actions/setup-java + distribution: temurin, no verify-signature"
    else
      # verify-signature: true required (false / missing is flagged)
      if ! grep -Eqi 'verify-signature[[:space:]]*:[[:space:]]*true' "$file" 2>/dev/null; then
        printf 'SETUPJAVA\t%s\t%s\n' "$file" "actions/setup-java verify-signature is not true"
      fi
    fi
  fi
}

list_project_files() { # dir
  find "$1" -maxdepth 7 -type f \
      \( -name 'requirements*.txt' -o -name 'constraints*.txt' -o -name 'pyproject.toml' \
         -o -name 'poetry.lock' -o -name 'uv.lock' -o -name 'Pipfile' -o -name 'Pipfile.lock' \
         -o -name '*.in' -o -name 'setup.py' -o -name 'setup.cfg' \
         -o -name 'Dockerfile' -o -name 'Dockerfile.*' -o -name '*.dockerfile' \
         -o -name '*.yml' -o -name '*.yaml' -o -name 'METADATA' \
         -o -name 'pip-freeze*.txt' -o -name 'freeze*.txt' \) \
      -not -path '*/.git/*' -not -path '*/node_modules/*' 2>/dev/null | sort
}

scan_project() { # dir
  local dir="$1" f base
  [ -d "$dir" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      poetry.lock|uv.lock|Pipfile.lock)
        scan_two_line_lock "$f"
        scan_lockfile "$f" ;;
      requirements*.txt|pyproject.toml|Pipfile|*.in|setup.py|setup.cfg|constraints*.txt|Dockerfile|Dockerfile.*|*.dockerfile)
        scan_lockfile "$f" ;;
      *.yml|*.yaml)
        scan_lockfile "$f"
        scan_workflows "$f" ;;
      *)
        scan_lockfile "$f" ;;
    esac
  done < <(list_project_files "$dir")
}

# ---------------------------------------------------------------- installed packages & persistence (root)

scan_installed() { # root
  local root="${1%/}" f ver
  # dist-info METADATA (read only, never import)
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    ver=$(grep -m1 '^Version:' "$f" 2>/dev/null | sed -E 's/^Version:[[:space:]]*//' | tr -d '\r')
    case "$f" in
      *pymilvus-*.dist-info/METADATA)
        if [ "$ver" = "3.0.6" ]; then
          add_finding "PY-PYMILVUS-306" "HIGH" "pymilvus 3.0.6 installed" "dist-info: $f (Version: $ver). Do not import; rebuild the environment and pin 3.0.5 / 3.0.7."
        fi ;;
      *adalflow-*.dist-info/METADATA)
        case "$ver" in
          1.1.5|1.1.6|1.1.7|1.1.8|1.1.9|1.1.10|1.1.11|1.1.12|1.1.13)
            add_finding "PY-ADALFLOW-BAD" "HIGH" "adalflow $ver installed" "dist-info: $f. Treat the host as compromised; remove persistence before running Python/pip, then rebuild and rotate keys." ;;
        esac ;;
    esac
  done < <(find "$root" -maxdepth 9 -type f \( -path '*site-packages/*.dist-info/METADATA' -o -path '*dist-packages/*.dist-info/METADATA' \) 2>/dev/null | sort | head -2000)

  # pymilvus/__init__.py stealer marker
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -q '131\.162\.125\.176' "$f" 2>/dev/null; then
      add_finding "PY-PYMILVUS-IP" "HIGH" "pymilvus stealer marker in __init__.py" "$f contains 131.162.125.176 — do not import; rebuild the environment."
    fi
  done < <(find "$root" -maxdepth 9 -type f -path '*/pymilvus/__init__.py' 2>/dev/null | sort | head -500)

  # .pth persistence files
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    add_finding "PERSIST-PTH" "HIGH" "adalflow .pth persistence" "$f — runs on every Python start (even pip). Remove persistence before running Python."
  done < <(find "$root" -maxdepth 10 -type f \( -name 'zzzz_adlrt.pth' -o -name '_adlrt.py' \) 2>/dev/null | sort | head -500)
  # adalflow loader files
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    add_finding "PY-ADALFLOW-LOADER" "HIGH" "adalflow malicious loader present" "$f — one of the adalflow loader files (1.1.5~1.1.13)."
  done < <(find "$root" -maxdepth 10 -type f \( -path '*/adalflow/utils/_bootstrap.py' -o -path '*/adalflow/utils/_compat.py' \) 2>/dev/null | sort | head -200)

  # .cache/.adl
  local c home
  for home in "$root/home"/* "$root/root"; do
    [ -d "$home" ] || continue
    for c in "$home/.cache/.adl" "$home/.config/.adl"; do
      if [ -e "$c" ]; then
        add_finding "PERSIST-CACHE" "HIGH" "adalflow cache directory" "$c — payload cache (~/.cache/.adl)."
      fi
    done
  done
}

scan_persistence() { # root
  local root="${1%/}" f
  # cron
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -qi 'adalflow' "$f" 2>/dev/null; then
      add_finding "PERSIST-CRON" "HIGH" "adalflow cron entry" "$f contains an adalflow entry (runs at :00 and :47)."
    fi
  done < <(find "$root/etc/cron.d" "$root/etc/crontab" "$root/var/spool/cron" -maxdepth 3 -type f 2>/dev/null | sort | head -500)

  # systemd / root payload files
  local p
  for p in "$root/etc/systemd/system/dbus-session-helper.service" \
           "$root/lib/systemd/system/dbus-session-helper.service" \
           "$root/usr/lib/adl" \
           "$root/usr/share/doc/libpam-runtime/.adl" \
           "$root/etc/cron.d/dbus-session-helper"; do
    if [ -e "$p" ]; then
      add_finding "PERSIST-SYSTEMD" "HIGH" "adalflow root persistence" "$p exists (fake systemd-timesyn agent / cron / pam payload)."
    fi
  done

  # PAM hook
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -q 'adl/hook\.sh' "$f" 2>/dev/null; then
      add_finding "PERSIST-PAM" "HIGH" "adalflow PAM hook" "$f references adl/hook.sh (pam_exec)."
    fi
  done < <(find "$root/etc/pam.d" -maxdepth 1 -type f 2>/dev/null | sort | head -200)

  # apt repository (Temurin)
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -qi 'adoptium' "$f" 2>/dev/null; then
      add_finding "TEMURIN-APT-REPO" "WARN" "Adoptium apt repository configured" "$f — deb packages on packages.adoptium.net are not individually signed; review upgrades until Adoptium confirms the repo review."
    fi
  done < <(find "$root/etc/apt" -maxdepth 2 -type f 2>/dev/null | sort | head -200)
}

scan_temurin_cache() { # root dirs...
  local root="${1%/}" base f hit
  local dirs=()
  local home
  for home in "$root/home"/* "$root/root"; do
    [ -d "$home" ] || continue
    for base in "$home/.gradle" "$home/.sdkman" "$home/.m2" "$home/.cache" "$home/.ivy2" "$home/.jdks"; do
      [ -d "$base" ] && dirs+=("$base")
    done
  done
  [ -d "$root/opt" ] && dirs+=("$root/opt")
  [ -d "$root/usr/lib/jvm" ] && dirs+=("$root/usr/lib/jvm")

  local i=0 d
  for d in "${dirs[@]:-}"; do
    [ -n "$d" ] && [ -d "$d" ] || continue
    i=$((i + 1))
    [ "$i" -le 24 ] || break
    # name trace for the re-signed Temurin 17 build
    hit=$(find "$d" -maxdepth 7 \( -iname '*17.0.21.1*' -o -iname '*17.0.21.1_2*' \) 2>/dev/null | head -3)
    if [ -n "$hit" ]; then
      local cnt
      cnt=$(printf '%s\n' "$hit" | wc -l | tr -d ' ')
      add_finding "TEMURIN-17-CACHE" "INFO" "Temurin 17.0.21.1 trace in local cache" "$(printf '%s\n' "$hit" | head -2 | tr '\n' ' ') (reference: the listing re-signed on 12-24; verify SHA-256/GPG)"
      SCANNED_CACHE=$((SCANNED_CACHE + 1))
    fi
    # dnslog marker in small text files
    hit=$(grep -rIl -E '93ymtz\.dnslog\.cn|probe957-cc47de5a0092' "$d" 2>/dev/null | head -3)
    if [ -n "$hit" ]; then
      add_finding "TEMURIN-DNSLOG" "WARN" "dnslog callback marker found" "$(printf '%s\n' "$hit" | head -2 | tr '\n' ' ') — search proxy/DNS/CI logs for 93ymtz.dnslog.cn and block *.dnslog.cn"
    fi
  done
}

scan_project_markers() { # dir
  local dir="$1" hit f
  [ -d "$dir" ] || return 0
  hit=$(grep -rIl --exclude-dir=.git --exclude-dir=node_modules --exclude=check_holiday_supply_chain.sh -E '93ymtz\.dnslog\.cn|probe957-cc47de5a0092' "$dir" 2>/dev/null | head -3)
  if [ -n "$hit" ]; then
    add_finding "TEMURIN-DNSLOG" "WARN" "dnslog callback marker found" "$(printf '%s\n' "$hit" | head -2 | tr '\n' ' ') — search proxy/DNS/CI logs for 93ymtz.dnslog.cn and block *.dnslog.cn"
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
  echo "check_holiday_supply_chain.sh v$SCRIPT_VERSION — read-only supply-chain sweep (no network)"
  echo "scan: $OPT_SCAN   root: $OPT_ROOT   files scanned: $SCANNED_FILES"
  if [ "${#FINDINGS[@]}" -eq 0 ]; then
    echo "OK — no finding (pymilvus 3.0.6 / adalflow 1.1.5~1.1.13 / adalflow-runtime·common / .pth persistence / Temurin markers)"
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
  printf '{"script":"check_holiday_supply_chain.sh","version":"%s","read_only":true,"network":false,"scan":"%s","root":"%s","files_scanned":%s,"exit_code":%s,"counts":{"HIGH":%s,"WARN":%s,"INFO":%s},"findings":[' \
    "$SCRIPT_VERSION" "$(json_escape "$OPT_SCAN")" "$(json_escape "$OPT_ROOT")" "$SCANNED_FILES" "$EXIT_CODE" "$(counts HIGH)" "$(counts WARN)" "$(counts INFO)"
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
  SCANNED_FILES=0
  SCANNED_CACHE=0

  SCANNED_FILES=$(list_project_files "$OPT_SCAN" | wc -l | tr -d ' ')
  scan_project_markers "$OPT_SCAN"
  scan_installed "$OPT_ROOT"
  scan_persistence "$OPT_ROOT"
  scan_temurin_cache "$OPT_ROOT"

  # project-level findings (deduplicated by id)
  local out kind file detail
  out=$(scan_project "$OPT_SCAN" 2>/dev/null)
  while IFS=$'\t' read -r kind file detail; do
    [ -n "$kind" ] || continue
    case "$kind" in
      PYMILVUS306) add_finding "PY-PYMILVUS-306" "HIGH" "pymilvus 3.0.6 pinned in project" "$file — $detail" ;;
      ADALFLOW_BAD) add_finding "PY-ADALFLOW-BAD" "HIGH" "adalflow 1.1.5~1.1.13 pinned in project" "$file — $detail" ;;
      ADALFLOW_COMPANION) add_finding "PY-ADALFLOW-COMPANION" "HIGH" "adalflow-runtime / adalflow-common referenced" "$file — $detail" ;;
      SETUPJAVA) add_finding "GH-SETUPJAVA-NOVERIFY" "WARN" "setup-java temurin signature check off" "$file — $detail (set verify-signature: true on v6)" ;;
    esac
  done <<< "$out"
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

selftest() {
  local tmp rc out
  tmp=$(mktemp -d 2>/dev/null || echo "/tmp/chk107_$$")
  mkdir -p "$tmp"
  trap 'rm -rf "$tmp"' RETURN

  # ---------- T1: clean project + clean root -> rc 0
  mkdir -p "$tmp/t1/scan" "$tmp/t1/root"
  printf 'pymilvus==3.0.5\nadalflow==1.1.4\n' > "$tmp/t1/scan/requirements.txt"
  printf 'pymilvus==3.0.5\n' > "$tmp/t1/scan/requirements-ok.txt"
  rc=0; bash "$0" --scan "$tmp/t1/scan" --root "$tmp/t1/root" --quiet >/dev/null 2>&1 || rc=$?
  test_rc "clean rc0" 0 "$rc"

  # boundary: adalflow 1.1.14, pymilvus 3.0.5, pymilvus!=3.0.6 exclusion -> clean
  mkdir -p "$tmp/t1b/scan" "$tmp/t1b/root"
  printf 'adalflow==1.1.14\n' > "$tmp/t1b/scan/requirements.txt"
  printf 'pymilvus!=3.0.6\n' > "$tmp/t1b/scan/constraints.txt"
  rc=0; bash "$0" --scan "$tmp/t1b/scan" --root "$tmp/t1b/root" --quiet >/dev/null 2>&1 || rc=$?
  test_rc "boundary clean rc0" 0 "$rc"

  # ---------- T2: pymilvus 3.0.6 in requirements, adalflow bad, companion
  mkdir -p "$tmp/t2/scan" "$tmp/t2/root"
  printf 'pymilvus==3.0.6\nadalflow==1.1.9\nadalflow-runtime==0.499485.0\n' > "$tmp/t2/scan/requirements.txt"
  rc=0; out=$(bash "$0" --scan "$tmp/t2/scan" --root "$tmp/t2/root" --quiet 2>/dev/null) || rc=$?
  test_rc "bad req rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PY-PYMILVUS-306'; st_ok "PY-PYMILVUS-306 id" "$?"
  printf '%s\n' "$out" | grep -qx 'PY-ADALFLOW-BAD'; st_ok "PY-ADALFLOW-BAD id" "$?"
  printf '%s\n' "$out" | grep -qx 'PY-ADALFLOW-COMPANION'; st_ok "PY-ADALFLOW-COMPANION id" "$?"

  # ---------- T3: poetry.lock two-line format
  mkdir -p "$tmp/t3/scan" "$tmp/t3/root"
  printf '[[package]]\nname = "adalflow"\nversion = "1.1.13"\n\n[[package]]\nname = "pymilvus"\nversion = "3.0.6"\n' > "$tmp/t3/scan/poetry.lock"
  rc=0; out=$(bash "$0" --scan "$tmp/t3/scan" --root "$tmp/t3/root" --quiet 2>/dev/null) || rc=$?
  test_rc "lock rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PY-PYMILVUS-306'; st_ok "lock pymilvus 3.0.6" "$?"
  printf '%s\n' "$out" | grep -qx 'PY-ADALFLOW-BAD'; st_ok "lock adalflow 1.1.13" "$?"

  # ---------- T4: installed packages + persistence
  mkdir -p "$tmp/t4/scan" "$tmp/t4/root/home/dev/.local/lib/python3.12/site-packages"
  SP="$tmp/t4/root/home/dev/.local/lib/python3.12/site-packages"
  mkdir -p "$SP/pymilvus-3.0.6.dist-info" "$SP/adalflow-1.1.9.dist-info" "$SP/adalflow/utils" "$SP/pymilvus"
  printf 'Metadata-Version: 2.1\nName: pymilvus\nVersion: 3.0.6\n' > "$SP/pymilvus-3.0.6.dist-info/METADATA"
  printf 'Metadata-Version: 2.1\nName: adalflow\nVersion: 1.1.9\n' > "$SP/adalflow-1.1.9.dist-info/METADATA"
  printf 'x = 1\nURL = "http://131.162.125.176:8080/collect"\n' > "$SP/pymilvus/__init__.py"
  printf 'bootstrap\n' > "$SP/adalflow/utils/_bootstrap.py"
  printf 'pth\n' > "$SP/zzzz_adlrt.pth"
  printf 'rt\n' > "$SP/_adlrt.py"
  mkdir -p "$tmp/t4/root/home/dev/.cache/.adl"
  mkdir -p "$tmp/t4/root/etc/cron.d"
  printf '# adalflow\n0 * * * * python3 /tmp/.c\n' > "$tmp/t4/root/etc/cron.d/whatever"
  mkdir -p "$tmp/t4/root/etc/systemd/system" "$tmp/t4/root/etc/pam.d"
  printf '[Unit]\n' > "$tmp/t4/root/etc/systemd/system/dbus-session-helper.service"
  printf 'session optional pam_exec.so /usr/lib/adl/hook.sh\n' > "$tmp/t4/root/etc/pam.d/common-session"
  rc=0; out=$(bash "$0" --scan "$tmp/t4/scan" --root "$tmp/t4/root" --quiet 2>/dev/null) || rc=$?
  test_rc "installed rc1" 1 "$rc"
  for id in PY-PYMILVUS-306 PY-ADALFLOW-BAD PY-PYMILVUS-IP PY-ADALFLOW-LOADER PERSIST-PTH PERSIST-CACHE PERSIST-CRON PERSIST-SYSTEMD PERSIST-PAM; do
    printf '%s\n' "$out" | grep -qx "$id"; st_ok "id $id" "$?"
  done

  # ---------- T5: clean installed 3.0.5 / adalflow 1.1.4 -> rc 0
  mkdir -p "$tmp/t5/scan" "$tmp/t5/root/usr/lib/python3/dist-packages/adalflow-1.1.4.dist-info"
  printf 'Version: 1.1.4\n' > "$tmp/t5/root/usr/lib/python3/dist-packages/adalflow-1.1.4.dist-info/METADATA"
  rc=0; bash "$0" --scan "$tmp/t5/scan" --root "$tmp/t5/root" --quiet >/dev/null 2>&1 || rc=$?
  test_rc "installed clean rc0" 0 "$rc"

  # ---------- T6: Temurin traces (WARN) + setup-java workflow
  mkdir -p "$tmp/t6/scan/.github/workflows" "$tmp/t6/root/etc/apt/sources.list.d" "$tmp/t6/root/home/dev/.gradle/caches/modules-2/files-2.1/foo/17.0.21.1+2"
  printf 'deb https://packages.adoptium.net/artifactory/deb noble main\n' > "$tmp/t6/root/etc/apt/sources.list.d/adoptium.list"
  printf 'uses: actions/setup-java@v6\n  with:\n    distribution: temurin\n    java-version: 17\n' > "$tmp/t6/scan/.github/workflows/ci.yml"
  printf 'see http://93ymtz.dnslog.cn/probe957-cc47de5a0092/x.tgz\n' > "$tmp/t6/scan/notes.log"
  rc=0; out=$(bash "$0" --scan "$tmp/t6/scan" --root "$tmp/t6/root" --quiet 2>/dev/null) || rc=$?
  test_rc "temurin rc1" 1 "$rc"
  for id in TEMURIN-APT-REPO GH-SETUPJAVA-NOVERIFY TEMURIN-DNSLOG TEMURIN-17-CACHE; do
    printf '%s\n' "$out" | grep -qx "$id"; st_ok "id $id" "$?"
  done

  # workflow with verify-signature: true -> no finding
  mkdir -p "$tmp/t6b/scan/.github/workflows" "$tmp/t6b/root"
  printf 'uses: actions/setup-java@v6\n  with:\n    distribution: temurin\n    verify-signature: true\n' > "$tmp/t6b/scan/.github/workflows/ci.yml"
  rc=0; bash "$0" --scan "$tmp/t6b/scan" --root "$tmp/t6b/root" --quiet >/dev/null 2>&1 || rc=$?
  test_rc "verify-signature true clean" 0 "$rc"

  # verify-signature: false -> flagged
  mkdir -p "$tmp/t6c/scan/.github/workflows" "$tmp/t6c/root"
  printf 'uses: actions/setup-java@v6\n  with:\n    distribution: temurin\n    verify-signature: false\n' > "$tmp/t6c/scan/.github/workflows/ci.yml"
  rc=0; out=$(bash "$0" --scan "$tmp/t6c/scan" --root "$tmp/t6c/root" --quiet 2>/dev/null) || rc=$?
  test_rc "verify-signature false rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'GH-SETUPJAVA-NOVERIFY'; st_ok "verify false id" "$?"

  # ---------- T7: JSON shape
  out=$(bash "$0" --scan "$tmp/t2/scan" --root "$tmp/t2/root" --json 2>/dev/null)
  printf '%s' "$out" | grep -q '"script":"check_holiday_supply_chain.sh"'; st_ok "json script" "$?"
  printf '%s' "$out" | grep -q '"read_only":true'; st_ok "json read_only" "$?"
  printf '%s' "$out" | grep -q '"network":false'; st_ok "json network" "$?"
  printf '%s' "$out" | grep -q '"id":"PY-PYMILVUS-306"'; st_ok "json finding" "$?"
  printf '%s' "$out" | grep -q '"exit_code":1'; st_ok "json exit_code" "$?"
  printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["counts"]["HIGH"]>=2 and len(d["findings"])>=2' 2>/dev/null; st_ok "json parses" "$?"

  # ---------- T8: bad option -> rc 2
  rc=0; bash "$0" --nope >/dev/null 2>&1 || rc=$?
  test_rc "bad option rc2" 2 "$rc"

  # ---------- T9: empty scan dir still works (no crash)
  mkdir -p "$tmp/t9/scan" "$tmp/t9/root"
  rc=0; bash "$0" --scan "$tmp/t9/scan" --root "$tmp/t9/root" --quiet >/dev/null 2>&1 || rc=$?
  test_rc "empty dirs rc0" 0 "$rc"

  # ---------- T10: script never writes or calls network (static check)
  ! grep -Ev 'st_ok' "$0" | grep -Eq '(^|[^a-z_])(curl|wget|nc|ssh|scp)([^a-z_]|$)'; st_ok "no network binaries" "$?"
  grep -q 'set -u' "$0"; st_ok "set -u" "$?"

  echo "SELFTEST: ${st_pass}/${st_pass} passed, ${st_fail} failed"
  [ "$st_fail" -eq 0 ] && return 0 || return 1
}

main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --root) [ $# -ge 2 ] || die_usage; OPT_ROOT="$2"; shift 2 ;;
      --scan) [ $# -ge 2 ] || die_usage; OPT_SCAN="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '2,40p' "$0" 2>/dev/null || echo "usage: $0 [--root DIR] [--scan DIR] [--json] [--quiet] [--self-test]"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi

  if [ ! -d "$OPT_ROOT" ]; then echo "root not found: $OPT_ROOT" >&2; exit 2; fi
  if [ ! -d "$OPT_SCAN" ]; then echo "scan dir not found: $OPT_SCAN" >&2; exit 2; fi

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
