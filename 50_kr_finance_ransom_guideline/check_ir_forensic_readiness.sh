#!/usr/bin/env bash
# check_ir_forensic_readiness.sh — 침해사고 초기 대응·포렌식 보존 준비 상태 읽기 전용 점검
# 아무것도 변경하지 않습니다. 설정 파일을 읽고 판단만 출력합니다.
# 기준: 금융권 중대 전자금융사고 대응 가이드라인(초안, 2026-12-06 보도)의
#       "포렌식 보존 우선 · 불필요한 초기화/로그 삭제 금지 · 사후 재구성" 요구
# 사용: bash check_ir_forensic_readiness.sh [--root PATH] [--backup-path PATH] [--self-test]
set -u

ROOT=""
BACKUP_PATH=""
SELF_TEST=0

usage() {
  cat <<'EOF'
사용법: bash check_ir_forensic_readiness.sh [옵션]

  --root PATH         설정 트리 기준 경로 (기본: /, 테스트·이미지 분석용)
  --backup-path PATH  백업 저장 경로. 읽기 전용/불변 마운트인지 확인
  --self-test         파서 로직만 픽스처로 검증하고 종료
  -h, --help          이 도움말

읽기 전용입니다. 서비스를 재시작하거나 설정을 바꾸지 않습니다.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --backup-path) BACKUP_PATH="${2:-}"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 1 ;;
  esac
done

OK=0; WARN=0; INFO=0
ok()   { printf '  [OK]   %s\n' "$*"; OK=$((OK+1)); }
warn() { printf '  [WARN] %s\n' "$*"; WARN=$((WARN+1)); }
info() { printf '  [INFO] %s\n' "$*"; INFO=$((INFO+1)); }

cfg() { printf '%s%s' "$ROOT" "$1"; }

# ---------------------------------------------------------------- parsers
# journald Storage= 값 추출 (주석 제외)
parse_journald_storage() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local v
  v="$(grep -E '^[[:space:]]*Storage[[:space:]]*=' "$f" 2>/dev/null | tail -n 1 | cut -d= -f2 | tr -d '[:space:]')"
  case "$v" in
    persistent|volatile|auto|none) echo "$v" ;;
    "") echo "default" ;;
    *) echo "other:$v" ;;
  esac
}

# journald MaxRetentionSec= 값 (초 단위 문자열 그대로)
parse_journald_retention() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local v
  v="$(grep -E '^[[:space:]]*MaxRetentionSec[[:space:]]*=' "$f" 2>/dev/null | tail -n 1 | cut -d= -f2 | tr -d '[:space:]')"
  [ -n "$v" ] && echo "$v" || echo "unset"
}

# auditd max_log_file_action 값
parse_audit_action() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local v
  v="$(grep -E '^[[:space:]]*max_log_file_action[[:space:]]*=' "$f" 2>/dev/null | tail -n 1 | cut -d= -f2 | tr -d '[:space:]')"
  [ -n "$v" ] && echo "$v" || echo "unset"
}

# auditd space_left_action 값
parse_audit_space_action() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local v
  v="$(grep -E '^[[:space:]]*space_left_action[[:space:]]*=' "$f" 2>/dev/null | tail -n 1 | cut -d= -f2 | tr -d '[:space:]')"
  [ -n "$v" ] && echo "$v" || echo "unset"
}

# logrotate 설정에서 rotate N 중 가장 작은 값 (짧은 보존은 증거 손실 위험)
parse_rotate_min() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  local m
  m="$(grep -E '^[[:space:]]*rotate[[:space:]]+[0-9]+' "$f" 2>/dev/null | awk '{print $2}' | sort -n | head -n 1)"
  [ -n "$m" ] && echo "$m" || echo "unset"
}

# rsyslog 원격 전송(@@TCP / @UDP) 여부
parse_rsyslog_forward() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  if grep -Eq '^[^#]*@@?[A-Za-z0-9]' "$f" 2>/dev/null; then
    local t
    t="$(grep -E '^[^#]*@@?[A-Za-z0-9]' "$f" | tail -n 1 | sed 's/^[[:space:]]*//')"
    echo "forward:$t"
  else
    echo "local-only"
  fi
}

# 마운트 옵션에서 읽기 전용 여부 (ro / rw)
mount_is_ro() {
  local path="$1" mnt opts
  [ -n "$path" ] || { echo "unknown"; return; }
  mnt="$(df -P "$path" 2>/dev/null | awk 'NR==2{print $6}')"
  [ -n "$mnt" ] || { echo "unknown"; return; }
  opts="$(awk -v m="$mnt" '$2==m{print $4}' /proc/mounts 2>/dev/null | head -n 1)"
  [ -n "$opts" ] || { echo "unknown"; return; }
  case ",$opts," in
    *,ro,*) echo "ro" ;;
    *) echo "rw" ;;
  esac
}

# ---------------------------------------------------------------- self-test
if [ "$SELF_TEST" -eq 1 ]; then
  TMPD="$(mktemp -d)"
  trap 'rm -rf "$TMPD"' EXIT
  fail=0

  mkdir -p "$TMPD/etc/systemd" "$TMPD/etc/audit" "$TMPD/etc/logrotate.d" "$TMPD/etc/rsyslog.d"
  printf '[Journal]\n#Storage=volatile\nStorage=persistent\nMaxRetentionSec=90day\n' > "$TMPD/etc/systemd/journald.conf"
  printf 'max_log_file_action = keep_logs\nspace_left_action = SYSLOG\n' > "$TMPD/etc/audit/auditd.conf"
  printf '/var/log/app/*.log {\n  daily\n  rotate 3\n  compress\n}\n' > "$TMPD/etc/logrotate.d/app"
  printf '*.* @@log01.example.net:6514\n' > "$TMPD/etc/rsyslog.d/50-remote.conf"

  expect() { # expect <label> <got> <want>
    if [ "$2" != "$3" ]; then echo "FAIL $1: got '$2' want '$3'"; fail=1; fi
  }

  expect "journald storage (주석 무시)" "$(parse_journald_storage "$TMPD/etc/systemd/journald.conf")" "persistent"
  expect "journald retention" "$(parse_journald_retention "$TMPD/etc/systemd/journald.conf")" "90day"
  expect "audit action" "$(parse_audit_action "$TMPD/etc/audit/auditd.conf")" "keep_logs"
  expect "audit space action" "$(parse_audit_space_action "$TMPD/etc/audit/auditd.conf")" "SYSLOG"
  expect "logrotate 최소 rotate" "$(parse_rotate_min "$TMPD/etc/logrotate.d/app")" "3"
  expect "rsyslog 전송" "$(parse_rsyslog_forward "$TMPD/etc/rsyslog.d/50-remote.conf")" "forward:*.* @@log01.example.net:6514"
  expect "없는 파일" "$(parse_journald_storage "$TMPD/etc/systemd/none.conf")" "missing"
  printf '[Journal]\nStorage=volatile\n' > "$TMPD/etc/systemd/vol.conf"
  expect "volatile 판별" "$(parse_journald_storage "$TMPD/etc/systemd/vol.conf")" "volatile"

  if [ "$fail" -eq 0 ]; then echo "self-test OK (8/8)"; exit 0; fi
  exit 1
fi

# ---------------------------------------------------------------- run
echo "침해사고 포렌식 준비 점검 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
[ -n "$ROOT" ] && echo "기준 경로: $ROOT"
echo

echo "1. systemd journal 보존"
JD="$(cfg /etc/systemd/journald.conf)"
ST="$(parse_journald_storage "$JD")"
case "$ST" in
  persistent) ok "Storage=persistent — 재부팅 후에도 부팅 이전 로그가 남습니다" ;;
  auto|default)
    if [ -d "$(cfg /var/log/journal)" ]; then
      ok "/var/log/journal 존재 — auto 모드에서도 영구 보존됩니다"
    else
      warn "Storage=$ST · /var/log/journal 없음 — 재부팅 시 저널이 사라질 수 있습니다. persistent 또는 /var/log/journal 디렉터리 생성 필요"
    fi ;;
  volatile) warn "Storage=volatile — 저널이 메모리에만 있어 재부팅하면 증거가 사라집니다" ;;
  none) warn "Storage=none — 저널을 저장하지 않습니다. 사고 재구성에 쓸 로그가 없습니다" ;;
  missing) info "journald.conf를 읽지 못했습니다 ($JD)" ;;
  *) info "Storage 값 확인 필요: $ST" ;;
esac
RET="$(parse_journald_retention "$JD")"
case "$RET" in
  missing) info "MaxRetentionSec을 읽지 못했습니다" ;;
  unset) info "MaxRetentionSec 미설정 — 기본 보존 기간을 확인하세요" ;;
  *) ok "MaxRetentionSec=$RET" ;;
esac
echo

echo "2. auditd 감사 로그"
if [ -r "$(cfg /etc/audit/auditd.conf)" ]; then
  ok "auditd.conf 존재"
  ACT="$(parse_audit_action "$(cfg /etc/audit/auditd.conf)")"
  case "$ACT" in
    keep_logs) ok "max_log_file_action=keep_logs — 오래된 감사 로그를 지우지 않습니다" ;;
    ROTATE|rotate) warn "max_log_file_action=$ACT — 보관 개수를 넘으면 오래된 감사 로그가 삭제됩니다" ;;
    unset) warn "max_log_file_action 미설정 — 기본값(ROTATE)으로 동작할 수 있습니다" ;;
    *) info "max_log_file_action=$ACT" ;;
  esac
  SPA="$(parse_audit_space_action "$(cfg /etc/audit/auditd.conf)")"
  case "$SPA" in
    SYSLOG|exec|single|halt) warn "space_left_action=$SPA — 디스크가 차면 감사 로그 기록이 멈추거나 시스템이 멈출 수 있습니다(보존 우선이면 rotate·원격 전송 검토)" ;;
    rotate) ok "space_left_action=rotate" ;;
    unset) info "space_left_action 미설정" ;;
    *) info "space_left_action=$SPA" ;;
  esac
  RULES=$(ls "$(cfg /etc/audit/rules.d)"/*.rules 2>/dev/null | wc -l | tr -d ' ')
  [ "$RULES" -gt 0 ] && ok "감사 규칙 파일 ${RULES}개" || warn "감사 규칙 파일이 없습니다 (/etc/audit/rules.d/*.rules)"
else
  warn "auditd 설정 없음 — 침해 시점의 프로세스·파일 접근 기록을 남기지 못합니다"
fi
echo

echo "3. logrotate 보존"
LR="$(cfg /etc/logrotate.d)"
if [ -d "$LR" ]; then
  N=$(ls "$LR" 2>/dev/null | wc -l | tr -d ' ')
  ok "logrotate.d 항목 ${N}개"
  for f in "$LR"/*; do
    [ -f "$f" ] || continue
    R="$(parse_rotate_min "$f")"
    case "$R" in
      unset) ;;
      *) [ "$R" -le 3 ] 2>/dev/null && warn "$(basename "$f") rotate=$R — 사고 조사 기간보다 짧으면 로그가 먼저 사라집니다" ;;
    esac
  done
else
  info "logrotate.d 없음"
fi
echo

echo "4. 로그 사본(외부 전송)"
RS="$ROOT/etc/rsyslog.conf"
FWD="$(parse_rsyslog_forward "$RS")"
if [ "$FWD" != "missing" ]; then
  case "$FWD" in
    forward:*) ok "rsyslog 원격 전송 설정: ${FWD#forward:}" ;;
    local-only) warn "rsyslog 원격 전송 없음 — 호스트가 암호화되면 로그도 함께 사라집니다" ;;
  esac
else
  info "rsyslog.conf 없음 (journald만 쓰는 구성일 수 있음)"
fi
for svc in vector fluent-bit filebeat; do
  if [ -r "$(cfg /etc/$svc/$svc.yaml)" ] || [ -r "$(cfg /etc/$svc/$svc.conf)" ]; then
    ok "$svc 로그 수집 설정 존재"
  fi
done
echo

echo "5. 시간 동기화 (사고 타임라인 기준)"
if command -v timedatectl >/dev/null 2>&1; then
  TS="$(timedatectl show -p NTPSynchronized --value 2>/dev/null)"
  case "$TS" in
    yes) ok "NTP 동기화됨" ;;
    no) warn "NTP 미동기화 — 여러 장비 로그의 시각을 맞추기 어렵습니다" ;;
    *) info "timedatectl NTPSynchronized=$TS" ;;
  esac
elif [ -e /run/systemd/timesync/synchronized ]; then
  ok "systemd-timesyncd 동기화 표시 존재"
else
  info "시간 동기화 상태를 확인하지 못했습니다 (chrony/ntp 설정 직접 확인)"
fi
echo

echo "6. 백업·DR"
if [ -n "$BACKUP_PATH" ]; then
  if [ -e "$BACKUP_PATH" ]; then
    MODE="$(mount_is_ro "$BACKUP_PATH")"
    case "$MODE" in
      ro) ok "$BACKUP_PATH 읽기 전용 마운트 — 랜섬웨어가 원본 백업을 덮어쓰기 어렵습니다" ;;
      rw) warn "$BACKUP_PATH 쓰기 가능 마운트 — 불변 스토리지(object lock·WORM·오프라인 복제) 여부를 확인하세요" ;;
      *) info "$BACKUP_PATH 마운트 옵션을 확인하지 못했습니다" ;;
    esac
  else
    warn "$BACKUP_PATH 경로가 없습니다"
  fi
else
  info "--backup-path PATH 를 주면 백업 경로의 읽기 전용/불변 여부를 확인합니다"
fi
for t in restic borg veeam; do
  command -v "$t" >/dev/null 2>&1 && ok "$t 백업 도구 설치됨 (저장소 불변성은 도구 설정에서 확인)"
done
if [ -r "$(cfg /etc/kdump.conf)" ] || [ -d "$(cfg /var/crash)" ]; then
  ok "kdump/코어 덤프 경로 존재 — 메모리 증거 보존 여지"
else
  info "kdump 설정·/var/crash 없음 — 메모리 덤프는 사고 시 별도 도구로 떠야 합니다"
fi
echo

echo "요약: OK ${OK} · WARN ${WARN} · INFO ${INFO}"
echo "판단 기준"
echo "  - 감염 의심 시 네트워크 차단 → 메모리·디스크·로그 확보 → 초기화·재설치·로그 삭제 금지"
echo "  - 복구는 재기동·화면 접속이 아니라 기능·거래 정합성·보안 확인까지 본다"
echo "  - 몸값 지급은 법률·제재·자금세탁·복구 보장 부재 위험을 함께 검토한다 (KISA 권고: 복호화 비용 지급 금지)"
echo "  - 사후검토는 침투·권한 상승·내부 이동·유출을 로그와 포렌식 자료로 재구성한다"
exit 0
