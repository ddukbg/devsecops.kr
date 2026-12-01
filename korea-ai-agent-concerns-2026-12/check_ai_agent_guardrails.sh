#!/usr/bin/env bash
# check_ai_agent_guardrails.sh — AI 에이전트 설정에서 위임·기록·승인 게이트 흔적을 세는 읽기 전용 점검.
#
# 원칙
#  - 파일을 수정하지 않는다.
#  - 파일 내용과 비밀값을 출력하지 않는다. 개수와 파일 이름, 환경변수 이름만 센다.
#  - 탐지 결과는 설정 문구 기준이다. 실제 승인 게이트 동작은 별도 시험이 필요하다.
#
# 사용법
#  bash check_ai_agent_guardrails.sh [--path DIR] [--csv] [--max-files N]
#
# 종료 코드
#  0 항상 (점검 결과는 표준출력으로만 알린다)
#  2 잘못된 인자

set -u

TARGET="."
CSV=0
MAXFILES=4000

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --path) TARGET="${2:-}"; shift 2 ;;
    --path=*) TARGET="${1#*=}"; shift ;;
    --csv) CSV=1; shift ;;
    --max-files) MAXFILES="${2:-4000}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

if [ ! -d "$TARGET" ]; then
  echo "not a directory: $TARGET" >&2
  exit 2
fi

if command -v rg >/dev/null 2>&1; then
  SEARCH=ripgrep
else
  SEARCH=grep
fi

# 파일 목록: 숨김 디렉터리(.git, node_modules 등)는 건너뛴다.
list_files() {
  find "$TARGET" \
    \( -name .git -o -name node_modules -o -name .venv -o -name venv -o -name dist -o -name build \) -prune -o \
    -type f -print 2>/dev/null | head -n "$MAXFILES"
}

FILES="$(list_files)"
TOTAL_FILES="$(printf '%s\n' "$FILES" | grep -c . || true)"
[ -z "$FILES" ] && TOTAL_FILES=0

# 설정 후보만 추린 목록
CONFIGS="$(printf '%s\n' "$FILES" | grep -Ei '(^|/)(mcp\.json|\.mcp\.json|claude_desktop_config\.json|agent[s]?\.(json|ya?ml)|tools?\.(json|ya?ml)|.*\.agent\.ya?ml|config\.(json|ya?ml|toml))$' || true)"
CONFIG_COUNT="$(printf '%s\n' "$CONFIGS" | grep -c . || true)"
[ -z "$CONFIGS" ] && CONFIG_COUNT=0

hits_in() { # $1 = ere, $2 = file list → matching file paths (or empty)
  if [ -z "$2" ]; then return 0; fi
  if [ "$SEARCH" = "ripgrep" ]; then
    printf '%s\n' "$2" | rg -l -i --no-messages -e "$1" 2>/dev/null || true
  else
    printf '%s\n' "$2" | tr '\n' '\0' | xargs -0 -r grep -l -i -E "$1" 2>/dev/null || true
  fi
}

# ---------- Gate 1: DATA ----------
PII_PATTERN='resident(_| )?(registration|number)|rrn|주민등록|card_number|cardnumber|account_number|계좌번호|ssn'
PII_FILES="$(hits_in "$PII_PATTERN" "$CONFIGS")"
PII_COUNT="$(printf '%s\n' "$PII_FILES" | grep -c . || true)"
[ -z "$PII_FILES" ] && PII_COUNT=0

MASK_PATTERN='mask(ing)?|tokeni[sz]e|redact|pseudonym|가명|비식별'
MASK_FILES="$(hits_in "$MASK_PATTERN" "$CONFIGS")"
MASK_COUNT="$(printf '%s\n' "$MASK_FILES" | grep -c . || true)"
[ -z "$MASK_FILES" ] && MASK_COUNT=0

# ---------- Gate 2: SCOPE ----------
RISK_TOOL_PATTERN='"(transfer|send|pay|payment|purchase|order|cancel|delete|remove|update|write|withdraw|signup|subscribe)[a-z_]*"'
RISK_FILES="$(hits_in "$RISK_TOOL_PATTERN" "$CONFIGS")"
RISK_COUNT="$(printf '%s\n' "$RISK_FILES" | grep -c . || true)"
[ -z "$RISK_FILES" ] && RISK_COUNT=0

LIMIT_PATTERN='(max_amount|amount_limit|daily_limit|per_call_limit|limit_amount|한도)'
LIMIT_FILES="$(hits_in "$LIMIT_PATTERN" "$CONFIGS")"
LIMIT_COUNT="$(printf '%s\n' "$LIMIT_FILES" | grep -c . || true)"
[ -z "$LIMIT_FILES" ] && LIMIT_COUNT=0

# ---------- Gate 3: LOG ----------
LOG_PATTERN='(audit|log_level|logging|observability|trace_id|reasoning_log|request_log)'
LOG_FILES="$(hits_in "$LOG_PATTERN" "$CONFIGS")"
LOG_COUNT="$(printf '%s\n' "$LOG_FILES" | grep -c . || true)"
[ -z "$LOG_FILES" ] && LOG_COUNT=0

# ---------- Gate 4: APPROVAL ----------
APPROVAL_PATTERN='(require_approval|approval_required|human_approval|needs_approval|confirm_before|manual_confirm|user_confirm|승인)'
APPROVAL_FILES="$(hits_in "$APPROVAL_PATTERN" "$CONFIGS")"
APPROVAL_COUNT="$(printf '%s\n' "$APPROVAL_FILES" | grep -c . || true)"
[ -z "$APPROVAL_FILES" ] && APPROVAL_COUNT=0

# ---------- 자격증명 변수 이름(값은 읽지 않는다) ----------
ENV_FILES="$(printf '%s\n' "$FILES" | grep -E '(^|/)\.env(\..*)?$|(^|/)\.env\.example$' || true)"
ENV_NAMES=""
if [ -n "$ENV_FILES" ]; then
  ENV_NAMES="$(printf '%s\n' "$ENV_FILES" | tr '\n' '\0' \
    | xargs -0 -r grep -h -o -E '^[A-Z0-9_]*(API_KEY|_TOKEN|SECRET|ACCESS_KEY)[A-Z0-9_]*' 2>/dev/null \
    | sort -u || true)"
fi
ENV_COUNT="$(printf '%s\n' "$ENV_NAMES" | grep -c . || true)"
[ -z "$ENV_NAMES" ] && ENV_COUNT=0

gate_state() { # $1 = hit count, $2 = what matters
  if [ "$1" -gt 0 ]; then echo "found"; else echo "not-found"; fi
}

if [ "$CSV" -eq 1 ]; then
  echo "gate,metric,value,state"
  echo "DATA,files_with_pii_fields,$PII_COUNT,$(gate_state "$PII_COUNT")"
  echo "DATA,files_with_masking_hint,$MASK_COUNT,$(gate_state "$MASK_COUNT")"
  echo "SCOPE,files_with_risky_tools,$RISK_COUNT,$(gate_state "$RISK_COUNT")"
  echo "SCOPE,files_with_amount_limit,$LIMIT_COUNT,$(gate_state "$LIMIT_COUNT")"
  echo "LOG,files_with_logging_hint,$LOG_COUNT,$(gate_state "$LOG_COUNT")"
  echo "APPROVAL,files_with_approval_hint,$APPROVAL_COUNT,$(gate_state "$APPROVAL_COUNT")"
  echo "ENV,credential_names,$ENV_COUNT,$(gate_state "$ENV_COUNT")"
  echo "META,files_scanned,$TOTAL_FILES,info"
  echo "META,config_candidates,$CONFIG_COUNT,info"
  exit 0
fi

echo "AI agent guardrail check (read-only)"
echo "target: $TARGET"
echo "files scanned: $TOTAL_FILES   config candidates: $CONFIG_COUNT   search: $SEARCH"
echo

printf '%-9s %-34s %s\n' "GATE" "METRIC" "VALUE"
printf '%-9s %-34s %s\n' "DATA" "설정에 드러난 개인정보 필드 후보" "$PII_COUNT"
printf '%-9s %-34s %s\n' "DATA" "마스킹·토큰화 언급" "$MASK_COUNT"
printf '%-9s %-34s %s\n' "SCOPE" "쓰기·이체·해지 성격 툴 선언" "$RISK_COUNT"
printf '%-9s %-34s %s\n' "SCOPE" "금액·호출 한도 설정" "$LIMIT_COUNT"
printf '%-9s %-34s %s\n' "LOG" "감사·로깅 설정 흔적" "$LOG_COUNT"
printf '%-9s %-34s %s\n' "APPROVAL" "승인·확인 게이트 흔적" "$APPROVAL_COUNT"
printf '%-9s %-34s %s\n' "ENV" "자격증명 환경변수 이름" "$ENV_COUNT"
echo

echo "[확인 필요]"
[ "$CONFIG_COUNT" -eq 0 ] && echo "  - 에이전트·MCP 설정 파일을 찾지 못했습니다. --path 를 설정 디렉터리로 지정하세요."
[ "$RISK_COUNT" -gt 0 ] && [ "$APPROVAL_COUNT" -eq 0 ] && echo "  - 쓰기·이체·해지 성격 툴이 있는데 승인 게이트 흔적이 없습니다. 실행 전 사람 승인을 두세요."
[ "$RISK_COUNT" -gt 0 ] && [ "$LIMIT_COUNT" -eq 0 ] && echo "  - 위험 툴에 금액·호출 한도 설정이 보이지 않습니다."
[ "$PII_COUNT" -gt 0 ] && [ "$MASK_COUNT" -eq 0 ] && echo "  - 개인정보 필드 후보가 있는데 마스킹·토큰화 언급이 없습니다."
[ "$LOG_COUNT" -eq 0 ] && echo "  - 감사·로깅 설정 흔적이 없습니다. 세션·툴 호출·모델 버전 기록을 확인하세요."
[ "$ENV_COUNT" -gt 0 ] && echo "  - 자격증명 변수 $( [ "$ENV_COUNT" -gt 1 ] && echo "여러 개" || echo "1개" )가 있습니다. 에이전트 런타임이 어떤 키를 쓰는지 확인하세요(값은 읽지 않았습니다)."
[ "$PII_COUNT" -eq 0 ] && [ "$RISK_COUNT" -eq 0 ] && [ "$LOG_COUNT" -gt 0 ] && [ "$APPROVAL_COUNT" -gt 0 ] && echo "  - 이 범위에서는 네 게이트의 흔적이 모두 보입니다. 실제 동작은 별도 시험으로 확인하세요."

echo
echo "[환경변수 이름] (값은 읽지 않음)"
if [ "$ENV_COUNT" -eq 0 ]; then
  echo "  (없음)"
else
  printf '%s\n' "$ENV_NAMES" | sed 's/^/  - /'
fi

echo
echo "탐지는 설정 문구 기준입니다. 승인 게이트가 실제로 동작하는지는 별도 시험(차단 케이스 1건 이상)으로 확인하세요."
