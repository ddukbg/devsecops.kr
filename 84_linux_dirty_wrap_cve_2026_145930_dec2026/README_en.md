# Linux Dirty Wrap (CVE-2026-145930) — kTLS page-cache overwrite to local root and container escape

[한국어](README.md) | [English](README_en.md)

Detail notes for Instagram card news episode 84. Comment `DIRTYWRAP` and we will DM you this write-up and the read-only check script.

A vulnerability in the Linux kernel's **kTLS** module (kernel-side TLS offload, `net/tls/tls_sw.c`) lets an unprivileged local user **overwrite the in-memory page cache of any file they can only read**. The public exploit rewrites `/bin/su` in memory and gets root in under a second. On hosts that already load the `tls` module — Ubuntu 22.04/24.04 on AWS, SLES 16.1 — the researcher also escaped a **default Docker container to root on the host**. The file on disk never changes; a reboot or `drop_caches` restores it. Disclosed **2026-12-16** by **Juan Agustin Niccolini**.

## At a glance

| Item | Detail | Source |
| --- | --- | --- |
| Name / CVE | **Dirty Wrap** · `CVE-2026-145930` | agus.red · oss-security, 2026-12-16 |
| CVSS | **3.1 7.8** (`AV:L/AC:L/PR:L/UI:N/S:U/C:H/I:H/A:H`) · CWE-787 | cve.org · Red Hat |
| Code | `net/tls/tls_sw.c` — kTLS `sk_msg` ring buffer | fix `80a141905909` |
| Introduced / fixed | **v4.20** (2018-12-23, `d829e9c4112b`) · **v7.4-rc6** (`80a141905909`) | kernel.org CVE announcement |
| Affected kernels | **4.20 – 7.3.8, 7.4-rc5 and earlier** · RHEL 8 / AlmaLinux 8 4.18 carry the code as a backport | disclosure · vendor advisories |
| Impact | local user → **root** · Ubuntu 22.04/24.04 & SLES 16.1 (AWS) → **default Docker → host root** | researcher tests |
| Public PoC | Yes — `github.com/agusnicco/DirtyWrap` (`DirtyWrap.py`) | write-up |
| In the wild | exploit file **detected on shared hosting** (from 12-17) · **no successful run confirmed** · not in CISA KEV | CloudLinux status · heise |
| Patches | upstream 12-14 · Debian & AlmaLinux done · **Ubuntu & RHEL unpatched** (as of 2026-12-19 06:00 KST) | vendor trackers |
| Check | `check_dirty_wrap.sh` — read-only, `--self-test` **37/37**, `--json` | this repo |

## Root cause — why a read-only file changes in memory

> A library book borrowed for reading only; I slip my own note onto the page, and the next reader finds my note runs like part of the original (page-cache overwrite).

1. kTLS hands TLS encryption of a TCP socket to the kernel. Outgoing data is assembled into a TLS **record** in an `sk_msg` **ring buffer**; each slot points to a memory piece — a buffer that `send()` copies into, or a file page that `splice()` references without copying.
2. `send()` copies bytes into record-owned memory. `splice()` adds a reference to **page-cache pages of a file**; read permission is enough. That memory is not supposed to be writable.
3. The bug is in the **copy cursor (`sg.curr`)**. After `splice()`, the splice path sets the cursor to `sg.end` (first free slot). If the next `send()`'s memory starts exactly where the last slot ends, `sk_msg_clone()` takes a shortcut and **extends that slot instead of adding a new one** — so `sg.end` does not move, and the cursor is left on an **empty slot**.
4. The copy loop starts at the cursor and checks for `sg.end` only after stepping. Starting there does not stop it: it walks around the ring and **wraps into slot 0** — the spliced file's page-cache page.
5. The PoC splices **34 bytes** of `/bin/su` (slot 0), then a **16-byte** socket-pair splice (slot 1) whose memory happens to end exactly where the next buffer chunk begins, then `send()`s a 34-byte `setuid(0)` shell payload. The payload lands in the page cache of `/bin/su`. Running `su` launches the modified copy as root.

- Nothing touches disk. A reboot or `echo 3 > /proc/sys/vm/drop_caches` restores `su`; file-integrity checks will not see it.
- An earlier fix in 2023 (`CVE-2024-0646`, `c5a595000e26`, v6.7) moved the cursor to `sg.end` and closed the direct write, but left the **wrap** through `sk_msg_clone()`. The Dirty Wrap fix (`80a141905909`) makes `send()` set the cursor itself before copying.

## Trigger conditions and scope

- Any **local account** can overwrite `/bin/su`'s page cache and become root. **Deterministic in under a second on 6.5+**; older kernels (5.x, 6.1 — before `splice_to_socket()`) need to win a race within a second; lost races are harmless.
- **Every kernel 4.20 through 7.3.8 / 7.4-rc5.** EOL branches 5.15, 5.10, 5.4 and 7.2 have no upstream fix and depend on vendor backports.
- **Distro backports**: RHEL 8.10 `4.18.0-553.191.1.el8_10` and AlmaLinux 8's 4.18 carry the vulnerable kTLS code and are affected. RHEL 7.9 (3.10) and SLES 12 SP5 (4.12) predate the code and are not affected.
- **Tested on stock images** (researcher, unprivileged user): Ubuntu 24.04.5 `7.0.0-1021-aws` (deterministic), Ubuntu 22.04 AWS `6.8.0-1070-aws` (deterministic), Ubuntu 22.04 GA `5.15.0-1125-gcp` (race), Debian 13 `6.12.121+deb13-cloud-amd64` (deterministic), Debian 12 `6.1.0-57-cloud-amd64` (race), RHEL 10.3 `6.12.0-264.22.1.el10_3` (deterministic), RHEL 9.9 `5.14.0-741.29.1.el9_9` (race), RHEL 8.10 `4.18.0-553.191.1.el8_10` (race), SLES 16.1 (deterministic), Amazon Linux 2023 `6.18.65-133.195.amzn2023` (deterministic), Fedora 45 `7.3.8-300.fc45` (deterministic) — all gave root.
- **Containers**: the exploit needs only unprivileged `socket`, `pipe` and `splice` calls, all allowed by Docker's default seccomp profile. A default container cannot load `tls` itself, but where the **host loads it on its own** (Ubuntu 22.04/24.04 and SLES 16.1 on AWS load it at boot or login), a container can use the bug. The researcher escaped a **default Docker container with no mounts and no added capabilities to host root on Ubuntu 22.04 and 24.04**.
- **Does not stop it**: SELinux in enforcing mode, Ubuntu's AppArmor restriction, CloudLinux CageFS/LVE.
- **In the wild (confirmed/unconfirmed)**: CloudLinux Imunify found the public exploit file on shared-hosting customer servers inside CageFS from **2026-12-17 12:25 UTC**. **Successful runs are not confirmed**; not in CISA KEV.

## Patch status (verified 2026-12-19 06:00 KST)

| Target | Status | Fixed versions / notes |
| --- | --- | --- |
| Upstream | Fixed (12-14) | `6.1.195` · `6.6.165` · `6.12.122` · `6.18.68` · `7.3.9` · mainline `7.4-rc6` (`80a141905909`) |
| Debian | Fixed | 13 `6.12.122-1` (DSA-6716-1) · 12 `6.1.195-1` (DLA-4991-1) · sid/forky `7.3.9-1` |
| AlmaLinux | Fixed (12-17) | 8 `4.18.0-553.200.2.el8_10` · 9 `5.14.0-741.37.2.el9_9` · 10 `6.12.0-264.27.2.el10_3` (production repo) |
| Ubuntu | **Unpatched** | 20.04 · 22.04 · 24.04 · 26.04 · 26.10 `linux` all Vulnerable (26.10/26.04 work in progress) · priority High · no USN (page updated 12-18) |
| RHEL | **Unpatched** | RHEL 8 · 9 · 10 `kernel` and `kernel-rt` Affected · Important · no errata (12-18) |
| Rocky Linux / Oracle Linux | Unpatched | built from RHEL sources — waiting on RHEL |
| CloudLinux | Partial | KernelCare livepatches in **test feed** only (12-18) · CloudLinux 8 / 7 Hybrid fixed kernel in Beta |
| SUSE | Listed affected | heise 12-18 says SUSE lists kernels as affected (SUSE tracker not directly checked here — `[unverified]`) |

> Do not read `uname -r` against the upstream table alone: vendor kernels backport (RHEL 8's 4.18, Debian ABI names like `6.12.0-xx`). Compare with each vendor's advisory.

## 3-minute check and temporary mitigation

```bash
uname -r                  # kernel release
lsmod | grep -w tls       # prints if the tls module is loaded
```

`check_dirty_wrap.sh` also reads `/etc/modprobe.d` for `install tls /bin/false`, `bonding` load state / bonded interfaces, and `CONFIG_TLS=`:

```bash
bash check_dirty_wrap.sh            # human-readable (exit 0/1/2)
bash check_dirty_wrap.sh --json     # JSON
bash check_dirty_wrap.sh --self-test
```

### Before a patched kernel — temporary mitigation (hosts without bonding/kTLS, maintenance window only)

```bash
echo "install tls /bin/false" | sudo tee /etc/modprobe.d/dirtywrap.conf
sudo modprobe -r bonding tls
lsmod | grep -w tls    # must print nothing
```

- **`blacklist tls` is not enough** — `bonding` loads `tls` as a dependency, which `blacklist` does not stop.
- Restricting unprivileged user namespaces only blocks the exploit's way of loading `tls`; Ubuntu 22.04/24.04 (AWS) and SLES 16.1 load `tls` on their own.
- **⚠️ On hosts using NIC bonding (LACP), this takes the network down.** The setting also prevents `bonding` from loading; removing the whole module drops the bond and it will not come back while the setting is in place. Hosts that rely on bonding or kTLS should install the patched kernel instead. (CloudLinux also says there is no validated mitigation for bonded servers.)
- This also disables kernel TLS for programs that use it. If kTLS is built in (`CONFIG_TLS=y`), `lsmod` does not list `tls` and the module block does not apply — install the patched kernel.
- After patching: `sudo rm /etc/modprobe.d/dirtywrap.conf`
- If you suspect the exploit already ran: modified pages stay in memory until dropped. Rebooting into a patched kernel clears them; without a reboot, as root, `echo 3 | sudo tee /proc/sys/vm/drop_caches` makes the kernel read files back from disk. (A full incident review is separate.)

## Confirmed vs unconfirmed

- **Confirmed**: CVE/CVSS 7.8, introduced/fixed commits, researcher root on stock images of six distro families, default Docker → host root on Ubuntu 22.04/24.04, SELinux enforcing does not stop it, upstream fixed releases on 12-14, Debian/AlmaLinux fixed packages, Ubuntu/RHEL unpatched as of 12-19, CloudLinux Imunify finding the exploit file on shared hosting (from 12-17).
- **Unconfirmed**: a successful in-the-wild compromise (CloudLinux says runs are not confirmed), CISA KEV listing (not listed), current status on Rocky/Oracle/SUSE dedicated trackers, production availability of KernelCare livepatches.

## Sources

- Researcher write-up: `https://agus.red/DirtyWrap` · PoC `https://github.com/agusnicco/DirtyWrap`
- oss-security: `https://openwall.com/lists/oss-security/2026/12/16/3`
- kernel.org CVE announcement: `https://lore.kernel.org/linux-cve-announce/2026121619-CVE-2026-145930-41d3@gregkh/`
- cve.org: `https://www.cve.org/CVERecord?id=CVE-2026-145930`
- Fix commit: `https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=80a141905909`
- Introducing commit: `https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=d829e9c4112b`
- Debian security tracker: `https://security-tracker.debian.org/tracker/CVE-2026-145930`
- AlmaLinux blog (2026-12-17): `https://almalinux.org/blog/2026-12-17-dirtywrap-cve-2026-145930/`
- Ubuntu CVE page (updated 2026-12-18): `https://ubuntu.com/security/CVE-2026-145930`
- Red Hat CVE page: `https://access.redhat.com/security/cve/cve-2026-145930`
- CloudLinux status / advisory: `https://cloudlinux.statuspage.io/` · `https://cloudlinux.zendesk.com/hc/en-us/articles/32647222344732`
- heise online (2026-12-18): `https://www.heise.de/en/news/Dirty-Wrap-Linux-flaw-grants-root-access-11566020.html`

> Compiled on 2026-12-19 06:00 KST from public and official pages. Patch status changes daily — check the vendor advisory before acting. No NewsPick Partners article was found for this topic, so no affiliate link is included.
