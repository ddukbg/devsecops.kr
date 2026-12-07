#!/usr/bin/env bash
# Read-only Web/API Mass Exfiltration & Breach Hygiene Check
# @devsecops.kr — reel_20_kr_kdb_ecommerce_breach_dec2026
# Usage: ./check_web_api_breach_hygiene.sh [ACCESS_LOG_PATH] [TARGET_URL]
set -euo pipefail

LOG_PATH="${1:-/var/log/nginx/access.log}"
TARGET_URL="${2:-}"

echo "============================================================"
echo "[@devsecops.kr] Web/API Mass-Exfiltration Hygiene Check (Read-Only)"
echo "Timestamp: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

echo ""
echo "[1/3] Access Log Anomaly Hunting (Top IPs & High-Volume 200 OK)"
if [[ -r "$LOG_PATH" ]]; then
  echo "  -> Source log: $LOG_PATH"
  echo "  -> Top 10 Client IPs by Request Volume:"
  awk '{print $1}' "$LOG_PATH" | sort | uniq -c | sort -rn | head -n 10 | sed 's/^/     /'
  echo "  -> Top 10 Client IPs with HTTP 200 on API/Member/Account Paths:"
  grep -Ei '(/api/|/member|/user|/account|/order|/pension|/my)' "$LOG_PATH" 2>/dev/null \
    | awk '$9 == 200 {print $1}' | sort | uniq -c | sort -rn | head -n 10 | sed 's/^/     /' || true
  echo "  -> High 401/403/429 Auth Probing IPs (Potential Credential Stuffing / BOLA Scan):"
  awk '$9 ~ /^(401|403|429)$/ {print $1}' "$LOG_PATH" | sort | uniq -c | sort -rn | head -n 10 | sed 's/^/     /'
else
  echo "  -> [SKIP] Log file not readable: $LOG_PATH"
  echo "     Pass your ALB/NGINX/Envoy access log path as arg 1."
fi

echo ""
echo "[2/3] Rate-Limit & WAF Header Verification (Optional Target URL)"
if [[ -n "$TARGET_URL" ]]; then
  if command -v curl >/dev/null 2>&1; then
    echo "  -> Inspecting HTTP security & cache headers on: $TARGET_URL"
    curl -sSI --max-time 8 "$TARGET_URL" \
      | grep -iE '^(HTTP/|strict-transport-security|content-security-policy|x-frame-options|x-content-type-options|cache-control|x-ratelimit|retry-after|cf-ray|x-amzn-requestid)' \
      | sed 's/^/     /' || true
  else
    echo "  -> [SKIP] curl not installed."
  fi
else
  echo "  -> [INFO] Pass target HTTPS endpoint as arg 2 to inspect security/rate-limit headers."
fi

echo ""
echo "[3/3] Mandatory Manual Engineering Checklist (BOLA / Session / Hashing)"
cat <<'EOF'
  [ ] BOLA / IDOR: Verify server-side object ownership on EVERY /api/v*/{users,orders,accounts,pension}/{id}
  [ ] Session: Invalidate refresh/session tokens immediately upon password reset or suspicious IP jump
  [ ] Rate-Limit: Enforce per-IP, per-ASN, and per-account burst limits on login & sensitive lookup endpoints
  [ ] Crypto: Confirm password hashes use Argon2id/bcrypt (never unsalted SHA/MD5) and PII columns use KMS envelope encryption
  [ ] Retention: Export & preserve last 14–90 days of WAF/ALB/DB audit logs in immutable (WORM) S3 storage
EOF
echo "============================================================"
echo "Completed read-only audit without modifying system state."
