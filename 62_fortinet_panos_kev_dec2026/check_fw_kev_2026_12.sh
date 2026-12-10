#!/usr/bin/env bash
# check_fw_kev_2026_12.sh — Fortinet FortiManager/FortiAnalyzer + Palo Alto PAN-OS
# CISA KEV 2026-12-10 (CVE-2026-147577 · CVE-2026-0342) 읽기 전용 점검 도우미
#
# 이 스크립트는 값을 바꾸지 않습니다. 장비에 설정 명령을 보내지도 않습니다.
#   1) 버전 문자열을 표에 대고 영향/고정/해당 없음 판정
#   2) 관리 인터페이스가 이 호스트에서 닿는지 TCP 연결만 확인
#   3) 내려받은 로그에서 Fortinet이 공개한 IoC 문자열 검색
#
# 사용법
#   ./check_fw_kev_2026_12.sh --self-test
#   ./check_fw_kev_2026_12.sh --versions versions.txt
#   ./check_fw_kev_2026_12.sh --targets targets.txt --timeout 3
#   ./check_fw_kev_2026_12.sh --logs ./logs
#
# versions.txt  : 한 줄에 "<fortinet|panos> <버전>"  (예: panos 11.2.7-h21)
# targets.txt   : 한 줄에 "host" 또는 "host:port"        (기본 포트 443)
# logs/         : 검색할 로그 파일이 들어 있는 폴더
#
# 기준: Fortinet FG-IR-26-290 (2026-12-09), Palo Alto CVE-2026-0342 (2026-12-09 발행,
#       2026-12-10 갱신), CISA KEV 카탈로그 2026.12.10. 확인 기준일 2026-12-11.

set -uo pipefail

VERSION_DATE="2026-12-11"
IOC_IPS=("166.88.100.226" "13.193.195.208" "96.126.191.254" "107.149.105.246")
IOC_FILE="/tmp/a_auth_keys.bak"
EXIT_HIT=0

usage() {
  sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
}

ver_ge() { # ver_ge A B -> A >= B ?
  local a="$1" b="$2" low
  low="$(printf '%s\n%s\n' "$a" "$b" | sort -V | head -n 1)"
  [ "$low" = "$b" ]
}

fortinet_verdict() {
  local v="${1#v}"
  case "$v" in
    7.6.8|8.0.1|8.0.2) echo "AFFECTED" ; return ;;
    7.2.*|7.4.*)        echo "NOT_AFFECTED" ; return ;;
  esac
  case "$v" in
    7.6.*) ver_ge "$v" "7.6.9" && { echo "FIXED"; return; } ;;
    8.0.*) ver_ge "$v" "8.0.3" && { echo "FIXED"; return; } ;;
  esac
  echo "REVIEW"
}

panos_verdict() {
  # 벤더 솔루션 표를 마이너 브랜치 구간으로 옮긴 것. 구간마다 고정 빌드가 다르다.
  # 같은 마이너 안에서만 비교하고, 구간에 없는 마이너는 REVIEW로 남긴다.
  local v="${1#v}" base branch pair th fx fixed=""
  base="${v%%-*}"
  branch="$(printf '%s' "$base" | awk -F. '{print $1"."$2}')"
  local list=""
  case "$branch" in
    12.2) list="12.2.0=12.2.4-h5" ;;
    12.1) list="12.1.2=12.1.4-h16 12.1.5=12.1.7-h16 12.1.8=12.1.10-h7 12.1.11=12.1.11-h1" ;;
    11.2) list="11.2.0=11.2.4-h26 11.2.5=11.2.7-h26 11.2.8=11.2.10-h20 11.2.11=11.2.13-h7 11.2.15=11.2.16-h4" ;;
    11.1) list="11.1.0=11.1.4-h41 11.1.5=11.1.6-h43 11.1.7=11.1.7-h15 11.1.8=11.1.10-h39 11.1.11=11.1.13-h19 11.1.14=11.1.16-h8" ;;
    10.2) list="10.2.0=10.2.7-h42 10.2.8=10.2.10-h46 10.2.11=10.2.13-h30 10.2.14=10.2.16-h15 10.2.17=10.2.18-h16" ;;
    *) echo "REVIEW"; return ;;
  esac
  for pair in $list; do
    th="${pair%%=*}"; fx="${pair##*=}"
    if ver_ge "$base" "$th"; then fixed="$fx"; fi
  done
  [ -n "$fixed" ] || { echo "REVIEW"; return; }
  if ver_ge "$v" "$fixed"; then echo "FIXED"; else echo "AFFECTED"; fi
}

print_verdict() {
  local vendor="$1" ver="$2" verdict="$3"
  local note=""
  case "$verdict" in
    AFFECTED)     note="취약 · 고정 버전으로 업그레이드" ;;
    FIXED)        note="고정 버전 이상" ;;
    NOT_AFFECTED) note="영향 없는 브랜치 (Fortinet 7.2 · 7.4)" ;;
    REVIEW)       note="표에 없는 버전 · 벤더 권고 직접 확인" ;;
  esac
  printf '%-10s %-16s %-13s %s\n' "$vendor" "$ver" "$verdict" "$note"
}

check_versions() {
  local file="$1" vendor ver
  [ -r "$file" ] || { echo "versions 파일을 읽을 수 없습니다: $file" >&2; return 2; }
  printf '%-10s %-16s %-13s %s\n' "VENDOR" "VERSION" "VERDICT" "NOTE"
  while read -r vendor ver _; do
    case "$vendor" in ''|\#*) continue ;; esac
    [ -n "${ver:-}" ] || continue
    case "$vendor" in
      fortinet|fortimanager|fortianalyzer) print_verdict "fortinet" "$ver" "$(fortinet_verdict "$ver")" ;;
      panos|pan-os)                        print_verdict "panos" "$ver" "$(panos_verdict "$ver")" ;;
      *)                                   print_verdict "$vendor" "$ver" "REVIEW" ;;
    esac
  done < "$file"
}

tcp_probe() { # tcp_probe host port timeout
  timeout "$3" bash -c "exec 3<>/dev/tcp/$1/$2" 2>/dev/null
}

check_targets() {
  local file="$1" timeout="${2:-3}" line host port
  [ -r "$file" ] || { echo "targets 파일을 읽을 수 없습니다: $file" >&2; return 2; }
  printf '%-40s %-6s %s\n' "TARGET" "PORT" "TCP"
  while read -r line _; do
    case "$line" in ''|\#*) continue ;; esac
    host="${line%%:*}"; port="443"
    case "$line" in *:*) port="${line##*:}" ;; esac
    if tcp_probe "$host" "$port" "$timeout"; then
      printf '%-40s %-6s %s\n' "$host" "$port" "OPEN"
    else
      printf '%-40s %-6s %s\n' "$host" "$port" "closed/timeout (이 호스트에서)"
    fi
  done < "$file"
}

check_logs() {
  local dir="$1" hit=0 ip
  [ -d "$dir" ] || { echo "로그 폴더가 없습니다: $dir" >&2; return 2; }
  echo "IoC 파일 이름 검색: $IOC_FILE"
  if grep -RIlF -- "$IOC_FILE" "$dir" 2>/dev/null | sed 's/^/  HIT /'; then :; fi
  grep -RIqF -- "$IOC_FILE" "$dir" 2>/dev/null && hit=1
  for ip in "${IOC_IPS[@]}"; do
    grep -RIlF -- "$ip" "$dir" 2>/dev/null | sed "s/^/  HIT [$ip] /"
    grep -RIqF -- "$ip" "$dir" 2>/dev/null && hit=1
  done
  if [ "$hit" -eq 0 ]; then
    echo "  공개된 IoC 문자열은 발견되지 않았습니다."
    echo "  참고: 흔적 파일이 없다고 침해가 아니라는 점은 벤더도 명시하지 않았습니다(부재가 곧 무결 아님)."
  else
    echo "  발견된 파일을 원본 그대로 보존하고, 침해 대응 절차를 따르십시오."
    EXIT_HIT=1
  fi
}

# ------------------------------------------------------------------ self test
SELF_PASS=0
SELF_FAIL=0
expect_verdict() {
  local got="$1" want="$2" label="$3"
  if [ "$got" = "$want" ]; then
    SELF_PASS=$((SELF_PASS + 1))
  else
    SELF_FAIL=$((SELF_FAIL + 1))
    printf 'FAIL %-34s want=%s got=%s\n' "$label" "$want" "$got"
  fi
}

self_test() {
  expect_verdict "$(fortinet_verdict 7.6.8)"  "AFFECTED"     "fortinet 7.6.8"
  expect_verdict "$(fortinet_verdict 8.0.1)"  "AFFECTED"     "fortinet 8.0.1"
  expect_verdict "$(fortinet_verdict 8.0.2)"  "AFFECTED"     "fortinet 8.0.2"
  expect_verdict "$(fortinet_verdict 7.6.9)"  "FIXED"        "fortinet 7.6.9"
  expect_verdict "$(fortinet_verdict 8.0.3)"  "FIXED"        "fortinet 8.0.3"
  expect_verdict "$(fortinet_verdict 7.4.11)" "NOT_AFFECTED" "fortinet 7.4.11"
  expect_verdict "$(fortinet_verdict 7.2.12)" "NOT_AFFECTED" "fortinet 7.2.12"
  expect_verdict "$(fortinet_verdict 9.1.0)"  "REVIEW"       "fortinet 9.1.0"
  expect_verdict "$(panos_verdict 12.2.4-h4)" "AFFECTED"     "panos 12.2.4-h4"
  expect_verdict "$(panos_verdict 12.2.4-h5)" "FIXED"        "panos 12.2.4-h5"
  expect_verdict "$(panos_verdict 12.1.10-h6)" "AFFECTED"    "panos 12.1.10-h6"
  expect_verdict "$(panos_verdict 12.1.10-h7)" "FIXED"       "panos 12.1.10-h7"
  expect_verdict "$(panos_verdict 12.1.11-h1)" "FIXED"       "panos 12.1.11-h1"
  expect_verdict "$(panos_verdict 11.2.7-h25)" "AFFECTED"    "panos 11.2.7-h25"
  expect_verdict "$(panos_verdict 11.2.7-h26)" "FIXED"       "panos 11.2.7-h26"
  expect_verdict "$(panos_verdict 11.1.16-h7)" "AFFECTED"    "panos 11.1.16-h7"
  expect_verdict "$(panos_verdict 11.1.16-h8)" "FIXED"       "panos 11.1.16-h8"
  expect_verdict "$(panos_verdict 10.2.18-h16)" "FIXED"      "panos 10.2.18-h16"
  expect_verdict "$(panos_verdict 10.2.10-h45)" "AFFECTED"   "panos 10.2.10-h45"
  expect_verdict "$(panos_verdict 9.1.0)"      "REVIEW"      "panos 9.1.0"
  expect_verdict "$(panos_verdict 12.1.5)"     "AFFECTED"    "panos 12.1.5"
  expect_verdict "$(panos_verdict 12.2.5)"     "FIXED"       "panos 12.2.5 (12.2 브랜치 상위)"
  expect_verdict "$(panos_verdict 11.1.10-h38)" "AFFECTED"   "panos 11.1.10-h38"
  expect_verdict "$(panos_verdict 11.1.10-h39)" "FIXED"      "panos 11.1.10-h39"
  expect_verdict "$(panos_verdict 10.2.7-h41)" "AFFECTED"    "panos 10.2.7-h41"
  expect_verdict "$(panos_verdict 10.2.7-h42)" "FIXED"       "panos 10.2.7-h42"
  echo "self-test: ${SELF_PASS}/${SELF_PASS}+${SELF_FAIL} (실패 ${SELF_FAIL})"
  [ "$SELF_FAIL" -eq 0 ]
}

# ------------------------------------------------------------------ main
MODE=""
ARGS=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --self-test) MODE="selftest"; shift ;;
    --versions)  MODE="versions"; FILE="$2"; shift 2 ;;
    --targets)   MODE="targets"; FILE="$2"; shift 2 ;;
    --logs)      MODE="logs"; FILE="$2"; shift 2 ;;
    --timeout)   TIMEOUT="$2"; shift 2 ;;
    -h|--help)   usage; exit 0 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done

echo "check_fw_kev_2026_12.sh · 기준 $VERSION_DATE · 읽기 전용"
echo

case "$MODE" in
  selftest) self_test; exit $? ;;
  versions) check_versions "$FILE" ;;
  targets)  check_targets "$FILE" "${TIMEOUT:-3}" ;;
  logs)     check_logs "$FILE" ;;
  *) usage; exit 0 ;;
esac

echo
echo "참고: 이 스크립트는 판정과 검색만 합니다. 업그레이드·설정 변경은 벤더 권고와"
echo "      조직의 변경 관리 절차를 따라 직접 수행하십시오."
exit "$EXIT_HIT"
