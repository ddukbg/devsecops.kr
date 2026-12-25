#!/usr/bin/env bash
# check_docker_tls_exposure.sh — CVE-2026-92543 / GHSA-7cfq-22r6-qp73
# Docker Engine insecure-registry fallback via malicious DNS responses
#
# Read-only. Reads local package DB / config / DNS files under --root. Makes NO
# network calls, changes NO files and writes NO files. The docker binary is
# never executed; versions come from the package DB or --engine-version.
#
# Checks (mapped to the advisory)
#   A. Docker Engine / package version (affected: < 29.8.2, fixed: 29.8.2 / v2.0.0-beta.25)
#       PKG-DOCKER-VULN        Docker Engine < 29.8.2 installed (docker-ce / docker / moby-engine / …)
#       PKG-DISTRO-UNPATCHED   Debian/Ubuntu docker.io or docker.io-app — distro package still unpatched
#       PKG-DOCKER-FIXED       29.8.2 or later installed
#       PKG-AMZN-BACKPORT      Amazon Linux 2023 docker 25.0.18-1.amzn2023.0.1+ (ALAS2023-2026-3266 backport)
#       PKG-NOT-FOUND          no Docker Engine package found under --root (pass --engine-version)
#   B. daemon config
#       CFG-INSECURE-REGISTRIES  daemon.json insecure-registries is not empty
#       CFG-INSECURE-FLAG        --insecure-registry passed on the daemon command line
#       CFG-LOOPBACK-DEFAULT     29.10.0+ without insecure-registries key (INFO: loopback still default insecure)
#   C. DNS / hosts in the daemon's resolution path
#       DNS-HOSTS-LOOPBACK     /etc/hosts maps a hostname other than localhost to 127.0.0.0/8 or ::1
#       DNS-RESOLV-LOOPBACK    /etc/resolv.conf points at a loopback resolver (systemd-resolved etc.)
#
# Exit codes: 0 = no HIGH/WARN finding, 1 = finding (HIGH/WARN), 2 = bad option / nothing to inspect
#
# Usage
#   bash check_docker_tls_exposure.sh
#   bash check_docker_tls_exposure.sh --root / --json
#   bash check_docker_tls_exposure.sh --engine-version 29.8.1
#   bash check_docker_tls_exposure.sh --quiet
#   bash check_docker_tls_exposure.sh --self-test
#
# Offline RPM hosts: write "name version-release" lines from
#   rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' | grep -iE 'docker|moby' \
#     > /tmp/docker-pkgs.txt
# and place it at <root>/var/lib/rpm/packages.list (or copy it to a temp root).
#
# References (verified 2026-12-26 KST)
#   GHSA-7cfq-22r6-qp73 https://github.com/moby/moby/security/advisories/GHSA-7cfq-22r6-qp73
#   CVE-2026-92543      https://www.cve.org/CVERecord?id=CVE-2026-92543
#   NVD                 https://nvd.nist.gov/vuln/detail/CVE-2026-92543
#   Fix commits         https://github.com/moby/moby/commit/db9f143dae0692f11ee7a2d32cdc9066049a673b
#   Debian tracker      https://security-tracker.debian.org/tracker/CVE-2026-92543
#   Ubuntu              https://ubuntu.com/security/CVE-2026-92543
#   Alpine               https://security.alpinelinux.org/vuln/CVE-2026-92543
#   Amazon Linux ALAS    https://alas.aws.amazon.com/AL2023/ALAS2023-2026-3266.html

set -u

SCRIPT_VERSION="1.0.0"
FIXED_VERSION="29.8.2"
LOOPBACK_CHANGE_VERSION="29.10.0"
AMZN_FIXED="25.0.18-1.amzn2023.0.1"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="/"
OPT_ENGINE_VERSION=""

FINDINGS=()
EXIT_CODE=0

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
  echo "usage: $0 [--root DIR] [--engine-version VER] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# strip epoch then take the leading dotted numeric part: "5:29.8.2-1~ubuntu" -> 29.8.2
extract_base() {
  local v="$1"
  v="${v#*:}"
  v="${v#*:}"
  printf '%s\n' "$v" | sed -nE 's/^([0-9]+(\.[0-9]+)*).*/\1/p'
}

num() { # strip leading zeros safely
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

os_id() {
  local f="$OPT_ROOT/etc/os-release" id="unknown"
  if [ -r "$f" ]; then
    id=$(sed -nE 's/^ID="?([^"]*)"?.*/\1/p' "$f" | head -1)
    [ -n "$id" ] || id="unknown"
  fi
  printf '%s' "$id"
}

# ---------------------------------------------------------------- package sources
# prints TSV: NAME \t VERSION \t SOURCE
read_dpkg() {
  local f="$OPT_ROOT/var/lib/dpkg/status" name="" ver="" st="" line
  [ -r "$f" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      Package:*) name="${line#Package: }" ;;
      Version:*) ver="${line#Version: }" ;;
      Status:*) st="${line#Status: }" ;;
      "")
        if [ -n "$name" ] && [ -n "$ver" ]; then
          case "$st" in
            *"install ok installed"*|"") printf '%s\t%s\tdpkg\n' "$name" "$ver" ;;
          esac
        fi
        name=""; ver=""; st=""
        ;;
    esac
  done < "$f"
  [ -n "$name" ] && [ -n "$ver" ] && printf '%s\t%s\tdpkg\n' "$name" "$ver"
  return 0
}

read_apk() {
  local f="$OPT_ROOT/lib/apk/db/installed" p="" v="" line
  [ -r "$f" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      P:*) p="${line#P:}" ;;
      V:*) v="${line#V:}" ;;
      "")
        if [ -n "$p" ] && [ -n "$v" ]; then printf '%s\t%s\tapk\n' "$p" "$v"; fi
        p=""; v=""
        ;;
    esac
  done < "$f"
  if [ -n "$p" ] && [ -n "$v" ]; then printf '%s\t%s\tapk\n' "$p" "$v"; fi
  return 0
}

read_rpm_list() {
  local f="$OPT_ROOT/var/lib/rpm/packages.list" n v line
  [ -r "$f" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ""|"#"*) continue ;; esac
    n=$(printf '%s' "$line" | awk '{print $1}')
    v=$(printf '%s' "$line" | awk '{print $2}')
    [ -n "$n" ] && [ -n "$v" ] && printf '%s\t%s\trpm\n' "$n" "$v"
  done < "$f"
  return 0
}

is_docker_pkg() {
  case "$1" in
    docker-ce|docker-ce-cli|docker-ce-rootless-extras|docker-engine|docker|docker.io|docker.io-app|moby-engine|moby-cli|docker-ee) return 0 ;;
    *) return 1 ;;
  esac
}

is_distro_docker_pkg() {
  case "$1" in
    docker.io|docker.io-app|docker) return 0 ;;
    *) return 1 ;;
  esac
}

check_packages() {
  local name ver src base cmp seen=0 osid
  osid=$(os_id)

  # manual engine version wins for the engine verdict
  if [ -n "$OPT_ENGINE_VERSION" ]; then
    base=$(extract_base "$OPT_ENGINE_VERSION")
    if [ -n "$base" ]; then
      seen=1
      cmp=$(vercmp "$base" "$FIXED_VERSION")
      if [ "$cmp" -lt 0 ]; then
        add_finding "PKG-DOCKER-VULN" "HIGH" "Docker Engine $base is vulnerable to CVE-2026-92543" \
          "--engine-version $OPT_ENGINE_VERSION < $FIXED_VERSION — upgrade Docker Engine to $FIXED_VERSION or later (29.10.2 latest, 2026-12-10)"
      else
        add_finding "PKG-DOCKER-FIXED" "INFO" "Docker Engine $base includes the fix" \
          ">= $FIXED_VERSION (commit db9f143: all resolved addresses must match an insecure CIDR)"
      fi
    fi
  fi

  local out
  out=$(
    read_dpkg
    read_apk
    read_rpm_list
  )
  while IFS=$'\t' read -r name ver src; do
    [ -n "$name" ] || continue
    is_docker_pkg "$name" || continue
    seen=1

    # Amazon Linux backport (ALAS2023-2026-3266: docker 25.0.18-1.amzn2023.0.1)
    case "$ver" in
      *amzn2023*)
        local abase arel
        abase=$(extract_base "$ver")
        arel="${ver#*-}"
        if [ "$(vercmp "$abase" "25.0.18")" -ge 0 ] && [ "$(vercmp "$arel" "1.amzn2023.0.1")" -ge 0 ]; then
          add_finding "PKG-AMZN-BACKPORT" "INFO" "Amazon Linux docker $ver carries the ALAS2023-2026-3266 backport" \
            "$name $ver — fixed for CVE-2026-92543 via $AMZN_FIXED if release >= $AMZN_FIXED"
          continue
        fi
        ;;
    esac

    base=$(extract_base "$ver")
    [ -n "$base" ] || continue
    cmp=$(vercmp "$base" "$FIXED_VERSION")
    if [ "$cmp" -lt 0 ]; then
      add_finding "PKG-DOCKER-VULN" "HIGH" "Docker Engine $base is vulnerable to CVE-2026-92543" \
        "$name $ver ($src) < $FIXED_VERSION — upgrade Docker Engine to $FIXED_VERSION or later"
      if is_distro_docker_pkg "$name" && [ "$src" = "dpkg" ]; then
        add_finding "PKG-DISTRO-UNPATCHED" "HIGH" "Debian/Ubuntu $name package is still unpatched" \
          "$name $ver on $osid — Debian docker.io: unfixed (bug #1156387, trixie no-dsa Minor) · Ubuntu docker.io/docker.io-app: Needs evaluation (2026-10-17)"
      fi
    else
      add_finding "PKG-DOCKER-FIXED" "INFO" "Docker Engine $base includes the fix" \
        "$name $ver ($src) >= $FIXED_VERSION (commit db9f143)"
    fi
  done <<< "$out"

  if [ "$seen" -eq 0 ]; then
    add_finding "PKG-NOT-FOUND" "INFO" "No Docker Engine package found under $OPT_ROOT" \
      "Run 'docker version' and pass --engine-version <Server.Version>, or point --root at the host filesystem"
  fi
}

# ---------------------------------------------------------------- daemon config
check_daemon_config() {
  local dj="$OPT_ROOT/etc/docker/daemon.json"
  local has_key=0

  if [ -r "$dj" ]; then
    if grep -Eq '"insecure-registries"' "$dj" 2>/dev/null; then
      has_key=1
      # non-empty list? collapse whitespace, look for a quoted entry
      local block
      block=$(tr '\n' ' ' < "$dj" | sed -nE 's/.*"insecure-registries"[[:space:]]*:[[:space:]]*\[([^]]*)\].*/\1/p')
      if printf '%s' "$block" | grep -Eq '"[^"]+"'; then
        add_finding "CFG-INSECURE-REGISTRIES" "WARN" "daemon.json defines insecure-registries" \
          "$dj lists: $(printf '%s' "$block" | tr -s ' ' | cut -c1-120) — plain HTTP / unverified TLS registries; removing them is NOT a workaround for CVE-2026-92543 (loopback is added by default)"
      fi
    fi
  fi

  # command line flags
  local f hit=""
  for f in "$OPT_ROOT"/etc/systemd/system/docker*.service "$OPT_ROOT"/etc/systemd/system/docker.service.d/*.conf \
           "$OPT_ROOT/etc/default/docker" "$OPT_ROOT/etc/sysconfig/docker" "$OPT_ROOT/etc/conf.d/docker"; do
    [ -r "$f" ] || continue
    if grep -q -- '--insecure-registry' "$f" 2>/dev/null; then
      hit="$hit $f"
    fi
  done
  if [ -n "$hit" ]; then
    add_finding "CFG-INSECURE-FLAG" "WARN" "--insecure-registry passed to the Docker daemon" \
      "$(printf '%s' "$hit" | sed 's/^ //') — insecure registries skip certificate verification; loopback CIDRs are added anyway on < $LOOPBACK_CHANGE_VERSION"
  fi

  # Docker 29.10.0 change: loopback default insecurity only when the key is omitted
  local eff=""
  if [ -n "$OPT_ENGINE_VERSION" ]; then
    eff=$(extract_base "$OPT_ENGINE_VERSION")
  else
    eff=$( { read_dpkg; read_apk; read_rpm_list; } 2>/dev/null | awk -F'\t' '
      $1 ~ /^(docker-ce|docker|docker.io|docker.io-app|docker-engine|moby-engine)$/ {print $2}' | head -1 )
    eff=$(extract_base "$eff")
  fi
  if [ -n "$eff" ] && [ "$(vercmp "$eff" "$LOOPBACK_CHANGE_VERSION")" -ge 0 ] && [ "$has_key" -eq 0 ]; then
    add_finding "CFG-LOOPBACK-DEFAULT" "INFO" "Loopback registries are still insecure by default" \
      "Engine $eff: 127.0.0.0/8 and ::1/128 stay insecure when insecure-registries is omitted — set \"insecure-registries\": [] in daemon.json to disable all default insecure registries"
  fi
}

# ---------------------------------------------------------------- DNS / hosts
check_dns() {
  local hf="$OPT_ROOT/etc/hosts"
  local hits=""
  if [ -r "$hf" ]; then
    hits=$(awk '!/^[[:space:]]*#/ && NF >= 2 && $1 ~ /^127\./ { for (i=2;i<=NF;i++) if ($i != "localhost" && $i != "localhost.localdomain" && $i != "ip6-localhost" && $i != "ip6-loopback") print $i " -> " $1 }' "$hf" | head -5)
    local hits6
    hits6=$(awk '!/^[[:space:]]*#/ && NF >= 2 && $1 == "::1" { for (i=2;i<=NF;i++) if ($i != "localhost" && $i != "ip6-localhost" && $i != "ip6-loopback") print $i " -> " $1 }' "$hf" | head -5)
    if [ -n "$hits" ] || [ -n "$hits6" ]; then
      add_finding "DNS-HOSTS-LOOPBACK" "WARN" "A non-localhost hostname maps to loopback in /etc/hosts" \
        "$(printf '%s %s' "$hits" "$hits6" | tr -s ' ' | cut -c1-140) — on Docker Engine < $FIXED_VERSION one loopback answer makes the whole registry insecure (GHSA-7cfq-22r6-qp73)"
    fi
  fi

  local rf="$OPT_ROOT/etc/resolv.conf"
  if [ -r "$rf" ]; then
    local ns
    ns=$(awk '/^[[:space:]]*nameserver/ {print $2}' "$rf" | tr '\n' ' ' | sed 's/ $//')
    if printf '%s' "$ns" | grep -Eq '(^| )(127\.[0-9.]+|::1)( |$)'; then
      add_finding "DNS-RESOLV-LOOPBACK" "INFO" "Docker daemon resolves via a loopback resolver" \
        "nameserver: $ns — the precondition is DNS response manipulation; a local or hijackable resolver is on that path"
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
  echo "check_docker_tls_exposure.sh v$SCRIPT_VERSION — CVE-2026-92543 read-only check (no network)"
  echo "root: $OPT_ROOT   engine override: ${OPT_ENGINE_VERSION:-none}"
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
  printf '{"script":"check_docker_tls_exposure.sh","version":"%s","read_only":true,"network":false,"cve":"CVE-2026-92543","root":"%s","engine_override":"%s","exit_code":%s,"counts":{"HIGH":%s,"WARN":%s,"INFO":%s},"findings":[' \
    "$SCRIPT_VERSION" "$(json_escape "$OPT_ROOT")" "$(json_escape "$OPT_ENGINE_VERSION")" "$EXIT_CODE" "$(counts HIGH)" "$(counts WARN)" "$(counts INFO)"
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
  check_packages
  check_daemon_config
  check_dns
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

mk_dpkg() { # root name version
  mkdir -p "$1/var/lib/dpkg"
  printf 'Package: %s\nStatus: install ok installed\nVersion: %s\nArchitecture: amd64\n\n' "$2" "$3" >> "$1/var/lib/dpkg/status"
}

selftest() {
  local tmp rc out
  tmp=$(mktemp -d 2>/dev/null || echo "/tmp/chk108_$$")
  mkdir -p "$tmp"
  trap 'rm -rf "$tmp"' RETURN

  # ---------- T1: empty root -> no HIGH/WARN, rc 0
  mkdir -p "$tmp/t1/root/etc"
  rc=0; out=$(bash "$0" --root "$tmp/t1/root" --quiet 2>/dev/null) || rc=$?
  test_rc "empty root rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-NOT-FOUND'; st_ok "PKG-NOT-FOUND" "$?"

  # ---------- T2: docker-ce 29.8.2 fixed -> rc 0
  mkdir -p "$tmp/t2/root"
  mk_dpkg "$tmp/t2/root" docker-ce "5:29.8.2-1~ubuntu.24.04~noble"
  rc=0; out=$(bash "$0" --root "$tmp/t2/root" --quiet 2>/dev/null) || rc=$?
  test_rc "docker-ce 29.8.2 rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-FIXED'; st_ok "fixed id" "$?"

  # ---------- T3: docker-ce 29.7.1 vulnerable -> rc 1
  mkdir -p "$tmp/t3/root"
  mk_dpkg "$tmp/t3/root" docker-ce "5:29.7.1-1~ubuntu.24.04~noble"
  rc=0; out=$(bash "$0" --root "$tmp/t3/root" --quiet 2>/dev/null) || rc=$?
  test_rc "docker-ce 29.7.1 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-VULN'; st_ok "vuln id" "$?"
  printf '%s\n' "$out" | grep -qx 'PKG-DISTRO-UNPATCHED'; st_ok "docker-ce is not distro pkg" "$([ $? -ne 0 ] && echo 0 || echo 1)"

  # ---------- T4: Debian trixie docker.io 26.1.5 -> vuln + distro unpatched
  mkdir -p "$tmp/t4/root/etc"
  printf 'ID=debian\nVERSION_ID="13"\n' > "$tmp/t4/root/etc/os-release"
  mk_dpkg "$tmp/t4/root" docker.io "26.1.5+dfsg1-9+deb13u1"
  rc=0; out=$(bash "$0" --root "$tmp/t4/root" --quiet 2>/dev/null) || rc=$?
  test_rc "debian trixie docker.io rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-VULN'; st_ok "trixie vuln" "$?"
  printf '%s\n' "$out" | grep -qx 'PKG-DISTRO-UNPATCHED'; st_ok "trixie distro unpatched" "$?"

  # ---------- T5: Debian bookworm docker.io 20.10.24
  mkdir -p "$tmp/t5/root/etc"
  printf 'ID=debian\nVERSION_ID="12"\n' > "$tmp/t5/root/etc/os-release"
  mk_dpkg "$tmp/t5/root" docker.io "20.10.24+dfsg1-1+deb12u1"
  rc=0; out=$(bash "$0" --root "$tmp/t5/root" --quiet 2>/dev/null) || rc=$?
  test_rc "bookworm docker.io rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DISTRO-UNPATCHED'; st_ok "bookworm distro unpatched" "$?"

  # ---------- T6: Ubuntu docker.io-app
  mkdir -p "$tmp/t6/root/etc"
  printf 'ID=ubuntu\nVERSION_ID="24.04"\n' > "$tmp/t6/root/etc/os-release"
  mk_dpkg "$tmp/t6/root" docker.io-app "28.5.2-0ubuntu1"
  rc=0; out=$(bash "$0" --root "$tmp/t6/root" --quiet 2>/dev/null) || rc=$?
  test_rc "ubuntu docker.io-app rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DISTRO-UNPATCHED'; st_ok "ubuntu app distro unpatched" "$?"

  # ---------- T7: Alpine apk docker 29.8.2-r0 fixed
  mkdir -p "$tmp/t7/root/lib/apk/db"
  printf 'P:docker\nV:29.8.2-r0\n\n' > "$tmp/t7/root/lib/apk/db/installed"
  rc=0; out=$(bash "$0" --root "$tmp/t7/root" --quiet 2>/dev/null) || rc=$?
  test_rc "alpine 29.8.2-r0 rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-FIXED'; st_ok "alpine fixed" "$?"

  # ---------- T8: Alpine apk docker 29.7.0-r0 vulnerable
  mkdir -p "$tmp/t8/root/lib/apk/db"
  printf 'P:docker\nV:29.7.0-r0\n\n' > "$tmp/t8/root/lib/apk/db/installed"
  rc=0; out=$(bash "$0" --root "$tmp/t8/root" --quiet 2>/dev/null) || rc=$?
  test_rc "alpine 29.7.0-r0 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-VULN'; st_ok "alpine vuln" "$?"

  # ---------- T9: --engine-version boundaries
  mkdir -p "$tmp/t9/root"
  rc=0; bash "$0" --root "$tmp/t9/root" --engine-version 29.8.1 --quiet >/dev/null 2>&1 || rc=$?
  test_rc "29.8.1 rc1" 1 "$rc"
  rc=0; bash "$0" --root "$tmp/t9/root" --engine-version 29.8.2 --quiet >/dev/null 2>&1 || rc=$?
  test_rc "29.8.2 rc0" 0 "$rc"
  rc=0; bash "$0" --root "$tmp/t9/root" --engine-version 29.10.2 --quiet >/dev/null 2>&1 || rc=$?
  test_rc "29.10.2 rc0" 0 "$rc"
  rc=0; bash "$0" --root "$tmp/t9/root" --engine-version 29.9.3 --quiet >/dev/null 2>&1 || rc=$?
  test_rc "29.9.3 rc0" 0 "$rc"
  rc=0; out=$(bash "$0" --root "$tmp/t9/root" --engine-version 28.5.2 --quiet 2>/dev/null) || rc=$?
  test_rc "28.5.2 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-VULN'; st_ok "28.5.2 vuln" "$?"

  # ---------- T10: 29.10.2 + loopback default (no insecure-registries key) -> INFO only
  mkdir -p "$tmp/t10/root/etc/docker"
  printf '{\n  "log-driver": "json-file"\n}\n' > "$tmp/t10/root/etc/docker/daemon.json"
  rc=0; out=$(bash "$0" --root "$tmp/t10/root" --engine-version 29.10.2 --quiet 2>/dev/null) || rc=$?
  test_rc "29.10 loopback default rc0 (INFO)" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'CFG-LOOPBACK-DEFAULT'; st_ok "loopback default id" "$?"

  # ---------- T11: 29.10.2 + "insecure-registries": [] -> no warning
  mkdir -p "$tmp/t11/root/etc/docker"
  printf '{\n  "insecure-registries": []\n}\n' > "$tmp/t11/root/etc/docker/daemon.json"
  rc=0; bash "$0" --root "$tmp/t11/root" --engine-version 29.10.2 --quiet >/dev/null 2>&1 || rc=$?
  test_rc "29.10 empty list rc0" 0 "$rc"

  # ---------- T12: daemon.json insecure-registries non-empty -> WARN
  mkdir -p "$tmp/t12/root/etc/docker"
  printf '{\n  "insecure-registries": ["registry.local:5000"]\n}\n' > "$tmp/t12/root/etc/docker/daemon.json"
  rc=0; out=$(bash "$0" --root "$tmp/t12/root" --engine-version 29.8.2 --quiet 2>/dev/null) || rc=$?
  test_rc "insecure-registries rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'CFG-INSECURE-REGISTRIES'; st_ok "insecure-registries id" "$?"

  # ---------- T13: systemd drop-in --insecure-registry
  mkdir -p "$tmp/t13/root/etc/systemd/system/docker.service.d"
  printf '[Service]\nExecStart=\nExecStart=/usr/bin/dockerd --insecure-registry 10.0.0.5:5000\n' \
    > "$tmp/t13/root/etc/systemd/system/docker.service.d/override.conf"
  rc=0; out=$(bash "$0" --root "$tmp/t13/root" --engine-version 29.8.2 --quiet 2>/dev/null) || rc=$?
  test_rc "insecure flag rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'CFG-INSECURE-FLAG'; st_ok "insecure flag id" "$?"

  # ---------- T14: /etc/hosts loopback registry hostname
  mkdir -p "$tmp/t14/root/etc"
  printf '127.0.0.1 localhost\n127.0.0.1 registry.internal\n' > "$tmp/t14/root/etc/hosts"
  rc=0; out=$(bash "$0" --root "$tmp/t14/root" --engine-version 29.8.2 --quiet 2>/dev/null) || rc=$?
  test_rc "hosts loopback rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'DNS-HOSTS-LOOPBACK'; st_ok "hosts loopback id" "$?"

  # localhost-only hosts -> no warning
  mkdir -p "$tmp/t14b/root/etc"
  printf '127.0.0.1 localhost\n::1 ip6-localhost\n' > "$tmp/t14b/root/etc/hosts"
  rc=0; bash "$0" --root "$tmp/t14b/root" --engine-version 29.8.2 --quiet >/dev/null 2>&1 || rc=$?
  test_rc "hosts localhost only rc0" 0 "$rc"

  # ---------- T15: resolv.conf loopback resolver -> INFO only
  mkdir -p "$tmp/t15/root/etc"
  printf 'nameserver 127.0.0.53\noptions edns0\n' > "$tmp/t15/root/etc/resolv.conf"
  rc=0; out=$(bash "$0" --root "$tmp/t15/root" --engine-version 29.8.2 --quiet 2>/dev/null) || rc=$?
  test_rc "resolv loopback rc0 (INFO only)" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'DNS-RESOLV-LOOPBACK'; st_ok "resolv loopback id" "$?"

  # ---------- T16: Amazon Linux 2023 backport
  mkdir -p "$tmp/t16/root/var/lib/rpm"
  printf 'docker 25.0.18-1.amzn2023.0.1\n' > "$tmp/t16/root/var/lib/rpm/packages.list"
  rc=0; out=$(bash "$0" --root "$tmp/t16/root" --quiet 2>/dev/null) || rc=$?
  test_rc "amzn backport rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-AMZN-BACKPORT'; st_ok "amzn backport id" "$?"

  mkdir -p "$tmp/t16b/root/var/lib/rpm"
  printf 'docker 25.0.17-1.amzn2023.0.1\n' > "$tmp/t16b/root/var/lib/rpm/packages.list"
  rc=0; out=$(bash "$0" --root "$tmp/t16b/root" --quiet 2>/dev/null) || rc=$?
  test_rc "amzn old rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'PKG-DOCKER-VULN'; st_ok "amzn old vuln" "$?"

  # ---------- T17: JSON shape
  out=$(bash "$0" --root "$tmp/t4/root" --json 2>/dev/null)
  printf '%s' "$out" | grep -q '"script":"check_docker_tls_exposure.sh"'; st_ok "json script" "$?"
  printf '%s' "$out" | grep -q '"read_only":true'; st_ok "json read_only" "$?"
  printf '%s' "$out" | grep -q '"network":false'; st_ok "json network" "$?"
  printf '%s' "$out" | grep -q '"cve":"CVE-2026-92543"'; st_ok "json cve" "$?"
  printf '%s' "$out" | grep -q '"id":"PKG-DOCKER-VULN"'; st_ok "json finding" "$?"
  printf '%s' "$out" | grep -q '"exit_code":1'; st_ok "json exit_code" "$?"
  printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["counts"]["HIGH"]>=1 and len(d["findings"])>=2' 2>/dev/null; st_ok "json parses" "$?"

  # ---------- T18: bad option rc2, missing root rc2
  rc=0; bash "$0" --nope >/dev/null 2>&1 || rc=$?
  test_rc "bad option rc2" 2 "$rc"
  rc=0; bash "$0" --root "$tmp/does-not-exist" >/dev/null 2>&1 || rc=$?
  test_rc "missing root rc2" 2 "$rc"

  # ---------- T19: static safety — no network binaries, no writes, set -u
  ! grep -Ev 'st_ok|^[[:space:]]*#' "$0" | grep -Eq '(^|[^a-z_])(curl|wget|nc|ncat|ssh|scp|telnet)([^a-z_]|$)'; st_ok "no network binaries" "$?"
  grep -q 'set -u' "$0"; st_ok "set -u" "$?"
  rc=0; bash "$0" --help >/dev/null 2>&1 || rc=$?
  test_rc "help rc0" 0 "$rc"

  # ---------- T20: version compare helpers
  [ "$(vercmp 29.8.2 29.8.2)" = "0" ]; st_ok "vercmp eq" "$?"
  [ "$(vercmp 29.10.0 29.8.2)" = "1" ]; st_ok "vercmp 29.10 > 29.8" "$?"
  [ "$(vercmp 29.8.10 29.8.2)" = "1" ]; st_ok "vercmp numeric segment" "$?"
  [ "$(vercmp 20.10.24 29.8.2)" = "-1" ]; st_ok "vercmp older" "$?"
  [ "$(extract_base '5:29.8.2-1~ubuntu.24.04~noble')" = "29.8.2" ]; st_ok "extract_base epoch" "$?"
  [ "$(extract_base '26.1.5+dfsg1-9+deb13u1')" = "26.1.5" ]; st_ok "extract_base plus" "$?"

  echo "SELFTEST: ${st_pass}/${st_pass} passed, ${st_fail} failed"
  [ "$st_fail" -eq 0 ] && return 0 || return 1
}

main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --root) [ $# -ge 2 ] || die_usage; OPT_ROOT="$2"; shift 2 ;;
      --engine-version) [ $# -ge 2 ] || die_usage; OPT_ENGINE_VERSION="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '2,42p' "$0" 2>/dev/null || echo "usage: $0 [--root DIR] [--engine-version VER] [--json] [--quiet] [--self-test]"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi

  if [ ! -d "$OPT_ROOT" ]; then echo "root not found: $OPT_ROOT" >&2; exit 2; fi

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
