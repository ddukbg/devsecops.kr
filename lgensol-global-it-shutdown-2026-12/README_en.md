# LG Energy Solution Suspected Ransomware Attack — Global IT Systems Shut Down (2026-12-06)

[한국어](README.md) | [English](README_en.md)

> Verified as of `2026-12-07 02:00 KST` across two independent primary news reports. Undisclosed details (threat actor, initial access vector, OT/plant impact, data exfiltration scope) are explicitly marked **Unconfirmed**.

---

## 1. Everyday Analogy

Think of it as discovering a side storage door left ajar (the Nov 27 VARS employee email exposure) and, nine days later on an early Sunday morning, having to throw the **main circuit breaker for the entire global building** (preemptive global IT shutdown) to stop a suspected fire from spreading room to room.

Whether the two incidents are directly connected remains **under investigation (unconfirmed)**, yet from a practical DevSecOps standpoint, a seemingly minor first-stage leak often sets up the second-stage targeted intrusion.

---

## 2. Confirmed Facts vs. Unconfirmed Details

### Confirmed (Cross-Verified)
- **Timeline**: Early morning of Sunday, `2026-12-06 KST`, LG Energy Solution detected a suspected ransomware cyberattack targeting its internal online IT systems.
- **Preemptive Containment**: The company immediately cut power and shut down its IT systems across both domestic (South Korea) and overseas global operations to prevent further spread.
- **Regulatory Notification**: Reported to the Korea Internet & Security Agency (**KISA**) and relevant authorities; cause and damage scope are under investigation.
- **Prior Incident Correlation**: Just over a week earlier (`2026-11-27`), a breach in the company's Virtual Account Registration System (**VARS**) exposed some employees' email addresses (no customer data, resident registration numbers, or financial info exposed). LG Energy Solution is investigating whether the two incidents are linked.

### Unconfirmed (Avoid Speculation)
- Threat actor attribution (specific ransomware group) and initial access vector
- Confirmed file encryption scope or volume of exfiltrated data
- Impact on domestic/overseas battery manufacturing lines (OT/MES) and full restoration ETA

---

## 3. Practical DevSecOps Takeaways

1. **Post-Leak 14–30 Day Watch Window**: After even a low-sensitivity employee directory/email leak, elevate monitoring on SSO/IdP, VPN, and email gateways for spear-phishing, impossible travel, and MFA push fatigue.
2. **Containment vs. Forensic Preservation**: Hard power-offs stop active encryption quickly, but wipe volatile RAM evidence (in-memory loaders, active C2 sockets, potential key material). Mature playbooks prioritize **network/EDR/VLAN isolation → volatile memory & remote log capture → power-off only when isolation cannot hold**.
3. **IT/OT Segmentation & Immutable Backups**: Verify strict segmentation between corporate IT and factory OT (blocking cross-zone SMB `445` / RDP `3389` / WinRM) and audit offline or **S3 Object Lock / Backup Vault Lock** immutability so backups survive domain compromise.

---

## 4. Read-Only Readiness Audit Script

Run [`check_ransomware_readiness.sh`](check_ransomware_readiness.sh) (strictly read-only; makes zero changes):

```bash
chmod +x check_ransomware_readiness.sh
./check_ransomware_readiness.sh
```

Checks included:
- Exposed lateral-movement ports (`445`, `3389`, `5985`, `5986`, `22`)
- Persistent & remote audit logging (`auditd`, `rsyslog`, `systemd-journald`)
- Optional AWS CLI read-only checks: S3 Object Lock (WORM), AWS Backup Vault Lock, multi-region CloudTrail + log file validation

---

## 5. Sources

1. MoneyToday (`2026-12-06 18:36 KST`): [LG엔솔, 사이버 공격에 시스템 차단…"피해 규모 확인 중"](https://www.mt.co.kr/industry/2026/12/06/2026120618362352341)
2. The Korea Herald (`2026-12-06 19:30 KST`): [LG Energy Solution shuts down global IT systems after cyberattack](https://www.koreaherald.com/article/10960562)
