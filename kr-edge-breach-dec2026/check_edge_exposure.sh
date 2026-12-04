#!/usr/bin/env bash
# check_edge_exposure.sh — 서비스 옆에 붙은 접점(조회 API·채용 페이지·연동 자격증명) 점검
#
# 2026-12-04 국내 유출 5건(인터넷우체국·세계일보·프리티·효성에프엠에스·서울대 중앙도서관)에서
# 반복된 접점만 뽑아 점검한다. 읽기 전용이며 아무것도 변경하지 않는다.
#
#   1) 무인증 조회 API — 호출 한도와 열거(enumeration) 방어
#   2) 채용·관리자·레거시 페이지 노출, 지원서 파일이 저장소에 남아 있는지
#   3) 연동 자격증명 — 코드·설정에 하드코딩된 접속정보
#
# 사용:
#   bash check_edge_exposure.sh --repo .                 # 로컬 코드·파일만 본다 (기본)
#   bash check_edge_exposure.sh --repo . --csv
#   bash check_edge_exposure.sh --self-test              # 네트워크 없이 판정 로직 검증
#   bash check_edge_exposure.sh --target https://my.example --i-own-this
#   bash check_edge_exposure.sh --target https://my.example --i-own-this \
#        --probe-path "/tracking?id=" --count 5
#
# --target 은 본인 또는 점검 권한을 받은 서비스에만 쓴다. 소유 확인 플래그(--i-own-this)가
# 없으면 네트워크 점검은 실행하지 않는다. 요청 수는 --count(최대 20)로 제한된다.
#
# 종료 코드: 0 정상(경고 없음), 1 점검에서 경고 발견, 2 실행 불가(인자·도구 없음)

set -uo pipefail

REPO="."
TARGET=""
OWN=0
PROBE_PATH=""
COUNT=5
CSV=0
SELF_TEST=0

usage() {
  sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --repo)        REPO="${2:-.}"; shift 2 ;;
    --target)      TARGET="${2:-}"; shift 2 ;;
    --i-own-this)  OWN=1; shift ;;
    --probe-path)  PROBE_PATH="${2:-}"; shift 2 ;;
    --count)       COUNT="${2:-5}"; shift 2 ;;
    --csv)         CSV=1; shift ;;
    --self-test)   SELF_TEST=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage; exit 2 ;;
  esac
done

FINDINGS="$(mktemp)"
trap 'rm -f "$FINDINGS"' EXIT

warn() { printf '%s\n' "$1" >> "$FINDINGS"; [ "$CSV" = 1 ] || printf 'WARN  %s\n' "$1"; }
ok()   { [ "$CSV" = 1 ] || printf 'OK    %s\n' "$1"; }
info() { [ "$CSV" = 1 ] || printf 'INFO  %s\n' "$1"; }
wcount() { wc -l < "$FINDINGS" | tr -d ' '; }

# ---------------------------------------------------------------- 판정 로직
# HTTP 상태 코드 → 접점 상태
classify_status() {
  case "$1" in
    200|201|202|204) echo "EXPOSED" ;;
    301|302|303|307|308) echo "GATED" ;;
    401|403) echo "GATED" ;;
    404|410) echo "NONE" ;;
    429) echo "RATE_LIMITED" ;;
    000|"") echo "ERROR" ;;
    5*) echo "ERROR" ;;
    *) echo "OTHER" ;;
  esac
}

# 열거 점검의 상태 나열 → 판정
verdict_enum() {
  local codes="$1" total=0 limited=0 blocked=0 success=0
  local c
  for c in $codes; do
    total=$((total + 1))
    case "$c" in
      429) limited=$((limited + 1)) ;;
      401|403) blocked=$((blocked + 1)) ;;
      200|201|202|204) success=$((success + 1)) ;;
    esac
  done
  [ "$total" -eq 0 ] && { echo "NO_DATA"; return; }
  if [ "$limited" -gt 0 ]; then echo "RATE_LIMITED"; return; fi
  if [ "$blocked" -eq "$total" ]; then echo "BLOCKED"; return; fi
  if [ "$success" -eq "$total" ]; then echo "ENUMERABLE"; return; fi
  echo "MIXED"
}

# 이름이 지원서·레거시 산출물로 보이는지
looks_like_legacy_artifact() {
  local name="$1"
  case "$name" in
    *.csv|*.xls|*.xlsx|*.sql|*.bak|*.dump|*.zip|*.tar|*.gz|*.7z) ;;
    *) return 1 ;;
  esac
  case "$name" in
    *지원서*|*이력서*|*입사*|*채용*|*applicant*|*application*|*resume*|*recruit*|*candidate*|*backup*|*old*|*legacy*) return 0 ;;
    *) return 1 ;;
  esac
}

# 하드코딩 자격증명 패턴
secret_pattern() {
  local line="$1"
  case "$line" in
    *"-----BEGIN"*"PRIVATE KEY"*) echo "private-key"; return 0 ;;
  esac
  printf '%s\n' "$line" | grep -Eq 'AKIA[0-9A-Z]{16}' && { echo "aws-access-key"; return 0; }
  printf '%s\n' "$line" | grep -Eqi '(password|passwd|pwd)[[:space:]]*[:=][[:space:]]*["'\'']?[^"'\'' ]{4,}' && { echo "hardcoded-password"; return 0; }
  printf '%s\n' "$line" | grep -Eqi '(api[_-]?key|secret[_-]?key|access[_-]?token|client[_-]?secret)[[:space:]]*[:=][[:space:]]*["'\'']?[A-Za-z0-9_\-]{12,}' && { echo "hardcoded-key"; return 0; }
  printf '%s\n' "$line" | grep -Eqi '(jdbc:[a-z0-9]+://|mongodb(\+srv)?://|redis://|amqp://)[^ ]*:[^ @]*@' && { echo "connection-string"; return 0; }
  return 1
}

# ---------------------------------------------------------------- self-test
run_self_test() {
  local fail=0 got

  got="$(classify_status 200)"; [ "$got" = "EXPOSED" ] || { echo "FAIL classify 200 -> $got"; fail=1; }
  got="$(classify_status 401)"; [ "$got" = "GATED" ] || { echo "FAIL classify 401 -> $got"; fail=1; }
  got="$(classify_status 403)"; [ "$got" = "GATED" ] || { echo "FAIL classify 403 -> $got"; fail=1; }
  got="$(classify_status 302)"; [ "$got" = "GATED" ] || { echo "FAIL classify 302 -> $got"; fail=1; }
  got="$(classify_status 404)"; [ "$got" = "NONE" ] || { echo "FAIL classify 404 -> $got"; fail=1; }
  got="$(classify_status 500)"; [ "$got" = "ERROR" ] || { echo "FAIL classify 500 -> $got"; fail=1; }
  got="$(classify_status 429)"; [ "$got" = "RATE_LIMITED" ] || { echo "FAIL classify 429 -> $got"; fail=1; }

  got="$(verdict_enum "200 200 200")"; [ "$got" = "ENUMERABLE" ] || { echo "FAIL enum all-200 -> $got"; fail=1; }
  got="$(verdict_enum "200 429 429")"; [ "$got" = "RATE_LIMITED" ] || { echo "FAIL enum 429 -> $got"; fail=1; }
  got="$(verdict_enum "403 403 403")"; [ "$got" = "BLOCKED" ] || { echo "FAIL enum 403 -> $got"; fail=1; }
  got="$(verdict_enum "")"; [ "$got" = "NO_DATA" ] || { echo "FAIL enum empty -> $got"; fail=1; }

  looks_like_legacy_artifact "지원서_2019_모음.xlsx" && ok_l=1 || ok_l=0
  [ "$ok_l" = 1 ] || { echo "FAIL legacy match korean"; fail=1; }
  looks_like_legacy_artifact "recruit_backup.sql" && ok_l=1 || ok_l=0
  [ "$ok_l" = 1 ] || { echo "FAIL legacy match english"; fail=1; }
  if looks_like_legacy_artifact "main.go"; then echo "FAIL legacy false positive main.go"; fail=1; fi
  if looks_like_legacy_artifact "README.md"; then echo "FAIL legacy false positive README.md"; fail=1; fi

  [ "$(secret_pattern 'db_password = "hunter2"')" = "hardcoded-password" ] || { echo "FAIL secret password"; fail=1; }
  [ "$(secret_pattern 'aws_access_key_id = AKIAIOSFODNN7EXAMPLE')" = "aws-access-key" ] || { echo "FAIL secret aws"; fail=1; }
  [ "$(secret_pattern 'jdbc:mysql://app:pw@db.example:3306/core')" = "connection-string" ] || { echo "FAIL secret conn"; fail=1; }
  if secret_pattern 'echo hello' >/dev/null; then echo "FAIL secret false positive"; fail=1; fi

  if [ "$fail" = 0 ]; then echo "SELF-TEST PASS (15 checks)"; return 0; fi
  echo "SELF-TEST FAIL"; return 1
}

if [ "$SELF_TEST" = 1 ]; then
  run_self_test && exit 0 || exit 1
fi

# ---------------------------------------------------------------- 1. 로컬 점검
scan_repo() {
  local root="$1"
  [ -d "$root" ] || { echo "no such directory: $root" >&2; exit 2; }

  info "로컬 점검: $root"

  # 1-a. 하드코딩 자격증명
  local hits
  hits="$(grep -rInEi \
    --include='*.py' --include='*.js' --include='*.ts' --include='*.java' --include='*.kt' \
    --include='*.go' --include='*.rb' --include='*.php' --include='*.yml' --include='*.yaml' \
    --include='*.properties' --include='*.conf' --include='*.ini' --include='*.env*' --include='*.json' \
    -e 'AKIA[0-9A-Z]{16}' -e '(password|passwd|pwd)[[:space:]]*[:=]' \
    -e '(api[_-]?key|secret[_-]?key|client[_-]?secret)[[:space:]]*[:=]' \
    -e 'BEGIN [A-Z ]*PRIVATE KEY' -e 'jdbc:[a-z0-9]+://[^ ]*:[^ @]*@' \
    "$root" 2>/dev/null | grep -vE 'node_modules|/\.git/|/(vendor|dist|build)/' | head -40)"

  local n=0 line kind file rest lineno
  if [ -n "$hits" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      kind="$(secret_pattern "$line")" || continue
      if printf '%s' "$line" | grep -Eqi '(\$\{|process\.env|os\.environ|System\.getenv|example|changeme|your-|xxxx|<[a-z_-]+>)'; then
        continue
      fi
      n=$((n + 1))
      file="${line%%:*}"
      rest="${line#*:}"
      lineno="${rest%%:*}"
      warn "credential:$kind $file:$lineno"
    done <<< "$hits"
  fi
  [ "$n" -eq 0 ] && ok "코드·설정에서 하드코딩된 접속정보를 찾지 못했습니다"

  # 1-b. 지원서·레거시 산출물
  local f m=0
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    if looks_like_legacy_artifact "$(basename "$f")"; then
      m=$((m + 1))
      warn "legacy-artifact:$f"
    fi
  done <<< "$(find "$root" -type f -not -path '*/.git/*' -not -path '*/node_modules/*' -size -200M 2>/dev/null | head -20000)"
  [ "$m" -eq 0 ] && ok "지원서·레거시 백업 파일로 보이는 산출물이 없습니다"

  # 1-c. git 추적 여부와 과거 커밋
  if git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then
    local tracked
    tracked="$(git -C "$root" ls-files 2>/dev/null | grep -Ei '(지원서|이력서|applicant|resume|recruit).*\.(csv|xlsx?|sql|zip|bak)$' | head -10)"
    [ -n "$tracked" ] && warn "tracked-data-file:$(printf '%s' "$tracked" | tr '\n' ' ')"
    info "git 저장소입니다. 과거 커밋의 키 노출은 'git log -S<문자열>' 로 별도 확인하세요"
  fi
}

# ---------------------------------------------------------------- 2. 원격 점검
DEFAULT_PATHS="/admin /admin/login /manager /manage /recruit /apply /applicant /jobs/apply /legacy /old /backup /api/admin /api/v1/admin"

probe_url() {
  local url="$1"
  curl -s -o /dev/null -m 8 -w '%{http_code}' \
    -A 'check_edge_exposure/1.0 (authorized security check)' "$url" 2>/dev/null || echo "000"
}

scan_target() {
  local base="$1"
  [ "$OWN" = 1 ] || { echo "--target 을 쓰려면 소유·점검 권한 확인 플래그 --i-own-this 가 필요합니다" >&2; exit 2; }
  command -v curl >/dev/null 2>&1 || { echo "curl 이 없습니다" >&2; exit 2; }
  base="${base%/}"

  info "원격 점검: $base (읽기 전용 GET, 페이지당 1회)"

  local p code st n=0
  for p in $DEFAULT_PATHS; do
    code="$(probe_url "$base$p")"
    st="$(classify_status "$code")"
    case "$st" in
      EXPOSED) n=$((n + 1)); warn "path-exposed:$p ($code)" ;;
      GATED)   info "gated:$p ($code)" ;;
      NONE)    : ;;
      *)       info "$p -> $code" ;;
    esac
    sleep 0.3
  done
  [ "$n" -eq 0 ] && ok "기본 목록의 관리·채용 경로가 열려 있지 않습니다(상태 200 기준)"

  if [ -n "$PROBE_PATH" ]; then
    [ "$COUNT" -gt 20 ] && COUNT=20
    [ "$COUNT" -lt 1 ] && COUNT=1
    local ids="" i rid code
    info "열거 점검: $PROBE_PATH (요청 $COUNT 회, 간격 0.3~0.8초)"
    for i in $(seq 1 "$COUNT"); do
      rid="$(printf '%013d' $(( (RANDOM * 32768 + RANDOM) % 9000000000000 + 1000000000000 )))"
      code="$(probe_url "$base$PROBE_PATH$rid")"
      ids="$ids $code"
      sleep 0.3
    done
    local verdict
    verdict="$(verdict_enum "$ids")"
    case "$verdict" in
      ENUMERABLE) warn "enumeration:한도 없이 모두 200 ($ids) — 마스킹·호출량 제한·탐지 확인" ;;
      RATE_LIMITED) ok "enumeration:429 응답 확인 ($ids)" ;;
      BLOCKED) ok "enumeration:401/403 으로 막힘 ($ids)" ;;
      *) warn "enumeration:응답이 섞임 ($ids) — 로그로 직접 확인" ;;
    esac
  else
    info "--probe-path 를 주면 무인증 조회의 호출량·열거 방어까지 확인합니다"
  fi
}

if [ -n "$TARGET" ]; then
  scan_target "$TARGET"
else
  scan_repo "$REPO"
fi

# ---------------------------------------------------------------- 결과
TOTAL="$(wcount)"
if [ "$CSV" = 1 ]; then
  printf 'finding\n'
  cat "$FINDINGS"
fi
echo "----"
echo "경고 $TOTAL 건"
if [ "$TOTAL" -gt 0 ]; then exit 1; fi
exit 0
