#!/usr/bin/env bash
# Read-only Amazon EBS Adaptive Volumes (gp3a/io2a) & Multi-AZ Readiness Check
# @devsecops.kr — aws-ebs-adaptive-multiaz-2026
# Usage: ./check_ebs_adaptive_readiness.sh [AWS_REGION]
set -euo pipefail

REGION="${1:-${AWS_REGION:-ap-northeast-2}}"

echo "============================================================"
echo "[@devsecops.kr] Amazon EBS Adaptive & Multi-AZ Readiness (Read-Only)"
echo "Region: $REGION | Timestamp: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo "============================================================"

echo ""
echo "[1/3] Local Linux Host TRIM / Discard Capability Check"
if command -v lsblk >/dev/null 2>&1; then
  echo "  -> Checking block device discard granularity (non-zero DISC-MAX required for TRIM):"
  lsblk --discard -o NAME,SIZE,MOUNTPOINT,DISC-GRAN,DISC-MAX | sed 's/^/     /'
else
  echo "  -> [SKIP] lsblk not available on this host (run on target EC2/EKS Linux node)."
fi

if command -v systemctl >/dev/null 2>&1; then
  TRIM_STATE="$(systemctl is-enabled fstrim.timer 2>/dev/null || echo 'not-found')"
  echo "  -> systemd fstrim.timer status: $TRIM_STATE"
  if [[ "$TRIM_STATE" != "enabled" ]]; then
    echo "     [WARN] Without periodic fstrim or mount 'discard', gp3a/io2a billed VolumeConsumedBytes will NOT shrink after file deletion."
  fi
fi

echo ""
echo "[2/3] AWS EBS Candidate Audit (gp3 / io2 volumes >= 250 GiB)"
if command -v aws >/dev/null 2>&1; then
  echo "  -> Querying existing gp3/io2 volumes >= 250 GiB in $REGION:"
  aws ec2 describe-volumes --region "$REGION" \
    --query "Volumes[?Size>=\`250\` && (VolumeType=='gp3' || VolumeType=='io2')].[VolumeId,VolumeType,Size,Iops,Throughput,AvailabilityZone,State]" \
    --output table 2>&1 | sed 's/^/     /' || true

  echo ""
  echo "  -> Querying small gp3 volumes (< 250 GiB — keep on standard gp3 for free 3,000 IOPS / 125 MB/s):"
  SMALL_CNT="$(aws ec2 describe-volumes --region "$REGION" \
    --query "length(Volumes[?Size<\`250\` && VolumeType=='gp3'])" \
    --output text 2>/dev/null || echo 'N/A')"
  echo "     Small gp3 volumes (< 250 GiB): $SMALL_CNT"
else
  echo "  -> [SKIP] aws CLI not installed or unconfigured."
fi

echo ""
echo "[3/3] Architecture Compatibility Checklist"
cat <<'EOF'
  [ ] Adaptive (gp3a): Confirm workload > 250 GiB with high unused headroom; model separate IOPS cost (>= 1,000 IOPS, no free 3,000 IOPS baseline).
  [ ] Adaptive (io2a): Same performance/durability as io2 with up to 25% storage savings; skip ONLY if Multi-AZ is required.
  [ ] CloudWatch: Track actual billed data with AWS/EBS VolumeConsumedBytes (512 KiB peak hourly granularity).
  [ ] Multi-AZ (gp3/io2): RPO 0 & <10s FailoverVolumes API (2x single-AZ cost). Verify NO dependency on ASG, Spot, Multi-Attach, or Adaptive types.
EOF
echo "============================================================"
echo "Completed read-only check without modifying AWS or host state."
