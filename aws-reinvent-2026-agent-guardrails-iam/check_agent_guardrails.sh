#!/usr/bin/env bash
# check_agent_guardrails.sh — 읽기 전용 점검 (AWS CLI v2)
#
# AWS re:Invent 2026 에이전트 통제 4종(Greenlight · IAM for Agents · Bedrock Gateway · Ergo)과
# 별개로, "지금 내 계정의 에이전트가 통제되고 있는가"를 보는 7가지 확인입니다.
# 이 스크립트는 조회(describe/list/get)만 호출하고 아무것도 만들거나 바꾸지 않습니다.
#
# 사용:
#   bash check_agent_guardrails.sh
#   bash check_agent_guardrails.sh --cluster my-eks-cluster --region ap-northeast-2
#   bash check_agent_guardrails.sh --csv > guardrails.csv
#
# 종료 코드: 0 정상 완료(경고 포함), 2 AWS CLI 또는 자격증명 없음, 64 잘못된 인자
set -uo pipefail

VERSION="1.0 (2026-12-03)"
REGION=""
CLUSTER=""
CSV=0
TMO=12   # aws 호출당 타임아웃(초)

usage() {
  cat <<'EOF'
check_agent_guardrails.sh — 에이전트 통제 상태 읽기 전용 점검

옵션
  --region <리전>     지정하지 않으면 AWS CLI 기본 리전
  --cluster <이름>    EKS Pod Identity 연결까지 확인
  --csv               결과를 CSV(check,status,detail)로 출력
  -h, --help          이 도움말

점검 항목
  1. AWS CLI 자격증명과 호출 주체
  2. Bedrock 모델 호출 로깅
  3. CloudTrail 다중 리전 추적과 기록 상태
  4. Bedrock Guardrails 존재 여부
  5. EKS Pod Identity 연결 (--cluster 필요)
  6. AWS Budgets 예산 존재 여부
  7. 에이전트로 보이는 IAM 역할 목록

모든 호출은 조회 전용이며 리소스를 변경하지 않습니다.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --region) REGION="${2:-}"; shift 2 ;;
    --cluster) CLUSTER="${2:-}"; shift 2 ;;
    --csv) CSV=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 인자: $1" >&2; usage >&2; exit 64 ;;
  esac
done

REGION_ARG=()
[ -n "$REGION" ] && REGION_ARG=(--region "$REGION")

sanitize() { tr -d '"' | tr ',' ';' | tr '\n' ' '; }

say() { [ "$CSV" -eq 1 ] || printf '%s\n' "$*"; }

row() { # row <status> <check> <detail>
  if [ "$CSV" -eq 1 ]; then
    printf '%s,%s,"%s"\n' "$2" "$1" "$(printf '%s' "$3" | sanitize)"
  fi
}

report() { # report <status> <check> <detail>
  case "$1" in
    OK)    say "[ OK   ] $2";;
    WARN)  say "[ WARN ] $2";;
    CHECK) say "[CHECK ] $2";;
    SKIP)  say "[ SKIP ] $2";;
  esac
  [ -n "${3:-}" ] && say "         $3"
  row "$1" "$2" "${3:-}"
}

if [ "$CSV" -eq 1 ]; then
  echo "check,status,detail"
else
  say "check_agent_guardrails.sh v$VERSION — 읽기 전용"
  say "리전: ${REGION:-<AWS CLI 기본값>}   EKS: ${CLUSTER:-<미지정>}"
  say ""
fi

# ---------------------------------------------------------------- 0. 도구 확인
if ! command -v aws >/dev/null 2>&1; then
  say "[FAIL ] AWS CLI를 찾을 수 없습니다."
  say "         AWS CLI v2를 설치한 뒤 다시 실행하세요. 설치 없이도 아래는 수동으로 확인할 수 있습니다."
  say "         1) CloudTrail 콘솔 → 추적 → 다중 리전 여부와 로깅 상태"
  say "         2) Bedrock 콘솔 → 설정 → 모델 호출 로깅"
  say "         3) Bedrock 콘솔 → 가드레일 목록"
  say "         4) EKS 콘솔 → 클러스터 → 액세스 → Pod Identity 연결"
  say "         5) Billing → Budgets → 예산 존재 여부"
  exit 2
fi

ID_JSON="$(timeout "$TMO" aws sts get-caller-identity --output json 2>&1)"
if [ $? -ne 0 ]; then
  say "[FAIL ] 자격증명으로 호출할 수 없습니다. aws configure 또는 프로파일을 확인하세요."
  say "         $(printf '%s' "$ID_JSON" | sanitize | cut -c1-300)"
  exit 2
fi
ARN="$(printf '%s' "$ID_JSON" | sed -n 's/.*"Arn"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
ACCT="$(printf '%s' "$ID_JSON" | sed -n 's/.*"Account"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
case "$ARN" in
  *":root") report CHECK "1. 호출 주체" "루트 자격증명입니다. 에이전트 점검은 역할 기반으로 실행하세요. ($ARN)" ;;
  *)        report OK    "1. 호출 주체" "$ARN" ;;
esac

q() { # q <명령...> — stdout 반환, 실패 시 빈 문자열
  local out
  out="$(timeout "$TMO" "$@" 2>/dev/null)" || return 0
  printf '%s' "$out"
}

# ---------------------------------------------------------------- 2. Bedrock 호출 로깅
LOG_JSON="$(timeout "$TMO" aws bedrock get-model-invocation-logging-configuration "${REGION_ARG[@]}" --output json 2>/dev/null)"
if [ $? -ne 0 ] || [ -z "$LOG_JSON" ]; then
  report WARN "2. Bedrock 모델 호출 로깅" "설정이 없습니다. 누가 어떤 모델을 호출했는지 남지 않습니다. Bedrock 콘솔 → 설정 → 모델 호출 로깅에서 S3 또는 CloudWatch Logs를 지정하세요."
else
  report OK "2. Bedrock 모델 호출 로깅" "설정됨: $(printf '%s' "$LOG_JSON" | sanitize | cut -c1-160)"
fi

# ---------------------------------------------------------------- 3. CloudTrail
TRAILS="$(q aws cloudtrail describe-trails --include-shadow-trails "${REGION_ARG[@]}" --query 'trailList[].{name:Name,multi:IsMultiRegionTrail}' --output text)"
if [ -z "$TRAILS" ]; then
  report WARN "3. CloudTrail 추적" "조회된 추적이 없습니다. 관리 이벤트 기록이 없으면 에이전트 실행을 사후에 추적할 수 없습니다."
else
  FIRST_TRAIL="$(printf '%s\n' "$TRAILS" | head -1 | cut -f1)"
  MULTI="$(printf '%s\n' "$TRAILS" | head -1 | cut -f2)"
  STATUS="$(q aws cloudtrail get-trail-status --name "$FIRST_TRAIL" "${REGION_ARG[@]}" --query 'IsLogging' --output text)"
  if [ "$MULTI" = "True" ] || [ "$MULTI" = "true" ]; then
    report OK "3. CloudTrail 추적" "$FIRST_TRAIL — 다중 리전, 로깅 ${STATUS:-<미확인>}"
  else
    report CHECK "3. CloudTrail 추적" "$FIRST_TRAIL — 단일 리전 추적입니다. 에이전트가 다른 리전에서 호출하면 기록이 빠집니다(로깅 ${STATUS:-<미확인>})."
  fi
fi

# ---------------------------------------------------------------- 4. Guardrails
GR="$(q aws bedrock list-guardrails "${REGION_ARG[@]}" --query 'guardrails[].{name:name,status:status}' --output text)"
GR_N="$(printf '%s' "$GR" | grep -c .)"
if [ -z "$GR" ] || [ "$GR_N" -eq 0 ]; then
  report CHECK "4. Bedrock Guardrails" "가드레일이 없습니다. 프롬프트·응답 필터가 필요한 워크로드인지 확인하세요(모델 앞단 통제와는 별개 계층)."
else
  GR_LIST="$(printf '%s\n' "$GR" | cut -f1 | tr '\n' ' ')"
  report OK "4. Bedrock Guardrails" "${GR_N}개: $GR_LIST"
fi

# ---------------------------------------------------------------- 5. EKS Pod Identity
if [ -z "$CLUSTER" ]; then
  CL="$(q aws eks list-clusters "${REGION_ARG[@]}" --query 'clusters[]' --output text)"
  if [ -z "$CL" ]; then
    report SKIP "5. EKS Pod Identity" "클러스터가 없거나 조회할 수 없습니다. --cluster <이름>으로 지정하면 연결 상태를 확인합니다."
  else
    report SKIP "5. EKS Pod Identity" "클러스터: $(printf '%s\n' "$CL" | tr '\n' ' ')— --cluster <이름>으로 다시 실행하면 Pod Identity 연결을 확인합니다."
  fi
else
  PI="$(q aws eks list-pod-identity-associations --cluster-name "$CLUSTER" "${REGION_ARG[@]}" --query 'associations[].{id:associationId,ns:namespace,sa:serviceAccount}' --output text)"
  PI_N="$(printf '%s' "$PI" | grep -c .)"
  if [ -z "$PI" ] || [ "$PI_N" -eq 0 ]; then
    report CHECK "5. EKS Pod Identity" "$CLUSTER — 연결 없음. 파드가 노드 역할을 공유하면 CloudTrail에서 워크로드 구분이 안 됩니다."
  else
    PI_LIST="$(printf '%s\n' "$PI" | cut -f2,3 | sed 's/\t/\//g' | tr '\n' ' ')"
    report OK "5. EKS Pod Identity" "$CLUSTER — ${PI_N}개 연결: $PI_LIST"
  fi
fi

# ---------------------------------------------------------------- 6. Budgets
if [ -n "$ACCT" ]; then
  BUD="$(q aws budgets describe-budgets --account-id "$ACCT" "${REGION_ARG[@]}" --query 'Budgets[].BudgetName' --output text)"
  BUD_N="$(printf '%s' "$BUD" | grep -c .)"
  if [ -z "$BUD" ] || [ "$BUD_N" -eq 0 ]; then
    report WARN "6. 예산(Budgets)" "예산이 없습니다. 계정 전체 알림만으로는 에이전트 한 건의 폭주를 늦게 잡습니다. 호출 주체별 한도(Gateway·태그·예산)를 검토하세요."
  else
    report OK "6. 예산(Budgets)" "${BUD_N}개: $(printf '%s\n' "$BUD" | tr '\n' ' ')"
  fi
else
  report SKIP "6. 예산(Budgets)" "계정 ID를 확인하지 못했습니다."
fi

# ---------------------------------------------------------------- 7. 에이전트 역할 후보
ROLES="$(q aws iam list-roles --query "Roles[?contains(RoleName,'agent')||contains(RoleName,'Agent')||contains(RoleName,'bot')||contains(RoleName,'automation')].RoleName" --output text)"
R_N="$(printf '%s' "$ROLES" | grep -c .)"
if [ -z "$ROLES" ] || [ "$R_N" -eq 0 ]; then
  report SKIP "7. 에이전트 역할 후보" "이름 패턴(agent·bot·automation)으로 찾은 역할이 없습니다. 이름을 모른다면 IAM Access Analyzer의 서비스 마지막 접근 기록을 함께 보세요."
else
  report CHECK "7. 에이전트 역할 후보" "${R_N}개 — 각 역할을 공유하는 에이전트가 몇 개인지 세어 보세요: $(printf '%s\n' "$ROLES" | tr '\n' ' ')"
fi

if [ "$CSV" -eq 0 ]; then
  say ""
  say "요약: WARN/CHECK는 '지금 구조에서 비어 있는 통제'입니다."
  say "  · 2번이 없으면 사후 추적이 안 됩니다."
  say "  · 5번이 비면 에이전트별 신원(IAM for Agents)이 없는 상태입니다."
  say "  · 7번이 1개로 몰려 있으면 CloudTrail에서 실행 주체를 구분할 수 없습니다."
  say "참고 자료: aws-reinvent-2026-agent-guardrails-iam/README.md"
fi
exit 0
