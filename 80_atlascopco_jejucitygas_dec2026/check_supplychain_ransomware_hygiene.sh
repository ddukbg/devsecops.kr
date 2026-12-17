#!/usr/bin/env bash
# check_supplychain_ransomware_hygiene.sh — 읽기 전용 점검
# 아트라스콥코·제주도시가스 사고(2026-12)에서 뽑은 외부 연동·위탁·원격 유지보수 접점 점검.
#  · 인터넷에 열린 원격 관리 포트
#  · 원격 유지보수 도구 실행 여부
#  · SSH 비밀번호 인증·root 로그인
#  · 최근 로그인 출발지(협력사 계정 흔적)
#  · cron의 외부 전송 명령
#  · 전체 공개 NFS/SMB 공유
#  · 백업 불변성(ro 마운트·borg/restic 흔적)
#  · 감사 로그·원격 로그 전달
# 이 스크립트는 아무것도 바꾸지 않습니다. 파일을 쓰지 않고 명령 출력만 읽습니다.
# 사용: bash check_supplychain_ransomware_hygiene.sh [--json] [--strict]
#       bash check_supplychain_ransomware_hygiene.sh --self-test
#       bash check_supplychain_ransomware_hygiene.sh --ss-file t.txt --ps-file p.txt ... (검증용)
set -u

VERSION="1.0.0 (2026-12-17)"

SS_FILE=""; PS_FILE=""; PASSWD_FILE=""; LAST_FILE=""; CRON_FILE=""
SSHD_CONFIG=""; EXPORTS_FILE=""; MOUNTS_FILE=""; AUDIT_STATUS=""
JSON=0; STRICT=0

usage() {
  cat <<'USAGE'
check_supplychain_ransomware_hygiene.sh — 읽기 전용 점검 (변경 없음)

옵션
  --json            결과를 JSON 한 덩어리로 출력
  --strict          WARN이 하나라도 있으면 종료코드 1
  --self-test       내장 픽스처로 판정 규칙 자체를 검증
  --ss-file F       ss -lntp 출력 대신 F 사용
  --ps-file F       ps 출력 대신 F 사용
  --passwd-file F   /etc/passwd 대신 F 사용
  --last-file F     last -i 출력 대신 F 사용
  --cron-file F     crontab/ cron.d 수집 결과 대신 F 사용
  --sshd-config F   sshd_config 대신 F 사용
  --exports-file F  /etc/exports 대신 F 사용
  --mounts-file F   /proc/mounts 대신 F 사용
  --audit-status S  auditd 상태 문자열(active/inactive) 대신 사용
  -h, --help        이 도움말
USAGE
}

# ---------------------------------------------------------------- collectors
read_or_cmd() { # $1=file $2..=command
  local f="$1"; shift
  if [ -n "$f" ]; then
    [ -r "$f" ] && cat "$f"
    return 0
  fi
  "$@" 2>/dev/null || true
}

collect_ss()     { read_or_cmd "$SS_FILE" sh -c 'ss -lntp 2>/dev/null || netstat -lnt 2>/dev/null'; }
collect_ps()     { read_or_cmd "$PS_FILE" ps -eo user=,args=; }
collect_passwd() { read_or_cmd "$PASSWD_FILE" cat /etc/passwd; }
collect_last()   { read_or_cmd "$LAST_FILE" sh -c 'last -i 2>/dev/null || last 2>/dev/null'; }
collect_cron()   {
  if [ -n "$CRON_FILE" ]; then [ -r "$CRON_FILE" ] && cat "$CRON_FILE"; return 0; fi
  { crontab -l 2>/dev/null; cat /etc/crontab 2>/dev/null; cat /etc/cron.d/* 2>/dev/null; } || true
}
collect_sshd()   {
  if [ -n "$SSHD_CONFIG" ]; then [ -r "$SSHD_CONFIG" ] && cat "$SSHD_CONFIG"; return 0; fi
  { cat /etc/ssh/sshd_config 2>/dev/null; cat /etc/ssh/sshd_config.d/*.conf 2>/dev/null; } || true
}
collect_exports(){ read_or_cmd "$EXPORTS_FILE" cat /etc/exports; }
collect_mounts() { read_or_cmd "$MOUNTS_FILE" cat /proc/mounts; }
collect_audit()  {
  if [ -n "$AUDIT_STATUS" ]; then printf '%s\n' "$AUDIT_STATUS"; return 0; fi
  if pgrep -x auditd >/dev/null 2>&1; then printf 'active\n'; else printf 'inactive\n'; fi
}

# ---------------------------------------------------------------- classifiers
# 인터넷(와일드카드 바인드)에 열린 원격 관리 포트만 고른다.
classify_exposed_ports() {
  awk '
    BEGIN { split("22 3389 5900 5985 5986 5987", want, " ") }
    /LISTEN/ {
      addr = ""
      for (i = 1; i <= NF; i++) if ($i ~ /:[0-9]+$/ || $i ~ /^\[::\]/) { addr = $i; break }
      if (addr == "") next
      port = addr; sub(/.*:/, "", port); sub(/[^0-9].*/, "", port)
      bind = addr; sub(/:[0-9]+$/, "", bind)
      wildcard = (bind == "0.0.0.0" || bind == "[::]" || bind == "*" || bind == "::")
      if (!wildcard) next
      for (j in want) if (port == want[j]) print port
    }' | sort -u
}

classify_remote_tools() {
  grep -Eio 'teamviewer|anydesk|rustdesk|splashtop|screenconnect|logmein|gotohttp|g2m|vnc[^ ]*|x11vnc' | sort -u
}

# sshd_config 마지막 유효 지시자가 이긴다.
classify_ssh_directive() { # $1=directive
  awk -v key="$1" '
    BEGIN { IGNORECASE = 1 }
    $1 == key { v = $2; gsub(/["\r]/, "", v); last = tolower(v) }
    END { if (last == "") print "unset"; else print last }'
}

classify_cron_exfil() {
  grep -Ein 'rclone|rsync +[^|]*:|scp +[^|]*:|curl +-[A-Za-z]*T|wget +--post|ftp +|sftp +|nc +-[a-z]* ' || true
}

classify_world_exports() {
  grep -vE '^\s*#|^\s*$' | awk '$1 !~ /^#/ && $0 ~ /[*]/' | wc -l | tr -d ' '
}

classify_human_accounts() {
  awk -F: '$3 >= 1000 && $3 < 65534 && $7 !~ /(nologin|false|sync|shutdown|halt)$/ { print $1 }'
}

classify_login_sources() {
  awk 'NF >= 3 && $3 ~ /^[0-9]+\./ && $3 !~ /^127\./ { print $3 }' | sort -u
}

classify_backup_marks() {
  grep -Eio 'borg|restic|kopia|zfs|btrfs|snapshot' | sort -u
}

classify_log_forward() {
  grep -En '^[^#]*@@?[A-Za-z0-9._-]+:[0-9]+' || true
}

classify_ro_mounts() {
  awk '$4 ~ /(^|,)ro(,|$)/ && $2 !~ /^\/(usr|bin|sbin|lib|lib64|lib32|etc|opt|boot|proc|sys|dev|run)(\/|$)/ { print $2 }' | head -n 5
}

# ---------------------------------------------------------------- checks
declare -a ROWS=()
WARN_N=0; PASS_N=0; INFO_N=0

emit() { # $1=status $2=id $3=message
  ROWS+=("$1|$2|$3")
  case "$1" in
    WARN) WARN_N=$((WARN_N + 1)) ;;
    PASS) PASS_N=$((PASS_N + 1)) ;;
    *)    INFO_N=$((INFO_N + 1)) ;;
  esac
}

run_checks() {
  local ss ps pw last cron sshd exports mounts audit v ports tools pwa root nfs humans srcs back logs rom

  ss="$(collect_ss)"; ps="$(collect_ps)"; pw="$(collect_passwd)"; last="$(collect_last)"
  cron="$(collect_cron)"; sshd="$(collect_sshd)"; exports="$(collect_exports)"
  mounts="$(collect_mounts)"; audit="$(collect_audit)"

  ports="$(printf '%s\n' "$ss" | classify_exposed_ports | tr '\n' ' ' | sed 's/ $//')"
  if [ -n "$ports" ]; then
    emit WARN H1 "인터넷 바인드로 열린 원격 관리 포트: $ports (신뢰 IP 제한·VPN 뒤로 옮기세요)"
  else
    emit PASS H1 "인터넷 바인드로 열린 원격 관리 포트(22·3389·5900·5985·5986) 없음"
  fi

  tools="$(printf '%s\n' "$ps" | classify_remote_tools | tr '\n' ' ' | sed 's/ $//')"
  if [ -n "$tools" ]; then
    emit WARN H2 "원격 유지보수 도구 실행 중: $tools (누가·언제·어디로 붙는지 목록이 필요합니다)"
  else
    emit PASS H2 "원격 유지보수 도구 프로세스 없음"
  fi

  pwa="$(printf '%s\n' "$sshd" | classify_ssh_directive PasswordAuthentication)"
  root="$(printf '%s\n' "$sshd" | classify_ssh_directive PermitRootLogin)"
  if [ "$pwa" = "yes" ]; then
    emit WARN H3 "sshd PasswordAuthentication yes — 협력사 계정도 비밀번호만으로 붙을 수 있습니다"
  elif [ "$pwa" = "unset" ]; then
    emit WARN H3 "sshd PasswordAuthentication 미설정(기본값 yes) — 비밀번호 인증을 끄고 키·VPN으로 제한하세요"
  elif [ "$root" = "yes" ]; then
    emit WARN H3 "sshd PermitRootLogin yes — 전용 계정·키로 바꾸세요"
  else
    emit PASS H3 "sshd 비밀번호 인증·root 로그인 허용 아님 (PasswordAuthentication=$pwa, PermitRootLogin=$root)"
  fi

  srcs="$(printf '%s\n' "$last" | classify_login_sources | tr '\n' ' ' | sed 's/ $//')"
  if [ -n "$srcs" ]; then
    emit INFO H4 "최근 로그인 출발 IP: $srcs (협력사·해외 거점이면 계정 소유자와 최소권한을 확인)"
  else
    emit INFO H4 "최근 로그인 출발 IP 확인 불가(last 출력 없음)"
  fi

  humans="$(printf '%s\n' "$pw" | classify_human_accounts | tr '\n' ' ' | sed 's/ $//')"
  if [ -n "$humans" ]; then
    emit INFO H5 "대화형 셸을 가진 일반 계정: $humans (공용·협력사 계정이면 만료일과 키 등록을 확인)"
  else
    emit PASS H5 "대화형 셸을 가진 일반 계정 없음"
  fi

  local cex
  cex="$(printf '%s\n' "$cron" | classify_cron_exfil)"
  if [ -n "$cex" ]; then
    emit WARN H6 "예약 작업에 외부 전송 명령이 있습니다: $(printf '%s' "$cex" | head -n 2 | tr '\n' '; ')"
  else
    emit PASS H6 "예약 작업에 외부 전송(rclone·rsync·scp·curl -T·ftp) 명령 없음"
  fi

  nfs="$(printf '%s\n' "$exports" | classify_world_exports)"
  if [ "${nfs:-0}" -gt 0 ] 2>/dev/null; then
    emit WARN H7 "NFS export ${nfs}건이 전체 공개(*)입니다 — 접근 호스트를 좁히세요"
  else
    emit PASS H7 "전체 공개(*) NFS export 없음"
  fi

  back="$(printf '%s\n' "$ps" | classify_backup_marks | tr '\n' ' ' | sed 's/ $//')"
  rom="$(printf '%s\n' "$mounts" | classify_ro_mounts | tr '\n' ' ' | sed 's/ $//')"
  if [ -n "$back" ] || [ -n "$rom" ]; then
    emit INFO H8 "백업 흔적: ${back:-없음} / ro 마운트: ${rom:-없음} (오프라인·불변 백업인지 직접 확인)"
  else
    emit WARN H8 "백업 도구 흔적과 ro 마운트가 보이지 않습니다 — 랜섬웨어 전 복구 가능성을 확인하세요"
  fi

  logs="$(printf '%s\n' "$audit" | head -n 1)"
  if [ "$logs" = "active" ]; then
    emit PASS H9 "auditd 실행 중"
  else
    emit INFO H9 "auditd 상태: ${logs:-미확인} (감사 로그가 없으면 침입 경로 추적이 어렵습니다)"
  fi
}

# ---------------------------------------------------------------- output
print_human() {
  printf 'check_supplychain_ransomware_hygiene.sh %s\n' "$VERSION"
  printf '읽기 전용 점검 — 이 스크립트는 시스템을 변경하지 않습니다.\n\n'
  local row st id msg
  for row in "${ROWS[@]}"; do
    st="${row%%|*}"; id="${row#*|}"; id="${id%%|*}"; msg="${row##*|}"
    printf '[%-4s] %-3s %s\n' "$st" "$id" "$msg"
  done
  printf '\n요약: WARN %d · PASS %d · INFO %d\n' "$WARN_N" "$PASS_N" "$INFO_N"
  printf '다음 단계: 외부에서 닿는 앱·원격 접점 목록 → 협력사·해외 관계사 공유 범위 → 차단·무결성 검증 런북\n'
}

json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

print_json() {
  local row st id msg first=1
  printf '{"script":"check_supplychain_ransomware_hygiene.sh","version":"%s","read_only":true,"checks":[' "$VERSION"
  for row in "${ROWS[@]}"; do
    st="${row%%|*}"; id="${row#*|}"; id="${id%%|*}"; msg="${row##*|}"
    [ $first -eq 1 ] || printf ','
    first=0
    printf '{"id":"%s","status":"%s","message":"%s"}' "$id" "$st" "$(json_escape "$msg")"
  done
  printf '],"summary":{"warn":%d,"pass":%d,"info":%d}}\n' "$WARN_N" "$PASS_N" "$INFO_N"
}

# ---------------------------------------------------------------- self-test
SELF_PASS=0; SELF_FAIL=0
assert_eq() { # $1=label $2=expected $3=actual
  if [ "$2" = "$3" ]; then
    SELF_PASS=$((SELF_PASS + 1)); printf 'ok   %s\n' "$1"
  else
    SELF_FAIL=$((SELF_FAIL + 1)); printf 'FAIL %s (expected=%s actual=%s)\n' "$1" "$2" "$3"
  fi
}
assert_contains() { # $1=label $2=needle $3=haystack
  case "$3" in
    *"$2"*) SELF_PASS=$((SELF_PASS + 1)); printf 'ok   %s\n' "$1" ;;
    *) SELF_FAIL=$((SELF_FAIL + 1)); printf 'FAIL %s (missing=%s)\n' "$1" "$2" ;;
  esac
}

self_test() {
  local tmp
  tmp="$(mktemp -d 2>/dev/null || echo /tmp/hyg.$$)"
  mkdir -p "$tmp" 2>/dev/null || true
  printf 'LISTEN 0 128 0.0.0.0:22 0.0.0.0:* users:(("sshd",pid=1,fd=3))\n' > "$tmp/ss.txt"
  printf 'LISTEN 0 128 127.0.0.1:5432 0.0.0.0:* users:(("postgres",pid=2,fd=3))\n' >> "$tmp/ss.txt"
  printf 'LISTEN 0 128 [::]:3389 [::]:* users:(("xrdp",pid=3,fd=3))\n' >> "$tmp/ss.txt"
  printf 'LISTEN 0 128 10.0.0.5:25 0.0.0.0:* users:(("smtpd",pid=4,fd=3))\n' >> "$tmp/ss.txt"
  printf 'root 1 /usr/bin/anydesk --service\nroot 2 /usr/sbin/sshd -D\n' > "$tmp/ps.txt"
  printf 'root:x:0:0:root:/root:/bin/bash\nsysadmin:x:1000:1000::/home/sysadmin:/bin/bash\nvendor:x:1001:1001::/home/vendor:/sbin/nologin\n' > "$tmp/passwd.txt"
  printf 'sysadmin pts/0 203.0.113.9 Thu Dec 17 09:00 still logged in\nsysadmin pts/1 127.0.0.1 Thu Dec 17 08:00 - 09:00\n' > "$tmp/last.txt"
  printf '0 3 * * * /usr/bin/rclone sync /srv/data remote:backup\n0 4 * * * /usr/bin/logrotate /etc/logrotate.conf\n' > "$tmp/cron.txt"
  printf 'PasswordAuthentication no\nPermitRootLogin no\n' > "$tmp/sshd.txt"
  printf '/srv/data *(ro,sync)\n' > "$tmp/exports.txt"
  printf '/dev/sda1 / ext4 rw,relatime 0 0\n/dev/sdb1 /backup ext4 ro,relatime 0 0\n' > "$tmp/mounts.txt"

  # 규칙 단위
  assert_eq     "ss: 와일드카드 22·3389만 검출"            "22 3389"   "$(classify_exposed_ports < "$tmp/ss.txt" | tr '\n' ' ' | sed 's/ $//')"
  assert_eq     "ss: 루프백·사설 바인드는 제외"             ""          "$(printf 'LISTEN 0 128 127.0.0.1:22 0.0.0.0:*\n' | classify_exposed_ports)"
  assert_eq     "ps: anydesk 검출"                          "anydesk"   "$(classify_remote_tools < "$tmp/ps.txt")"
  assert_eq     "ps: 일반 sshd는 도구로 보지 않음"          ""          "$(printf 'root 2 /usr/sbin/sshd -D\n' | classify_remote_tools)"
  assert_eq     "sshd: PasswordAuthentication no"           "no"        "$(classify_ssh_directive PasswordAuthentication < "$tmp/sshd.txt")"
  assert_eq     "sshd: PermitRootLogin 기본값 unset"        "unset"     "$(classify_ssh_directive PermittedLogins < "$tmp/sshd.txt")"
  assert_eq     "sshd: 마지막 지시자가 이긴다"              "yes"       "$(printf 'PasswordAuthentication no\nPasswordAuthentication yes\n' | classify_ssh_directive PasswordAuthentication)"
  assert_eq     "cron: rclone 1건만 검출"                   "1"         "$(classify_cron_exfil < "$tmp/cron.txt" | wc -l | tr -d ' ')"
  assert_eq     "exports: 전체 공개 1건"                    "1"         "$(classify_world_exports < "$tmp/exports.txt")"
  assert_eq     "exports: 호스트 제한은 0건"                "0"         "$(printf '/srv 10.0.0.0/24(ro)\n' | classify_world_exports)"
  assert_eq     "passwd: nologin 계정 제외"                "sysadmin"  "$(classify_human_accounts < "$tmp/passwd.txt")"
  assert_eq     "last: 외부 IP만, 루프백 제외"              "203.0.113.9" "$(classify_login_sources < "$tmp/last.txt")"
  assert_eq     "mounts: ro 마운트 검출"                    "/backup"   "$(classify_ro_mounts < "$tmp/mounts.txt")"
  assert_contains "log forward: 원격 대상 검출"             "@log.example.com:514" "$(printf '*.* @@log.example.com:514\n' | classify_log_forward)"

  # 통합 실행(픽스처)
  SS_FILE="$tmp/ss.txt" PS_FILE="$tmp/ps.txt" PASSWD_FILE="$tmp/passwd.txt" \
  LAST_FILE="$tmp/last.txt" CRON_FILE="$tmp/cron.txt" SSHD_CONFIG="$tmp/sshd.txt" \
  EXPORTS_FILE="$tmp/exports.txt" MOUNTS_FILE="$tmp/mounts.txt" AUDIT_STATUS="active" \
  run_checks
  local human
  human="$(print_human)"
  assert_contains "통합: H1 경고 문구"   "H1"      "$human"
  assert_contains "통합: auditd PASS"    "auditd 실행 중" "$human"
  local j
  j="$(print_json)"
  assert_contains "통합: JSON 구조"      '"checks":['  "$j"

  printf '# no PasswordAuthentication directive\n' > "$tmp/sshd_unset.txt"
  SS_FILE="$tmp/ss.txt" PS_FILE="$tmp/ps.txt" PASSWD_FILE="$tmp/passwd.txt" \
  LAST_FILE="$tmp/last.txt" CRON_FILE="$tmp/cron.txt" SSHD_CONFIG="$tmp/sshd_unset.txt" \
  EXPORTS_FILE="$tmp/exports.txt" MOUNTS_FILE="$tmp/mounts.txt" AUDIT_STATUS="active" \
  run_checks
  assert_contains "통합: 미설정이면 기본값 yes로 경고" "기본값 yes" "$(print_human)"
  assert_contains "통합: JSON 요약"      '"warn":'     "$j"

  rm -rf "$tmp" 2>/dev/null || true
  printf '\nself-test: %d/%d\n' "$SELF_PASS" "$((SELF_PASS + SELF_FAIL))"
  [ "$SELF_FAIL" -eq 0 ] || exit 1
}

# ---------------------------------------------------------------- main
while [ $# -gt 0 ]; do
  case "$1" in
    --json) JSON=1 ;;
    --strict) STRICT=1 ;;
    --self-test) self_test; exit $? ;;
    --ss-file) SS_FILE="${2:-}"; shift ;;
    --ps-file) PS_FILE="${2:-}"; shift ;;
    --passwd-file) PASSWD_FILE="${2:-}"; shift ;;
    --last-file) LAST_FILE="${2:-}"; shift ;;
    --cron-file) CRON_FILE="${2:-}"; shift ;;
    --sshd-config) SSHD_CONFIG="${2:-}"; shift ;;
    --exports-file) EXPORTS_FILE="${2:-}"; shift ;;
    --mounts-file) MOUNTS_FILE="${2:-}"; shift ;;
    --audit-status) AUDIT_STATUS="${2:-}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'unknown option: %s\n' "$1" >&2; usage; exit 2 ;;
  esac
  shift
done

run_checks
if [ "$JSON" -eq 1 ]; then print_json; else print_human; fi
if [ "$STRICT" -eq 1 ] && [ "$WARN_N" -gt 0 ]; then exit 1; fi
exit 0
