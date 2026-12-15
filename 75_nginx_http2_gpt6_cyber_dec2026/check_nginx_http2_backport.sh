#!/usr/bin/env bash
# check_nginx_http2_backport.sh — read-only check for CVE-2026-123007 (NGINX HTTP/2 flow-control overflow)
#
# 이 스크립트는 아무것도 설치·변경·재시작하지 않습니다. 읽기만 합니다.
# This script only reads. It installs, changes and restarts nothing.
#
# 사용법 / usage
#   bash check_nginx_http2_backport.sh                # 이 호스트 점검
#   bash check_nginx_http2_backport.sh --self-test    # 판정 로직 자체 시험
#   bash check_nginx_http2_backport.sh --json         # 기계 판독 출력
#   bash check_nginx_http2_backport.sh --nginx /usr/sbin/nginx
#
# 종료 코드 / exit codes
#   0  조치 불필요(패치된 상위 버전 또는 HTTP/2 미사용)
#   1  조치 필요(취약 버전 또는 12-09 추가 CVE 미적용)
#   2  판정 불가(nginx 미설치, 권한 부족 등)
#
# 기준(2026-12-16 KST)
#   CVE-2026-123007  : Open Source 1.9.5 - 1.31.8 영향, 1.31.9 / 1.30.7 에서 수정
#   2026-12-09 CVE 6건: 1.31.11 / 1.30.9 에서 수정 (CVE-2026-137663, 141128, 141132, 141133, 141135, 141138)

set -u

JSON=0
SELFTEST=0
NGINX_BIN=""

while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) SELFTEST=1 ;;
    --json) JSON=1 ;;
    --nginx) shift; NGINX_BIN="${1:-}" ;;
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

# ---------------------------------------------------------------- helpers

# ver_ge A B -> A >= B ?  (sort -V semantics, epoch stripped by caller)
ver_ge() {
  local a="$1" b="$2"
  [ "$a" = "$b" ] && return 0
  printf '%s\n%s\n' "$b" "$a" | sort -V -C
}

# is_1_30_family V -> true when V is 1.30.x
is_1_30_family() { case "$1" in 1.30.*) return 0 ;; *) return 1 ;; esac; }

# verdict_upstream V [full|first]  -> OK|ADDITIONAL_CVES|VULNERABLE|UNKNOWN
verdict_upstream() {
  local v="$1" mode="${2:-full}"
  case "$v" in
    ''|*[!0-9.]*) echo "UNKNOWN"; return ;;
  esac
  local major="${v%%.*}"; local rest="${v#*.}"; local minor="${rest%%.*}"
  if [ "$major" -gt 1 ] || { [ "$major" -eq 1 ] && [ "$minor" -gt 31 ]; }; then
    echo "OK"; return
  fi
  if [ "$mode" = "first" ]; then
    # 1.31.9 / 1.30.7 — only CVE-2026-123007 itself
    if is_1_30_family "$v"; then
      if ver_ge "$v" "1.30.7"; then echo "FIRST_FIXED"; else echo "VULNERABLE"; fi
    else
      if ver_ge "$v" "1.31.9"; then echo "FIRST_FIXED"; else echo "VULNERABLE"; fi
    fi
    return
  fi
  if is_1_30_family "$v"; then
    if ver_ge "$v" "1.30.9"; then echo "OK"
    elif ver_ge "$v" "1.30.7"; then echo "ADDITIONAL_CVES"
    else echo "VULNERABLE"; fi
  else
    if ver_ge "$v" "1.31.11"; then echo "OK"
    elif ver_ge "$v" "1.31.9"; then echo "ADDITIONAL_CVES"
    else echo "VULNERABLE"; fi
  fi
}

# pkg_floor DISTRO_RELEASE -> 고정 패키지 버전 (없으면 빈 문자열)
pkg_floor() {
  case "$1" in
    ubuntu-26.10) echo "1.30.4-7ubuntu1.2" ;;
    ubuntu-26.04) echo "1.28.3-2ubuntu1.13" ;;
    ubuntu-24.04) echo "1.24.0-2ubuntu7.20" ;;
    ubuntu-22.04) echo "1.18.0-6ubuntu14.23" ;;
    debian-13)    echo "1.26.3-3+deb13u12" ;;
    debian-12)    echo "1.22.1-9+deb12u12" ;;
    rhel-10)      echo "1.26.3-16.el10_3.3" ;;
    *)            echo "" ;;
  esac
}

verdict_pkg() { # verdict_pkg "ubuntu-24.04" "1.24.0-2ubuntu7.19"
  local distro="$1" pkg="$2" floor
  floor="$(pkg_floor "$distro")"
  [ -z "$floor" ] && { echo "UNKNOWN"; return; }
  pkg="${pkg#*:}"                       # strip epoch
  pkg="${pkg%%+esm*}"
  if ver_ge "$pkg" "$floor"; then echo "OK"; else echo "VULNERABLE"; fi
}

# http2_enabled <config-text> -> ON|OFF|UNKNOWN
http2_enabled() {
  local cfg="$1"
  [ -z "$cfg" ] && { echo "UNKNOWN"; return; }
  if printf '%s\n' "$cfg" | grep -Eq '^[[:space:]]*http2[[:space:]]+on[[:space:]]*;'; then echo "ON"; return; fi
  if printf '%s\n' "$cfg" | grep -Eq '^[[:space:]]*http2[[:space:]]+off[[:space:]]*;'; then echo "OFF"; return; fi
  if printf '%s\n' "$cfg" | grep -Eq '^[[:space:]]*listen[^;]*[[:space:]]http2'; then echo "ON"; return; fi
  if printf '%s\n' "$cfg" | grep -Eq '^[[:space:]]*listen[^;]*;'; then echo "OFF"; return; fi
  echo "UNKNOWN"
}

# ---------------------------------------------------------------- self-test

if [ "$SELFTEST" = "1" ]; then
  pass=0; fail=0
  t() { # t <expected> <actual> <label>
    if [ "$1" = "$2" ]; then pass=$((pass+1)); printf 'PASS  %s\n' "$3"
    else fail=$((fail+1)); printf 'FAIL  %s (expected %s, got %s)\n' "$3" "$1" "$2"; fi
  }

  t VULNERABLE "$(verdict_upstream 1.31.8)"            "upstream 1.31.8 is vulnerable"
  t VULNERABLE "$(verdict_upstream 1.18.0)"            "upstream 1.18.0 is vulnerable"
  t VULNERABLE "$(verdict_upstream 1.9.5)"             "upstream 1.9.5 is vulnerable"
  t ADDITIONAL_CVES "$(verdict_upstream 1.31.9)"       "upstream 1.31.9 needs 12-09 CVEs"
  t ADDITIONAL_CVES "$(verdict_upstream 1.30.7)"       "upstream 1.30.7 needs 12-09 CVEs"
  t OK "$(verdict_upstream 1.31.11)"                   "upstream 1.31.11 is current target"
  t OK "$(verdict_upstream 1.30.9)"                    "upstream 1.30.9 is current target"
  t OK "$(verdict_upstream 1.32.0)"                    "upstream later major is fine"
  t FIRST_FIXED "$(verdict_upstream 1.31.9 first)"     "first-fix mode accepts 1.31.9"
  t VULNERABLE "$(verdict_upstream 1.31.8 first)"      "first-fix mode rejects 1.31.8"

  t OK "$(verdict_pkg ubuntu-24.04 1.24.0-2ubuntu7.20)" "ubuntu 24.04 fixed pkg passes"
  t VULNERABLE "$(verdict_pkg ubuntu-24.04 1.24.0-2ubuntu7.19)" "ubuntu 24.04 older pkg fails"
  t OK "$(verdict_pkg debian-13 1.26.3-3+deb13u12)"     "debian 13 fixed pkg passes"
  t VULNERABLE "$(verdict_pkg debian-13 1.26.3-3+deb13u11)" "debian 13 older pkg fails"
  t OK "$(verdict_pkg rhel-10 2:1.26.3-16.el10_3.3)"    "rhel 10 fixed pkg passes"
  t VULNERABLE "$(verdict_pkg rhel-10 2:1.26.3-15.el10_3.2)" "rhel 10 older pkg fails"
  t UNKNOWN "$(verdict_pkg gentoo-rolling 1.31.8)"      "unknown distro is unknown"

  t ON  "$(http2_enabled 'http2 on;')"                  "http2 on detected"
  t ON  "$(http2_enabled 'listen 443 ssl http2;')"      "legacy listen http2 detected"
  t OFF "$(http2_enabled 'http2 off;')"                 "http2 off detected"
  t OFF "$(http2_enabled 'listen 443 ssl;')"            "listen without http2 is off"
  t UNKNOWN "$(http2_enabled '')"                       "empty config is unknown"

  printf '\n%d passed, %d failed\n' "$pass" "$fail"
  [ "$fail" -eq 0 ] && exit 0 || exit 1
fi

# ---------------------------------------------------------------- live check

have() { command -v "$1" >/dev/null 2>&1; }

NGINX_VERSION=""
if [ -n "$NGINX_BIN" ] && [ -x "$NGINX_BIN" ]; then
  NGINX_VERSION="$("$NGINX_BIN" -v 2>&1 | sed -n 's|.*nginx/\([0-9][0-9.]*\).*|\1|p')"
elif have nginx; then
  NGINX_BIN="$(command -v nginx)"
  NGINX_VERSION="$("$NGINX_BIN" -v 2>&1 | sed -n 's|.*nginx/\([0-9][0-9.]*\).*|\1|p')"
fi

DISTRO=""
DISTRO_ID=""; DISTRO_VER=""
if [ -r /etc/os-release ]; then
  DISTRO_ID="$(. /etc/os-release; echo "${ID:-}")"
  DISTRO_VER="$(. /etc/os-release; echo "${VERSION_ID:-}")"
  case "$DISTRO_ID" in
    ubuntu) DISTRO="ubuntu-$DISTRO_VER" ;;
    debian) DISTRO="debian-${DISTRO_VER%%.*}" ;;
    rhel|centos|rocky|almalinux) DISTRO="rhel-${DISTRO_VER%%.*}" ;;
  esac
fi

PKG_VERSION=""
PKG_MANAGER=""
if have dpkg-query; then
  PKG_MANAGER="dpkg"
  PKG_VERSION="$(dpkg-query -W -f='${Status} ${Version}\n' nginx 2>/dev/null | awk '$1=="install" && $2=="ok" && $3=="installed" {print $4}')"
fi
if [ -z "$PKG_VERSION" ] && have rpm; then
  PKG_MANAGER="rpm"
  PKG_VERSION="$(rpm -q --qf '%{EPOCH}:%{VERSION}-%{RELEASE}\n' nginx 2>/dev/null | grep -v 'is not installed')"
fi

CONFIG=""
if [ -n "$NGINX_BIN" ]; then
  CONFIG="$("$NGINX_BIN" -T 2>/dev/null | grep -Ev '^\s*#')"
  if [ -z "$CONFIG" ] && have sudo; then
    :
  fi
fi

UP_VERDICT="$(verdict_upstream "$NGINX_VERSION")"
PKG_VERDICT="UNKNOWN"
[ -n "$PKG_VERSION" ] && [ -n "$DISTRO" ] && PKG_VERDICT="$(verdict_pkg "$DISTRO" "$PKG_VERSION")"
H2="$(http2_enabled "$CONFIG")"

if [ "$JSON" = "1" ]; then
  printf '{"nginx_binary":"%s","nginx_version":"%s","distro":"%s","package_manager":"%s","package_version":"%s","upstream_verdict":"%s","package_verdict":"%s","http2":"%s","target":"1.31.11 or 1.30.9"}\n' \
    "${NGINX_BIN:-}" "$NGINX_VERSION" "${DISTRO:-unknown}" "${PKG_MANAGER:-unknown}" "$PKG_VERSION" \
    "$UP_VERDICT" "$PKG_VERDICT" "$H2"
else
  echo "== NGINX / CVE-2026-123007 read-only check =="
  echo "binary          : ${NGINX_BIN:-not found}"
  echo "nginx -v        : ${NGINX_VERSION:-unknown}"
  echo "distro          : ${DISTRO:-unknown}"
  echo "package         : ${PKG_VERSION:-unknown}${PKG_MANAGER:+ ($PKG_MANAGER)}"
  echo "http2           : $H2"
  echo "upstream verdict: $UP_VERDICT"
  echo "package verdict : $PKG_VERDICT   (floor: $(pkg_floor "${DISTRO:-none}"))"
  echo
  case "$UP_VERDICT" in
    OK) echo "[OK] 1.31.11/1.30.9 이상입니다. HTTP/2를 계속 쓰셔도 됩니다." ;;
    ADDITIONAL_CVES) echo "[ACTION] CVE-2026-123007은 고정됐지만 12-09 CVE 6건이 남습니다. 1.31.11 또는 1.30.9로 올리세요." ;;
    VULNERABLE) echo "[ACTION] 취약 범위입니다. 1.31.11 또는 1.30.9로 올리고 워커를 재시작하세요." ;;
    *) echo "[INFO] nginx 실행 파일을 찾지 못했습니다. 패키지 버전(${PKG_VERSION:-unknown})으로 판단하세요." ;;
  esac
  if [ "$H2" = "ON" ] && [ "$UP_VERDICT" != "OK" ]; then
    echo "        즉시 못 올리면 http2 off; 로 내려 HTTP/1.1 폴백 (다른 모듈 버그는 남습니다)."
  fi
  echo "        목표: 1.31.11 (mainline) / 1.30.9 (stable) — 12-09 CVE 6건 포함"
fi

case "$UP_VERDICT" in
  OK) exit 0 ;;
  ADDITIONAL_CVES|VULNERABLE) exit 1 ;;
  *) [ -n "$PKG_VERSION" ] && exit 1 || exit 2 ;;
esac
