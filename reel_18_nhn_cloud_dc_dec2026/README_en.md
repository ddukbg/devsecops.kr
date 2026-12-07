# NHN Cloud breach (2026-12-06) — entry via an NVIDIA GPU driver flaw, some servers in the Jeonnam-Gwangju data center

[한국어](README.md) | [English](README_en.md)

NHN Cloud, a Korean cloud provider, disclosed a security breach in a notice on 6 December 2026. Unauthorized external access and malware installation were confirmed. The entry path identified so far is an **NVIDIA GPU driver flaw**. This page separates what is confirmed from what is not, and lists the checks a team running GPU nodes should do now.

- Facts checked at: 2026-12-07 08:00 KST
- Reports: [YTN exclusive, 2026-12-07 03:26](https://www.ytn.co.kr/_ln/0103_202612070326065747) · [Yonhap, 2026-12-07 05:23](https://www.yna.co.kr/view/MYH20261207000500038)
- Primary source: the NHN Cloud notice of 2026-12-06, quoted in both reports

## At a glance

| Item | Detail |
| --- | --- |
| Company | NHN Cloud (Korean cloud provider) |
| Notice date | **2026-12-06** |
| Confirmed | Unauthorized external access and **malware installation** |
| Scope | **Some servers in the Jeonnam-Gwangju data center** |
| First intrusion attempt | **2026-11-29** (per the company) |
| Entry path | **NVIDIA GPU driver flaw** |
| Additional finding | Traffic observed between some enterprise customer clouds and the attacker's external server |
| Personal data | **No leak confirmed so far** (under investigation) |
| Company response | Blocked the attacker's external IPs, removed **suspected-compromised admin privileges**, emergency security measures, reported to KISA |

### Confirmed / unconfirmed

| Item | Status |
| --- | --- |
| 12-06 notice, KISA report, emergency measures | Confirmed (YTN, Yonhap) |
| First attempt on 11-29, some servers in Jeonnam-Gwangju DC | Confirmed (YTN) |
| Entry via an NVIDIA GPU driver flaw | Confirmed (YTN, citing the company) |
| Traffic between customer clouds and the attacker's server | Confirmed (YTN) |
| Blocked external IPs, removed admin privileges | Confirmed (YTN) |
| **Specific CVE identifier** | **Not disclosed** |
| **Affected customers, number of servers** | **Not disclosed** |
| **Whether customer personal data leaked** | **Under investigation** |
| Detailed timeline between attempt and actual intrusion | Not disclosed |

> As of 2026-12-07 08:00 KST. Update this table when a vendor advisory or further statement appears.

## What happened

- In its 6 December notice, NHN Cloud said it confirmed "a security breach caused by unauthorized external access and malware installation on cloud services we operate". It ran emergency security measures and reported the incident to the Korea Internet & Security Agency (KISA).
- YTN's exclusive report says the company pinned the first intrusion attempt to **29 November**, and that the entry was made through an **NVIDIA GPU driver flaw** affecting **some servers in the Jeonnam-Gwangju data center**.
- Traffic was found between some **enterprise customer clouds and the attacker's external server**. No customer personal data leak has been confirmed so far.
- The company said it **blocked the external IPs the attacker used** and **removed all admin privileges suspected of being leaked**, is investigating the scope, and apologized.
- Which driver versions are vulnerable, and which CVE, has **not been published**. "Entry via a GPU driver flaw" alone does not identify a specific CVE.

## Three checks for practitioners

1. **Confirm GPU driver and container toolkit versions.**
   Read `nvidia-smi --query-gpu=driver_version` and `nvidia-ctk --version`, then compare with the latest security-patched version for your distribution and GPU vendor. If the userspace driver and the kernel module versions differ, the module may still be the pre-upgrade build. For containers, also check the NVIDIA Container Toolkit version and `no-cgroups` in `/etc/nvidia-container-runtime/config.toml`.
2. **Look at outbound traffic since 29 November.**
   The distinctive detail in this case is traffic from customer clouds to an external server. Sweep connections leaving GPU nodes and containers from 2026-11-29 onward using VPC Flow Logs, security group logs, and DNS query logs. Prioritise outbound to unfamiliar external IPs on 443/80 and high-risk ports, new domain queries, and connections that originate inside containers.
3. **Rotate admin privileges and keys.**
   The company's removal of "admin privileges suspected of being leaked" is the part that matters: patching a driver does not end the incident. Review cloud admin roles, long-lived API keys, `authorized_keys`, CI/CD secrets, and privileged containers on GPU nodes, then revoke and reissue.

## Check script

`check_gpu_node_exposure.sh` — a **read-only** check of driver and toolkit versions, outbound connections, and recently modified scheduled jobs and keys on a GPU node. It does not install drivers, unload modules, or send any outbound request.

```bash
bash check_gpu_node_exposure.sh --self-test   # validates the parsers (11 assertions)
bash check_gpu_node_exposure.sh --since 2026-11-29
bash check_gpu_node_exposure.sh --since 2026-11-29 --strict   # exit 1 when a WARN is raised
```

What it looks at:

- **GPU stack**: `nvidia-smi` driver version, kernel module version from `/proc/driver/nvidia/version` and whether it matches userspace, `modinfo nvidia`, distribution package versions, `nvidia-ctk` version (warns below 1.16.0), `no-cgroups = true` in the container runtime config
- **Egress**: established connections to non-private, non-loopback peers with the owning process, files under `/etc/systemd/system` and cron modified since `--since`, count of GPU-related systemd journal entries
- **Privileges and keys**: members of `sudo`/`wheel`, `authorized_keys` count and SSH key files modified since `--since`, number of nvidia-image containers, privileged containers

`WARN` means "needs a look", not "this host is compromised". Use the listed items as evidence, then patch and rotate through your change process.

## References

- Reel 18 (`NHNCLOUD` comment keyword): [@devsecops.kr on Instagram](https://www.instagram.com/devsecops.kr/)
- All facts here are limited to the two reports above and the NHN Cloud notice quoted in them.
- [Edaily · NHN Cloud Gwangju Region Hacking — Investigating Damage Scope (Newspic)](http://m.newspic.kr/view.html?nid=2026120707360491488&pn=179&lcp=u2mad25b&cp=H0cKa48w&utm_medium=affiliate&utm_campaign=2026120707360491488&utm_source=np250124u2mad25b&sharedFrom=S-NO-D)
