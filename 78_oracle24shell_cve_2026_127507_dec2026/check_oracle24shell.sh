#!/usr/bin/env bash
# check_oracle24shell.sh
# Oracle24Shell (CVE-2026-127507) — Oracle Database XML DB 인증 전 RCE 노출 점검 (읽기 전용)
#
# 확인 항목
#   1) Oracle 프로세스 (ora_pmon_*, tnslsnr)                     — 이 호스트에 Oracle Database 가 도는지
#   2) TCP 1521 / 8080 리스너 대기 주소                          — 0.0.0.0·:: 등 모든 인터페이스에 열려 있는지
#   3) XDB HTTP 서비스 등록 (lsnrctl services 의 *XDB 서비스)     — (PRESENTATION=HTTP) 경로가 등록돼 있는지
#   4) Oracle 버전 판정                                          — 19.3~19.32 / 21.3~21.24 / 23.4.0~23.26.3 이면 취약 범위
#   5) 레거시 9.2~12.2                                           — 업그레이드 필요, 9.2/10.2 는 TCP 8080 XDB HTTP/WebDAV 기본 노출
#
# 사용법
#   bash check_oracle24shell.sh --self-test
#   bash check_oracle24shell.sh                            # 이 호스트 점검 (읽기 전용)
#   bash check_oracle24shell.sh --db-version 23.26.3.0.0   # 버전 판정만 명시값으로
#   bash check_oracle24shell.sh --ss-file ss.txt --ps-file ps.txt --lsnrctl-file lsnrctl.txt --json
#
# 종료 코드: 0 = 점검 완료(경고 유무와 무관), 2 = 사용법 오류
# 이 스크립트는 아무것도 바꾸지 않습니다. 패키지 설치·중지·재시작·방화벽 변경 없음.
set -u

DB_VERSION=""
SS_FILE=""
PS_FILE=""
LSNR_FILE=""
JSON=0
SELF_TEST=0
WARN_COUNT=0
INFO_COUNT=0
RESULTS=""

usage() {
  sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) SELF_TEST=1 ;;
    --db-version) DB_VERSION="${2:-}"; shift ;;
    --ss-file) SS_FILE="${2:-}"; shift ;;
    --ps-file) PS_FILE="${2:-}"; shift ;;
    --lsnrctl-file) LSNR_FILE="${2:-}"; shift ;;
    --json) JSON=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

record() { # record <level> <key> <message>
  local level="$1" key="$2" msg="$3"
  if [ "$level" = "WARN" ]; then WARN_COUNT=$((WARN_COUNT + 1)); else INFO_COUNT=$((INFO_COUNT + 1)); fi
  RESULTS="${RESULTS}${level}|${key}|${msg}
"
  if [ "$JSON" -eq 0 ]; then
    printf '[%s] %-18s %s\n' "$level" "$key" "$msg"
  fi
}

# ---------------------------------------------------------------- version verdict
# Oracle CSPU December 2026 영향 목록: 19.3-19.32, 21.3-21.24, 23.4.0-23.26.3
# 고정: 19.33+, 23.26.4+, 21c는 December 2026 CSPU (My Oracle Support Doc ID CPU465)
verdict_for_version() { # <version string> -> VULNERABLE | FIXED | CSPU_REQUIRED | LEGACY | CHECK | UNKNOWN
  local raw="${1:-}" ver a b c
  ver=$(printf '%s' "$raw" | grep -oE '[0-9]+(\.[0-9]+){1,4}' | head -1)
  if [ -z "${ver:-}" ]; then echo "UNKNOWN"; return 0; fi
  IFS='.' read -r a b c _ <<< "$ver"
  [ -z "${b:-}" ] && b=0
  [ -z "${c:-}" ] && c=0
  case "$a" in
    19)
      if [ "$b" -ge 33 ] 2>/dev/null; then echo FIXED
      elif [ "$b" -ge 3 ] 2>/dev/null; then echo VULNERABLE
      else echo CHECK; fi ;;
    21)
      if [ "$b" -ge 3 ] && [ "$b" -le 24 ] 2>/dev/null; then echo CSPU_REQUIRED
      else echo CHECK; fi ;;
    23)
      if [ "$b" -lt 4 ] 2>/dev/null; then echo CHECK
      elif [ "$b" -gt 26 ] 2>/dev/null; then echo FIXED
      elif [ "$b" -eq 26 ] && [ "$c" -ge 4 ] 2>/dev/null; then echo FIXED
      else echo VULNERABLE; fi ;;
    9|10|11|12) echo LEGACY ;;
    *) echo CHECK ;;
  esac
}

check_version() { # <version> <source label>
  local ver="${1:-}" label="${2:-}" vd
  if [ -z "${ver:-}" ]; then
    record INFO "db_version" "${label}: 버전을 판독하지 못했습니다 — --db-version <version> 으로 지정하거나 v\$instance.version_full 을 확인하세요"
    return 0
  fi
  vd=$(verdict_for_version "$ver")
  case "$vd" in
    VULNERABLE)
      record WARN "db_version" "${ver} (${label}) — CVE-2026-127507 영향 범위입니다. 19.33+ / 23.26.4+ 로 올리거나 12월 CSPU 를 적용하고, 불가하면 TCP/1521 제한 + 미사용 (PRESENTATION=HTTP) XDB 경로를 차단·비활성화하세요" ;;
    CSPU_REQUIRED)
      record WARN "db_version" "${ver} (${label}) — 21c 영향 범위(21.3~21.24)입니다. 2026-12 CSPU(My Oracle Support Doc ID CPU465)가 적용됐는지 opatch lsinventory 와 MOS 패치 이력으로 확인하세요" ;;
    FIXED)
      record INFO "db_version" "${ver} (${label}) — 19.33+ / 23.26.4+ 고정 범위입니다. 21c 는 CSPU 적용 여부를 패치 이력으로 확인하세요" ;;
    LEGACY)
      record WARN "db_version" "${ver} (${label}) — 지원 종료 버전입니다. 업그레이드가 필요하고, 9.2·10.2 는 TCP/8080 XDB HTTP/WebDAV 가 기본 노출이었습니다" ;;
    CHECK)
      record INFO "db_version" "${ver} (${label}) — Oracle 공개 영향 목록 밖이거나 판정 보류입니다. 빌드 기준으로 MOS/CSPU 를 확인하세요" ;;
    *)
      record INFO "db_version" "${ver:-?} (${label}) — 버전 문자열을 해석하지 못했습니다" ;;
  esac
}

# ---------------------------------------------------------------- listener exposure
# ss -lnt 출력 또는 "<addr>:<port>" 형태가 들어 있는 텍스트를 받아
# 1521 리스너 중 모든 인터페이스(0.0.0.0, *, [::], :::)에 열린 개수를 센다.
wildcard_1521_count() {
  local txt="${1:-}" addr n=0
  for addr in $(printf '%s\n' "$txt" | awk '{for(i=1;i<=NF;i++) if ($i ~ /:1521$/ && $i !~ /^.users/) {print $i; break}}'); do
    case "$addr" in
      0.0.0.0:*|\[::\]:*|:::*|\*:*) n=$((n + 1)) ;;
    esac
  done
  echo "$n"
}

check_listeners() { # <ss-like text>
  local txt="${1:-}" addr found=0
  for addr in $(printf '%s\n' "$txt" | awk '{for(i=1;i<=NF;i++) if ($i ~ /:1521$/ && $i !~ /^.users/) {print $i; break}}'); do
    found=$((found + 1))
    case "$addr" in
      0.0.0.0:*|\[::\]:*|:::*|\*:*)
        record WARN "listener_1521" "TCP 1521 리스너가 ${addr} (모든 인터페이스)에서 대기 — 기존 방화벽·SG 가 신뢰 클라이언트만 허용하는지 확인하고, 미사용 (PRESENTATION=HTTP) XDB 경로를 막으세요" ;;
      *)
        record INFO "listener_1521" "TCP 1521 리스너가 ${addr} 에서 대기 — 외부 인터페이스 노출과 방화벽 허용 범위를 확인하세요" ;;
    esac
  done
  if [ "$found" -eq 0 ]; then
    record INFO "listener_1521" "TCP 1521 리스너가 로컬에서 보이지 않습니다 (원격 리스너라면 해당 호스트에서 점검)"
  fi
  for addr in $(printf '%s\n' "$txt" | awk '{for(i=1;i<=NF;i++) if ($i ~ /:8080$/ && $i !~ /^.users/) {print $i; break}}'); do
    record INFO "listener_8080" "TCP 8080 대기(${addr}) — 9.2·10.2 의 XDB HTTP/WebDAV 기본 포트입니다. 최신 버전이면 사용처를 확인하세요"
  done
}

# ---------------------------------------------------------------- lsnrctl services
xdb_service_count() { # <lsnrctl services text>
  local txt="${1:-}"
  printf '%s\n' "$txt" | grep -ciE 'service .*xdb|=xdb|xdb' 2>/dev/null || true
}

check_xdb_services() { # <lsnrctl services text>
  local txt="${1:-}" n
  if [ -z "${txt:-}" ]; then
    record INFO "xdb_service" "lsnrctl services 출력을 얻지 못했습니다 — Oracle 홈에서 'lsnrctl services' 로 XDB 서비스(*XDB)와 HTTP presentation 등록을 직접 확인하세요"
    return 0
  fi
  n=$(xdb_service_count "$txt")
  if [ "${n:-0}" -gt 0 ]; then
    local svc
    svc=$(printf '%s\n' "$txt" | grep -iE 'xdb' | head -2 | tr '\n' ' ')
    record WARN "xdb_service" "lsnrctl services 에 XDB 서비스가 보입니다 (${n}행: ${svc}) — TCP/1521 리스너에서 (PRESENTATION=HTTP) 로 도달할 수 있습니다"
  else
    record INFO "xdb_service" "lsnrctl services 출력에 XDB 서비스가 보이지 않습니다"
  fi
}

# ---------------------------------------------------------------- processes
oracle_proc_count() { # <ps text>
  local txt="${1:-}"
  printf '%s\n' "$txt" | grep -cE 'ora_pmon_|tnslsnr' 2>/dev/null || true
}

check_processes() { # <ps text>
  local txt="${1:-}" n
  n=$(oracle_proc_count "$txt")
  if [ "${n:-0}" -gt 0 ]; then
    local hit
    hit=$(printf '%s\n' "$txt" | grep -E 'ora_pmon_|tnslsnr' | head -3 | tr '\n' ' ')
    record INFO "oracle_process" "Oracle 프로세스 ${n}건: ${hit}"
  else
    record INFO "oracle_process" "ora_pmon_* · tnslsnr 프로세스가 보이지 않습니다 — 이 호스트에는 Oracle Database 인스턴스가 없거나 다른 사용자·컨테이너에서 실행 중입니다"
  fi
}

# ---------------------------------------------------------------- self-test
self_test() {
  local fail=0 got
  assert() { # assert <설명> <기대> <실제>
    if [ "$2" = "$3" ]; then
      printf 'PASS  %-52s (%s)\n' "$1" "$3"
    else
      printf 'FAIL  %-52s 기대 %s / 실제 %s\n' "$1" "$2" "$3"
      fail=$((fail + 1))
    fi
  }

  got=$(verdict_for_version "19.3");         assert "19.3 → VULNERABLE" VULNERABLE "$got"
  got=$(verdict_for_version "19.32.0.0.0");  assert "19.32 → VULNERABLE" VULNERABLE "$got"
  got=$(verdict_for_version "19.33");        assert "19.33 → FIXED" FIXED "$got"
  got=$(verdict_for_version "19.0.0.0.0");   assert "19.0 → CHECK" CHECK "$got"
  got=$(verdict_for_version "21.3.0.0.0");   assert "21.3 → CSPU_REQUIRED" CSPU_REQUIRED "$got"
  got=$(verdict_for_version "21.24");        assert "21.24 → CSPU_REQUIRED" CSPU_REQUIRED "$got"
  got=$(verdict_for_version "23.4.0.0.0");   assert "23.4.0 → VULNERABLE" VULNERABLE "$got"
  got=$(verdict_for_version "23.26.3.0.0");  assert "23.26.3.0.0 → VULNERABLE" VULNERABLE "$got"
  got=$(verdict_for_version "23.26.4.0.0");  assert "23.26.4.0.0 → FIXED" FIXED "$got"
  got=$(verdict_for_version "23.27.0.0.0");  assert "23.27.0 → FIXED" FIXED "$got"
  got=$(verdict_for_version "12.2.0.1");     assert "12.2.0.1 → LEGACY" LEGACY "$got"
  got=$(verdict_for_version "9.2.0.1");      assert "9.2.0.1 → LEGACY" LEGACY "$got"
  got=$(verdict_for_version "n/a");          assert "문자열 아님 → UNKNOWN" UNKNOWN "$got"

  got=$(wildcard_1521_count "LISTEN 0 128 0.0.0.0:1521 0.0.0.0:* users:((\"tnslsnr\",pid=11,fd=8))")
  assert "0.0.0.0:1521 → 외부 노출 1" 1 "$got"
  got=$(wildcard_1521_count "LISTEN 0 128 127.0.0.1:1521 0.0.0.0:* users:((\"tnslsnr\",pid=11,fd=8))")
  assert "127.0.0.1:1521 → 외부 노출 0" 0 "$got"
  got=$(wildcard_1521_count "LISTEN 0 128 0.0.0.0:22 0.0.0.0:* users:((\"sshd\",pid=1,fd=3))")
  assert "1521 리스너 없음 → 0" 0 "$got"

  got=$(xdb_service_count "Service \"FREEXDB\" has 1 instance(s).
  Handler(s):
  Presentation: HTTP")
  [ "$got" -ge 1 ] 2>/dev/null && got=1 || got=0
  assert "lsnrctl services FREEXDB → XDB 1" 1 "$got"
  got=$(oracle_proc_count "oracle   101  1  0 10:00 ?  00:00:01 ora_pmon_FREE
oracle   102  1  0 10:00 ?  00:00:00 tnslsnr LISTENER -inherit")
  [ "$got" -ge 1 ] 2>/dev/null && got=1 || got=0
  assert "ora_pmon_ / tnslsnr 탐지" 1 "$got"

  if [ "$fail" -eq 0 ]; then
    echo "SELF-TEST OK (18/18)"
    return 0
  fi
  echo "SELF-TEST FAIL ${fail}건" >&2
  return 1
}

# ---------------------------------------------------------------- main
if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

echo "Oracle24Shell (CVE-2026-127507) 노출 점검 — 읽기 전용 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "기준: Oracle CSPU December 2026 (2026-12-15 UTC) · 영향 19.3-19.32 · 21.3-21.24 · 23.4.0-23.26.3"
echo

# 1) processes
if [ -n "$PS_FILE" ]; then
  ps_txt=$(cat "$PS_FILE" 2>/dev/null || true)
else
  ps_txt=$(ps -eo user,args 2>/dev/null || true)
fi
check_processes "$ps_txt"

# 2) listeners
if [ -n "$SS_FILE" ]; then
  ss_txt=$(cat "$SS_FILE" 2>/dev/null || true)
elif command -v ss >/dev/null 2>&1; then
  ss_txt=$(ss -lnt 2>/dev/null || true)
else
  ss_txt=$(awk 'NR>1 && $4=="0A" {split($2,a,":"); if (a[2]=="05F1") print "LISTEN", a[1]":1521"; if (a[2]=="1F90") print "LISTEN", a[1]":8080"}' /proc/net/tcp /proc/net/tcp6 2>/dev/null || true)
fi
check_listeners "$ss_txt"

# 3) lsnrctl services
if [ -n "$LSNR_FILE" ]; then
  lsnr_txt=$(cat "$LSNR_FILE" 2>/dev/null || true)
elif command -v lsnrctl >/dev/null 2>&1; then
  if command -v timeout >/dev/null 2>&1; then
    lsnr_txt=$(timeout 12 lsnrctl services 2>/dev/null || true)
  else
    lsnr_txt=$(lsnrctl services 2>/dev/null || true)
  fi
else
  lsnr_txt=""
fi
check_xdb_services "$lsnr_txt"

# 4) version
if [ -n "$DB_VERSION" ]; then
  check_version "$DB_VERSION" "--db-version"
else
  ver=""
  if command -v sqlplus >/dev/null 2>&1; then
    if command -v timeout >/dev/null 2>&1; then
      ver=$(timeout 15 sqlplus -S -L "/ as sysdba" <<'SQL' 2>/dev/null | tr -d ' \r' | grep -E '^[0-9]+\.' | head -1
set heading off feedback off pagesize 0 verify off echo off
select version_full from v$instance;
exit
SQL
)
    fi
  fi
  if [ -z "${ver:-}" ] && command -v lsnrctl >/dev/null 2>&1; then
    ver=$( (lsnrctl version 2>/dev/null || true) | grep -oE 'Version [0-9]+(\.[0-9]+)+' | head -1 | awk '{print $2}')
  fi
  if [ -n "${ver:-}" ]; then
    check_version "$ver" "auto"
  else
    record INFO "db_version" "버전을 자동 판독하지 못했습니다 — sqlplus 로 'select version_full from v\$instance;' 를 확인하거나 --db-version 으로 지정하세요 (예: --db-version 23.26.3.0.0)"
  fi
fi

echo
echo "요약: 경고 ${WARN_COUNT}건 · 참고 ${INFO_COUNT}건"

if [ "$JSON" -eq 1 ]; then
  python3 - "$WARN_COUNT" "$INFO_COUNT" "$RESULTS" <<'PY' 2>/dev/null || true
import json, sys
warn, info, raw = sys.argv[1], sys.argv[2], sys.argv[3]
items = []
for line in raw.splitlines():
    if line.strip():
        level, key, msg = line.split("|", 2)
        items.append({"level": level, "check": key, "message": msg})
print(json.dumps({"warnings": int(warn), "notes": int(info), "findings": items}, ensure_ascii=False, indent=2))
PY
fi

echo
echo "이 스크립트는 아무것도 바꾸지 않습니다. 판정 근거: Oracle Critical Security Patch Update Advisory - December 2026 · ZDI-26-1268 · Xint「Oracle24Shell」(2026-12-16)"
echo "임시 조치: TCP/1521 을 신뢰 클라이언트로 제한, 미사용 (PRESENTATION=HTTP) XDB 경로 차단·비활성화. WAF 는 1521 리스너 트래픽을 보지 못할 수 있습니다."
exit 0
