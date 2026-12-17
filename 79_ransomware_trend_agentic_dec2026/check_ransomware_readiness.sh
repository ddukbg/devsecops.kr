#!/usr/bin/env bash
# check_ransomware_readiness.sh
# 2026 랜섬웨어 트렌드 (AI 에이전트 · 57초 · 이중 갈취) — 실무 방어 4축 읽기 전용 점검
#
# 확인 항목 (2026-12-17 기준, 공개 자료)
#   1) 자동 보안 업데이트      — unattended-upgrades / dnf-automatic 흔적
#   2) SSH 계정 보호           — PermitRootLogin · PasswordAuthentication · PAM MFA
#   3) 비밀번호 없는 sudo      — NOPASSWD 항목 수
#   4) 노출 리스너             — 3389(RDP)·445(SMB)·5985/5986(WinRM)·2375(Docker)·23(Telnet) 가 모든 인터페이스에서 대기하는지
#   5) 원격지원 도구           — anydesk·teamviewer·rustdesk·todesk·screenconnect (NightSpire 유형 경유지)
#   6) 백업 설정               — restic·borgmatic·rsnapshot·duplicity·backup 타이머, 오프사이트/불변 키워드
#   7) EDR/AV 프로세스         — falcon-sensor·sentinelone·mdatp·osqueryd·wazuh·clamd 등
#   8) 감사 로그               — auditd 규칙(execve 또는 /etc·/usr/bin 감시)
#
# 사용법
#   bash check_ransomware_readiness.sh --self-test
#   bash check_ransomware_readiness.sh                          # 이 호스트 점검 (읽기 전용)
#   bash check_ransomware_readiness.sh --json                   # JSON 출력
#   bash check_ransomware_readiness.sh --root /tmp/fixture --ss-file ss.txt --ps-file ps.txt
#   bash check_ransomware_readiness.sh --ssh-config /etc/ssh/sshd_config
#
# 종료 코드: 0 = 점검 완료(경고 유무와 무관), 2 = 사용법 오류
# 이 스크립트는 아무것도 바꾸지 않습니다. 패키지 설치·서비스 중지·재시작·방화벽 변경·파일 쓰기 없음.
set -u

SELF_TEST=0
JSON=0
QUIET=0
ROOT_ARG=""
SS_FILE=""
PS_FILE=""
SSH_FILE=""
ROOT_DIR=""
SS_TXT=""
PS_TXT=""
WARN_COUNT=0
OK_COUNT=0
INFO_COUNT=0
RESULTS=""

usage() {
  sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) SELF_TEST=1 ;;
    --root) ROOT_ARG="${2:-}"; shift ;;
    --ss-file) SS_FILE="${2:-}"; shift ;;
    --ps-file) PS_FILE="${2:-}"; shift ;;
    --ssh-config) SSH_FILE="${2:-}"; shift ;;
    --json) JSON=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if [ -n "$ROOT_ARG" ]; then
  ROOT_DIR="${ROOT_ARG%/}"
fi

rpath() { # "/etc/ssh/sshd_config" -> fixture root를 붙인 경로
  if [ -n "$ROOT_DIR" ]; then printf '%s%s' "$ROOT_DIR" "$1"; else printf '%s' "$1"; fi
}

cat_file() { # <절대경로> 내용 또는 빈 문자열
  cat "$(rpath "$1")" 2>/dev/null || true
}

reset_results() {
  WARN_COUNT=0; OK_COUNT=0; INFO_COUNT=0; RESULTS=""
}

record() { # record <WARN|OK|INFO> <key> <message>
  local level="$1" key="$2" msg="$3"
  case "$level" in
    WARN) WARN_COUNT=$((WARN_COUNT + 1)) ;;
    OK) OK_COUNT=$((OK_COUNT + 1)) ;;
    *) INFO_COUNT=$((INFO_COUNT + 1)) ;;
  esac
  RESULTS="${RESULTS}${level}|${key}|${msg}
"
  if [ "$JSON" -eq 0 ] && [ "${QUIET:-0}" -eq 0 ]; then
    printf '[%s] %-16s %s\n' "$level" "$key" "$msg"
  fi
}

findings_count() { # <level> <key>
  printf '%s' "$RESULTS" | grep -c "^${1}|${2}|" 2>/dev/null || true
}

# ---------------------------------------------------------------- parsers
sshd_value() { # <sshd_config text> <key> — 주석 제거, 대소문자 무시, 마지막 값
  local txt="${1:-}" key="$2"
  printf '%s\n' "$txt" | tr -d '\r' | sed 's/#.*//' | awk -v k="$key" '
    {
      gsub(/^[ \t]+/, ""); gsub(/[ \t]+$/, "")
      if ($0 == "") next
      n = split($0, f, /[ \t]+/)
      if (tolower(f[1]) == tolower(k)) { print tolower(f[2]) }
    }' | tail -1
}

wildcard_port_count() { # <ss-like text> <port>
  local txt="${1:-}" port="$2" addr n=0
  for addr in $(printf '%s\n' "$txt" | awk -v p=":${port}" '
    { for (i = 1; i <= NF; i++) if ($i ~ /:[0-9]+$/ && substr($i, length($i) - length(p) + 1) == p) { print $i; break } }'); do
    case "$addr" in
      0.0.0.0:*|\[::\]:*|:::*|\*:*) n=$((n + 1)) ;;
    esac
  done
  echo "$n"
}

proc_count() { # <ps text> <ERE>
  local txt="${1:-}" re="$2"
  printf '%s\n' "$txt" | grep -ciE "$re" 2>/dev/null || true
}

# ---------------------------------------------------------------- checks
check_auto_updates() {
  local apt dnf ok=0
  apt=$(cat_file /etc/apt/apt.conf.d/20auto-upgrades)
  if printf '%s\n' "$apt" | grep -qE 'Unattended-Upgrade[[:space:]]+"1"'; then ok=1; fi
  dnf=$(cat_file /etc/dnf/automatic.conf)
  if printf '%s\n' "$dnf" | grep -qiE '^[[:space:]]*apply_updates[[:space:]]*=[[:space:]]*yes'; then ok=1; fi
  if [ "$ok" -eq 1 ]; then
    record OK "auto_update" "자동 보안 업데이트가 켜져 있습니다 — 패치 지연 시간을 줄이는 첫 단계"
  else
    record WARN "auto_update" "자동 보안 업데이트 흔적이 없습니다 — 엣지·웹서버는 며칠이 아니라 시간 단위로 패치합니다 (NemesIIS: 패치 다음 날 대량 악용)"
  fi
}

check_ssh() {
  local cfg val mfa_pam kbd
  if [ -n "$SSH_FILE" ]; then
    cfg=$(cat "$SSH_FILE" 2>/dev/null || true)
  else
    cfg=$(cat_file /etc/ssh/sshd_config)
    local f
    for f in "$(rpath /etc/ssh/sshd_config.d)"/*.conf; do
      [ -f "$f" ] && cfg="${cfg}
$(cat "$f" 2>/dev/null || true)"
    done
  fi
  if [ -z "${cfg:-}" ]; then
    record INFO "ssh_config" "sshd_config 를 읽지 못했습니다 — SSH 운영 중이 아니거나 권한이 없습니다 (읽기 전용 점검)"
    return 0
  fi

  val=$(sshd_value "$cfg" PermitRootLogin)
  case "${val:-unset}" in
    no|prohibit-password|without-password)
      record OK "ssh_root" "PermitRootLogin ${val} — root 원격 로그인 제한" ;;
    yes)
      record WARN "ssh_root" "PermitRootLogin yes — root 원격 로그인을 허용합니다. prohibit-password 이하로 내리고 계정별 키·MFA를 쓰세요" ;;
    *)
      record INFO "ssh_root" "PermitRootLogin 미설정 — OpenSSH 기본값 prohibit-password 이지만 명시를 권장합니다" ;;
  esac

  val=$(sshd_value "$cfg" PasswordAuthentication)
  case "${val:-unset}" in
    no) record OK "ssh_password" "PasswordAuthentication no — 비밀번호 로그인을 닫았습니다" ;;
    yes) record WARN "ssh_password" "PasswordAuthentication yes — 비밀번호 대입 공격과 탈취 자격증명 경로를 엽니다 (n0n 초기 접근이 취약·탈취 자격증명)" ;;
    *) record INFO "ssh_password" "PasswordAuthentication 미설정 — OpenSSH 기본값 yes 인지 확인하세요" ;;
  esac

  kbd=$(sshd_value "$cfg" KbdInteractiveAuthentication)
  if [ -z "${kbd:-}" ]; then kbd=$(sshd_value "$cfg" ChallengeResponseAuthentication); fi
  if [ "${kbd:-unset}" = "no" ]; then
    record WARN "ssh_mfa" "KbdInteractiveAuthentication no — SSH PAM 다단계 인증을 쓸 수 없습니다"
  else
    mfa_pam=$(cat_file /etc/pam.d/sshd)
    if printf '%s\n' "$mfa_pam" | grep -qE 'pam_google_authenticator|pam_duo|pam_oath|pam_u2f|pam_pkcs11'; then
      record OK "ssh_mfa" "PAM 에 다단계 인증 모듈이 설정돼 있습니다"
    else
      record WARN "ssh_mfa" "SSH PAM 다단계 인증 흔적이 없습니다 — 위탁·외주 원격접속에 MFA 를 적용하세요 (경찰청 NightSpire 권고)"
    fi
  fi
}

check_sudo_nopasswd() {
  local txt count f
  txt="$(cat_file /etc/sudoers)"
  for f in "$(rpath /etc/sudoers.d)"/*; do
    [ -f "$f" ] && txt="${txt}
$(cat "$f" 2>/dev/null || true)"
  done
  count=$(printf '%s\n' "$txt" | grep -E '^[[:space:]]*[^#].*NOPASSWD' | grep -vc '^[[:space:]]*$' 2>/dev/null || true)
  count=${count:-0}
  if [ "$count" -gt 0 ]; then
    record WARN "sudo_nopasswd" "NOPASSWD sudo 항목 ${count}건 — 서비스 계정이 뚫리면 곧바로 root 입니다. 필요한 명령만 허용하세요"
  else
    record OK "sudo_nopasswd" "NOPASSWD sudo 항목이 보이지 않습니다"
  fi
}

check_listeners() {
  local p n found=0
  if [ -z "${SS_TXT:-}" ]; then
    record INFO "listeners" "ss 출력을 얻지 못했습니다 — 'ss -lnt' 로 리스너를 직접 확인하세요"
    return 0
  fi
  for p in 3389 445 5985 5986 2375 23; do
    n=$(wildcard_port_count "$SS_TXT" "$p")
    if [ "${n:-0}" -gt 0 ]; then
      found=$((found + 1))
      record WARN "port_${p}" "TCP ${p} 가 모든 인터페이스에서 대기합니다 — 인터넷·위탁망에 열려 있지 않은지, 방화벽·SG 로 출처를 제한하세요"
    fi
  done
  if [ "$found" -eq 0 ]; then
    record OK "listeners" "RDP(3389)·SMB(445)·WinRM(5985/5986)·Docker API(2375)·Telnet(23) 의 모든 인터페이스 대기가 보이지 않습니다"
  fi
  n=$(wildcard_port_count "$SS_TXT" 22)
  if [ "${n:-0}" -gt 0 ]; then
    record INFO "port_22" "SSH(22)가 모든 인터페이스에서 대기합니다 — 보안그룹·방화벽 허용 범위와 MFA 를 확인하세요"
  fi
}

check_remote_tools() {
  local n=0 path hit=""
  n=$(proc_count "$PS_TXT" 'anydesk|teamviewer|rustdesk|todesk|screenconnect|atera')
  for path in /usr/bin/anydesk /usr/bin/teamviewer /usr/bin/rustdesk /opt/teamviewer; do
    if [ -e "$(rpath "$path")" ]; then n=$((n + 1)); hit="${hit}${path} "; fi
  done
  if [ "$n" -gt 0 ]; then
    record WARN "remote_tool" "원격지원 도구 흔적 ${n}건 (${hit:-프로세스}) — 공격자가 EMR·ERP 유지보수 업체 경로로 쓰는 통로입니다. 불필요한 설치를 제한하고 위탁 계정은 MFA·한시 개방으로 좁히세요"
  else
    record OK "remote_tool" "anydesk·teamviewer·rustdesk·todesk·screenconnect 흔적이 보이지 않습니다"
  fi
}

check_backup() {
  local paths=("/etc/restic" "/etc/borgmatic" "/etc/borgmatic.d" "/etc/rsnapshot.conf" "/etc/duplicity" "/etc/backup" "/etc/bacula" "/etc/bareos" "/etc/urbackup" "/etc/veeam")
  local p found=0 txt="" f
  for p in "${paths[@]}"; do
    if [ -e "$(rpath "$p")" ]; then found=$((found + 1)); fi
  done
  for f in "$(rpath /etc/systemd/system)"/*backup*.timer "$(rpath /usr/lib/systemd/system)"/*backup*.timer "$(rpath /etc/systemd/system)"/*restic*.timer "$(rpath /etc/systemd/system)"/*borg*.timer; do
    if [ -f "$f" ]; then found=$((found + 1)); fi
  done
  if [ "$found" -eq 0 ]; then
    record WARN "backup_config" "백업 설정·타이머 흔적이 없습니다 — 운영망과 분리된 불변 백업과 복구 훈련이 마지막 방어선입니다"
    return 0
  fi
  for p in /etc/restic /etc/borgmatic /etc/borgmatic.d /etc/duplicity; do
    for f in "$(rpath "$p")"/*; do
      [ -f "$f" ] && txt="${txt}
$(cat "$f" 2>/dev/null || true)"
    done
  done
  txt="${txt}
$(cat_file /etc/rsnapshot.conf)"
  record OK "backup_config" "백업 설정·타이머 흔적 ${found}건을 찾았습니다"
  if printf '%s\n' "$txt" | grep -qiE 'immutable|object-lock|object_lock|worm|s3:|b2:|gcs:|azure|rclone|restic.*-r[[:space:]]+[a-z0-9]+:|sftp|offsite'; then
    record OK "backup_offsite" "백업 설정에 오프사이트·불변(Object Lock/WORM)을 가리키는 키워드가 있습니다 — 실제 저장소 정책은 백업 저장소에서 다시 확인하세요"
  else
    record INFO "backup_offsite" "백업 설정에서 오프사이트·불변 키워드를 찾지 못했습니다 — 저장소 정책(Object Lock/WORM)과 오프라인 사본을 직접 확인하세요"
  fi
}

check_edr() {
  local n
  n=$(proc_count "$PS_TXT" 'falcon-sensor|sentinelone|s1-agent|wdavdaemon|mdatp|osqueryd|wazuh-agent|wazuh-agentd|clamd|trapd|cbdefense|xagent')
  if [ "${n:-0}" -gt 0 ]; then
    record OK "edr_agent" "EDR/AV 프로세스 ${n}건이 보입니다 — 암호화 전 이상행위(대량 쓰기·이벤트 로그 삭제) 차단 규칙을 확인하세요"
  else
    record WARN "edr_agent" "EDR/AV 프로세스가 ps에서 보이지 않습니다 — 컨테이너·다른 호스트라면 해당 호스트에서 점검하고, 미설치라면 탐지 공백을 먼저 메우세요"
  fi
}

check_audit() {
  local txt f
  txt="$(cat_file /etc/audit/audit.rules)"
  if [ -n "$ROOT_DIR" ]; then
    for f in "$(rpath /etc/audit/rules.d)"/*.rules; do [ -f "$f" ] && txt="${txt}
$(cat "$f" 2>/dev/null || true)"; done
  else
    for f in /etc/audit/rules.d/*.rules; do [ -f "$f" ] && txt="${txt}
$(cat "$f" 2>/dev/null || true)"; done
  fi
  if printf '%s\n' "$txt" | grep -qE 'execve|execveat'; then
    record OK "audit_execve" "감사 규칙에 execve 기록이 있습니다 — 암호화 전에 돌던 명령을 추적할 수 있습니다"
  else
    record WARN "audit_execve" "감사 규칙에서 execve 기록을 찾지 못했습니다 — 실행된 명령과 대량 조회·반출 흔적을 남기려면 auditd execve 규칙이 필요합니다"
  fi
}

check_webserver_note() {
  local n
  n=$(proc_count "$PS_TXT" 'nginx|apache2|httpd|caddy|haproxy|w3wp|iis')
  if [ "${n:-0}" -gt 0 ]; then
    record INFO "web_server" "웹서버·프록시 프로세스 ${n}건 — NemesIIS(CVE-2026-142748, .NET Framework 3.5/4.6.2-4.8.1) 패치와 w3wp.exe→vbc.exe 같은 자식 프로세스를 확인하세요"
  fi
}

run_checks() {
  reset_results
  check_auto_updates
  check_ssh
  check_sudo_nopasswd
  check_listeners
  check_remote_tools
  check_backup
  check_edr
  check_audit
  check_webserver_note
}

# ---------------------------------------------------------------- self-test
self_test() {
  local fail=0 total=0 got tmpb tmpg
  QUIET=1

  assert() { # <설명> <기대> <실제>
    total=$((total + 1))
    if [ "$2" = "$3" ]; then
      printf 'PASS  %-58s (%s)\n' "$1" "$3"
    else
      printf 'FAIL  %-58s 기대 %s / 실제 %s\n' "$1" "$2" "$3"
      fail=$((fail + 1))
    fi
  }

  got=$(sshd_value "PermitRootLogin yes
# PermitRootLogin no
PermitRootLogin   prohibit-password   # comment" PermitRootLogin)
  assert "sshd_value 마지막 값·주석 제거" "prohibit-password" "$got"
  got=$(sshd_value "PermitRootLogin no" permitrootlogin)
  assert "sshd_value 대소문자 무시" "no" "$got"
  got=$(sshd_value "PasswordAuthentication yes
PasswordAuthentication no" PasswordAuthentication)
  assert "sshd_value 중복이면 마지막" "no" "$got"

  got=$(wildcard_port_count "LISTEN 0 128 0.0.0.0:3389 0.0.0.0:* users:((\"x\",pid=1,fd=3))" 3389)
  assert "0.0.0.0:3389 → 1" 1 "$got"
  got=$(wildcard_port_count "LISTEN 0 128 127.0.0.1:3389 0.0.0.0:* users:((\"x\",pid=1,fd=3))" 3389)
  assert "127.0.0.1:3389 → 0" 0 "$got"
  got=$(wildcard_port_count "LISTEN 0 128 [::]:445 [::]:* users:((\"x\",pid=1,fd=3))" 445)
  assert "[::]:445 → 1" 1 "$got"
  got=$(wildcard_port_count "LISTEN 0 128 0.0.0.0:22 0.0.0.0:* users:((\"sshd\",pid=1,fd=3))" 3389)
  assert "다른 포트만 있으면 0" 0 "$got"

  # ---- BAD fixture: 모든 경고가 떠야 함
  tmpb=$(mktemp -d)
  mkdir -p "$tmpb/etc/ssh" "$tmpb/etc/pam.d" "$tmpb/etc/apt/apt.conf.d" "$tmpb/etc/sudoers.d" \
           "$tmpb/etc/audit/rules.d" "$tmpb/usr/bin" "$tmpb/etc/systemd/system"
  printf 'PermitRootLogin yes\nPasswordAuthentication yes\nKbdInteractiveAuthentication yes\n' > "$tmpb/etc/ssh/sshd_config"
  printf '# auth include common-auth\n' > "$tmpb/etc/pam.d/sshd"
  printf 'ops ALL=(ALL) NOPASSWD: ALL\n' > "$tmpb/etc/sudoers"
  printf 'APT::Periodic::Unattended-Upgrade "0";\n' > "$tmpb/etc/apt/apt.conf.d/20auto-upgrades"
  touch "$tmpb/usr/bin/anydesk"
  cat > "$tmpb/ss.txt" <<'SS'
State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process
LISTEN 0      128    0.0.0.0:3389       0.0.0.0:*         users:(("xrdp",pid=10,fd=3))
LISTEN 0      128    0.0.0.0:445        0.0.0.0:*         users:(("smbd",pid=11,fd=3))
LISTEN 0      128    0.0.0.0:22         0.0.0.0:*         users:(("sshd",pid=12,fd=3))
LISTEN 0      128    127.0.0.1:5985     0.0.0.0:*         users:(("x",pid=13,fd=3))
SS
  cat > "$tmpb/ps.txt" <<'PS'
root       1  0.0  0.0 100 10 ? 00:00:00 /usr/bin/anydesk --service
www-data 100  0.0  0.0 100 10 ? 00:00:00 nginx: worker process
PS

  ROOT_DIR="$tmpb"; SSH_FILE=""; SS_TXT=$(cat "$tmpb/ss.txt"); PS_TXT=$(cat "$tmpb/ps.txt")
  run_checks
  assert "BAD: WARN ssh_root" 1 "$(findings_count WARN ssh_root)"
  assert "BAD: WARN ssh_password" 1 "$(findings_count WARN ssh_password)"
  assert "BAD: WARN ssh_mfa" 1 "$(findings_count WARN ssh_mfa)"
  assert "BAD: WARN sudo_nopasswd" 1 "$(findings_count WARN sudo_nopasswd)"
  assert "BAD: WARN port_3389" 1 "$(findings_count WARN port_3389)"
  assert "BAD: WARN port_445" 1 "$(findings_count WARN port_445)"
  assert "BAD: 루프백 5985 는 경고 아님" 0 "$(findings_count WARN port_5985)"
  assert "BAD: INFO port_22" 1 "$(findings_count INFO port_22)"
  assert "BAD: WARN remote_tool" 1 "$(findings_count WARN remote_tool)"
  assert "BAD: WARN backup_config" 1 "$(findings_count WARN backup_config)"
  assert "BAD: WARN edr_agent" 1 "$(findings_count WARN edr_agent)"
  assert "BAD: WARN audit_execve" 1 "$(findings_count WARN audit_execve)"
  assert "BAD: WARN auto_update" 1 "$(findings_count WARN auto_update)"
  assert "BAD: INFO web_server" 1 "$(findings_count INFO web_server)"

  # ---- GOOD fixture: 경고가 없어야 함
  tmpg=$(mktemp -d)
  mkdir -p "$tmpg/etc/ssh/sshd_config.d" "$tmpg/etc/pam.d" "$tmpg/etc/apt/apt.conf.d" "$tmpg/etc/sudoers.d" \
           "$tmpg/etc/audit/rules.d" "$tmpg/etc/restic" "$tmpg/etc/systemd/system" "$tmpg/usr/bin"
  printf 'PermitRootLogin no\nPasswordAuthentication no\nKbdInteractiveAuthentication yes\n' > "$tmpg/etc/ssh/sshd_config"
  printf 'auth required pam_google_authenticator.so\n' > "$tmpg/etc/pam.d/sshd"
  printf 'ops ALL=(ALL) ALL\n' > "$tmpg/etc/sudoers"
  printf 'APT::Periodic::Unattended-Upgrade "1";\n' > "$tmpg/etc/apt/apt.conf.d/20auto-upgrades"
  printf 'RESTIC_REPOSITORY=s3:https://s3.example.com/backup\n' > "$tmpg/etc/restic/env"
  printf '[Unit]\nDescription=restic\n' > "$tmpg/etc/systemd/system/restic-backup.timer"
  printf '%s\n' '-a always,exit -F arch=b64 -S execve -k audit_exec' > "$tmpg/etc/audit/rules.d/99-exec.rules"
  printf 'LISTEN 0 128 0.0.0.0:22 0.0.0.0:* users:(("sshd",pid=1,fd=3))\n' > "$tmpg/ss.txt"
  printf 'root 1 0 0 100 10 ? 00:00:00 /opt/CrowdStrike/falcon-sensor\nroot 2 0 0 100 10 ? 00:00:00 /sbin/auditd\nwww-data 3 0 0 100 10 ? 00:00:00 nginx: worker process\n' > "$tmpg/ps.txt"

  ROOT_DIR="$tmpg"; SSH_FILE=""; SS_TXT=$(cat "$tmpg/ss.txt"); PS_TXT=$(cat "$tmpg/ps.txt")
  run_checks
  assert "GOOD: 경고 0건" 0 "$WARN_COUNT"
  assert "GOOD: OK ssh_root" 1 "$(findings_count OK ssh_root)"
  assert "GOOD: OK ssh_mfa" 1 "$(findings_count OK ssh_mfa)"
  assert "GOOD: OK backup_config" 1 "$(findings_count OK backup_config)"
  assert "GOOD: OK backup_offsite" 1 "$(findings_count OK backup_offsite)"
  assert "GOOD: OK edr_agent" 1 "$(findings_count OK edr_agent)"
  assert "GOOD: OK audit_execve" 1 "$(findings_count OK audit_execve)"

  rm -rf "$tmpb" "$tmpg"
  ROOT_DIR=""; SS_TXT=""; PS_TXT=""; QUIET=0
  if [ "$fail" -eq 0 ]; then
    echo "SELF-TEST OK (${total}/${total})"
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

if [ -n "$SS_FILE" ]; then
  SS_TXT=$(cat "$SS_FILE" 2>/dev/null || true)
elif command -v ss >/dev/null 2>&1; then
  SS_TXT=$(ss -lnt 2>/dev/null || true)
else
  # /proc/net/tcp fallback: hex ports 3389 0D3D · 445 01BD · 5985 1761 · 5986 1762 · 2375 0947 · 23 0017 · 22 0016
  SS_TXT=""
  for p in 3389 445 5985 5986 2375 23 22; do
    hx=$(printf '%04X' "$p")
    if awk -v h="$hx" 'NR>1 && $4=="0A" { n=split($2,a,":"); if (toupper(a[n])==h) { found=1 } } END { exit found?0:1 }' /proc/net/tcp /proc/net/tcp6 2>/dev/null; then
      SS_TXT="${SS_TXT}LISTEN 0 128 0.0.0.0:${p} 0.0.0.0:*
"
    fi
  done
fi

if [ -n "$PS_FILE" ]; then
  PS_TXT=$(cat "$PS_FILE" 2>/dev/null || true)
else
  PS_TXT=$(ps -eo user,args 2>/dev/null || true)
fi

if [ "$JSON" -eq 0 ]; then
  echo "랜섬웨어 대비 4축 점검 — 읽기 전용 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "기준: 2026-12-17 · 패치(시간 단위) · 위탁·원격 계정 · 불변 백업 · 암호화 전 탐지"
  echo
fi

run_checks

if [ "$JSON" -eq 1 ]; then
  python3 - "$WARN_COUNT" "$OK_COUNT" "$INFO_COUNT" "$RESULTS" <<'PY' 2>/dev/null || true
import json, sys
warn, ok, info, raw = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
items = []
for line in raw.splitlines():
    if line.strip():
        level, key, msg = line.split("|", 2)
        items.append({"level": level, "check": key, "message": msg})
print(json.dumps({"warnings": int(warn), "ok": int(ok), "notes": int(info), "findings": items}, ensure_ascii=False, indent=2))
PY
else
  echo
  echo "요약: 경고 ${WARN_COUNT}건 · 양호 ${OK_COUNT}건 · 참고 ${INFO_COUNT}건"
  echo
  echo "이 스크립트는 아무것도 바꾸지 않습니다. 판정 근거: ThreatDown 2026-12-14 · Bitdefender 2026-12-10 · 경찰청 NightSpire 보안권고문 2026-12-09 · AhnLab 2026-12-08"
  echo "암호화 전에 볼 것: 대량 조회·압축 파일 생성·외부 반출(WinSCP/MEGACmd 포함)·AI 세션 로그. 복구 훈련은 실제로 한 번 돌려 보세요."
fi
exit 0
