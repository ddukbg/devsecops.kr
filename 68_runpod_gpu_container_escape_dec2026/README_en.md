# Runpod GPU container escape — from a rented pod to the host VM and 164 TB of tenant volumes

[한국어](README.md) | [English](README_en.md)

> Published by Lava Security on 2026-12-10 · Runpod security notice 2026-12-13 · compiled 2026-12-14

## Summary

On Runpod, a rented H100 GPU pod could reach the **host VM's OpenStack metadata service (IMDS)** without authentication. The `cloud-init` document it returned contained a **plaintext password for the `ubuntu` account, passwordless `sudo`, and password-based SSH login**. With that combination the researchers obtained **root on the host VM**. From the host, the shared **MooseFS** storage was reachable: **164 TB in use of 378 TB, across 826 tenant volume directories**.

This is not a software CVE. It is a **deployment configuration and storage-authorization flaw**. No CVE was assigned and it is not in CISA KEV.

## What happened

### 1. The stack — a container inside a VM

A Runpod Pod is a **Docker container inside a QEMU/KVM virtual machine**, provisioned by OpenStack Nova. Two boundaries separate you from the next tenant (container, VM), and a shared storage layer sits behind both. The boundary that gave way was the second one.

### 2. The escape — an unauthenticated metadata service

| Step | Detail |
| --- | --- |
| Pod access | `ssh root@<pod> -p 17132` (public IP and port issued by Runpod) |
| Metadata fetch | From inside the pod, `http://169.254.169.254/latest/user-data` returned **200 without authentication** |
| What it held | **Plaintext password** for `ubuntu`, `sudo: ALL=(ALL) NOPASSWD:ALL`, `ssh_pwauth: true` |
| Host takeover | The host VM's SSH was **reachable from the public internet**; those credentials gave root |

### 3. Blast radius — storage authorized per machine, not per tenant

Inside the pod only the tenant's own network volume was visible. As root on the VM, the **root of the shared MooseFS filesystem** was visible, with permissions attached to the machine rather than the tenant:

- **164 TB** in use (of 378 TB), **826 tenant volume directories** listed
- The researchers **listed directory entries and filenames only** (such as `.env`) in a small sample and **did not open the contents**
- From the host, **neighbouring GPU nodes and the data centre management network** were reachable
- Host operational credentials: **Nebula VPN private keys and signed certificates**, **AWS long-lived IAM keys and temporary session credentials**, a **Datadog API key** (root crontab), **VictoriaMetrics remote-write credentials**. Runpod said the AWS, Datadog and VictoriaMetrics keys had limited, mostly write-only permissions
- Provisioning packages that looked like `aws-ssm-agent` and `moosefs-client` sat **writable by that host**. Whether provisioning actually uses them, and whether integrity is verified, is **unconfirmed**
- The host Docker held **86 cached images (~451 GB, oldest 2023-11-08)** and **1,792 `overlay2` layer directories (~1.4 TB)**, exposing usernames, project names and a private registry hostname of earlier tenants

### 4. Response — one hour, and what remains

| Date | Detail |
| --- | --- |
| 2026-09-19 | Lava reports; Runpod blocks the initial path **within an hour** (metadata access, affected host account locked, external SSH blocked) |
| 2026-09-19 | Runpod confirms the findings and starts further containment |
| 2026-09-28 | Runpod confirms remediation and additional security controls |
| 2026-12-10 | Lava publishes the research |
| 2026-12-13 | Runpod notice (CTO Brennen Smith): **EUR-IS-3** only, **0.4% of the fleet** (Lava wrote "less than 1%"), **no use of the path by anyone other than the researchers** in 90 days of host sensor logs, full write-up promised **12-23** |

The path is closed. The **machine-level storage authorization** and the **neocloud supply chain** (the brand you contract with may rent capacity from someone else) remain.

## Confirmed / unconfirmed

| | Detail |
| --- | --- |
| Confirmed | Unauthenticated IMDS access, plaintext credentials in `cloud-init`, host VM root, access to the MooseFS root, 826 volume directories listed, `.env` filenames seen, operational credentials present, 86 residual images and 1,792 overlay2 layers |
| Unconfirmed | Other tenants' **file contents**, the **actual volume of data read**, use by anyone other than the researchers (Runpod says none in 90 days of logs), whether provisioning packages were used or integrity-checked, and how the other 99.6% of the fleet differs by infrastructure provider |

## Practical checklist

Before putting customer data on rented GPUs (or any multi-tenant platform with shared storage):

1. **Confirm the metadata service is blocked from the pod.** If `169.254.169.254` answers, this path is open. Require IMDSv2 (token) or drop link-local 169.254.169.254 from the pod network.
2. **Keep `.env` and long-lived keys off shared volumes.** Use a secret manager and short-lived, task-scoped tokens. What the researchers saw in another tenant's directory was a `.env` filename.
3. **Encrypt before the write.** Platform-managed keys do not protect you from a rooted host, which can ask the platform for the key. Use client-side encryption with keys you hold; if your workload cannot, treat the platform as public.
4. **Manage volume lifetime.** Persistent volumes outlive pods. Delete volumes you no longer need and confirm the deletion.
5. **Ask before you sign.** Does the metadata service require a token from inside a tenant container? Is storage authorized per tenant or per host? Which underlying providers do you run on, and does the tenancy model differ between them? Can tenants use per-tenant keys?

## Check script

Read-only. It only gets, lists and stats; it changes nothing.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/68_runpod_gpu_container_escape_dec2026/check_gpu_pod_isolation.sh
bash check_gpu_pod_isolation.sh --self-test   # 11 judgement cases
bash check_gpu_pod_isolation.sh --dir /workspace
```

- IMDS reachability (OPEN/TOKEN/CLOSED from HTTP status and body length, plus `user-data`)
- Filenames of `.env`, key files, `*.tfstate`, `*.tfvars` in the working directory and volumes (contents never printed)
- Filenames containing AWS, GitHub, OpenAI or HuggingFace long-lived key patterns
- `fuse`/`nfs`/`cifs`/`9p`/`virtiofs` mounts and whether they are writable, plus LUKS presence
- Exit codes: `0` nothing to do / `1` action needed / `2` undetermined

## References

- Lava Security, *Cross-Tenant Escape in Neoclouds: From One GPU to 164 TB of Data in Runpod* (2026-12-10) — https://lava.security/blog/runpod-security-vulnerability
- Runpod, *Security notice: configuration issue at EUR-IS-3* (2026-12-13) — https://www.runpod.io/blog/security-notice-eur-is-3
- Secure in Seconds, *Runpod's GPU container escape: the tenant-isolation checklist for rented GPU cloud* (2026-12-14) — https://www.secureinseconds.com/blog/2026-12-14-runpod-gpu-tenant-isolation-checklist

Compiled by [@devsecops.kr](https://www.instagram.com/devsecops.kr/) · comment keyword `RUNPOD`
