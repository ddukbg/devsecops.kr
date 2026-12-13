#!/usr/bin/env bash
# ==============================================================================
# PG Merchant Portal / Settlement API & Webhook Hygiene Read-Only Audit Script
# Target Context: NICE Info ('MoneyPlus') & KR PG 4-Company Chain Breaches (Dec 2026)
# Usage:
#   ./check_pg_portal_api_hygiene.sh --read-only [--url https://portal.example.com] [--log /var/log/nginx/access.log]
# ==============================================================================
set -euo pipefail

READ_ONLY=0
TARGET_URL=""
ACCESS_LOG=""
SEARCH_DIR="."

while [[ $# -gt 0 ]]; do
  case "$1" in
    --read-only) READ_ONLY=1; shift ;;
    --url) TARGET_URL="${2:-}"; shift 2 ;;
    --log) ACCESS_LOG="${2:-}"; shift 2 ;;
    --dir) SEARCH_DIR="${2:-.}"; shift 2 ;;
    -h|--help)
      echo "Usage: $0 --read-only [--url https://portal.example.com] [--log /var/log/nginx/access.log] [--dir ./app]"
      exit 0
      ;;
    *) echo "[WARN] Unknown option: $1"; shift ;;
  esac
done

if [[ "$READ_ONLY" -ne 1 ]]; then
  echo "[INFO] Safety guard: pass --read-only to confirm read-only audit execution."
  echo "       Example: $0 --read-only --url https://portal.example.com --log /var/log/nginx/access.log"
  exit 1
fi

echo "================================================================"
echo " @devsecops.kr | PG Portal · Settlement API Read-Only Audit"
echo " Mode: READ-ONLY (No modifications made to system or configs)"
echo "================================================================"

echo ""
echo "[1/4] Checking for hardcoded PG API keys / Billing keys / Webhook secrets in: ${SEARCH_DIR}"
if command -v grep >/dev/null 2>&1; then
  MATCHES=$(grep -rnE --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=vendor \
    '(nicepay|moneyplus|welcomepay|nhnkcp|kcp_cert|kispg|billing[_-]?key|pg[_-]?(secret|api[_-]?key|merchant[_-]?key))' \
    "$SEARCH_DIR" 2>/dev/null | head -n 20 || true)
  if [[ -n "$MATCHES" ]]; then
    echo "  [REVIEW] Potential PG config/secret references found (top 20 lines — verify vault/KMS usage):"
    echo "$MATCHES" | sed 's/^/    /'
  else
    echo "  [OK] No obvious PG secret identifiers found in ${SEARCH_DIR}."
  fi
else
  echo "  [SKIP] grep not available."
fi

echo ""
echo "[2/4] Checking external PG portal/API endpoint security headers & exposure"
if [[ -n "$TARGET_URL" ]] && command -v curl >/dev/null 2>&1; then
  HEADERS=$(curl -sS -I -m 8 "$TARGET_URL" 2>/dev/null || true)
  if [[ -z "$HEADERS" ]]; then
    echo "  [WARN] Could not fetch headers from ${TARGET_URL} (network restricted or unreachable)."
  else
    echo "  Target: ${TARGET_URL}"
    for H in "strict-transport-security" "content-security-policy" "x-frame-options" "x-content-type-options" "set-cookie"; do
      VAL=$(echo "$HEADERS" | grep -i "^${H}:" | head -n 1 | tr -d '\r' || true)
      if [[ -n "$VAL" ]]; then
        echo "  [FOUND] ${VAL}"
      else
        echo "  [MISS ] ${H} header not present"
      fi
    done
  fi
else
  echo "  [SKIP] Pass --url https://your-portal-or-webhook.example.com to audit HTTP headers."
fi

echo ""
echo "[3/4] Hunting IP-rotating scraping / credential stuffing / bulk 200 OK patterns in access logs"
if [[ -n "$ACCESS_LOG" && -r "$ACCESS_LOG" ]]; then
  echo "  Log file: ${ACCESS_LOG}"
  echo "  -- Top 10 IPs hitting login/admin/merchant/settlement/billing endpoints --"
  grep -iE '(login|admin|merchant|settlement|billing|moneyplus|ubms|webhook|receipt)' "$ACCESS_LOG" 2>/dev/null \
    | awk '{print $1}' | sort | uniq -c | sort -rn | head -n 10 | sed 's/^/    /' || true

  echo "  -- Distinct IP count returning 401/403 on auth/admin paths (IP-rotation indicator) --"
  ROT_COUNT=$(grep -iE '(login|admin|merchant|settlement|billing)' "$ACCESS_LOG" 2>/dev/null \
    | awk '$9 ~ /^(401|403|429)$/ {print $1}' | sort -u | wc -l | tr -d ' ' || echo "0")
  echo "    Distinct IPs with 401/403/429 on sensitive paths: ${ROT_COUNT}"

  echo "  -- Top 10 IPs by large 200 OK responses (>= 10KB) on sensitive endpoints --"
  grep -iE '(merchant|settlement|billing|customer|receipt|order)' "$ACCESS_LOG" 2>/dev/null \
    | awk '$9 == 200 && $10+0 >= 10240 {print $1}' | sort | uniq -c | sort -rn | head -n 10 | sed 's/^/    /' || true
else
  echo "  [SKIP] Pass --log /path/to/access.log to inspect IP-rotation & bulk exfiltration indicators."
fi

echo ""
echo "[4/4] Operational Checklist Summary (Financial Authorities & DevSecOps Baseline)"
echo "  [ ] 1. Enforce IP Whitelist + MFA on merchant/admin/settlement web portals"
echo "  [ ] 2. Rotate PG API keys, billing keys, and webhook signing secrets"
echo "  [ ] 3. Enforce HMAC signature + source IP allowlist on all PG webhook receivers"
echo "  [ ] 4. Verify WAF rate-limits against multi-IP automated credential/API probing"
echo "  [ ] 5. Test emergency settlement/payout kill-switch runbook"
echo ""
echo "Audit finished (read-only)."
