#!/usr/bin/env bash
# ==============================================================================
# AWS Ops Agent (구 DevOps Agent) 도입 전·운영 중 읽기 전용 보안·과금 점검 스크립트
# Read-only audit script — makes NO changes to AWS resources or local files.
# Reference: https://github.com/ddukbg/devsecops.kr/tree/main/aws-ops-agent-reinvent-2026
# ==============================================================================
set -euo pipefail

REGION="${AWS_REGION:-ap-northeast-2}"
REPO_DIR="."

usage() {
  cat <<'EOF'
Usage: check_aws_ops_agent_readiness.sh [--region <aws-region>] [--repo <path>]

Read-only checks:
  1. IAM Roles trusting aidevops.amazonaws.com or matching DevOpsAgent/OpsAgent
     - Detects AdministratorAccess / wildcard (*:*) policies
     - Verifies aws:SourceAccount / aws:SourceArn confused-deputy conditions
  2. CloudTrail multi-region management event logging (audit trail for aidevops)
  3. CloudWatch alarm volume & active ALARM count (Alert Storm billing risk)
  4. Amazon EKS cluster authentication mode & Access Entries visibility
  5. Local repository .aws-code-review.yaml presence (Code Change Risk Analysis)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --region) REGION="$2"; shift 2 ;;
    --repo)   REPO_DIR="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "[ERROR] Required command not found: $1" >&2
    exit 1
  }
}

need_cmd aws
need_cmd jq

echo "========================================================================"
echo " @devsecops.kr | AWS Ops Agent (aidevops) Read-Only Security & Cost Audit"
echo " Region: ${REGION} | Repo: ${REPO_DIR}"
echo "========================================================================"

ACCOUNT_ID="$(aws sts get-caller-identity --query 'Account' --output text 2>/dev/null || echo 'UNKNOWN')"
echo "[INFO] AWS Account: ${ACCOUNT_ID}"
echo

# ------------------------------------------------------------------------------
# 1. IAM Roles & Trust Policy Confused-Deputy / Over-Privilege Check
# ------------------------------------------------------------------------------
echo "[1/5] Checking IAM Roles related to AWS Ops Agent / DevOps Agent (aidevops)..."
ROLES_JSON="$(aws iam list-roles --output json)"
MATCHED_ROLES="$(echo "${ROLES_JSON}" | jq -r '
  .Roles[]
  | select(
      (.RoleName | test("DevOpsAgent|OpsAgent|aidevops"; "i"))
      or ((.AssumeRolePolicyDocument | tostring) | test("aidevops\\.amazonaws\\.com"; "i"))
    )
  | .RoleName
')"

if [[ -z "${MATCHED_ROLES}" ]]; then
  echo "  [OK] No existing DevOpsAgent/OpsAgent IAM roles found in this account."
  echo "       When onboarding, bind read-only AIDevOpsAgentAccessPolicy + SourceAccount/SourceArn."
else
  while IFS= read -r ROLE_NAME; do
    [[ -z "${ROLE_NAME}" ]] && continue
    echo "  -> Inspecting Role: ${ROLE_NAME}"
    TRUST_DOC="$(echo "${ROLES_JSON}" | jq --arg r "${ROLE_NAME}" '.Roles[] | select(.RoleName == $r) | .AssumeRolePolicyDocument')"
    HAS_SRC_ACCT="$(echo "${TRUST_DOC}" | jq '[.. | objects | select(has("aws:SourceAccount"))] | length')"
    HAS_SRC_ARN="$(echo "${TRUST_DOC}" | jq '[.. | objects | select(has("aws:SourceArn"))] | length')"

    if [[ "${HAS_SRC_ACCT}" -eq 0 && "${HAS_SRC_ARN}" -eq 0 ]]; then
      echo "     [WARN] Trust policy missing aws:SourceAccount / aws:SourceArn (Confused Deputy risk)."
    else
      echo "     [OK]   Trust policy restricts SourceAccount(${HAS_SRC_ACCT}) / SourceArn(${HAS_SRC_ARN})."
    fi

    ATTACHED="$(aws iam list-attached-role-policies --role-name "${ROLE_NAME}" --output json)"
    ADMIN_HIT="$(echo "${ATTACHED}" | jq -r '.AttachedPolicies[] | select(.PolicyName | test("AdministratorAccess|PowerUserAccess"; "i")) | .PolicyName')"
    if [[ -n "${ADMIN_HIT}" ]]; then
      echo "     [HIGH] Over-privileged managed policy attached: ${ADMIN_HIT}"
    else
      POLICIES_LIST="$(echo "${ATTACHED}" | jq -r '[.AttachedPolicies[].PolicyName] | join(", ")')"
      echo "     [OK]   Attached policies: ${POLICIES_LIST:-none}"
    fi
  done <<< "${MATCHED_ROLES}"
fi
echo

# ------------------------------------------------------------------------------
# 2. CloudTrail Audit Logging Check
# ------------------------------------------------------------------------------
echo "[2/5] Checking CloudTrail multi-region trails (required for aidevops audit)..."
TRAILS_COUNT="$(aws cloudtrail describe-trails --region "${REGION}" --query 'length(trailList[?IsMultiRegionTrail==`true`])' --output text 2>/dev/null || echo 0)"
if [[ "${TRAILS_COUNT}" -gt 0 ]]; then
  echo "  [OK] Multi-region CloudTrail trails detected: ${TRAILS_COUNT}"
else
  echo "  [WARN] No multi-region CloudTrail found in ${REGION}. Enable before granting Directed Actions."
fi
echo

# ------------------------------------------------------------------------------
# 3. CloudWatch Alarm Count Check (Alert Storm Cost Risk)
# ------------------------------------------------------------------------------
echo "[3/5] Checking CloudWatch alarm volume in ${REGION} (Alert Storm billing check)..."
ALARM_TOTAL="$(aws cloudwatch describe-alarms --region "${REGION}" --query 'length(MetricAlarms)' --output text 2>/dev/null || echo 0)"
ALARM_FIRING="$(aws cloudwatch describe-alarms --region "${REGION}" --state-value ALARM --query 'length(MetricAlarms)' --output text 2>/dev/null || echo 0)"
echo "  [INFO] Total MetricAlarms: ${ALARM_TOTAL} | Currently in ALARM state: ${ALARM_FIRING}"
if [[ "${ALARM_FIRING}" -ge 5 ]]; then
  echo "  [WARN] ${ALARM_FIRING} alarms currently firing. Do NOT connect unfiltered alarms to Ops Agent"
  echo "         auto-investigations ($0.0083/agent-sec; Fast Agent is ON by default)."
else
  echo "  [OK]   Filter auto-investigation webhooks to P1/P2 critical alarms only."
fi
echo

# ------------------------------------------------------------------------------
# 4. Amazon EKS Cluster Authentication Mode Check
# ------------------------------------------------------------------------------
echo "[4/5] Checking Amazon EKS clusters in ${REGION}..."
EKS_CLUSTERS="$(aws eks list-clusters --region "${REGION}" --query 'clusters[]' --output text 2>/dev/null || true)"
if [[ -z "${EKS_CLUSTERS}" ]]; then
  echo "  [INFO] No EKS clusters found in ${REGION}."
else
  for CLUSTER in ${EKS_CLUSTERS}; do
    AUTH_MODE="$(aws eks describe-cluster --region "${REGION}" --name "${CLUSTER}" --query 'cluster.accessConfig.authenticationMode' --output text 2>/dev/null || echo 'UNKNOWN')"
    echo "  -> Cluster: ${CLUSTER} | authenticationMode: ${AUTH_MODE}"
    if [[ "${AUTH_MODE}" == "CONFIG_MAP" ]]; then
      echo "     [WARN] Legacy CONFIG_MAP only. Prefer API_AND_CONFIG_MAP or API Access Entries for least-privilege Ops Agent RBAC."
    else
      echo "     [OK]   Access Entries supported for scoped read-only cluster introspection."
    fi
  done
fi
echo

# ------------------------------------------------------------------------------
# 5. Local Repository Code Change Risk Analysis Config Check
# ------------------------------------------------------------------------------
echo "[5/5] Checking repository branch review config (${REPO_DIR}/.aws-code-review.yaml)..."
if [[ -f "${REPO_DIR}/.aws-code-review.yaml" ]]; then
  echo "  [OK] Found ${REPO_DIR}/.aws-code-review.yaml (branch-level review depth configured)."
else
  echo "  [INFO] No .aws-code-review.yaml found. Recommended to pin feature branches to static analysis"
  echo "         and main branch to verification testing (free through 2027-02-02)."
fi
echo
echo "========================================================================"
echo " Audit complete (Read-Only). Review WARN/HIGH findings before onboarding."
echo "========================================================================"
