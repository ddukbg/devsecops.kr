#!/usr/bin/env bash
# ==============================================================================
# @devsecops.kr — Read-Only GitHub Actions pull_request_target & Pwn Request Audit
# Purpose : Scan local repos (--dir) or a GitHub Org (--org via gh CLI) for:
#           1) pull_request_target workflows impacted by 2026-12-02 default block
#           2) Pwn Request patterns (fork head checkout / allow-unsafe-pr-checkout)
#           3) AWS OIDC / Secrets / Write-token exposure in privileged triggers
#           4) Adjacent blind spots (workflow_run / issue_comment + checkout)
# Mode    : STRICTLY READ-ONLY (makes zero changes to repos or GitHub policies)
# ==============================================================================

set -euo pipefail

MODE=""
TARGET=""
CSV_MODE=0
LIMIT=200

usage() {
  cat <<'EOF'
Usage:
  check_gha_prt_policy.sh --dir <path> [--csv]
  check_gha_prt_policy.sh --org <github-org> [--limit <N>] [--csv]

Options:
  --dir <path>     Scan local directory recursively for .github/workflows/*.y(a)ml
  --org <org>      Scan repositories in a GitHub organization via authenticated `gh` CLI
  --limit <N>      Max repos to inspect in --org mode (default: 200)
  --csv            Emit CSV output to stdout
  -h, --help       Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      MODE="dir"; TARGET="${2:-}"; shift 2 ;;
    --org)
      MODE="org"; TARGET="${2:-}"; shift 2 ;;
    --limit)
      LIMIT="${2:-200}"; shift 2 ;;
    --csv)
      CSV_MODE=1; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

if [[ -z "$MODE" || -z "$TARGET" ]]; then
  usage
  exit 1
fi

TOTAL_FILES=0
CNT_CRITICAL=0
CNT_HIGH=0
CNT_MEDIUM=0
CNT_INFO=0

if [[ "$CSV_MODE" -eq 1 ]]; then
  echo "severity,visibility,target,workflow_file,trigger,findings,recommended_action"
else
  echo "================================================================================"
  echo "[@devsecops.kr] GitHub Actions pull_request_target & Pwn Request Audit (READ-ONLY)"
  echo "Date (UTC): $(date -u '+%Y-%m-%dT%H:%M:%SZ') | Mode: $MODE | Target: $TARGET"
  echo "================================================================================"
fi

emit_row() {
  local sev="$1" vis="$2" repo="$3" wf="$4" trig="$5" findings="$6" action="$7"
  case "$sev" in
    CRITICAL) CNT_CRITICAL=$((CNT_CRITICAL + 1)) ;;
    HIGH)     CNT_HIGH=$((CNT_HIGH + 1)) ;;
    MEDIUM)   CNT_MEDIUM=$((CNT_MEDIUM + 1)) ;;
    INFO)     CNT_INFO=$((CNT_INFO + 1)) ;;
  esac

  if [[ "$CSV_MODE" -eq 1 ]]; then
    printf '"%s","%s","%s","%s","%s","%s","%s"\n' \
      "$sev" "$vis" "$repo" "$wf" "$trig" "${findings//\"/\'}" "${action//\"/\'}"
  else
    printf "[%-8s] (%s) %s :: %s\n" "$sev" "$vis" "$repo" "$wf"
    printf "           Trigger : %s\n" "$trig"
    printf "           Findings: %s\n" "$findings"
    printf "           Action  : %s\n\n" "$action"
  fi
}

analyze_workflow_content() {
  local vis="$1" repo="$2" wf_path="$3" content="$4"
  TOTAL_FILES=$((TOTAL_FILES + 1))

  local has_prt=0 has_wrun=0 has_icomment=0
  local has_fork_checkout=0 has_unsafe_optin=0 has_aws_oidc=0 has_secrets=0 has_write_perm=0
  local findings=()

  if printf '%s\n' "$content" | grep -Eq '^[[:space:]-]*pull_request_target[[:space:]]*(:|$)|\[.*pull_request_target.*\]'; then
    has_prt=1
  fi
  if printf '%s\n' "$content" | grep -Eq '^[[:space:]-]*workflow_run[[:space:]]*(:|$)|\[.*workflow_run.*\]'; then
    has_wrun=1
  fi
  if printf '%s\n' "$content" | grep -Eq '^[[:space:]-]*issue_comment[[:space:]]*(:|$)|\[.*issue_comment.*\]'; then
    has_icomment=1
  fi

  if [[ "$has_prt" -eq 0 && "$has_wrun" -eq 0 && "$has_icomment" -eq 0 ]]; then
    return 0
  fi

  if printf '%s\n' "$content" | grep -Eiq 'pull_request\.head\.(sha|ref|repo)|refs/pull/.*(head|merge)|gh pr checkout|git fetch.*pull/'; then
    has_fork_checkout=1
    findings+=("fork-code-checkout-detected")
  fi
  if printf '%s\n' "$content" | grep -Eiq 'allow-unsafe-pr-checkout[[:space:]]*:[[:space:]]*true'; then
    has_unsafe_optin=1
    findings+=("allow-unsafe-pr-checkout=true")
  fi
  if printf '%s\n' "$content" | grep -Eiq 'aws-actions/configure-aws-credentials|id-token[[:space:]]*:[[:space:]]*write'; then
    has_aws_oidc=1
    findings+=("aws-oidc-or-id-token")
  fi
  if printf '%s\n' "$content" | grep -Eiq 'secrets\.[A-Za-z0-9_]+'; then
    has_secrets=1
    findings+=("uses-secrets")
  fi
  if printf '%s\n' "$content" | grep -Eiq 'permissions:[[:space:]]*write-all|contents:[[:space:]]*write'; then
    has_write_perm=1
    findings+=("elevated-write-permissions")
  fi

  local trig_list=()
  [[ "$has_prt" -eq 1 ]] && trig_list+=("pull_request_target")
  [[ "$has_wrun" -eq 1 ]] && trig_list+=("workflow_run")
  [[ "$has_icomment" -eq 1 ]] && trig_list+=("issue_comment")
  local trig_str
  trig_str=$(IFS=','; echo "${trig_list[*]}")

  if [[ "$has_prt" -eq 1 && ( "$has_fork_checkout" -eq 1 || "$has_unsafe_optin" -eq 1 ) ]]; then
    local fstr; fstr=$(IFS=';'; echo "${findings[*]}")
    emit_row "CRITICAL" "$vis" "$repo" "$wf_path" "$trig_str" "$fstr" \
      "Pwn Request risk! Refactor to pull_request or split via non-executing workflow_run; restrict AWS OIDC sub claim."
  elif [[ "$has_prt" -eq 1 && ( "$has_aws_oidc" -eq 1 || "$has_secrets" -eq 1 || "$has_write_perm" -eq 1 ) ]]; then
    local fstr; fstr=$(IFS=';'; echo "${findings[*]}")
    emit_row "HIGH" "$vis" "$repo" "$wf_path" "$trig_str" "$fstr" \
      "Blocked by default in public repos since 2026-12-02; verify zero fork execution, minimize permissions, scope Event Policy."
  elif [[ "$has_prt" -eq 1 ]]; then
    emit_row "MEDIUM" "$vis" "$repo" "$wf_path" "$trig_str" "metadata-or-triage-pull_request_target" \
      "Public repos: check Policy Insights & add workflow-file-targeted Event Policy if required, or switch to pull_request."
  elif [[ ( "$has_wrun" -eq 1 || "$has_icomment" -eq 1 ) && ( "$has_fork_checkout" -eq 1 || "$has_aws_oidc" -eq 1 || "$has_secrets" -eq 1 ) ]]; then
    local fstr; fstr=$(IFS=';'; echo "${findings[*]}")
    emit_row "MEDIUM" "$vis" "$repo" "$wf_path" "$trig_str" "adjacent-trigger-review:${fstr}" \
      "Not blocked by Dec 2 policy, but verify untrusted fork code/artifacts are never executed with secrets or AWS OIDC."
  else
    emit_row "INFO" "$vis" "$repo" "$wf_path" "$trig_str" "review-only" \
      "Confirm least-privilege permissions and actions/checkout@v7+."
  fi
}

if [[ "$MODE" == "dir" ]]; then
  if [[ ! -d "$TARGET" ]]; then
    echo "Directory not found: $TARGET" >&2
    exit 1
  fi
  while IFS= read -r -d '' wf_file; do
    content="$(cat "$wf_file")"
    analyze_workflow_content "local" "$TARGET" "$wf_file" "$content"
  done < <(find "$TARGET" -type f \( -path '*/.github/workflows/*.yml' -o -path '*/.github/workflows/*.yaml' \) -print0)
elif [[ "$MODE" == "org" ]]; then
  if ! command -v gh >/dev/null 2>&1; then
    echo "Error: gh CLI is required for --org mode." >&2
    exit 1
  fi
  if ! gh auth status >/dev/null 2>&1; then
    echo "Error: gh CLI is not authenticated. Run 'gh auth login' first." >&2
    exit 1
  fi

  while IFS=$'\t' read -r full_name vis archived; do
    [[ "$archived" == "true" ]] && continue
    wf_list=$(gh api "repos/${full_name}/contents/.github/workflows" --jq '.[] | select(.type=="file") | .path' 2>/dev/null || true)
    [[ -z "$wf_list" ]] && continue
    while IFS= read -r wf_path; do
      [[ "$wf_path" =~ \.ya?ml$ ]] || continue
      raw=$(gh api "repos/${full_name}/contents/${wf_path}" --jq '.content' 2>/dev/null | tr -d '\n' | base64 -d 2>/dev/null || true)
      [[ -z "$raw" ]] && continue
      analyze_workflow_content "$vis" "$full_name" "$wf_path" "$raw"
    done <<< "$wf_list"
  done < <(gh repo list "$TARGET" --limit "$LIMIT" --json nameWithOwner,visibility,isArchived --jq '.[] | [.nameWithOwner, .visibility, (.isArchived|tostring)] | @tsv')
fi

if [[ "$CSV_MODE" -eq 0 ]]; then
  echo "================================================================================"
  echo "Summary: Scanned ${TOTAL_FILES} workflow file(s) | CRITICAL=${CNT_CRITICAL} HIGH=${CNT_HIGH} MEDIUM=${CNT_MEDIUM} INFO=${CNT_INFO}"
  echo "Next: Review Settings -> Actions -> Policies -> Policy insights for blocked runs."
  echo "================================================================================"
fi
