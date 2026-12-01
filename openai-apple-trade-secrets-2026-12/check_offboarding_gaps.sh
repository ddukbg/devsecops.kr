#!/usr/bin/env bash
# check_offboarding_gaps.sh — macOS 퇴사 통제·개인 계정 경계 점검 (읽기 전용)
#
# 하는 일: 이 맥에 남아 있는 퇴사 통제 공백 후보를 읽기만 합니다.
#   - MDM 등록 상태 (퇴사자 기기가 관리 대상인지)
#   - 로그인된 iCloud 계정 수 (업무 파일이 개인 계정으로 동기화되는 경로)
#   - iCloud Drive 동기화 폴더와 Desktop/Documents 동기화 여부
#   - 로컬 사용자·관리자 그룹 (남아 있는 퇴사자 계정)
#   - FileVault 상태, 최근 로그인 기록
#
# 하지 않는 일: 파일 삭제·이동, 설정 변경, 계정 비활성화, 네트워크 요청.
#   sudo 없이 현재 사용자가 볼 수 있는 범위만 읽습니다.
#
# 사용:
#   bash check_offboarding_gaps.sh
#   bash check_offboarding_gaps.sh --csv
#
# 값이 FAIL/WARN이면 조직 정책과 대조하세요. 이 스크립트는 판단하지 않습니다.

set -u

CSV=0
for arg in "$@"; do
  case "$arg" in
    --csv) CSV=1 ;;
    -h|--help)
      sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

ROWS=""
add_row() { # status|check|value|detail
  ROWS="${ROWS}$1|$2|$3|$4
"
}

have() { command -v "$1" >/dev/null 2>&1; }

OS="$(uname -s 2>/dev/null || echo unknown)"

# ---------------------------------------------------------------- 1. MDM
if [ "$OS" = "Darwin" ] && have profiles; then
  MDM_OUT="$(profiles status -type enrollment 2>/dev/null || true)"
  if echo "$MDM_OUT" | grep -qi "MDM enrollment: Yes"; then
    add_row "OK" "mdm_enrollment" "enrolled" "기기가 MDM 관리 대상입니다. 퇴사 시 원격 잠금·초기화 경로가 있습니다."
  elif echo "$MDM_OUT" | grep -qi "MDM enrollment: No"; then
    add_row "WARN" "mdm_enrollment" "not_enrolled" "MDM 미등록. 퇴사자 기기를 회수하지 못하면 원격 회수 수단이 없습니다."
  else
    add_row "WARN" "mdm_enrollment" "unknown" "profiles 출력을 해석하지 못했습니다: $(echo "$MDM_OUT" | tr '\n' ' ' | cut -c1-120)"
  fi
else
  add_row "SKIP" "mdm_enrollment" "n/a" "macOS가 아니거나 profiles 명령이 없습니다."
fi

# ---------------------------------------------------------------- 2. iCloud 계정
if [ "$OS" = "Darwin" ] && have defaults; then
  ICLOUD_OUT="$(defaults read MobileMeAccounts Accounts 2>/dev/null || true)"
  if [ -z "$ICLOUD_OUT" ]; then
    add_row "OK" "icloud_accounts" "0" "로그인된 iCloud 계정이 없습니다(또는 MobileMeAccounts 도메인 없음)."
  else
    ICLOUD_N="$(echo "$ICLOUD_OUT" | grep -c 'AccountID' 2>/dev/null || echo 0)"
    ICLOUD_LIST="$(echo "$ICLOUD_OUT" | grep 'AccountID' | sed 's/.*= *//; s/;//' | tr '\n' ' ')"
    if [ "${ICLOUD_N:-0}" -ge 2 ]; then
      add_row "WARN" "icloud_accounts" "$ICLOUD_N" "iCloud 계정이 ${ICLOUD_N}개입니다. 업무용과 개인용이 한 기기에 같이 있으면 어느 쪽으로 동기화됐는지 사후에 나눌 수 없습니다: $ICLOUD_LIST"
    else
      add_row "INFO" "icloud_accounts" "${ICLOUD_N:-1}" "로그인된 iCloud 계정: $ICLOUD_LIST"
    fi
  fi
else
  add_row "SKIP" "icloud_accounts" "n/a" "macOS가 아니거나 defaults 명령이 없습니다."
fi

# ---------------------------------------------------------------- 3. iCloud Drive 동기화
ICLOUD_DIR="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
if [ -d "$ICLOUD_DIR" ]; then
  DRIVE_N="$(find "$ICLOUD_DIR" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')"
  DRIVE_TOP="$(find "$ICLOUD_DIR" -mindepth 1 -maxdepth 1 2>/dev/null | sed 's|.*/||' | head -8 | tr '\n' ' ')"
  add_row "WARN" "icloud_drive" "$DRIVE_N" "iCloud Drive에 항목 ${DRIVE_N}개: $DRIVE_TOP — 업무 폴더가 여기 있으면 개인 계정으로 동기화된 상태입니다."
else
  add_row "OK" "icloud_drive" "absent" "iCloud Drive 폴더가 없습니다."
fi

if [ -d "$ICLOUD_DIR/Desktop" ] || [ -d "$ICLOUD_DIR/Documents" ]; then
  add_row "WARN" "desktop_documents_sync" "on" "데스크톱·도큐멘트가 iCloud로 동기화됩니다. 작업 파일이 바탕화면에 놓이는 습관이 있으면 그대로 개인 계정에 복제됩니다."
else
  add_row "OK" "desktop_documents_sync" "off" "데스크톱·도큐멘트 iCloud 동기화 폴더가 없습니다."
fi

# ---------------------------------------------------------------- 4. 로컬 사용자
if [ "$OS" = "Darwin" ] && have dscl; then
  USERS="$(dscl . -list /Users UniqueID 2>/dev/null | awk '$2 >= 501 {print $1}' | grep -v '^_guest$' | grep -v '^daemon$' | grep -v '^nobody$' | tr '\n' ' ')"
  USER_N="$(echo "$USERS" | wc -w | tr -d ' ')"
  add_row "INFO" "local_users" "$USER_N" "UID 501 이상 로컬 계정: ${USERS:-없음}"

  ADMINS="$(dscl . -read /Groups/admin GroupMembership 2>/dev/null | sed 's/GroupMembership: *//' | tr '\n' ' ')"
  if [ -n "${ADMINS// /}" ]; then
    add_row "INFO" "admin_group" "$(echo "$ADMINS" | wc -w | tr -d ' ')" "관리자 그룹: $ADMINS"
  else
    add_row "SKIP" "admin_group" "n/a" "관리자 그룹을 읽지 못했습니다(권한)."
  fi

  if have last; then
    STALE=""
    for u in $USERS; do
      L="$(last -1 "$u" 2>/dev/null | head -1 || true)"
      echo "$L" | grep -qi "never logged in" && STALE="$STALE $u"
    done
    if [ -n "${STALE// /}" ]; then
      add_row "WARN" "never_logged_in" "$(echo $STALE | wc -w | tr -d ' ')" "로그인 기록이 없는 계정:$STALE — 퇴사자·테스트 계정이면 삭제 또는 비활성 대상입니다."
    else
      add_row "OK" "never_logged_in" "0" "로그인 기록이 없는 로컬 계정이 없습니다."
    fi
  else
    add_row "SKIP" "last_logins" "n/a" "last 명령이 없습니다."
  fi
else
  add_row "SKIP" "local_users" "n/a" "macOS가 아니거나 dscl 명령이 없습니다."
fi

# ---------------------------------------------------------------- 5. FileVault
if [ "$OS" = "Darwin" ] && have fdesetup; then
  FV="$(fdesetup status 2>/dev/null | head -1 || true)"
  case "$FV" in
    *"is On"*) add_row "OK" "filevault" "on" "$FV" ;;
    *"is Off"*) add_row "WARN" "filevault" "off" "$FV — 반납 전 기기에서 디스크를 그대로 꺼낼 수 있습니다." ;;
    *) add_row "SKIP" "filevault" "unknown" "${FV:-출력 없음(권한 필요할 수 있음)}" ;;
  esac
else
  add_row "SKIP" "filevault" "n/a" "macOS가 아니거나 fdesetup 명령이 없습니다."
fi

# ---------------------------------------------------------------- 6. 최근 압축 파일
if [ -d "$HOME/Downloads" ]; then
  ARCH_N="$(find "$HOME/Downloads" "$HOME/Desktop" -maxdepth 1 -type f \( -name '*.zip' -o -name '*.7z' -o -name '*.tar.gz' -o -name '*.rar' \) -mtime -90 2>/dev/null | wc -l | tr -d ' ')"
  add_row "INFO" "recent_archives" "$ARCH_N" "최근 90일 내 Downloads·Desktop의 압축 파일 ${ARCH_N}개 — 반출 경로 로그와 대조할 대상입니다."
else
  add_row "SKIP" "recent_archives" "n/a" "Downloads 폴더가 없습니다."
fi

# ---------------------------------------------------------------- 출력
if [ "$CSV" -eq 1 ]; then
  echo "status,check,value,detail"
  echo "$ROWS" | while IFS='|' read -r s c v d; do
    [ -z "$s" ] && continue
    printf '%s,%s,%s,"%s"\n' "$s" "$c" "$v" "$(echo "$d" | tr -d '"')"
  done
else
  echo "== 퇴사 통제·개인 계정 경계 점검 (읽기 전용) =="
  echo "host: $(hostname 2>/dev/null || echo unknown)   user: ${USER:-unknown}   date: $(date '+%Y-%m-%d %H:%M')"
  echo
  echo "$ROWS" | while IFS='|' read -r s c v d; do
    [ -z "$s" ] && continue
    printf '[%s] %-22s %s\n' "$s" "$c" "$v"
    [ -n "$d" ] && printf '     %s\n' "$d"
  done
  echo
  echo "WARN 항목은 조직 정책과 대조하세요. 이 스크립트는 아무것도 바꾸지 않았습니다."
fi

exit 0
