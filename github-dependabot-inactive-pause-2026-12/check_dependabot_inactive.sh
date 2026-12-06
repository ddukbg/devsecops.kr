#!/usr/bin/env bash
# ==============================================================================
# @devsecops.kr Read-Only Audit Script
# GitHub Dependabot 1-Year Inactive Repository Auto-Pause Check (Effective 2026-12-08)
#
# - Strictly READ-ONLY (GET requests via `gh api` only; makes zero modifications)
# - Checks:
#   1) Org-level Enforced Code Security Configurations enabling Dependabot alerts
#   2) Non-archived repositories with `pushed_at` older than 330 / 365 days
#   3) Current Dependabot alerts status (`204` enabled vs `404` disabled/inaccessible)
#
# Usage:
#   ./check_dependabot_inactive.sh <ORG_NAME> [WARN_DAYS=330]
# Requirements:
#   - GitHub CLI (`gh`) authenticated with `repo` / `read:org` scopes
#   - `jq` and `python3` (for portable ISO-8601 date math)
# ==============================================================================
set -euo pipefail

ORG="${1:-}"
WARN_DAYS="${2:-330}"
CRITICAL_DAYS=365

if [[ -z "$ORG" ]]; then
  echo "Usage: $0 <ORG_NAME> [WARN_DAYS=330]" >&2
  exit 1
fi

for cmd in gh jq python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[ERROR] Required tool not found: $cmd" >&2
    exit 1
  fi
done

echo "======================================================================"
echo " @devsecops.kr — GitHub Dependabot Inactive Auto-Pause Read-Only Audit"
echo " Organization : ${ORG}"
echo " Thresholds   : WARNING >= ${WARN_DAYS}d | CRITICAL >= ${CRITICAL_DAYS}d"
echo " Policy Date  : 2026-12-08 (github.com & GHEC; GHES exempt)"
echo "======================================================================"
echo ""

echo "[1/3] Checking Organization Code Security Configurations (Exemption Check)..."
if configs_json=$(gh api --paginate "/orgs/${ORG}/code-security/configurations" 2>/dev/null); then
  enforced_count=$(echo "$configs_json" | jq '[.[] | select(.dependabot_alerts == "enabled" and .enforcement == "enforced")] | length')
  if [[ "$enforced_count" -gt 0 ]]; then
    echo "  [OK] Found ${enforced_count} ENFORCED configuration(s) with dependabot_alerts=enabled:"
    echo "$configs_json" | jq -r '.[] | select(.dependabot_alerts == "enabled" and .enforcement == "enforced") | "       - \(.name) (id=\(.id), target=\(.target_type // "org"))"'
    echo "  Note: Verify that all production/IaC dormant repos are actually attached to these configurations."
  else
    echo "  [WARN] No ENFORCED configuration with dependabot_alerts=enabled found."
    echo "         Dormant repos (>=365d without push) are AT RISK of auto-pause on 2026-12-08."
  fi
else
  echo "  [INFO] Could not query /orgs/${ORG}/code-security/configurations (requires org admin/security_manager or GHEC)."
fi
echo ""

echo "[2/3] Scanning non-archived repositories for push inactivity..."
repos_tsv=$(gh api --paginate "/orgs/${ORG}/repos?per_page=100" \
  --jq '.[] | select(.archived == false) | [.full_name, (.pushed_at // "1970-01-01T00:00:00Z"), .visibility] | @tsv')

if [[ -z "$repos_tsv" ]]; then
  echo "  [INFO] No non-archived repositories returned for org '${ORG}'."
  exit 0
fi

flagged=$(python3 - "$WARN_DAYS" "$CRITICAL_DAYS" <<'PY' <<< "$repos_tsv"
import sys
from datetime import datetime, timezone

warn_days = int(sys.argv[1])
crit_days = int(sys.argv[2])
now = datetime.now(timezone.utc)

rows = []
for line in sys.stdin:
    line = line.strip()
    if not line:
        continue
    full_name, pushed_at, visibility = line.split("\t")
    dt = datetime.fromisoformat(pushed_at.replace("Z", "+00:00"))
    age_days = (now - dt).days
    if age_days >= warn_days:
        level = "CRITICAL_365D+" if age_days >= crit_days else "WARN_SOON"
        rows.append((age_days, level, full_name, pushed_at, visibility))

rows.sort(reverse=True)
for age, level, name, pushed, vis in rows:
    print(f"{level}\t{age}\t{name}\t{pushed}\t{vis}")
PY
)

if [[ -z "$flagged" ]]; then
  echo "  [OK] Zero non-archived repositories inactive for >= ${WARN_DAYS} days."
  exit 0
fi

echo "[3/3] Checking current Dependabot alerts status on flagged repositories..."
printf "%-15s %-6s %-12s %-22s %s\n" "RISK_LEVEL" "DAYS" "ALERTS_NOW" "LAST_PUSHED_AT" "REPOSITORY"
printf "%-15s %-6s %-12s %-22s %s\n" "---------------" "------" "------------" "----------------------" "------------------------------"

crit_enabled=0
while IFS=$'\t' read -r level days full_name pushed_at visibility; do
  # GET /repos/{owner}/{repo}/vulnerability-alerts returns HTTP 204 if enabled, 404 if disabled/no-access
  if gh api --silent "/repos/${full_name}/vulnerability-alerts" >/dev/null 2>&1; then
    alert_state="ENABLED(204)"
    if [[ "$level" == "CRITICAL_365D+" ]]; then
      crit_enabled=$((crit_enabled + 1))
    fi
  else
    alert_state="OFF/404"
  fi
  printf "%-15s %-6s %-12s %-22s %s (%s)\n" "$level" "${days}d" "$alert_state" "$pushed_at" "$full_name" "$visibility"
done <<< "$flagged"

echo ""
echo "Summary: ${crit_enabled} repository(ies) are >=365d inactive with Dependabot alerts currently ENABLED."
echo "Next step: Attach critical dormant repos to an Enforced Security Configuration (dependabot_alerts=enabled)."
