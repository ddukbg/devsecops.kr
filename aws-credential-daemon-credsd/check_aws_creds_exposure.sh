#!/usr/bin/env bash
# check_aws_creds_exposure.sh
# ~/.aws 자격증명 노출 상태를 읽기 전용으로 점검합니다.
# 아무것도 수정·삭제·전송하지 않고, 비밀값(secret access key, 세션 토큰)은 출력하지 않습니다.
#
# 사용법
#   bash check_aws_creds_exposure.sh              # 사람이 읽는 리포트
#   bash check_aws_creds_exposure.sh --csv        # 기계가 읽는 CSV
#   bash check_aws_creds_exposure.sh --self-test  # 임시 디렉터리로 자체 검증
#   AWS_DIR=/path/to/.aws bash check_aws_creds_exposure.sh
#
# 종료 코드: 0 = HIGH 없음, 1 = HIGH 발견, 2 = 실행 오류
#
# 기준: AWS Security Blog "Introducing AWS Credential Daemon"(2026-12-04),
#       AWS CLI v2 "Sealing credentials with AWS Credential Daemon",
#       aws/credential-daemon v0.3.0 문서.

set -u

VERSION="1.0.0"
AWS_DIR="${AWS_DIR:-$HOME/.aws}"
CSV=0
SELF_TEST=0
TIMEOUT_BIN=""

for c in timeout gtimeout; do
  if command -v "$c" >/dev/null 2>&1; then TIMEOUT_BIN="$c"; break; fi
done

FINDINGS_TOTAL=0
HIGH=0
MED=0
LOW=0

csv_line() {
  # level,key,detail
  printf '"%s","%s","%s"\n' "$1" "$2" "$3"
}

add() {
  level="$1"; key="$2"; detail="$3"
  FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
  case "$level" in
    HIGH) HIGH=$((HIGH + 1)); color=$'\033[31m' ;;
    MED)  MED=$((MED + 1));   color=$'\033[33m' ;;
    *)    LOW=$((LOW + 1));   color=$'\033[36m' ;;
  esac
  if [ "$CSV" -eq 1 ]; then
    csv_line "$level" "$key" "$detail"
  else
    printf '%s[%-4s]%s %-28s %s\n' "$color" "$level" $'\033[0m' "$key" "$detail"
  fi
}

section() {
  [ "$CSV" -eq 1 ] && return 0
  printf '\n== %s ==\n' "$1"
}

mask_key() {
  # AKIAIOSFODNN7EXAMPLE -> AKIA…MPLE
  printf '%s…%s' "$(printf '%s' "$1" | cut -c1-4)" "$(printf '%s' "$1" | rev | cut -c1-4 | rev)"
}

file_mode() {
  # GNU stat와 BSD stat 모두 지원
  stat -c '%a' "$1" 2>/dev/null || stat -f '%Lp' "$1" 2>/dev/null || printf '?'
}

have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- checks

check_static_keys() {
  section "1. ~/.aws/credentials 장기 액세스 키"
  cred="$AWS_DIR/credentials"
  if [ ! -f "$cred" ]; then
    add LOW "credentials-file" "없음 (평문 장기 키 파일이 없습니다)"
    return 0
  fi

  mode="$(file_mode "$cred")"
  case "$mode" in
    600|400) : ;;
    *) add MED "credentials-mode" "권한 $mode — 600으로 줄이세요 ($cred)" ;;
  esac

  profiles=0
  keys=0
  while IFS= read -r line; do
    case "$line" in
      \["*"\]) profiles=$((profiles + 1)) ;;
      aws_access_key_id*)
        val="$(printf '%s' "$line" | cut -d= -f2- | tr -d ' \t\r')"
        if [ -n "$val" ]; then
          keys=$((keys + 1))
          add HIGH "static-key[$profiles]" "$(mask_key "$val") — 장기 키, credsd로 옮기고 IAM에서 로테이션"
        fi
        ;;
      aws_session_token*) add MED "session-token[$profiles]" "세션 토큰 줄이 남아 있습니다" ;;
    esac
  done < "$cred"

  if [ "$keys" -eq 0 ]; then
    add LOW "credentials-file" "프로파일 ${profiles}개, 장기 액세스 키 없음"
  fi
}

check_config() {
  section "2. ~/.aws/config 저장 방식"
  cfg="$AWS_DIR/config"
  if [ ! -f "$cfg" ]; then
    add LOW "config-file" "없음"
    return 0
  fi
  mode="$(file_mode "$cfg")"
  case "$mode" in
    600|400) : ;;
    *) add LOW "config-mode" "권한 $mode (비밀값은 없지만 600 권장)" ;;
  esac

  daemon=$(grep -c '^[[:space:]]*credential_storage[[:space:]]*=[[:space:]]*daemon' "$cfg" 2>/dev/null || true)
  proc=$(grep -c '^[[:space:]]*credential_process' "$cfg" 2>/dev/null || true)
  filep=$(grep -c '^[[:space:]]*credential_storage[[:space:]]*=[[:space:]]*file' "$cfg" 2>/dev/null || true)

  add LOW "daemon-profiles" "${daemon:-0}개 (credential_storage = daemon)"
  add LOW "credential-process" "${proc:-0}개 (SDK·구버전 도구 우회 경로)"
  if [ "${filep:-0}" -gt 0 ]; then
    add LOW "file-profiles" "${filep}개 (credential_storage = file, 평문 유지)"
  fi
}

check_session_cache() {
  section "3. 평문 세션 캐시"
  found=0
  for d in "$AWS_DIR/login/cache" "$AWS_DIR/sso/cache" "$AWS_DIR/cli/cache"; do
    [ -d "$d" ] || continue
    n=$(find "$d" -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' ')
    if [ "${n:-0}" -gt 0 ]; then
      found=$((found + 1))
      add HIGH "session-cache" "$(basename "$(dirname "$d")")/cache 파일 ${n}개 — 평문 세션, daemon으로 옮기면 삭제됩니다"
    fi
  done
  [ "$found" -eq 0 ] && add LOW "session-cache" "없음"
}

check_shell_exports() {
  section "4. 셸 프로파일에 export한 키"
  hit=0
  for f in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile" "$HOME/.zshrc" "$HOME/.zshenv" "$HOME/.config/fish/config.fish"; do
    [ -f "$f" ] || continue
    if grep -qE '(AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY|AWS_SESSION_TOKEN)' "$f" 2>/dev/null; then
      hit=$((hit + 1))
      add HIGH "shell-export" "$f — export된 AWS 키 변수 (SDK가 파일보다 먼저 읽습니다)"
    fi
  done
  [ "$hit" -eq 0 ] && add LOW "shell-export" "없음"
}

check_env_vars() {
  section "5. 현재 셸 환경변수"
  hit=0
  for v in AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN; do
    eval "val=\${$v-}"
    if [ -n "${val:-}" ]; then
      hit=$((hit + 1))
      add MED "env:$v" "값이 설정돼 있습니다 (길이 ${#val}) — 점검 후 unset 권장"
    fi
  done
  [ "$hit" -eq 0 ] && add LOW "env" "AWS_* 자격증명 변수 없음"
}

check_backup_copies() {
  section "6. 백업·복사본"
  found=0
  list="$(find "$HOME" -maxdepth 3 \
      \( -name Library -o -name node_modules -o -name .git -o -name .Trash -o -name .cache \) -prune -o \
      -type f \( -name 'credentials.bak*' -o -name 'credentials.old*' -o -name '.env.aws*' \
                 -o -name 'aws_credentials*' -o -name 'credentials-*' \) -print 2>/dev/null | head -20)"
  if [ -n "$list" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      found=$((found + 1))
      add HIGH "backup-copy" "$f — 키를 옮겨도 사본은 계속 쓸 수 있습니다, 삭제 후 로테이션"
    done <<EOF
$list
EOF
  fi
  if grep -qsE '(AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)' "$HOME/.env" 2>/dev/null; then
    found=$((found + 1))
    add HIGH "backup-copy" "$HOME/.env — AWS 키 변수 포함"
  fi
  [ "$found" -eq 0 ] && add LOW "backup-copy" "흔한 이름의 사본 없음 (검색 깊이 3)"
}

check_credsd() {
  section "7. credsd 설치·상태"
  if ! have credsd && ! have creds; then
    add LOW "credsd" "미설치 — aws configure credential-daemon install 로 설치"
    return 0
  fi
  if have credsd; then
    out=""
    if [ -n "$TIMEOUT_BIN" ]; then
      out="$($TIMEOUT_BIN 5 credsd status 2>&1 || true)"
    else
      out="$(credsd status 2>&1 || true)"
    fi
    if printf '%s' "$out" | grep -qiE 'running|ok|active'; then
      add LOW "credsd-status" "$(printf '%s' "$out" | head -1)"
      if printf '%s' "$out" | grep -qi 'file'; then
        add MED "credsd-backend" "파일 백엔드 — 전체 디스크 암호화(LUKS/FileVault) 전제, 하드웨어 보호 아님"
      fi
    else
      add MED "credsd-status" "응답 없음: $(printf '%s' "$out" | head -1)"
    fi
  fi
  if have creds; then
    if [ -n "$TIMEOUT_BIN" ]; then
      lst="$($TIMEOUT_BIN 5 creds list 2>&1 || true)"
    else
      lst="$(creds list 2>&1 || true)"
    fi
    n=$(printf '%s\n' "$lst" | grep -cE '^[a-zA-Z0-9._-]+[[:space:]]+' || true)
    add LOW "creds-list" "봉인된 자격증명 ${n:-0}개 (이름·상태만 조회, 값은 읽지 않음)"
  fi
}

summary() {
  if [ "$CSV" -eq 1 ]; then
    csv_line "SUMMARY" "high=$HIGH" "med=$MED low=$LOW total=$FINDINGS_TOTAL"
    return 0
  fi
  printf '\n----------------------------------------------------------\n'
  printf 'HIGH %d · MED %d · LOW %d  (합계 %d)\n' "$HIGH" "$MED" "$LOW" "$FINDINGS_TOTAL"
  printf '읽기 전용 점검이었습니다. 아무 파일도 수정하지 않았습니다.\n'
  if [ "$HIGH" -gt 0 ]; then
    printf '다음 순서: 1) creds bootstrap으로 봉인  2) ~/.aws/credentials 항목 삭제\n'
    printf '           3) 셸 export 제거  4) IAM에서 키 로테이션(백업 사본 때문)\n'
  else
    printf 'HIGH 항목 없음. 새 프로파일은 aws login 시 daemon 저장을 선택하세요.\n'
  fi
}

# ---------------------------------------------------------------- self test

self_test() {
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t credsd)"
  if [ -z "$tmp" ] || [ ! -d "$tmp" ]; then
    printf 'self-test: 임시 디렉터리를 만들지 못했습니다\n' >&2
    exit 2
  fi
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/.aws/login/cache"
  printf '[default]\naws_access_key_id = AKIAIOSFODNN7EXAMPLE\naws_secret_access_key = wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY\n' > "$tmp/.aws/credentials"
  chmod 644 "$tmp/.aws/credentials"
  printf '[profile agent]\nregion = us-east-1\ncredential_process = /usr/local/bin/creds get --credential agent\n' > "$tmp/.aws/config"
  printf 'x' > "$tmp/.aws/login/cache/session.json"
  printf 'export AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE\n' > "$tmp/.zshrc"
  printf 'aws_access_key_id = AKIAIOSFODNN7EXAMPLE\n' > "$tmp/credentials.bak"

  out="$(HOME="$tmp" AWS_DIR="$tmp/.aws" bash "$0" 2>&1)"
  rc=$?

  pass=0; fail=0
  expect() {
    if printf '%s' "$out" | grep -q "$1"; then
      pass=$((pass + 1)); printf 'PASS  %s\n' "$2"
    else
      fail=$((fail + 1)); printf 'FAIL  %s\n' "$2"
    fi
  }

  expect 'static-key'   "장기 액세스 키 탐지"
  expect 'AKIA…MPLE'    "키 마스킹"
  expect 'credentials-mode\|권한 644' "credentials 권한 경고"
  expect 'session-cache' "평문 세션 캐시 탐지"
  expect 'shell-export'  "셸 export 탐지"
  expect 'backup-copy'   "백업 사본 탐지"
  expect 'daemon-profiles' "config 파싱"
  if [ "$rc" -eq 1 ]; then
    pass=$((pass + 1)); printf 'PASS  종료 코드 1 (HIGH 있음)\n'
  else
    fail=$((fail + 1)); printf 'FAIL  종료 코드 %s (기대 1)\n' "$rc"
  fi
  if printf '%s' "$out" | grep -q 'wJalrXUtnFEMI'; then
    fail=$((fail + 1)); printf 'FAIL  secret access key가 출력됨\n'
  else
    pass=$((pass + 1)); printf 'PASS  secret access key 미출력\n'
  fi

  # 깨끗한 환경
  clean="$tmp/clean"
  mkdir -p "$clean/.aws"
  out2="$(HOME="$clean" AWS_DIR="$clean/.aws" bash "$0" 2>&1)"
  rc2=$?
  if [ "$rc2" -eq 0 ]; then
    pass=$((pass + 1)); printf 'PASS  깨끗한 환경 종료 코드 0\n'
  else
    fail=$((fail + 1)); printf 'FAIL  깨끗한 환경 종료 코드 %s (기대 0)\n' "$rc2"
  fi

  printf '\nself-test: %d passed, %d failed\n' "$pass" "$fail"
  [ "$fail" -eq 0 ] || exit 1
  exit 0
}

# ---------------------------------------------------------------- main

case "${1:-}" in
  --csv) CSV=1 ;;
  --self-test) SELF_TEST=1 ;;
  --help|-h)
    sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
    exit 0 ;;
  "") : ;;
  *) printf '알 수 없는 옵션: %s (--help)\n' "$1" >&2; exit 2 ;;
esac

if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ ! -d "$HOME" ]; then
  printf 'HOME을 찾을 수 없습니다\n' >&2
  exit 2
fi

if [ "$CSV" -eq 0 ]; then
  printf 'AWS credential exposure check v%s\n' "$VERSION"
  printf '대상: %s\n' "$AWS_DIR"
  printf '(읽기 전용 — 파일을 수정하지 않고, 비밀값은 마스킹하거나 길이만 표시합니다)\n'
fi

check_static_keys
check_config
check_session_cache
check_shell_exports
check_env_vars
check_backup_copies
check_credsd
summary

if [ "$HIGH" -gt 0 ]; then exit 1; fi
exit 0
