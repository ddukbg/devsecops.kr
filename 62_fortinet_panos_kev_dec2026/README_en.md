# Fortinet FortiManager/FortiAnalyzer and Palo Alto PAN-OS hit CISA KEV on the same day — `CVE-2026-147577` · `CVE-2026-0342` (2026-12-11)

[한국어](README.md)

Two firewall and management-appliance vendors published advisories on **2026-12-09**, and the next day both entries landed in the **CISA KEV catalog version 2026.12.10 (1,825 entries)**. The same catalog day also added JetBrains TeamCity (`CVE-2026-136858`) and Microsoft Windows IIS (`CVE-2026-105519`). Verified **2026-12-11 08:30 KST**.

> **Short version**: Fortinet needs **7.6.9 / 8.0.3** (no virtual patch) for **7.6.8 and 8.0.1–8.0.2**. PAN-OS is only exposed when a **SAML authentication profile is attached to an active service**, and some branch fixes are **scheduled for 12-16**, so Threat Prevention signatures or removing SAML are the interim options.

## At a glance

| Item | Fortinet `CVE-2026-147577` | Palo Alto `CVE-2026-0342` |
| --- | --- | --- |
| Advisory | FG-IR-26-290 (2026-12-09) | PAN-OS advisory (published 12-09, updated 12-10) |
| CVSS | **9.6** Critical (v3.1, `E:F`) | **8.3** High (CVSS-B / CVSS-BT) |
| CWE | `CWE-287` Improper Authentication | `CWE-347` Improper Verification of Cryptographic Signature |
| Affected | FortiManager/FortiAnalyzer (+ Cloud) **7.6.8 · 8.0.1–8.0.2** (7.2 and 7.4 unaffected) | **PA-Series, VM-Series and Panorama with a SAML profile active on any service.** Cloud NGFW unaffected |
| Auth | none | none |
| Impact | administrative command execution | DoS (reboot, maintenance mode) and unauthorized firewall-to-internal requests |
| Exploited | **observed on FortiManager** | **exploit attempts confirmed** on unpatched devices without mitigations |
| KEV | added 2026-12-10 · due **12-13** | added 2026-12-10 · due **12-24** |
| Fix | 7.6.9+ / 8.0.3+ · **no virtual patch** | per branch (below) · some **ETA 12-16** |

Some outlets list the Fortinet score as 9.8; Fortinet's advisory and ENISA EUVD both give **9.6**.

## 1) What happened

- **12-09** — Fortinet published FG-IR-26-290: an authentication bypass (`CWE-287`) in the administrative interface, stated to be **already exploited in the wild**. Palo Alto Networks published the PAN-OS SAML signature-validation advisory the same day.
- **12-10** — CISA added both to KEV: Fortinet due **12-13**, PAN-OS due **12-24**.
- **12-10** — Palo Alto updated the advisory, removing the ETA for 11.1.6-h43 (released) and clarifying which Threat IDs need SSL decryption.
- **Neither vendor published exploitation scale or attribution.**

## 2) Fortinet — administrative interface authentication bypass

HTTP/HTTPS requests that never pass the administrator login check are processed as administrative commands. Fortinet confirmed exploitation **on FortiManager** and published these IoCs.

| Item | Value |
| --- | --- |
| Dropped file | `/tmp/a_auth_keys.bak` |
| Check command | `diagnose system filesystem list tmp` |
| Attacker IPs | `166.88.100.226` · `13.193.195.208` · `96.126.191.254` · `107.149.105.246` |

**Affected versions**

| Product | Affected | Fix |
| --- | --- | --- |
| FortiManager / FortiManager Cloud 8.0 | 8.0.1 – 8.0.2 | 8.0.3+ |
| FortiManager / FortiManager Cloud 7.6 | 7.6.8 | 7.6.9+ |
| FortiAnalyzer / FortiAnalyzer Cloud 8.0 | 8.0.1 – 8.0.2 | 8.0.3+ |
| FortiAnalyzer / FortiAnalyzer Cloud 7.6 | 7.6.8 | 7.6.9+ |
| 7.4 / 7.2 branches | not affected | — |

**Interim workarounds**

1. Restrict administrator source IPs with a `local-in-policy` on FortiManager.
2. Set `trusted hosts` on **every** administrator account. Fortinet warns that leaving even one unrestricted makes the unit accept administrative access attempts on any interface with admin access enabled.
3. Disable the HTTP/HTTPS administrative interface.

**Operational traps**

- A missing IoC file does not mean the device is clean. Fortinet lists the file's presence as an indicator only.
- Upgrading closes the hole; it does not remove commands already run or settings already changed. A compromised manager can push policy to every FortiGate it manages, so review recent policy installs and administrator accounts.
- Censys counted **3,065** internet-reachable FortiManager/FortiAnalyzer hosts on 12-08. That is exposure by open port, not vulnerability or compromise.

## 3) Palo Alto — SAML signature validation

A crafted SAML response is accepted without proper signature verification, letting an unauthenticated attacker cause a **DoS** or make the **firewall send requests to internal services**. Repeated attempts reboot the firewall into **maintenance mode**.

**Exposure requires all of the following**

1. A SAML authentication profile is configured (`Device > Authentication Profile`, TYPE=SAML).
2. That profile is attached to an active service or interface:
   - GlobalProtect Portal (including Clientless VPN) / Gateway
   - firewall management interface authentication settings
   - Captive Portal (User-ID Authentication Portal)
   - authentication policy rules
   - Panorama management access

**Not affected**: Cloud NGFW, environments without SAML profiles.

**Fixed versions** (as of 2026-12-11)

| Branch | Fixed |
| --- | --- |
| 12.2 | 12.2.4-h5+ |
| 12.1 | 12.1.10-h7 · 12.1.11-h1+ (12.1.4-h16 and 12.1.7-h16 ETA 12-16) |
| 11.2 | 11.2.7-h26 · 11.2.16-h4+ (11.2.4-h26, 11.2.10-h20 and 11.2.13-h7 ETA 12-16) |
| 11.1 | 11.1.6-h43 · 11.1.16-h8+ (11.1.4-h41, 11.1.7-h15, 11.1.10-h39 and 11.1.13-h19 ETA 12-16) |
| 10.2 | 10.2.10-h46 · 10.2.18-h16+ (10.2.7-h42, 10.2.13-h30 and 10.2.16-h15 ETA 12-16) |
| Prisma Access | 12.1.10-h7 / 11.2.7-h26 / 10.2.10-h46 — mitigated by default vulnerability profiles; contact support for an upgrade window |

**Before patching**

- With Threat Prevention, enable **Threat IDs 510056 · 510059 · 510060** (Applications and Threats content **9183-10399**+). No SSL decryption is needed for GlobalProtect portal, gateway or Clientless VPN, but **these signatures do not protect Captive Portal**.
- Replace the SAML profile with another authentication method on GlobalProtect Portal/Gateway, the management interface, Captive Portal and authentication policy rules.
- Restricting management and Captive Portal access to trusted IPs only **partially** mitigates the risk.
- ATP Plus with PAN-OS 12.2.4+ received Frontier Virtual Patching coverage from 12-05.

## 4) Checks

**FortiManager CLI**

```
get system status
diagnose system filesystem list tmp
show system admin
show system interface
```

Look at the version, the dropped file, `trusted hosts` per administrator, and `http`/`https` in each interface's `allowaccess`.

**PAN-OS**

```
show system info
```

Check `sw-version` and `app-version`, then in the GUI `Device > Authentication Profile` (TYPE=SAML), `Device > Setup > Management`, `Network > GlobalProtect > Portals/Gateways`, and `Device > Content Updates` (9183-10399+). Cross-check the System log and administrator access records for reboots and maintenance-mode entries.

**Read-only helper**

```
./check_fw_kev_2026_12.sh --self-test                       # 26/26
./check_fw_kev_2026_12.sh --versions versions.txt
./check_fw_kev_2026_12.sh --targets targets.txt --timeout 3
./check_fw_kev_2026_12.sh --logs ./logs
```

`versions.txt` holds one `panos 11.2.7-h21` line each; `targets.txt` holds `host` or `host:port` (443 by default). The script changes nothing and sends no configuration commands. It exits 1 when an IoC string is found in the logs.

## 5) Not confirmed

- Exploitation scale, attribution and start date for either vulnerability.
- Actual exploitation against FortiAnalyzer (Fortinet names FortiManager only).
- Whether PAN-OS attempts led to compromise, and which internal services are reachable.

## 6) Sources

- CISA KEV catalog 2026.12.10 — <https://www.cisa.gov/known-exploited-vulnerabilities-catalog> (JSON: <https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json>)
- Fortinet PSIRT FG-IR-26-290 — <https://www.fortiguard.com/psirt/FG-IR-26-290>
- Palo Alto Networks advisory — <https://security.paloaltonetworks.com/CVE-2026-0342>
- BleepingComputer 2026-12-10 (Fortinet, PAN-OS) · The Hacker News 2026-12-10 · CSO Online 2026-12-11 · Cyber Security News 2026-12-09 (Censys count)
- ENISA EUVD `EUVD-2026-152089` (Fortinet CVSS 9.6)
