# Amazon EBS Adaptive Volumes (`gp3a` / `io2a`) & Multi-AZ EBS Field Guide (AWS re:Invent 2026)

[한국어](README.md) | [English](README_en.md)

Practical FinOps and resilience guide for **Amazon EBS Adaptive Volumes (`gp3a`, `io2a`)** and **Amazon EBS Multi-AZ Volumes (`gp3`, `io2`)** announced at AWS re:Invent 2026, including real-world caveats and a read-only readiness script.

- **DM Keyword**: `EBSADAPT`
- **Verified Date**: 2026-12-07 (KST)
- **Primary Sources**:
  - https://aws.amazon.com/ebs/adaptive-volumes/
  - https://aws.amazon.com/ebs/multi-az/
  - https://aws.amazon.com/about-aws/whats-new/2026/11/ebs-multi-az-volumes/

## 1. Key Takeaways & Caveats

### Adaptive Volumes (`gp3a` / `io2a`)
- **Pay for stored data (`VolumeConsumedBytes`)**, not full provisioned size.
- **`gp3a` caveat**: Unlike `gp3`, **`gp3a` does NOT include a free 3,000 IOPS / 125 MB/s baseline** (performance starts at 1,000 IOPS billed separately). Keep small/boot volumes (`< 250 GB`) on standard `gp3`.
- **TRIM requirement**: Ensure your guest OS runs `fstrim.timer` or `discard` so deleted blocks actually reduce `VolumeConsumedBytes`.
- **Automatic tiered discount**: Up to 28% lower per-GB storage pricing automatically applies above 500 GB stored.
- **Savings**: Up to 50% vs `gp3` (> 250 GB with unused headroom) and up to 25% vs `io2` (`io2a`).

### Multi-AZ EBS (`gp3` / `io2`)
- **Synchronous 2-AZ replication** with **RPO 0** and **< 10s** storage failover via single API call (`FailoverVolumes`).
- **Durability**: `gp3` Multi-AZ **99.9999% (6-nines)**, `io2` Multi-AZ **99.99999999% (10-nines)**.
- **Constraints**: Exactly **2x single-AZ price**, manual API/console failover (not automatic hypervisor failover), incompatible with **ASG, EC2 Spot, Multi-Attach, and Adaptive (`gp3a`/`io2a`)** volumes.

## 2. Read-Only Audit Script

```bash
chmod +x check_ebs_adaptive_readiness.sh
./check_ebs_adaptive_readiness.sh ap-northeast-2
```
