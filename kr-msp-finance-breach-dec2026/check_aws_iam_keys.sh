#!/usr/bin/env bash
# check_aws_iam_keys.sh — 읽기 전용 AWS 자격증명 위생 점검
#
# 솔트웨어(FitCloud) 사고처럼 협력사에 넘긴 액세스 키가 문제가 될 때,
# 내 계정에 어떤 키가 살아 있고 어떤 역할이 외부 계정에 열려 있는지 확인한다.
#
# 이 스크립트는 읽기 전용이다. IAM·CloudTrail에서 조회만 하고
# 키 비활성화·삭제·정책 변경 같은 쓰기 호출을 하지 않는다.
#
# 사용:
#   bash check_aws_iam_keys.sh --profile prod
#   bash check_aws_iam_keys.sh --profile prod --max-key-age 90 --csv
#   bash check_aws_iam_keys.sh --self-test        # AWS 없이 파싱 로직 검증
#
# 종료 코드: 0 정상 실행, 1 점검 항목에서 경고 발견, 2 실행 불가(도구·자격증명 없음)

set -uo pipefail

PROFILE=""
REGION=""
MAX_KEY_AGE=90
OUTPUT="text"
ROLE_FILTER=""
SELF_TEST=0
DAYS_ASSUME=2

usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --profile) PROFILE="${2:-}"; shift 2 ;;
    --region) REGION="${2:-}"; shift 2 ;;
    --max-key-age) MAX_KEY_AGE="${2:-90}"; shift 2 ;;
    --role-filter) ROLE_FILTER="${2:-}"; shift 2 ;;
    --csv) OUTPUT="csv"; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage; exit 2 ;;
  esac
done

FINDINGS_FILE="$(mktemp)"
warn() { printf '%s\n' "$1" >> "$FINDINGS_FILE"; printf 'WARN  %s\n' "$1"; }
findings_count() { wc -l < "$FINDINGS_FILE" | tr -d ' '; }
ok() { printf 'OK    %s\n' "$1"; }
info() { printf 'INFO  %s\n' "$1"; }

# ---------- AWS 호출 래퍼 (self-test에서 교체된다) ----------
AWS_ARGS=()
if [ -n "$PROFILE" ]; then AWS_ARGS+=(--profile "$PROFILE"); fi
if [ -n "$REGION" ]; then AWS_ARGS+=(--region "$REGION"); fi

run_aws() {
  aws "$@" "${AWS_ARGS[@]}" 2>/dev/null
}

# ---------- 날짜 계산 (GNU date / BSD date) ----------
days_since() {
  local stamp="$1"
  [ -z "$stamp" ] && return 1
  case "$stamp" in N/A|not_supported|no_information|"") return 1 ;; esac
  local t
  t=$(date -u -d "$stamp" +%s 2>/dev/null) || t=$(date -u -j -f "%Y-%m-%dT%H:%M:%S" "${stamp%%.*}Z" +%s 2>/dev/null) || return 1
  local now
  now=$(date -u +%s)
  echo $(( (now - t) / 86400 ))
}

iso_days_ago() {
  local d="$1"
  date -u -d "-${d} days" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null \
    || date -u -v-"${d}"d +%Y-%m-%dT%H:%M:%SZ 2>/dev/null \
    || echo ""
}

# ---------- 1. 자격증명 리포트 ----------
# 필드: user, arn, user_creation_time, password_enabled, password_last_used,
#       password_last_changed, password_next_rotation, mfa_active,
#       access_key_1_active, access_key_1_last_rotated,
#       access_key_2_active, access_key_2_last_rotated, ...
parse_credential_report() {
  local file="$1"
  local line user mfa k1a k1r k2a k2r console
  while IFS= read -r line; do
    case "$line" in
      user,arn,*|"") continue ;;
    esac
    user=$(printf '%s' "$line" | cut -d, -f1)
    console=$(printf '%s' "$line" | cut -d, -f4)
    mfa=$(printf '%s' "$line" | cut -d, -f8)
    k1a=$(printf '%s' "$line" | cut -d, -f9)
    k1r=$(printf '%s' "$line" | cut -d, -f10)
    k2a=$(printf '%s' "$line" | cut -d, -f11)
    k2r=$(printf '%s' "$line" | cut -d, -f12)

    if [ "$user" = "<root_account>" ]; then
      [ "$k1a" = "true" ] && warn "루트 계정 액세스 키가 활성 상태입니다 (key1) — 삭제 후 재발급하지 마세요"
      [ "$k2a" = "true" ] && warn "루트 계정 액세스 키가 활성 상태입니다 (key2) — 삭제 후 재발급하지 마세요"
      [ "$mfa" != "true" ] && warn "루트 계정에 MFA가 없습니다"
      continue
    fi

    if [ "$console" = "true" ] && [ "$mfa" != "true" ]; then
      warn "콘솔 암호가 있는데 MFA가 없는 사용자: $user"
    fi

    local slot age
    for slot in 1 2; do
      local active rotated
      if [ "$slot" = "1" ]; then active="$k1a"; rotated="$k1r"; else active="$k2a"; rotated="$k2r"; fi
      [ "$active" = "true" ] || continue
      age=$(days_since "$rotated") || { info "키 $slot 회전 시각을 읽을 수 없음: $user"; continue; }
      if [ "$age" -gt "$MAX_KEY_AGE" ]; then
        warn "$user 액세스 키$slot 이 ${age}일째 회전되지 않았습니다 (기준 ${MAX_KEY_AGE}일)"
      fi
    done
  done < "$file"
}

# ---------- 2. 역할 신뢰 정책의 외부 계정 ----------
# 입력: "RoleName<TAB>AssumedRolePolicyDocument(JSON 한 줄)"
parse_trust_policies() {
  local file="$1" account="$2"
  local role doc principal principals
  while IFS=$'\t' read -r role doc; do
    [ -z "${role:-}" ] && continue
    principals=$(printf '%s' "$doc" | grep -oE 'arn:aws:iam::[0-9]{12}:[a-zA-Z0-9_/+=,.@-]+' | sort -u)
    for principal in $principals; do
      case "$principal" in
        "arn:aws:iam::${account}:"*) continue ;;
      esac
      warn "역할 ${role} 의 신뢰 정책에 외부 계정 주체: ${principal}"
    done
  done < "$file"
}

# ---------- 3. 최근 교차 계정 AssumeRole ----------
parse_assume_events() {
  local file="$1" account="$2"
  local n=0 acc
  while IFS= read -r acc; do
    [ -z "$acc" ] && continue
    [ "$acc" = "$account" ] && continue
    n=$((n + 1))
    warn "최근 ${DAYS_ASSUME}일 안에 외부 계정 ${acc} 이(가) 역할을 AssumeRole 했습니다"
  done < <(grep -oE '[0-9]{12}' "$file" 2>/dev/null | sort -u)
  [ "$n" -eq 0 ] && ok "최근 ${DAYS_ASSUME}일 교차 계정 AssumeRole 이벤트 없음"
}

run_real() {
  if ! command -v aws >/dev/null 2>&1; then
    echo "aws CLI를 찾을 수 없습니다. AWS CLI v2를 설치한 뒤 다시 실행하세요." >&2
    exit 2
  fi

  local ident account
  ident=$(run_aws sts get-caller-identity --output text) || {
    echo "AWS 자격증명을 확인할 수 없습니다. --profile 값과 SSO 로그인 상태를 확인하세요." >&2
    exit 2
  }
  account=$(printf '%s' "$ident" | awk '{print $2}')
  info "account ${account} / caller $(printf '%s' "$ident" | awk '{print $3}')"

  echo
  echo "== 1. 액세스 키 나이와 MFA =="
  local report="$TMPDIR_/credential_report.csv"
  if run_aws iam get-credential-report --query Content --output text | base64 --decode > "$report" 2>/dev/null; then
    parse_credential_report "$report"
  else
    info "자격증명 리포트가 없습니다. IAM 콘솔 → 자격 증명 보고서 → 다운로드로 한 번 생성한 뒤 다시 실행하세요."
  fi
  [ "$(findings_count)" -eq 0 ] && ok "액세스 키·MFA 항목에서 경고 없음"

  echo
  echo "== 2. 역할 신뢰 정책의 외부 계정 =="
  local roles="$TMPDIR_/roles.tsv"
  run_aws iam list-roles --query 'Roles[].[RoleName,to_string(AssumeRolePolicyDocument)]' --output text 2>/dev/null \
    | while IFS=$'\t' read -r name doc; do
        case "${ROLE_FILTER:-.}" in
          "") echo -e "${name}\t${doc}" ;;
        esac
      done > "$roles" || true
  if [ -s "$roles" ]; then
    while IFS=$'\t' read -r name doc; do
      [ -z "$name" ] && continue
      if [ -n "$ROLE_FILTER" ] && ! printf '%s' "$name" | grep -qE "$ROLE_FILTER"; then continue; fi
      local principals
      principals=$(printf '%s' "$doc" | grep -oE 'arn:aws:iam::[0-9]{12}:[a-zA-Z0-9_/+=,.@-]+' | sort -u)
      local p
      for p in $principals; do
        case "$p" in
          "arn:aws:iam::${account}:"*) continue ;;
        esac
        warn "역할 ${name} 의 신뢰 정책에 외부 계정 주체: ${p}"
      done
    done < "$roles"
  else
    info "역할 목록을 읽지 못했습니다 (권한 부족이거나 역할 없음)."
  fi

  echo
  echo "== 3. 최근 교차 계정 AssumeRole =="
  local start events="$TMPDIR_/assume.txt"
  start=$(iso_days_ago "$DAYS_ASSUME")
  if [ -n "$start" ] && run_aws cloudtrail lookup-events \
      --lookup-attributes AttributeKey=EventName,AttributeValue=AssumeRole \
      --start-time "$start" --max-items 50 --output text > "$events" 2>/dev/null; then
    parse_assume_events "$events" "$account"
  else
    info "CloudTrail 조회에 실패했습니다 (LookupEvents 권한 또는 추적 미설정)."
  fi
}

# ---------- self-test (AWS 없이 파싱 로직만 검증) ----------
run_self_test() {
  TMPDIR_=$(mktemp -d)
  trap 'rm -rf "$TMPDIR_"' EXIT
  local fail=0

  cat > "$TMPDIR_/report.csv" <<'CSV'
user,arn,user_creation_time,password_enabled,password_last_used,password_last_changed,password_next_rotation,mfa_active,access_key_1_active,access_key_1_last_rotated,access_key_2_active,access_key_2_last_rotated
<root_account>,arn:aws:iam::111122223333:root,2020-01-01T00:00:00+00:00,not_supported,2026-12-01T00:00:00+00:00,not_supported,not_supported,true,true,2026-11-30T00:00:00+00:00,false,N/A
old-key-user,arn:aws:iam::111122223333:user/old-key-user,2021-01-01T00:00:00+00:00,true,2026-12-01T00:00:00+00:00,2026-01-01T00:00:00+00:00,not_supported,true,true,2024-01-01T00:00:00+00:00,false,N/A
fresh-user,arn:aws:iam::111122223333:user/fresh-user,2024-01-01T00:00:00+00:00,true,2026-12-02T00:00:00+00:00,2026-06-01T00:00:00+00:00,not_supported,true,true,2026-11-01T00:00:00+00:00,false,N/A
no-mfa-user,arn:aws:iam::111122223333:user/no-mfa-user,2022-01-01T00:00:00+00:00,true,2026-12-02T00:00:00+00:00,2026-06-01T00:00:00+00:00,not_supported,false,false,N/A,false,N/A
CSV

  : > "$FINDINGS_FILE"
  local out
  out=$(parse_credential_report "$TMPDIR_/report.csv" 2>&1)

  assert_contains() { case "$out" in *"$1"*) ;; *) echo "SELFTEST FAIL: missing [$1]"; fail=1 ;; esac; }
  assert_contains "old-key-user 액세스 키1"
  assert_contains "no-mfa-user"
  assert_contains "루트 계정 액세스 키"
  case "$out" in *"fresh-user"*) echo "SELFTEST FAIL: fresh-user가 경고에 나옴"; fail=1 ;; esac
  [ "$(findings_count)" -ge 3 ] || { echo "SELFTEST FAIL: 경고 수 $(findings_count) (기대 3+)"; fail=1; }

  printf 'role-a\t{"Statement":[{"Principal":{"AWS":"arn:aws:iam::999988887777:root"}}]}\n' > "$TMPDIR_/roles.tsv"
  : > "$FINDINGS_FILE"
  out=$(parse_trust_policies "$TMPDIR_/roles.tsv" "111122223333")
  assert_contains "role-a" || true
  case "$out" in *"999988887777"*) ;; *) echo "SELFTEST FAIL: 외부 계정 탐지 실패"; fail=1 ;; esac

  printf 'role-b\t{"Statement":[{"Principal":{"AWS":"arn:aws:iam::111122223333:root"}}]}\n' > "$TMPDIR_/roles.tsv"
  : > "$FINDINGS_FILE"
  out=$(parse_trust_policies "$TMPDIR_/roles.tsv" "111122223333")
  [ -z "$out" ] || { echo "SELFTEST FAIL: 같은 계정 주체를 외부로 판정"; fail=1; }

  printf '{"AccountId":"999988887777"}\n{"AccountId":"111122223333"}\n' > "$TMPDIR_/assume.txt"
  : > "$FINDINGS_FILE"
  out=$(parse_assume_events "$TMPDIR_/assume.txt" "111122223333")
  case "$out" in *"999988887777"*) ;; *) echo "SELFTEST FAIL: 교차 계정 이벤트 탐지 실패"; fail=1 ;; esac
  case "$out" in *"WARN  최근"*"111122223333"*) echo "SELFTEST FAIL: 같은 계정 이벤트를 경고함"; fail=1 ;; esac

  if [ "$fail" -eq 0 ]; then
    echo "SELFTEST PASS — 자격증명 리포트 파싱, 외부 신뢰 정책, 교차 계정 이벤트 탐지 모두 통과"
    return 0
  fi
  return 1
}

TMPDIR_=$(mktemp -d)
trap 'rm -rf "$TMPDIR_"' EXIT

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

run_real

echo
FINDINGS=$(findings_count)
if [ "$FINDINGS" -gt 0 ]; then
  echo "요약: 경고 ${FINDINGS}건. 위 항목부터 확인하세요."
  exit 1
fi
echo "요약: 경고 없음."
exit 0
