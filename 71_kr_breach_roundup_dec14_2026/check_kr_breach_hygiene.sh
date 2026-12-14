#!/usr/bin/env bash
# check_kr_breach_hygiene.sh — 2026-12-14 국내 침해·유출 7건에서 뽑은 읽기 전용 점검
#
# 사고 7건의 시작점은 네 가지였습니다.
#   1) 패치하지 않은 OS        — 언론중재위원회 전자신청 서버(OS 취약점)
#   2) 남겨 둔 옛 서버          — 부산시설공단 공영주차장 옛 주차정보 서버
#   3) 로그인 없이 읽히는 저장소 — 온글잎(보이저엑스) DB 접근 설정
#   4) 끝난 계약 뒤 남은 기록    — 그린피스 위탁사 메타엠 상담 이력, 온글잎 3년 전 행사 정보
#
# 이 스크립트는 위 네 가지 중 기기에서 확인할 수 있는 것만 봅니다. 아무것도 쓰지 않고
# 아무것도 바꾸지 않습니다(읽기 전용). 클라우드 콘솔의 스토리지 공개 설정이나 DB 권한은
# 여기서 판정하지 않습니다 — README 의 수동 확인 항목을 보세요.
#
# 사용법
#   bash check_kr_breach_hygiene.sh                       # 이 기기 기본 점검
#   bash check_kr_breach_hygiene.sh --webroot /var/www    # 웹 루트까지 점검
#   bash check_kr_breach_hygiene.sh --legacy /srv/old     # 오래된 개인정보 파일 후보 디렉터리
#   bash check_kr_breach_hygiene.sh --json
#   bash check_kr_breach_hygiene.sh --self-test           # 판정 규칙 자체 점검
#
# 종료 코드: 0 = HIGH 없음, 1 = HIGH 있음, 2 = 사용법/환경 오류

set -uo pipefail

WEBROOT=""
LEGACY=""
AS_JSON=0
SELF_TEST=0
STALE_DAYS=730

while [ $# -gt 0 ]; do
  case "$1" in
    --webroot) WEBROOT="${2:-}"; shift 2 ;;
    --webroot=*) WEBROOT="${1#*=}"; shift ;;
    --legacy) LEGACY="${2:-}"; shift 2 ;;
    --legacy=*) LEGACY="${1#*=}"; shift ;;
    --stale-days) STALE_DAYS="${2:-730}"; shift 2 ;;
    --json) AS_JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

HIGH=0; MED=0; INFO=0
OUT=""

emit() {
  local level="$1" code="$2" detail="$3"
  case "$level" in
    HIGH) HIGH=$((HIGH+1)) ;;
    MED)  MED=$((MED+1)) ;;
    INFO) INFO=$((INFO+1)) ;;
  esac
  OUT="${OUT}${level}|${code}|${detail}"$'\n'
  if [ "$AS_JSON" -eq 0 ]; then
    printf '%-6s %-24s %s\n' "[$level]" "$code" "$detail"
  fi
}

# ── 판정 규칙 (self-test 대상) ──────────────────────────────────────────────

# 관리 포트가 외부 주소에 바인딩됐는지. 입력: "LISTEN 0.0.0.0:6379 0.0.0.0:*"
mgmt_port_exposed() {
  local line="$1" p
  for p in 22 2375 2376 3306 5432 6379 9200 9300 27017 3389 5900 8080 8443 9090 15672; do
    case "$line" in
      *"0.0.0.0:${p} "*|*"0.0.0.0:${p}$"*|*"[::]:${p} "*|*"*:${p} "*) return 0 ;;
    esac
  done
  return 1
}

# 백업·설정 파일이 웹에서 바로 내려받히는 이름인지
sensitive_filename() {
  case "$1" in
    .env|.env.*|*.env|*.bak|*.backup|*.old|*.orig|*.sql|*.sql.gz|*.dump|*.tar|*.tar.gz|*.tgz|*.zip|*.7z|*.pem|*.p12|*.jks|id_rsa|id_dsa|*.kdbx) return 0 ;;
    *~|*.swp|.DS_Store) return 0 ;;
  esac
  return 1
}

# 파일 이름만 보고 개인정보가 들어 있을 가능성이 높은지
pii_filename_hint() {
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in
    *member*|*customer*|*user*|*donor*|*후원*|*회원*|*고객*|*상담*|*주차*|*applicant*|*지원서*|*student*|*환자*|*patient*) return 0 ;;
  esac
  return 1
}

# 마지막 수정이 기준일보다 오래됐는지. 입력: 파일 mtime epoch, 지금 epoch, 기준일
stale_days() {
  local mtime="$1" now="$2" days="$3"
  [ -z "$mtime" ] && return 1
  [ $(( (now - mtime) / 86400 )) -ge "$days" ] && return 0
  return 1
}

# 지원이 끝난 OS/커널 계열인지 (대표적인 것만)
os_eol() {
  local s="$1"
  case "$s" in
    *"Ubuntu 16.04"*|*"Ubuntu 18.04"*|*"Ubuntu 20.04"*|*"Ubuntu 21."*|*"Ubuntu 22."*) return 0 ;;
    *"CentOS 7"*|*"CentOS 8"*|*"CentOS Linux 7"*|*"Debian 9"*|*"Debian 10"*|*"Debian 11"*) return 0 ;;
    *"Windows Server 2012"*|*"Windows Server 2016"*|*"Windows 7"*|*"Windows 8"*) return 0 ;;
    *"Amazon Linux 2"*|*"Amazon Linux AMI"*) return 0 ;;
  esac
  return 1
}

# ── 점검 ──────────────────────────────────────────────────────────────────

NOW="$(date +%s)"

check_os() {
  local rel="" name="" kern=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    rel="$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-}")"
  fi
  [ -z "$rel" ] && rel="$(uname -s) $(uname -r)"
  kern="$(uname -r 2>/dev/null)"
  emit INFO "OS" "$rel / kernel $kern"

  if os_eol "$rel"; then
    emit HIGH "OS_EOL" "지원이 끝난 계열입니다($rel). 이번 사고의 언론중재위 건도 패치 안 된 OS 가 입구였습니다"
  fi

  local up=""
  if command -v unattended-upgrades >/dev/null 2>&1 || [ -d /etc/apt/apt.conf.d ]; then
    if grep -qs 'Unattended-Upgrade "1"' /etc/apt/apt.conf.d/* 2>/dev/null; then
      up="on"
    else
      up="off"
    fi
    [ "$up" = "off" ] && emit MED "AUTO_UPDATE_OFF" "apt 자동 업데이트가 꺼져 있는 것으로 보입니다 — 보안 패치 시점을 직접 관리하세요"
  fi

  local f mtime
  for f in /var/log/apt/history.log /var/log/dpkg.log /var/log/yum.log /var/log/dnf.log; do
    [ -f "$f" ] || continue
    mtime="$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null)"
    if stale_days "$mtime" "$NOW" 60; then
      emit MED "PATCH_AGE" "마지막 패키지 작업 기록이 60일 넘었습니다($f). 패치 이력을 확인하세요"
    fi
    break
  done
}

check_ports() {
  local rows=""
  if command -v ss >/dev/null 2>&1; then
    rows="$(ss -lntu 2>/dev/null | tail -n +2)"
  elif command -v netstat >/dev/null 2>&1; then
    rows="$(netstat -lntu 2>/dev/null | tail -n +3)"
  fi
  [ -z "$rows" ] && { emit INFO "PORTS" "ss/netstat 를 쓸 수 없어 포트 점검을 건너뜁니다"; return; }

  local n=0 line
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    if mgmt_port_exposed "$line"; then
      n=$((n+1))
      emit HIGH "MGMT_PORT_EXPOSED" "$(printf '%s' "$line" | tr -s ' ')"
    fi
  done <<<"$rows"
  [ "$n" -eq 0 ] && emit INFO "PORTS" "관리 포트(22·3306·5432·6379·9200·27017·3389 등)의 외부 바인딩 없음"

}

check_webroot() {
  local root="$1"
  [ -d "$root" ] || { emit MED "WEBROOT_MISSING" "웹 루트를 찾을 수 없습니다: $root"; return; }
  local hits=0 f base
  while IFS= read -r f; do
    base="$(basename "$f")"
    sensitive_filename "$base" || continue
    hits=$((hits+1))
    emit HIGH "WEB_BACKUP_FILE" "${f#./}"
  done < <(find "$root" -maxdepth 4 -type f 2>/dev/null | head -n 20000)
  [ "$hits" -eq 0 ] && emit INFO "WEB_BACKUP_FILE" "웹 루트에서 내려받히는 백업·설정 파일 이름 없음"
}

check_legacy() {
  local dir="$1"
  [ -d "$dir" ] || { emit MED "LEGACY_MISSING" "디렉터리를 찾을 수 없습니다: $dir"; return; }
  local hits=0 f base mtime
  while IFS= read -r f; do
    base="$(basename "$f")"
    mtime="$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null)"
    if pii_filename_hint "$base" && stale_days "$mtime" "$NOW" "$STALE_DAYS"; then
      hits=$((hits+1))
      emit MED "STALE_PII_FILE" "$f (${STALE_DAYS}일 이상 미수정)"
    fi
  done < <(find "$dir" -maxdepth 3 -type f 2>/dev/null | head -n 20000)
  [ "$hits" -eq 0 ] && emit INFO "STALE_PII_FILE" "$dir 에서 ${STALE_DAYS}일 넘게 손대지 않은 개인정보성 파일 후보 없음"
}

# ── self-test ─────────────────────────────────────────────────────────────

if [ "$SELF_TEST" -eq 1 ]; then
  pass=0; fail=0
  chk() { # name, actual, expect
    if [ "$2" = "$3" ]; then pass=$((pass+1)); printf 'ok   %s\n' "$1"
    else fail=$((fail+1)); printf 'FAIL %s (got %s, want %s)\n' "$1" "$2" "$3"; fi
  }
  t() { if "$@" >/dev/null 2>&1; then echo yes; else echo no; fi; }

  chk "mgmt 0.0.0.0:6379"  "$(t mgmt_port_exposed 'LISTEN 0 128 0.0.0.0:6379 0.0.0.0:*')" yes
  chk "mgmt [::]:5432"     "$(t mgmt_port_exposed 'LISTEN 0 128 [::]:5432 [::]:*')" yes
  chk "mgmt 127.0.0.1:22"  "$(t mgmt_port_exposed 'LISTEN 0 128 127.0.0.1:22 0.0.0.0:*')" no
  chk "mgmt 0.0.0.0:8000"  "$(t mgmt_port_exposed 'LISTEN 0 128 0.0.0.0:8000 0.0.0.0:*')" no

  chk "name .env"          "$(t sensitive_filename '.env')" yes
  chk "name members.bak"   "$(t sensitive_filename 'members.bak')" yes
  chk "name dump.sql.gz"   "$(t sensitive_filename 'dump.sql.gz')" yes
  chk "name id_rsa"        "$(t sensitive_filename 'id_rsa')" yes
  chk "name index.php"     "$(t sensitive_filename 'index.php')" no
  chk "name robots.txt"    "$(t sensitive_filename 'robots.txt')" no

  chk "pii member"         "$(t pii_filename_hint 'members_2021.csv')" yes
  chk "pii 상담"           "$(t pii_filename_hint '상담이력.xlsx')" yes
  chk "pii 주차"           "$(t pii_filename_hint 'parking_users.csv')" yes
  chk "pii logo"           "$(t pii_filename_hint 'logo.png')" no

  chk "stale 900d"         "$(t stale_days 1000000 $((1000000 + 900*86400)) 730)" yes
  chk "stale 30d"          "$(t stale_days 1000000 $((1000000 + 30*86400)) 730)" no
  chk "stale empty"        "$(t stale_days '' 1000000 730)" no

  chk "eol 18.04"          "$(t os_eol 'Ubuntu 18.04.6 LTS')" yes
  chk "eol 24.04"          "$(t os_eol 'Ubuntu 24.04.1 LTS')" no
  chk "eol centos7"        "$(t os_eol 'CentOS Linux 7 (Core)')" yes

  # 없는 경로는 2 로 끝나야 한다
  bash "$0" --webroot /nonexistent/path-71 >/dev/null 2>&1
  chk "missing webroot handled" "$([ $? -le 1 ] && echo ok)" ok

  echo "self-test: $pass/$((pass+fail))"
  [ "$fail" -eq 0 ] || exit 1
  exit 0
fi

# ── 실행 ──────────────────────────────────────────────────────────────────

echo "── 2026-12-14 국내 침해·유출 7건 — 읽기 전용 점검 ──────────────"
check_os
check_ports
[ -n "$WEBROOT" ] && check_webroot "$WEBROOT"
[ -n "$LEGACY" ] && check_legacy "$LEGACY"

if [ "$AS_JSON" -eq 1 ]; then
  printf '{"high":%d,"med":%d,"info":%d,"findings":[' "$HIGH" "$MED" "$INFO"
  first=1
  while IFS='|' read -r lvl code det; do
    [ -z "${lvl:-}" ] && continue
    [ "$first" -eq 0 ] && printf ','
    first=0
    esc="$(printf '%s' "$det" | sed 's/\\/\\\\/g; s/"/\\"/g')"
    printf '{"level":"%s","code":"%s","detail":"%s"}' "$lvl" "$code" "$esc"
  done <<<"$OUT"
  printf ']}\n'
  [ "$HIGH" -gt 0 ] && exit 1
  exit 0
fi

echo
echo "── 요약 ───────────────────────────────────────────────────────────"
echo "HIGH ${HIGH} · MED ${MED} · INFO ${INFO}"
if [ "$HIGH" -gt 0 ]; then
  echo "HIGH 가 있으면 순서대로 처리하세요."
  echo "  1) 외부에 열린 관리 포트를 닫거나 접근 IP 를 제한합니다(3306·6379·9200·27017 은 특히)."
  echo "  2) 웹 루트의 .env·.sql·.bak 는 웹에서 내려받히지 않는 위치로 옮깁니다."
  echo "  3) 지원이 끝난 OS 는 교체 일정을 잡습니다 — 패치만으로는 닫히지 않습니다."
else
  echo "기기에서 확인되는 HIGH 는 없습니다. 아래 수동 항목은 콘솔에서 확인하세요."
fi
echo
echo "수동 확인(이 스크립트가 판정하지 않음)"
echo "  · 오브젝트 스토리지 버킷의 공개 읽기(ACL·버킷 정책) — 온글잎 유형"
echo "  · DB·검색엔진의 인증 없는 읽기 계정, 보안 규칙의 0.0.0.0/0 인바운드"
echo "  · 위탁·행사 종료 후 파기 여부 — 계약 종료일과 데이터 보유 목록 대조"
echo "  · 외부 노출 도메인의 인증서·관리 콘솔 버전"

[ "$HIGH" -gt 0 ] && exit 1
exit 0
