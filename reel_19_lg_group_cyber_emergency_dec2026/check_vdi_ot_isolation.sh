#!/usr/bin/env bash
# @devsecops.kr — VDI / Corp IT / OT Isolation Read-Only Audit Script
# Usage: chmod +x check_vdi_ot_isolation.sh && ./check_vdi_ot_isolation.sh
# Safe: Read-only checks only. Modifies no system state.

set -euo pipefail

echo "================================================================"
echo " @devsecops.kr | VDI & IT/OT Isolation Read-Only Audit"
echo " Host: $(hostname) | Date: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "================================================================"

echo ""
echo "[1/4] Lateral Movement & VDI Broker Risky Ports (Listening)"
RISKY_PORTS="22|135|139|389|445|636|1494|2598|3389|4172|5985|5986"
if command -v ss >/dev/null 2>&1; then
  ss -tulnp 2>/dev/null | grep -E ":(${RISKY_PORTS})\b" || echo "  OK: No high-risk lateral/VDI ports listening locally."
elif command -v netstat >/dev/null 2>&1; then
  netstat -tuln 2>/dev/null | grep -E ":(${RISKY_PORTS})\b" || echo "  OK: No high-risk lateral/VDI ports listening locally."
else
  echo "  INFO: Neither ss nor netstat available."
fi

echo ""
echo "[2/4] Network Segmentation & Dual-Homed / Route Inspection"
if command -v ip >/dev/null 2>&1; then
  IF_COUNT=$(ip -o -4 addr show scope global | wc -l | tr -d ' ')
  echo "  Global IPv4 interfaces detected: ${IF_COUNT}"
  ip -o -4 addr show scope global | awk '{print "   - " $2 ": " $4}'
  echo "  Active routes (verify Corp IT <-> OT/MES strict separation):"
  ip route show | sed 's/^/   - /'
else
  echo "  INFO: ip command not available."
fi

echo ""
echo "[3/4] Auth / Remote Session Log Retention & Audit Trail (14-Day Window)"
for svc in auditd rsyslog systemd-journald; do
  if command -v systemctl >/dev/null 2>&1; then
    STATE=$(systemctl is-active "$svc" 2>/dev/null || true)
    echo "  service ${svc}: ${STATE:-unknown}"
  fi
done
if [ -f /var/log/auth.log ]; then
  echo "  Recent failed SSH/PAM logins (last 5):"
  grep -i "Failed password\|authentication failure" /var/log/auth.log 2>/dev/null | tail -n 5 | sed 's/^/   /' || true
elif [ -f /var/log/secure ]; then
  echo "  Recent failed logins in /var/log/secure (last 5):"
  grep -i "Failed password\|authentication failure" /var/log/secure 2>/dev/null | tail -n 5 | sed 's/^/   /' || true
else
  echo "  INFO: Local auth log not readable (check SIEM / VDI Gateway / IdP logs directly)."
fi

echo ""
echo "[4/4] Cloud Immutable Backup & Audit Check (Optional AWS CLI)"
if command -v aws >/dev/null 2>&1 && aws sts get-caller-identity >/dev/null 2>&1; then
  echo "  AWS CLI authenticated. Checking CloudTrail multi-region & S3 Object Lock..."
  aws cloudtrail describe-trails --query 'trailList[].{Name:Name,MultiRegion:IsMultiRegionTrail,LogValidation:LogFileValidationEnabled}' --output table 2>/dev/null || true
  aws backup list-backup-vaults --query 'BackupVaultList[].{Vault:BackupVaultName,Locked:Locked,MinRet:MinRetentionDays}' --output table 2>/dev/null || true
else
  echo "  SKIP: AWS CLI not configured or unauthenticated."
fi

echo ""
echo "================================================================"
echo " Checklist: VDI Tenant Isolation | AD Trust Boundary | OT Firewall"
echo " Ref: https://github.com/ddukbg/devsecops.kr"
echo "================================================================"
