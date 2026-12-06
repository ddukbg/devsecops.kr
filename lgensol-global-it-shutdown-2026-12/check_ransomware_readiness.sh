#!/usr/bin/env bash
# @devsecops.kr — Read-Only Ransomware Containment & Readiness Audit Script
# Context: LG Energy Solution Global IT Shutdown (2026-12-06)
# Safety: Strictly READ-ONLY. Makes NO modifications to hosts, firewalls, or cloud resources.

set -uo pipefail

CYAN='\033[0;36m'
CORAL='\033[0;31m'
MINT='\033[0;32m'
DIM='\033[0;90m'
RESET='\033[0m'

echo -e "${CYAN}================================================================${RESET}"
echo -e "${CYAN}[@devsecops.kr] Ransomware Containment & Readiness Audit (RO)${RESET}"
echo -e "${CYAN}================================================================${RESET}"
echo "Timestamp (UTC): $(date -u +'%Y-%m-%dT%H:%M:%SZ')"
echo "Host: $(hostname 2>/dev/null || echo unknown)"
echo ""

echo -e "${CYAN}[1/4] Lateral-Movement Risk Ports (SMB 445 / RDP 3389 / WinRM 5985-5986 / SSH 22)${RESET}"
if command -v ss >/dev/null 2>&1; then
  MATCHES=$(ss -tulnp 2>/dev/null | grep -E ':(445|3389|5985|5986|22)\b' || true)
  if [[ -n "$MATCHES" ]]; then
    echo "$MATCHES"
    echo -e "${CORAL}  -> Verify these ports are restricted to management/jump VLANs and blocked across IT/OT boundaries.${RESET}"
  else
    echo -e "${MINT}  -> None of 445/3389/5985/5986/22 are listening on this host.${RESET}"
  fi
elif command -v netstat >/dev/null 2>&1; then
  netstat -tuln 2>/dev/null | grep -E ':(445|3389|5985|5986|22)\b' || echo -e "${MINT}  -> None found.${RESET}"
else
  echo -e "${DIM}  -> Neither ss nor netstat available; skipped.${RESET}"
fi
echo ""

echo -e "${CYAN}[2/4] Audit & Remote Log Preservation (Pre-Shutdown Forensic Readiness)${RESET}"
for svc in auditd rsyslog syslog-ng systemd-journald; do
  if command -v systemctl >/dev/null 2>&1; then
    state=$(systemctl is-active "$svc" 2>/dev/null || echo "inactive/not-installed")
    printf "  %-20s : %s\n" "$svc" "$state"
  fi
done
if [[ -d /etc/rsyslog.d ]] || [[ -f /etc/rsyslog.conf ]]; then
  REMOTE_FWD=$(grep -RhsE '^\s*[^#].*(@{1,2}|action\(.*type="omfwd")' /etc/rsyslog.conf /etc/rsyslog.d/ 2>/dev/null | head -n 5 || true)
  if [[ -n "$REMOTE_FWD" ]]; then
    echo -e "${MINT}  -> Remote syslog forwarding rules detected:${RESET}"
    echo "$REMOTE_FWD" | sed 's/^/     /'
  else
    echo -e "${CORAL}  -> No remote rsyslog forwarding detected (local logs can be wiped or encrypted during ransomware).${RESET}"
  fi
fi
echo ""

echo -e "${CYAN}[3/4] AWS Immutable Backup & CloudTrail Integrity (Optional — requires aws CLI auth)${RESET}"
if command -v aws >/dev/null 2>&1 && aws sts get-caller-identity >/dev/null 2>&1; then
  ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text 2>/dev/null || echo "unknown")
  echo "  AWS Account: ${ACCOUNT_ID}"

  echo "  - CloudTrail Multi-Region & Log File Validation:"
  aws cloudtrail describe-trails --query 'trailList[*].[Name,IsMultiRegionTrail,LogFileValidationEnabled]' --output table 2>/dev/null || echo "    (No permission to describe CloudTrail)"

  echo "  - AWS Backup Vault Lock (Immutable Vaults):"
  aws backup list-backup-vaults --query 'BackupVaultList[*].[BackupVaultName,Locked,MinRetentionDays]' --output table 2>/dev/null || echo "    (No permission to list AWS Backup vaults)"

  echo "  - S3 Buckets (checking first 15 for Object Lock / WORM):"
  for b in $(aws s3api list-buckets --query 'Buckets[0:15].Name' --output text 2>/dev/null); do
    lock_state=$(aws s3api get-object-lock-configuration --bucket "$b" --query 'ObjectLockConfiguration.ObjectLockEnabled' --output text 2>/dev/null || echo "Disabled/Unchecked")
    printf "    %-40s : ObjectLock=%s\n" "$b" "$lock_state"
  done
else
  echo -e "${DIM}  -> AWS CLI not installed or not authenticated; skipping cloud checks.${RESET}"
fi
echo ""

echo -e "${CYAN}[4/4] Incident Containment Playbook Verification (Manual Check)${RESET}"
cat <<'EOF'
  [ ] Post-leak 14-day elevated watch on SSO/IdP & VPN (impossible travel, MFA push fatigue)
  [ ] Network/VLAN/EDR isolation procedure tested BEFORE hard power-off (preserve RAM/volatile forensic evidence)
  [ ] IT <-> OT (MES/SCADA) firewall boundary verified (no shared AD Domain Admin or flat SMB/RDP path)
  [ ] Offline or WORM/Object-Lock immutable backup restore drill completed within last 90 days
EOF
echo -e "${MINT}Done (read-only audit complete).${RESET}"
