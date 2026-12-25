# Docker Engine disables registry TLS verification via a mixed DNS answer — CVE-2026-92543 / GHSA-7cfq-22r6-qp73 (Docker Engine < 29.8.2)

[한국어](README.md) | [English](README_en.md)

Docker Engine classified a registry hostname as `insecure` when **any** address returned for it fell inside an insecure CIDR (`127.0.0.0/8`, `::1/128`). The transport, however, re-dialled the **hostname** rather than the address that matched. A DNS answer set that contains one loopback IP plus a non-loopback attacker IP therefore makes Docker treat the whole registry as insecure: certificate verification is disabled and HTTP fallback is enabled, while the actual connection lands on the attacker's host. The result is disclosure of the `X-Registry-Auth` registry credentials, or substitution of a trusted image tag with an attacker-controlled manifest and layers.

> In short: **Fixed in Docker Engine 29.8.2 (2026-09-30), but as of 2026-12-26 the Debian `docker.io` package (bookworm, trixie, sid) and Ubuntu `docker.io`/`docker.io-app` packages are still unpatched. No in-the-wild exploitation and no public PoC are known; the precondition is being able to alter DNS responses on the daemon's resolution path.**

## At a glance

| Item | Detail |
| --- | --- |
| CVE / GHSA | **CVE-2026-92543** (CNA Docker Inc., published 2026-10-07) · **GHSA-7cfq-22r6-qp73** (moby/moby, 2026-10-01) |
| Title | Docker Engine insecure-registry fallback via malicious DNS responses |
| Severity | **CVSS 4.0 7.6 High** (`CVSS:4.0/AV:N/AC:H/AT:P/PR:N/UI:P/VC:H/VI:H/VA:N/SC:N/SI:N/SA:N`) · **CVSS 3.1 7.4 High** (Red Hat / Amazon Linux, `AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:N`, Important) · CWE-295 / CWE-319 |
| Affected | Docker Engine `< 29.8.2` · `github.com/moby/moby/v2 < v2.0.0-beta.25` · `github.com/docker/docker <= 28.5.2` (no fix in that module line) |
| Fixed | **Docker Engine 29.8.2** (2026-09-30) · `v2.0.0-beta.25` · fixes `db9f143` (master) / `fa42933` (cherry-pick) |
| Root cause | `isCIDRMatch()` any-match check plus the transport re-resolving the hostname |
| Impact | Disclosure of `X-Registry-Auth` credentials · substitution of a trusted image tag (manifest and layers in the local image store) |
| Distros | Debian `docker.io` **unfixed** (bookworm/trixie/sid vulnerable) · Ubuntu `docker.io`/`docker.io-app` **Needs evaluation** · Alpine `29.8.2-r0` fixed · Amazon Linux `ALAS2023-2026-3266` fixed |
| Exploitation | Not in CISA KEV (checked 2026-12-25) · no public PoC identified · EPSS 0.087% (0th percentile) |
| Reporter | Adam Korczynski (ADA Logics) |
| Check script | Read-only `check_docker_tls_exposure.sh` (`--self-test` **58/58**, `--json`, `--quiet`, exit codes 0/1/2, no network calls) |
| DM keyword | `DOCKERTLS` |

## 1. What happens

From GHSA-7cfq-22r6-qp73:

- `loadInsecureRegistries()` injects `127.0.0.0/8` and `::1/128` as insecure CIDRs by default, even with no `insecure-registries` configured (`daemon/pkg/registry/config.go` L142–146 in v2.0.0-beta.24).
- `isCIDRMatch()` resolves all addresses of the hostname and returned `true` if **a single** address was in an insecure CIDR (L256–258).
- The transport re-dials the **hostname**, not the CIDR-matching address.
- A DNS answer set of one loopback IP plus a non-loopback attacker IP disables certificate verification and enables HTTP fallback for the registry connection; the connection then goes to the attacker's host.

**Analogy**: a building listed both its own address and a thief's address, and the guard turned off ID checks because its own address was on the list.

### Fix (`db9f143`, 2026-09-07, shipped in 29.8.2)

> `daemon/pkg/registry: require all resolved addresses to be insecure` — only consider a registry insecure through CIDR matching when **all** resolved IP addresses match a configured insecure subnet.

### Behavior change in 29.10.0

Docker Engine **29.10.0** (2026-11-16, moby/moby#53868) no longer treats loopback addresses as insecure by default when `insecure-registries` is explicitly configured. Setting `"insecure-registries": []` disables the default insecure registries. If the key is omitted, loopback stays insecure by default.

## 2. Impact

- Registry credentials sent via `X-Registry-Auth` on `docker pull`/`push` can reach an attacker-controlled host with an invalid certificate.
- A trusted image tag can be replaced with attacker-controlled manifest and layers in the local image store.
- A trusted CA certificate does **not** mitigate the issue when the hostname can also resolve to loopback.
- Removing `insecure-registries` entries is **not** sufficient: `127.0.0.0/8` and `::1/128` are added by default.
- Workarounds: pin registry hostnames to trusted non-loopback addresses via trusted DNS or `/etc/hosts`; restrict Docker daemon egress to trusted registries; reference images by digest (defense in depth against substitution only — it does not prevent credential disclosure).

## 3. Preconditions and exceptions

- The attacker must be able to alter DNS responses for the registry hostname on the daemon's resolution path (DNS spoofing, cache poisoning, hijacking, malicious resolver). This is reflected in CVSS `AC:H` and `AT:P`.
- Affected: Docker Engine `< 29.8.2` (including Docker CE 28.x).
- Podman / CRI-O hosts are not Docker Engine (Red Hat statement), though platform utilities embedding Moby client logic may be exposed.
- Not affected: embedded users of `github.com/moby/moby/v2` at `v2.0.0-beta.25` or later; hosts already on 29.8.2+.

## 4. Patch status (checked 2026-12-26)

| Target | Status | Fixed version / note |
| --- | --- | --- |
| Docker Engine (Docker CE) | Fixed | **29.8.2** (2026-09-30)+; latest 29.10.2 (2026-12-10) |
| `github.com/moby/moby/v2` (Go) | Fixed | `v2.0.0-beta.25`+ |
| `github.com/docker/docker` (Go) | No fix | affected `<= 28.5.2`; no patch in this module line (moved to `moby/moby/v2`) |
| **Debian `docker.io`** | **Unfixed** | bookworm `20.10.24+dfsg1-1+deb12u1` vulnerable · trixie `26.1.5+dfsg1-9+deb13u1` vulnerable (`<no-dsa> Minor issue`) · forky/sid `28.5.2+dfsg4-5` vulnerable · unstable **unfixed** · Debian bug `#1156387` (2026-12-04) |
| **Ubuntu `docker.io` / `docker.io-app`** | **Unfixed** | `Needs evaluation` for 16.04–26.10 (last updated 2026-10-17) |
| Alpine `docker` | Fixed | `29.8.2-r0` (edge-community, 3.24-community) |
| Amazon Linux 2023 `docker` | Fixed (backport) | `ALAS2023-2026-3266` · `docker 25.0.18-1.amzn2023.0.1` (2026-10-26) |
| Amazon Linux 2 / 2027 Preview | Fixed (backport) | `ALAS2DOCKER-2026-152`, `ALAS2ECS-2026-148`, `ALAS2NITRO-ENCLAVES-2026-124`, `ALAS2027-2026-237`/`-305` · `nerdctl` Not Affected |
| Red Hat | Important (CVSS 3.1 7.4) | core runtimes are Podman/CRI-O; some utilities embedding Moby client logic exposed |

## 5. What to do

```bash
# 1) Engine version
docker version --format 'client={{.Client.Version}} server={{.Server.Version}}'
dpkg-query -W -f='${Package} ${Version}\n' docker.io docker.io-app docker-ce docker-ce-cli 2>/dev/null
apk info -v docker 2>/dev/null
rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' 2>/dev/null | grep -iE '^docker|^moby'

# 2) Daemon config and DNS path
cat /etc/docker/daemon.json 2>/dev/null
grep -R -- '--insecure-registry' /etc/systemd/system/docker*.service /etc/systemd/system/docker.service.d/ /etc/default/docker /etc/sysconfig/docker 2>/dev/null
cat /etc/hosts; cat /etc/resolv.conf
```

1. Upgrade Docker Engine to **29.8.2+** (latest 29.10.2). If you use Debian/Ubuntu `docker.io`, there is no distro patch yet — switch to `docker-ce` from Docker's repository or apply the workaround first.
2. Interim: pin registry hostnames via trusted DNS or `/etc/hosts`, and restrict daemon egress to trusted registries.
3. Pin images by digest and rotate registry credentials that may have been exposed.
4. On 29.10+, set `"insecure-registries": []` to disable the default loopback insecure registries (list only the local registry addresses you actually need).

## 6. Check script — `check_docker_tls_exposure.sh`

Read-only, no network, never executes `docker`. It reads package databases (dpkg / apk / rpm package list), `/etc/docker/daemon.json`, systemd units, `/etc/hosts` and `/etc/resolv.conf`.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/108_docker_engine_tls_bypass_dec2026/check_docker_tls_exposure.sh
bash check_docker_tls_exposure.sh --self-test          # 58/58
bash check_docker_tls_exposure.sh --json
bash check_docker_tls_exposure.sh --engine-version 29.8.1
bash check_docker_tls_exposure.sh --root /mnt/host --quiet
```

Exit codes: `0` no HIGH/WARN finding · `1` HIGH/WARN finding · `2` bad option / missing root.

| ID | Severity | Meaning |
| --- | --- | --- |
| `PKG-DOCKER-VULN` | HIGH | Docker Engine `< 29.8.2` installed (or via `--engine-version`) |
| `PKG-DISTRO-UNPATCHED` | HIGH | Debian/Ubuntu `docker.io` or `docker.io-app` — distro package unpatched |
| `PKG-DOCKER-FIXED` | INFO | 29.8.2 or later |
| `PKG-AMZN-BACKPORT` | INFO | Amazon Linux 2023 `25.0.18-1.amzn2023.0.1+` backport |
| `PKG-NOT-FOUND` | INFO | no Docker Engine package found — pass `--engine-version` |
| `CFG-INSECURE-REGISTRIES` | WARN | `daemon.json` `insecure-registries` is not empty |
| `CFG-INSECURE-FLAG` | WARN | `--insecure-registry` on the daemon command line |
| `CFG-LOOPBACK-DEFAULT` | INFO | 29.10.0+ without the `insecure-registries` key (loopback still default insecure) |
| `DNS-HOSTS-LOOPBACK` | WARN | non-localhost hostname mapped to 127.x / ::1 in `/etc/hosts` |
| `DNS-RESOLV-LOOPBACK` | INFO | `/etc/resolv.conf` points at a loopback resolver |

> Offline RPM hosts: `rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' | grep -iE 'docker|moby' > <root>/var/lib/rpm/packages.list`

## 7. Confirmed vs. unconfirmed

**Confirmed**
- GHSA-7cfq-22r6-qp73 (moby/moby, 2026-10-01) · CVE-2026-92543 (CNA Docker Inc., 2026-10-07) · NVD (CVSS 4.0 7.6 High, published 2026-10-07) · GitHub Advisory Database reviewed 2026-12-21 · EUVD 2026-12-21
- CVSS 4.0 7.6 High; Red Hat / Amazon Linux CVSS 3.1 7.4 High
- Affected `< 29.8.2`; fixed `29.8.2` (released 2026-09-30), `moby/moby/v2` `v2.0.0-beta.25`; commits `db9f143` / `fa42933`
- Debian `docker.io` unfixed (bug `#1156387`, 2026-12-04) · Ubuntu `Needs evaluation` (2026-10-17) · Alpine `29.8.2-r0` · ALAS2023-2026-3266
- Loopback default change in 29.10.0 (2026-11-16, moby/moby#53868)

**Unconfirmed**
- In-the-wild exploitation (not in CISA KEV as of 2026-12-25)
- Public PoC / exploit code
- Actual victim reports, domestic (Korean) exposure scale
- Minor CVSS vector differences between sources (GitHub Advisory DB lists `AC:L`, Docker CNA and NVD list `AC:H`; all score 7.6)

## 8. References

- moby/moby GHSA-7cfq-22r6-qp73 — https://github.com/moby/moby/security/advisories/GHSA-7cfq-22r6-qp73
- CVE.org — https://www.cve.org/CVERecord?id=CVE-2026-92543
- NVD — https://nvd.nist.gov/vuln/detail/CVE-2026-92543
- GitHub Advisory Database — https://github.com/advisories/GHSA-7cfq-22r6-qp73
- Fix commit `db9f143` — https://github.com/moby/moby/commit/db9f143dae0692f11ee7a2d32cdc9066049a673b
- Docker Engine 29.8.2 — https://github.com/moby/moby/releases/tag/docker-v29.8.2 · https://docs.docker.com/engine/release-notes/29/
- Debian tracker — https://security-tracker.debian.org/tracker/CVE-2026-92543 · bug #1156387 — https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1156387
- Ubuntu — https://ubuntu.com/security/CVE-2026-92543
- Alpine — https://security.alpinelinux.org/vuln/CVE-2026-92543
- Amazon Linux — https://explore.alas.aws.amazon.com/CVE-2026-92543.html · ALAS2023-2026-3266
- Red Hat — https://access.redhat.com/security/cve/cve-2026-92543
- Upwind analysis — https://www.upwind.io/blog/threat-post/cve-2026-92543-docker-engine-insecure-registry-any-match-dns-check-enables-tls-bypass-and-http-fallback

## 9. Notes

The check script reads local files only and changes nothing. Distro patch status is as of 2026-12-26 and may change; re-check the distribution trackers. This is a practitioner summary, not a security advisory; apply changes according to your change-management process.
