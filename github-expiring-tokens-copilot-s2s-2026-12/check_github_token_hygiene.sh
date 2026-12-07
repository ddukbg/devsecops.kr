#!/usr/bin/env bash
# Read-only audit script for GitHub Expiring User Tokens (2027-01-05) & Copilot S2S Auth Migration
# Usage: ./check_github_token_hygiene.sh [TARGET_DIR] [GITHUB_ORG]
# Makes NO changes to repositories or GitHub settings.

set -euo pipefail

TARGET_DIR="${1:-.}"
ORG_NAME="${2:-}"

echo "================================================================"
echo "[@devsecops.kr] GitHub Token & App Auth Read-Only Audit"
echo "Target Dir: $TARGET_DIR | Effective Date: 2027-01-05 (8h TTL)"
echo "================================================================"

echo ""
echo "--- 1) Static Classic PAT / OAuth Token Prefix Scan (ghp_ / gho_) ---"
if command -v rg >/dev/null 2>&1; then
  MATCHES="$(rg -n --hidden --glob '!.git/**' --glob '!node_modules/**' -e '\b(ghp|gho)_[A-Za-z0-9]{20,}\b' "$TARGET_DIR" 2>/dev/null || true)"
else
  MATCHES="$(grep -rnE --exclude-dir=.git --exclude-dir=node_modules '\b(ghp|gho)_[A-Za-z0-9]{20,}\b' "$TARGET_DIR" 2>/dev/null || true)"
fi

if [ -n "$MATCHES" ]; then
  echo "[ALERT] Potential hardcoded classic PAT/OAuth token(s) detected:"
  echo "$MATCHES" | sed 's/\(gh[po]_[A-Za-z0-9]\{4\}\)[A-Za-z0-9]*/\1****REDACTED****/g'
else
  echo "[PASS] No hardcoded ghp_/gho_ tokens found in $TARGET_DIR."
fi

echo ""
echo "--- 2) GitHub OAuth / App Refresh Token Readiness Heuristic ---"
OAUTH_FILES="$(grep -rlE --exclude-dir=.git --exclude-dir=node_modules 'github\.com/login/oauth/access_token' "$TARGET_DIR" 2>/dev/null || true)"
if [ -n "$OAUTH_FILES" ]; then
  for f in $OAUTH_FILES; do
    if grep -qE 'refresh_token|grant_type' "$f" 2>/dev/null; then
      echo "[PASS] $f references OAuth token exchange AND refresh_token handling."
    else
      echo "[WARN] $f calls login/oauth/access_token without visible refresh_token handling."
      echo "       Verify 8-hour token expiry support before registering new apps on/after 2027-01-05."
    fi
  done
else
  echo "[INFO] No direct login/oauth/access_token calls found in $TARGET_DIR."
fi

echo ""
echo "--- 3) GitHub Actions Workflow Secret Audit (PAT vs App Token) ---"
if [ -d "$TARGET_DIR/.github/workflows" ]; then
  grep -rnE 'GH_PAT|PERSONAL_ACCESS_TOKEN|GITHUB_PAT' "$TARGET_DIR/.github/workflows" 2>/dev/null \
    && echo "[WARN] Custom PAT secret names found in workflows — consider migrating to short-lived GitHub App (ghs_) tokens." \
    || echo "[PASS] No obvious custom PAT secret names found in .github/workflows."
else
  echo "[INFO] No .github/workflows directory in $TARGET_DIR."
fi

echo ""
echo "--- 4) Organization GitHub App Installations Snapshot (optional) ---"
if [ -n "$ORG_NAME" ] && command -v gh >/dev/null 2>&1; then
  gh api "/orgs/${ORG_NAME}/installations" --jq '.installations[] | "\(.app_slug) | id=\(.id) | suspended=\(.suspended_at != null) | perms=\(.permissions | keys | join(","))"' 2>/dev/null \
    || echo "[INFO] Could not query /orgs/${ORG_NAME}/installations (requires org admin read scope)."
else
  echo "[INFO] Pass GITHUB_ORG as 2nd argument with authenticated 'gh' CLI to list installed apps."
fi
