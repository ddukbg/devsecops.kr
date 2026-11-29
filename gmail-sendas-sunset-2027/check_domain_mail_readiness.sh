#!/usr/bin/env bash
# check_domain_mail_readiness.sh
# Read-only DNS & SMTP TLS audit script for custom domains migrating off Gmail "Send as" (Jan 2027 sunset).
# Safe to run locally or in CI; makes only DNS queries and read-only TLS handshakes.

set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: bash $0 <domain> [aws-ses-region]"
  echo "Example: bash $0 example.com ap-northeast-2"
  exit 1
fi

DOMAIN="$1"
SES_REGION="${2:-ap-northeast-2}"

echo "============================================================"
echo " @devsecops.kr — Custom Domain Mail Readiness Audit (RO)"
echo " Target Domain : ${DOMAIN}"
echo " AWS SES Region: ${SES_REGION}"
echo "============================================================"
echo ""

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "[WARN] '$1' command not found; skipping related checks."
    return 1
  fi
  return 0
}

if need_cmd dig; then
  echo "[1/5] MX Records (Inbound Mail Routing)"
  MX_OUT="$(dig +short MX "${DOMAIN}" | sort -n)"
  if [ -z "${MX_OUT}" ]; then
    echo "  -> [FAIL] No MX records found."
  else
    echo "${MX_OUT}" | sed 's/^/  -> /'
    if echo "${MX_OUT}" | grep -qi "mx.cloudflare.net"; then
      echo "  -> [INFO] Cloudflare Email Routing detected (inbound forwarding remains supported after Jan 2027)."
    elif echo "${MX_OUT}" | grep -qiE "google\.com|googlemail\.com"; then
      echo "  -> [INFO] Google Workspace MX detected (Workspace 'Send as' is NOT affected by Jan 2027 sunset)."
    fi
  fi
  echo ""

  echo "[2/5] SPF Record (Authorized Outbound Senders)"
  SPF_OUT="$(dig +short TXT "${DOMAIN}" | tr -d '"' | grep -i '^v=spf1' || true)"
  if [ -z "${SPF_OUT}" ]; then
    echo "  -> [WARN] No SPF record found."
  else
    echo "  -> ${SPF_OUT}"
    if echo "${SPF_OUT}" | grep -qi "_spf.google.com" && ! echo "${MX_OUT:-}" | grep -qiE "google\.com|googlemail\.com"; then
      echo "  -> [ACTION] '_spf.google.com' found without Google Workspace MX. Check if you rely on personal Gmail 'Send as' (sunsets Jan 2027)."
    fi
    if echo "${SPF_OUT}" | grep -qi "amazonses.com"; then
      echo "  -> [OK] Amazon SES include present in SPF."
    fi
    if echo "${SPF_OUT}" | grep -qi "_spf.mx.cloudflare.net"; then
      echo "  -> [OK] Cloudflare Email Routing SPF include present."
    fi
  fi
  echo ""

  echo "[3/5] DMARC Policy (_dmarc.${DOMAIN})"
  DMARC_OUT="$(dig +short TXT "_dmarc.${DOMAIN}" | tr -d '"' | grep -i '^v=DMARC1' || true)"
  if [ -z "${DMARC_OUT}" ]; then
    echo "  -> [WARN] No DMARC record found. Add at least: v=DMARC1; p=none; rua=mailto:dmarc@${DOMAIN};"
  else
    echo "  -> ${DMARC_OUT}"
    if echo "${DMARC_OUT}" | grep -qi "p=reject"; then
      echo "  -> [OK] Strict DMARC policy (p=reject). Ensure Easy DKIM + Custom MAIL FROM are aligned on your new SMTP relay."
    elif echo "${DMARC_OUT}" | grep -qi "p=quarantine"; then
      echo "  -> [OK] Quarantine DMARC policy active."
    else
      echo "  -> [INFO] Monitoring-only DMARC policy (p=none). Upgrade to p=quarantine/reject after migration."
    fi
  fi
  echo ""

  echo "[4/5] Common DKIM Selector Probe (google / cf2024-1 / purelymail1)"
  FOUND_DKIM=0
  for sel in google cf2024-1 purelymail1 fm1 default selector1; do
    RES="$(dig +short TXT "${sel}._domainkey.${DOMAIN}" || true)"
    CNAME_RES="$(dig +short CNAME "${sel}._domainkey.${DOMAIN}" || true)"
    if [ -n "${RES}" ] || [ -n "${CNAME_RES}" ]; then
      echo "  -> [FOUND] Selector '${sel}._domainkey.${DOMAIN}'"
      FOUND_DKIM=1
    fi
  done
  if [ "${FOUND_DKIM}" -eq 0 ]; then
    echo "  -> [INFO] No common selector matched (AWS SES uses 3 unique CNAME selectors; verify directly in SES Console)."
  fi
  echo ""
fi

if need_cmd openssl; then
  echo "[5/5] Outbound SMTP TLS Connectivity Probe (Read-Only)"
  SES_HOST="email-smtp.${SES_REGION}.amazonaws.com"
  if timeout 6 openssl s_client -starttls smtp -brief -connect "${SES_HOST}:587" </dev/null >/dev/null 2>&1; then
    echo "  -> [OK] AWS SES STARTTLS reachable (${SES_HOST}:587)"
  else
    echo "  -> [WARN] Could not verify AWS SES STARTTLS (${SES_HOST}:587) from this network."
  fi

  if timeout 6 openssl s_client -brief -connect "smtp.mx.cloudflare.net:465" </dev/null >/dev/null 2>&1; then
    echo "  -> [OK] Cloudflare Email Service SMTPS reachable (smtp.mx.cloudflare.net:465)"
  else
    echo "  -> [WARN] Could not verify Cloudflare SMTPS (smtp.mx.cloudflare.net:465) from this network."
  fi
fi

echo ""
echo "Audit complete. Reminder: Never grant Gmail OAuth or App Passwords to unofficial 'Send as' replacement extensions."
