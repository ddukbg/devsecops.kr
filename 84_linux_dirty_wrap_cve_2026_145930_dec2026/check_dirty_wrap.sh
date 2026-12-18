#!/usr/bin/env bash
# check_dirty_wrap.sh — CVE-2026-145930 ("Dirty Wrap") Linux kTLS 읽기 전용 점검 스크립트
#
# 하는 일 (모두 읽기 전용, 시스템 변경 없음):
#   1. uname -r 커널이 업스트림/알려진 고정 버전 범위인지 판정
#   2. tls / bonding 모듈 로드 여부 (/proc/modules, 없으면 lsmod)
#   3. /etc/modprobe.d/*.conf 의 tls 차단 설정 확인 (install tls /bin/false vs blacklist tls)
#   4. NIC 본딩 인터페이스 여부 (완화 적용 시 네트워크 단절 경고)
#   5. CONFIG_TLS=y(빌트인) 여부 참고 표시, 컨테이너 환경 참고 표시
#
# 사용법:
#   bash check_dirty_wrap.sh            # 사람이 읽는 점검 결과
#   bash check_dirty_wrap.sh --json     # JSON 출력
#   bash check_dirty_wrap.sh --self-test  # 판정 로직 자체 테스트
#
# 종료 코드: 0 = 패치됨/영향 없음, 1 = 점검 필요(취약 가능), 2 = 사용법/환경 오류
# 주의: 이 스크립트는 참고용입니다. 최종 판단은 각 배포판 보안 공지와 uname -r을 함께 대조하세요.

set -u

EXIT_CODE=0
JSON_MODE=0
SELF_TEST=0

# ---------- 판정 로직(순수 함수) ----------
# 커널 릴리스 문자열에서 base X.Y.Z (또는 X.Y) 파싱
parse_base() {
  local rel="$1"
  printf '%s\n' "$rel" | sed -E 's/^([0-9]+)\.([0-9]+)(\.([0-9]+))?.*/\1 \2 \4/' | awk '{ if ($3=="") print $1"."$2".0"; else print $1"."$2"."$3 }'
}

ver_ge() { # $1 >= $2 (dotted numeric)
  [ "$1" = "$2" ] && return 0
  [ "$(printf '%s\n%s\n' "$1" "$2" | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | head -1)" = "$2" ]
}

# 알려진 배포판 고정 커널 (2026-12-19 확인: AlmaLinux 8/9/10, Debian은 base 파서로 처리)
vendor_fixed_check() {
  # prints "fixed" or "" ; matches AlmaLinux fixed builds or newer in same series
  local rel="$1"
  case "$rel" in
    4.18.0-553.*.el8_10*)
      # AlmaLinux 8: fixed from 4.18.0-553.200.2.el8_10
      local b; b=$(printf '%s' "$rel" | sed -E 's/^4\.18\.0-553\.([0-9]+)\.([0-9]+).*/\1.\2/')
      if ver_ge "$b" "200.2"; then printf 'fixed'; fi ;;
    5.14.0-741.*.el9_9*)
      local b; b=$(printf '%s' "$rel" | sed -E 's/^5\.14\.0-741\.([0-9]+)\.([0-9]+).*/\1.\2/')
      if ver_ge "$b" "37.2"; then printf 'fixed'; fi ;;
    6.12.0-264.*.el10_3*)
      local b; b=$(printf '%s' "$rel" | sed -E 's/^6\.12\.0-264\.([0-9]+)\.([0-9]+).*/\1.\2/')
      if ver_ge "$b" "27.2"; then printf 'fixed'; fi ;;
  esac
}

# classify_kernel <release> -> prints: fixed | vulnerable | legacy | vendor_check
classify_kernel() {
  local rel="$1"
  local vf; vf=$(vendor_fixed_check "$rel")
  if [ "$vf" = "fixed" ]; then
    printf 'fixed'
    return
  fi
  case "$rel" in
    4.18.0-553.*.el8_10*|5.14.0-741.*.el9_9*|6.12.0-264.*.el10_3*)
      printf 'vulnerable'; return ;;
  esac
  local base; base=$(parse_base "$rel")
  local maj min pat
  maj=${base%%.*}; min=$(printf '%s' "$base" | cut -d. -f2); pat=$(printf '%s' "$base" | cut -d. -f3)

  # 4.20 미만: 업스트림 코드 없음. 단, 배포판 백포트 가능(예: RHEL 8 4.18 / AlmaLinux 8 4.18는 영향)
  if [ "$maj" -lt 4 ] || { [ "$maj" -eq 4 ] && [ "$min" -lt 20 ]; }; then
    # 알려진 백포트 계열은 vendor_check
    case "$rel" in
      *el8*|*el9*|*ubuntu*|*~*|*Debian*)
        printf 'vendor_check' ;;
      *)
        printf 'legacy' ;;
    esac
    return
  fi

  # 업스트림 고정 브랜치
  if [ "$maj" -eq 6 ] && [ "$min" -eq 1 ]; then
    if [ "$pat" -ge 195 ]; then printf 'fixed'; else printf 'vulnerable'; fi; return
  fi
  if [ "$maj" -eq 6 ] && [ "$min" -eq 6 ]; then
    if [ "$pat" -ge 165 ]; then printf 'fixed'; else printf 'vulnerable'; fi; return
  fi
  if [ "$maj" -eq 6 ] && [ "$min" -eq 12 ]; then
    if [ "$pat" -ge 122 ]; then printf 'fixed'; else printf 'vulnerable'; fi; return
  fi
  if [ "$maj" -eq 6 ] && [ "$min" -eq 18 ]; then
    if [ "$pat" -ge 68 ]; then printf 'fixed'; else printf 'vulnerable'; fi; return
  fi
  if [ "$maj" -eq 7 ] && [ "$min" -eq 3 ]; then
    if [ "$pat" -ge 9 ]; then printf 'fixed'; else printf 'vulnerable'; fi; return
  fi
  if [ "$maj" -eq 7 ] && [ "$min" -eq 4 ]; then
    # 7.4-rc6 이상 / 7.4.0 정식 이상
    if printf '%s' "$rel" | grep -Eq '^7\.4-[0-9]+\.0-rc([6-9]|[1-9][0-9])'; then printf 'fixed'; return; fi
    if printf '%s' "$rel" | grep -Eq '^7\.4(-rc([6-9]|[1-9][0-9])|\.0$)'; then printf 'fixed'; return; fi
    if printf '%s' "$rel" | grep -Eq '^7\.4-rc[0-9]'; then
      # rc5 이하
      local rc; rc=$(printf '%s' "$rel" | sed -E 's/^7\.4-rc([0-9]+).*/\1/')
      if [ "$rc" -ge 6 ]; then printf 'fixed'; else printf 'vulnerable'; fi; return
    fi
    # 7.4.0 정식
    if [ "$pat" -ge 0 ] && printf '%s' "$rel" | grep -Eq '^7\.4\.0'; then printf 'fixed'; return; fi
    printf 'vulnerable'; return
  fi

  # 그 외 4.20 이상: 브랜치가 EOL이거나 고정 브랜치가 아님 → 취약(배포판 백포트는 별도 확인)
  case "$rel" in
    *el10*|*el9*|*el8*|*amzn*|*fc[0-9]*|*ubuntu*|*aws*|*gcp*|*azure*|*-generic*)
      # 알려진 배포판 커널의 백포트는 배포판 공지로 확인해야 함
      printf 'vendor_check' ;;
    *)
      printf 'vulnerable' ;;
  esac
}

# ---------- 로컬 점검 ----------
KERNEL_REL=""
CLASS=""
TLS_LOADED="unknown"
BOND_LOADED="unknown"
BOND_IFACES=""
MODPROBE_STATE="none"
MODPROBE_FILE=""
BUILTIN="unknown"
IN_CONTAINER="unknown"

read_kernel() { KERNEL_REL=$(uname -r 2>/dev/null || echo unknown); }

read_modules() {
  local mods=""
  if [ -r /proc/modules ]; then
    mods=$(cat /proc/modules 2>/dev/null)
  elif command -v lsmod >/dev/null 2>&1; then
    mods=$(lsmod 2>/dev/null)
  fi
  if [ -n "$mods" ]; then
    if printf '%s\n' "$mods" | grep -qE '^tls '; then TLS_LOADED="true"; else TLS_LOADED="false"; fi
    if printf '%s\n' "$mods" | grep -qE '^bonding '; then BOND_LOADED="true"; else BOND_LOADED="false"; fi
  fi
}

read_bonding() {
  local list=""
  if [ -d /sys/class/net ]; then
    for p in /sys/class/net/*/bonding; do
      [ -d "$p" ] || continue
      local n; n=$(basename "$(dirname "$p")")
      list="$list $n"
    done
  fi
  BOND_IFACES=$(printf '%s' "$list" | sed -E 's/^ +//')
}

read_modprobe() {
  local files=""
  for f in /etc/modprobe.d/*.conf /lib/modprobe.d/*.conf /usr/lib/modprobe.d/*.conf; do
    [ -r "$f" ] || continue
    files="$files $f"
    if grep -Eq '^[[:space:]]*install[[:space:]]+tls[[:space:]]+/bin/false([[:space:]]|$)' "$f" 2>/dev/null; then
      MODPROBE_STATE="blocked_install"
      MODPROBE_FILE="$f"
    fi
  done
  if [ "$MODPROBE_STATE" = "none" ]; then
    for f in $files; do
      if grep -Eq '^[[:space:]]*blacklist[[:space:]]+tls([[:space:]]|$)' "$f" 2>/dev/null; then
        MODPROBE_STATE="blacklist_only"
        MODPROBE_FILE="$f"
      fi
    done
  fi
}

read_config() {
  local kc="/boot/config-$KERNEL_REL"
  if [ -r "$kc" ]; then
    local line; line=$(grep -E '^CONFIG_TLS=' "$kc" 2>/dev/null || true)
    case "$line" in
      CONFIG_TLS=y) BUILTIN="y" ;;
      CONFIG_TLS=m) BUILTIN="m" ;;
      CONFIG_TLS=*) BUILTIN="other" ;;
    esac
  fi
  if [ -f /.dockerenv ] || grep -qaE 'docker|kubepods|containerd|lxc' /proc/1/cgroup 2>/dev/null; then
    IN_CONTAINER="true"
  else
    IN_CONTAINER="false"
  fi
}

json_escape() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }
jbool() { case "$1" in true) printf 'true' ;; false) printf 'false' ;; *) printf 'null' ;; esac; }

print_json() {
  local cls="$CLASS"
  local notes=""
  case "$cls" in
    fixed) notes="Kernel is at or above a known fixed version." ;;
    vulnerable) notes="Kernel is in the affected range. Compare with your distro advisory." ;;
    vendor_check) notes="Distribution backport kernel: check the vendor advisory for CVE-2026-145930." ;;
    legacy) notes="Kernel older than 4.20: upstream code absent, but a vendor backport may add it." ;;
  esac
  local action="none"
  if [ "$CLASS" = "vulnerable" ] || [ "$CLASS" = "vendor_check" ]; then action="update-kernel-or-block-tls"; fi
  local exitv=$EXIT_CODE
  printf '{\n'
  printf '  "kernel_release": "%s",\n' "$(json_escape "$KERNEL_REL")"
  printf '  "kernel_classification": "%s",\n' "$(json_escape "$cls")"
  printf '  "kernel_note": "%s",\n' "$(json_escape "$notes")"
  printf '  "tls_loaded": %s,\n' "$(jbool "$TLS_LOADED")"
  printf '  "bonding_loaded": %s,\n' "$(jbool "$BOND_LOADED")"
  printf '  "bonding_interfaces": ['
  local first=1
  for b in $BOND_IFACES; do
    [ "$first" = "1" ] || printf ', '
    printf '"%s"' "$(json_escape "$b")"
    first=0
  done
  printf '],\n'
  printf '  "tls_modprobe_state": "%s",\n' "$MODPROBE_STATE"
  printf '  "tls_modprobe_file": "%s",\n' "$(json_escape "$MODPROBE_FILE")"
  printf '  "config_tls": "%s",\n' "$BUILTIN"
  printf '  "in_container": %s,\n' "$(jbool "$IN_CONTAINER")"
  printf '  "suggested_action": "%s",\n' "$action"
  printf '  "exit_code": %d\n' "$exitv"
  printf '}\n'
}

run_checks() {
  read_kernel
  CLASS=$(classify_kernel "$KERNEL_REL")
  read_modules
  read_bonding
  read_modprobe
  read_config

  # 종료 코드 결정
  case "$CLASS" in
    fixed|legacy) EXIT_CODE=0 ;;
    *) EXIT_CODE=1 ;;
  esac
  if [ "$CLASS" = "fixed" ] && [ "$BUILTIN" = "y" ]; then EXIT_CODE=0; fi

  if [ "$JSON_MODE" = "1" ]; then
    print_json
    return "$EXIT_CODE"
  fi

  echo "=== Linux Dirty Wrap (CVE-2026-145930) 읽기 전용 점검 ==="
  echo "커널 릴리스 : $KERNEL_REL"
  case "$CLASS" in
    fixed)        echo "커널 판정   : [OK] 알려진 고정 버전 이상 (업스트림/배포판 기준)" ;;
    vulnerable)   echo "커널 판정   : [HIGH] 취약 범위(4.20 ~ 7.3.8, 7.4-rc5 이하) — 패치 커널로 업데이트" ;;
    vendor_check) echo "커널 판정   : [WARN] 배포판 백포트 커널 — 배포판 보안 공지에서 CVE-2026-145930 고정 여부 확인" ;;
    legacy)       echo "커널 판정   : [OK] 4.20 미만 — 업스트림 취약 코드 없음 (단, 배포판 백포트 여부는 공지 확인)" ;;
  esac
  if [ -z "$CLASS" ]; then echo "커널 판정   : [WARN] 판정 불가"; fi

  if [ "$TLS_LOADED" = "true" ]; then
    echo "tls 모듈    : [HIGH] 현재 로드됨 (/proc/modules 또는 lsmod)"
  elif [ "$TLS_LOADED" = "false" ]; then
    echo "tls 모듈    : [INFO] 미로드"
  else
    echo "tls 모듈    : [INFO] 확인 불가 (/proc/modules, lsmod 없음)"
  fi
  if [ "$BOND_LOADED" = "true" ]; then
    echo "bonding     : [INFO] 로드됨 — 완화(modprobe -r bonding tls) 시 NIC 본딩 단절 주의"
  elif [ "$BOND_LOADED" = "false" ]; then
    echo "bonding     : [INFO] 미로드"
  fi
  if [ -n "$BOND_IFACES" ]; then
    echo "본딩 NIC    : [WARN] $BOND_IFACES — 이 호스트는 유지보수 창 밖에서 bonding을 내리지 말 것"
  fi
  case "$MODPROBE_STATE" in
    blocked_install) echo "modprobe    : [OK] install tls /bin/false 설정 ($MODPROBE_FILE)" ;;
    blacklist_only)  echo "modprobe    : [WARN] blacklist tls만 있음 — bonding이 의존성으로 tls를 끌어올 수 있어 불충분" ;;
    *)               echo "modprobe    : [INFO] tls 차단 설정 없음" ;;
  esac
  case "$BUILTIN" in
    y) echo "CONFIG_TLS  : [WARN] =y 빌트인 — lsmod에 안 보임, 모듈 차단 완화가 적용되지 않음 → 패치 커널 필요" ;;
    m) echo "CONFIG_TLS  : [INFO] =m 모듈" ;;
    *) echo "CONFIG_TLS  : [INFO] 확인 불가 (/boot/config-$KERNEL_REL 없음)" ;;
  esac
  if [ "$IN_CONTAINER" = "true" ]; then
    echo "환경        : [INFO] 컨테이너 내부 — 호스트 노드의 커널과 tls 로드 여부를 따로 확인"
  fi
  echo
  echo "참고 명령:"
  echo "  uname -r ; lsmod | grep -w tls"
  echo "  임시 완화(본딩/kTLS 미사용 호스트, 유지보수 창에서만):"
  echo "    echo \"install tls /bin/false\" | sudo tee /etc/modprobe.d/dirtywrap.conf"
  echo "    sudo modprobe -r bonding tls"
  echo "    lsmod | grep -w tls    # 출력이 없어야 정상"
  echo "  패치 후 제거: sudo rm /etc/modprobe.d/dirtywrap.conf"
  echo "  자세한 내용: https://agus.red/DirtyWrap"
  exit "$EXIT_CODE"
}

# ---------- 자체 테스트 ----------
run_self_test() {
  local pass=0 fail=0
  t() { # name expected actual
    local name="$1" exp="$2" act="$3"
    if [ "$exp" = "$act" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL $name: expected=$exp actual=$act"; fi
  }
  t "parse 6.12.122-1-amd64" "6.12.122" "$(parse_base '6.12.122-1-amd64')"
  t "parse 6.1.195-1-amd64" "6.1.195" "$(parse_base '6.1.195-1-amd64')"
  t "parse 7.4-rc6" "7.4.0" "$(parse_base '7.4-rc6')"
  t "cls 6.12.122-1-amd64" "fixed" "$(classify_kernel '6.12.122-1-amd64')"
  t "cls 6.12.121+deb13-cloud-amd64" "vulnerable" "$(classify_kernel '6.12.121+deb13-cloud-amd64')"
  t "cls 6.1.195-1-amd64" "fixed" "$(classify_kernel '6.1.195-1-amd64')"
  t "cls 6.1.194" "vulnerable" "$(classify_kernel '6.1.194')"
  t "cls 6.6.165" "fixed" "$(classify_kernel '6.6.165')"
  t "cls 6.6.164" "vulnerable" "$(classify_kernel '6.6.164')"
  t "cls 6.18.68" "fixed" "$(classify_kernel '6.18.68')"
  t "cls 6.18.67" "vulnerable" "$(classify_kernel '6.18.67')"
  t "cls 7.3.9" "fixed" "$(classify_kernel '7.3.9')"
  t "cls 7.3.8-300.fc45" "vulnerable" "$(classify_kernel '7.3.8-300.fc45')"
  t "cls 7.3.10" "fixed" "$(classify_kernel '7.3.10')"
  t "cls 7.4-rc6" "fixed" "$(classify_kernel '7.4-rc6')"
  t "cls 7.4-rc5" "vulnerable" "$(classify_kernel '7.4-rc5')"
  t "cls 7.4.0" "fixed" "$(classify_kernel '7.4.0')"
  t "cls 7.0.0-1021-aws" "vendor_check" "$(classify_kernel '7.0.0-1021-aws')"
  t "cls 6.8.0-1070-aws" "vendor_check" "$(classify_kernel '6.8.0-1070-aws')"
  t "cls 5.15.0-1125-gcp" "vendor_check" "$(classify_kernel '5.15.0-1125-gcp')"
  t "cls 4.18.0-553.200.2.el8_10" "fixed" "$(classify_kernel '4.18.0-553.200.2.el8_10')"
  t "cls 4.18.0-553.191.1.el8_10" "vulnerable" "$(classify_kernel '4.18.0-553.191.1.el8_10')"
  t "cls 5.14.0-741.37.2.el9_9" "fixed" "$(classify_kernel '5.14.0-741.37.2.el9_9')"
  t "cls 5.14.0-741.29.1.el9_9" "vulnerable" "$(classify_kernel '5.14.0-741.29.1.el9_9')"
  t "cls 6.12.0-264.27.2.el10_3" "fixed" "$(classify_kernel '6.12.0-264.27.2.el10_3')"
  t "cls 6.12.0-264.22.1.el10_3" "vulnerable" "$(classify_kernel '6.12.0-264.22.1.el10_3')"
  t "cls 3.10.0-1160.119.1.el7" "legacy" "$(classify_kernel '3.10.0-1160.119.1.el7')"
  t "cls 4.12.14-122.339-default" "legacy" "$(classify_kernel '4.12.14-122.339-default')"
  t "cls 4.19.0" "legacy" "$(classify_kernel '4.19.0')"
  t "cls 4.20.0" "vulnerable" "$(classify_kernel '4.20.0')"
  t "cls 6.5.0" "vulnerable" "$(classify_kernel '6.5.0')"
  t "cls 5.10.0" "vulnerable" "$(classify_kernel '5.10.0')"
  t "cls 6.12.0-100-generic" "vulnerable" "$(classify_kernel '6.12.0-100-generic')"
  t "cls 7.2.15-100.fc43" "vendor_check" "$(classify_kernel '7.2.15-100.fc43')"
  t "cls 6.12.122" "fixed" "$(classify_kernel '6.12.122')"
  t "ver_ge 6.12.122 >= 6.12.122" "yes" "$(ver_ge 6.12.122 6.12.122 && echo yes || echo no)"
  t "ver_ge 6.12.121 >= 6.12.122" "no" "$(ver_ge 6.12.121 6.12.122 && echo yes || echo no)"
  echo "self-test: $pass/$((pass+fail)) passed"
  [ "$fail" -eq 0 ] || exit 1
  exit 0
}

case "${1:-}" in
  --self-test) SELF_TEST=1; run_self_test ;;
  --json) JSON_MODE=1; run_checks; exit $? ;;
  --help|-h)
    sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
    exit 0 ;;
  "") : ;;
  *) echo "unknown argument: $1 (try --help)" >&2; exit 2 ;;
esac

run_checks
