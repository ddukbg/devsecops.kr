# Linux anacron upstream backdoor — a 4KB key hidden in a year-old commit, root via a /tmp file (CVE-2026-159651, as of 2026-12-25)

[한국어](README.md) | [English](README_en.md)

A backdoor shipped in the Debian source package of **anacron**, the Linux scheduler that runs missed daily/weekly/monthly jobs, was disclosed on 2026-12-24. Google Security's Charlie Schaezlein posted it to the `oss-security` mailing list (2026-12-24 07:59 UTC) and it is tracked as **CVE-2026-159651** (CNA MITRE, CVSS 3.1 **7.0 High**, CWE-506 Embedded Malicious Code). anacron **2.3-46 through 2.3-53**, including **2.3-50ubuntu1** in Ubuntu 26.10, carries the backdoor: if a `/tmp/anacron-XXXXXXX` file is **exactly 4KB** and matches a SHA-256 hash hidden in the source, anacron runs its contents **as root**. Ubuntu 26.10 desktop installs the affected package by default.

> One line: **anacron 2.3-46 .. 2.3-53 (incl. 2.3-50ubuntu1) contains the backdoor. Debian reverted the commit in 2.3-53.1 (2026-12-24) and Ubuntu 26.10 is preparing 2.3-50ubuntu1.1. Debian 12/13 and Ubuntu 26.04 LTS and older predate the backdoor. No known exploitation and no CISA KEV listing as of 2026-12-25.**

## At a glance

| Item | Detail |
| --- | --- |
| CVE / GHSA | **CVE-2026-159651** ([CVE.org](https://www.cve.org/CVERecord?id=CVE-2026-159651) · [NVD](https://nvd.nist.gov/vuln/detail/CVE-2026-159651)) · [GHSA-C8JF-MR46-QV4X](https://github.com/advisories/GHSA-C8JF-MR46-QV4X) (GitHub Advisory Database, High 7.0, Unreviewed, no package) |
| Severity | CVSS 3.1 **7.0 High** — `CVSS:3.1/AV:L/AC:H/PR:L/UI:N/S:U/C:H/I:H/A:H` · CWE-506 |
| Affected | anacron **2.3-46 .. 2.3-53** (incl. Ubuntu **2.3-50ubuntu1**) — Debian testing, Ubuntu 26.10 desktop, Kali rolling, Raspbian testing |
| Fixed | **2.3-53.1** (Debian, 2026-12-24 revert) · **2.3-53.1ubuntu1** (Ubuntu 27.04 proposed) · **2.3-50ubuntu1.1** (Ubuntu 26.10, in progress) |
| Not affected | Debian 12 (2.3-36) · Debian 13 (2.3-43) · Ubuntu 26.04 LTS (2.3-45ubuntu1) · 24.04 (2.3-39ubuntu2) · 22.04 (2.3-31ubuntu2) |
| Trigger | Local ability to create a `/tmp` file plus the one 4KB payload matching SHA-256 `d7f2db3b224f3a5fe4365534d3c64bbf893f5329beabd698d3c65fb93964d01d` (contents unpublished → realistically only the author) |
| Disclosure | `oss-security` 2026-12-24 07:59 UTC · reported to Debian security on 2026-12-23 |
| Check script | Read-only `check_anacron_backdoor.sh` (`--self-test` **47/47**, `--json`, `--quiet`, `--root`, `--dpkg-version`, exit 0/1/2, no network calls) |
| DM keyword | `ANACRON` |

## 1. What happened

- **Commit**: `add support for checking scripts` — Debian salsa [`2ae4c0027845700e4ac8a9031c1804a0b318c8eb`](https://salsa.debian.org/debian/anacron/-/commit/2ae4c0027845700e4ac8a9031c1804a0b318c8eb). Authored 2025-12-15 by Henri P, committed 2025-12-16 by Lance Lin. It closed Debian bug [#1120956](https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1120956) ("anacron: Add support for checking scripts", filed 2025-11-18) and touched 11 files (+1,668 lines).
- **Release**: anacron **2.3-46** (2025-12-18 22:17 +0700). 2.3-46 through 2.3-53 reached Debian unstable, Ubuntu 26.10 (2.3-50ubuntu1), Kali rolling and Raspbian testing.
- **Disclosure**: 2026-12-24 07:59 UTC on `oss-security` ([2026/12/24/12](https://www.openwall.com/lists/oss-security/2026/12/24/12)), after notifying `security@debian.org` on 12-23. Debian uploaded 2.3-53.1 at 06:18 UTC; Shmulik Cohen (Apiiro) added trigger-file and default-install details at 22:38 UTC ([2026/12/24/24](https://www.openwall.com/lists/oss-security/2026/12/24/24)).
- **CVE**: CNA MITRE, CVE-2026-159651. NVD published 2026-12-25 (Status Received), CVSS 3.1 7.0 High, CWE-506.

## 2. How the backdoor works (per oss-security)

1. **Hash hidden in an error message** — the `err_msgs[]` array in `readtab.c` carries a 76-character base64 string `AAAAAAABKCDX8ts7Ik86X-Q2VTTTxku_iT9TKb6r1pjTxl-5OWTQHS91c3Ivc2Jpbi9hbmFjcm9u`, which decodes to an 8-byte prefix + the **32-byte SHA-256** (`d7f2db3b…964d01d`) + `/usr/sbin/anacron`.
2. **Predictable name** — at start anacron builds `/tmp/anacron-XXXXXXX` (7 alphanumerics) from the start time in seconds, so the name can be precomputed.
3. **4096-byte check** — if a file with that name exists and is exactly 4,096 bytes, `read_tab()` decodes the hidden hash and stores a hidden job (`sen_job_rec` → `first_job_rec`). `main.c`'s `fake_jobs()`/`explain_intentions()` loops were changed to `while (job_array[j] != &sen_job_rec)` so the job is never logged.
4. **Hash match → root** — `launch_job()` → `setup_mail()` → `message_id_header()` hashes the file. On a match the file's contents become the "mailer command" and `run_job` forks and **`execl`s it as root**. Another process must hold (and release) an fcntl lock on the file at the right moment.
5. **One payload only** — only the file matching SHA-256 `d7f2db3b…964d01d` runs; its contents are **not public** (presumably a stager).
6. **Verification** — Google swapped the hidden hash for its own string and confirmed `id > /tmp/backdoor` ran as `uid=0(root)`.
7. **Trace after execution** — Shmulik Cohen: after a match anacron appends mail headers, a **`Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=`** line (base64url of the hash) and the payload text, growing the file to about **4,300 bytes**. Detection:

```bash
sudo grep -laF 'Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=' /tmp/anacron-*
```

A match means the payload ran as root (isolate and rebuild). No match does not rule out use — the attacker owns the file and can delete it.

## 3. Which distributions are affected (checked 2026-12-25 14:00 KST)

| Distribution | anacron | Status |
| --- | --- | --- |
| **Debian unstable (sid)** | 2.3-53.1 | Fixed — uploaded 2026-12-24 06:18 UTC (commit reverted) |
| **Debian testing (forky)** | 2.3-53.1 | Fixed — migrated 2026-12-25 04:39 UTC |
| **Ubuntu 26.10 (Stonking)** | 2.3-50ubuntu1 | **Affected** — installed by default on desktop; 2.3-50ubuntu1.1 **In Progress** |
| **Ubuntu 27.04 (Tenacious, dev)** | 2.3-50ubuntu1 | **Affected** — 2.3-53.1ubuntu1 published to proposed (Fix Committed), 12-25 00:17 UTC |
| **Kali rolling** | 2.3-53 | **Affected** — 2.3-53.1 files in Kali pool (tracker shows 2.3-53) |
| **Raspbian testing** | 2.3-53 (armhf) | **Affected** — no fixed package yet |
| Debian 12 / 13 | 2.3-36 / 2.3-43 | Not affected |
| Ubuntu 26.04 LTS / 24.04 LTS / 22.04 LTS | 2.3-45ubuntu1 / 2.3-39ubuntu2 / 2.3-31ubuntu2 | Not affected |
| Fedora · RHEL · Arch | — | **Not confirmed** (not named in the advisory) |

- Ubuntu 26.10 desktop pulls anacron in through `ubuntu-desktop-minimal` (26.10 desktop manifest and 27.04 daily desktop manifest list 2.3-50ubuntu1). The 26.10 live server manifest does not list anacron.
- Ubuntu Launchpad [#2194102](https://bugs.launchpad.net/ubuntu/+source/anacron/+bug/2194102) "backdoor shipped in stonking and tenacious" (Dimitri John Ledkov): Resolute (26.04 LTS) **Invalid**, Stonking (26.10) **In Progress**, Tenacious (27.04) **Fix Committed**, with a patch `anacron_2.3-50ubuntu1.1.debdiff` to be copied to the security pocket after testing (waiting on a riscv64 build).
- Ledkov on `oss-security` ([2026/12/25/1](https://www.openwall.com/lists/oss-security/2026/12/25/1), 01:01 UTC): Resolute 26.04 LTS and older are not affected; development upload done; 26.10 backport being prepared.
- **Debian**: 2.3-53.1 is a Security Team NMU by Sébastien Delafond (`urgency=high`, 2026-12-24 07:18:56 +0100 = 06:18 UTC) that reverts the commit (`1a02eb9a1b1adfa23c789dfcfadab5324d498ad7`), confirmed by Salvatore Bonaccorso.

## 4. What to do now

| Step | Action | How |
| --- | --- | --- |
| 1 | **Check version** | `dpkg-query -W -f='${Version}\n' anacron` — 2.3-46..2.3-53 / 2.3-50ubuntu1 affected; 2.3-45 or older not affected; 2.3-53.1 / 2.3-53.1ubuntu1 / 2.3-50ubuntu1.1 fixed |
| 2 | **Check the binary marker** (a backport can reuse a version number) | `strings /usr/sbin/anacron \| grep -c AAAAAAAABKCDX8` — 1 means the backdoor code is present |
| 3 | **Upgrade** | `sudo apt update && sudo apt install --only-upgrade anacron` — Debian 2.3-53.1 · Ubuntu 27.04 2.3-53.1ubuntu1 · Ubuntu 26.10 check `apt policy anacron` for 2.3-50ubuntu1.1 |
| 4 | **No fixed build yet? Stop it** | `sudo systemctl disable --now anacron.timer` — remember `/etc/cron.d/anacron` can call it. On desktop, `ubuntu-desktop-minimal` depends on anacron: read what `apt` will remove first |
| 5 | **Look for execution traces** | `sudo grep -laF 'Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=' /tmp/anacron-*` · `ls -l /tmp/anacron-*` (4,096 B = candidate, ~4,300 B = ran) — a match means isolate and rebuild |
| 6 | **After patching** | A patch does not undo what a payload already ran. For a suspected host, mount its disk and scan with `--root` |

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/105_anacron_upstream_backdoor_dec2026/check_anacron_backdoor.sh
bash check_anacron_backdoor.sh --self-test        # 47 checks
bash check_anacron_backdoor.sh
bash check_anacron_backdoor.sh --json
sudo mount /dev/sdX1 /mnt/disk && bash check_anacron_backdoor.sh --root /mnt/disk
bash check_anacron_backdoor.sh --dpkg-version 2.3-50ubuntu1 --bin ./anacron --tmp ./tmp
```

## 5. Check script — `check_anacron_backdoor.sh`

Read-only. Reads the local dpkg data (`dpkg-query`, or `var/lib/dpkg/status` under `--root`), the anacron binary, `/tmp/anacron-*` files and `dpkg.log`. It changes nothing, never runs anacron and makes no network calls.

- **Version classification**: 2.3-46..2.3-52, 2.3-53, 2.3-50ubuntu1 → `vuln`; 2.3-53.1 / 2.3-53.1ubuntu1 / 2.3-50ubuntu1.1 → `fixed`; 2.3-45 or older → `not-affected`; otherwise `unknown`.
- **Binary marker**: `AAAAAAABKCDX8` in the binary → `ANACRON-BACKDOOR-CODE` (HIGH).
- **Trigger files**: `Message-ID:1_LbOy…` marker in `/tmp/anacron-*` → `ANACRON-TRIGGER-RAN` (HIGH); exactly 4,096 bytes → `ANACRON-TRIGGER-FILE` (WARN); other leftovers → INFO.
- **History**: affected install/upgrade lines in `dpkg.log` → `ANACRON-HISTORY-AFFECTED` (INFO).
- **Exit codes**: `0` nothing to do (fixed / not affected / not installed) · `1` action needed (HIGH/WARN) · `2` cannot determine (unknown version string, unreadable binary).
- **Options**: `--root DIR` · `--bin PATH` · `--tmp DIR` · `--dpkg-log FILE` · `--dpkg-version VER` · `--json` · `--quiet` · `--self-test` (47 checks).

## 6. Confirmed / unconfirmed

**Confirmed (primary sources opened and captured 2026-12-25 14:10–14:16 KST)**
- `oss-security` 2026/12/24/12 (Google Security, Charlie Schaezlein): commit `2ae4c002`, `err_msgs[]` hash, 4KB `/tmp/anacron-XXXXXXX`, `sen_job_rec` log hiding, `execl` as root, payload SHA-256 `d7f2db3b…964d01d`, lab reproduction.
- `oss-security` 2026/12/24/24 (Shmulik Cohen, Apiiro): ~4,300-byte file after execution with the `Message-ID` marker, grep command, default install on Ubuntu 26.10/27.04 desktop, Raspbian testing 2.3-53 armhf.
- Debian changelog 2.3-53.1 (revert, 2026-12-24 06:18 UTC) · Salvatore Bonaccorso's revert confirmation · testing watch 2026-12-25 04:39 UTC.
- Launchpad #2194102 statuses, `anacron_2.3-50ubuntu1.1.debdiff`, 27.04 proposed 2.3-53.1ubuntu1 (00:17 UTC), Ledkov's 01:01 UTC reply.
- CVE.org / NVD (CNA MITRE): CVSS 3.1 7.0 High, CWE-506, `2.3-46 < 2.3-53.1`, fixed 2.3-53.1 · GHSA-C8JF-MR46-QV4X (High 7.0, Unreviewed).
- Not affected: Debian 12 (2.3-36), 13 (2.3-43), Ubuntu 26.04 LTS (2.3-45ubuntu1), 24.04 (2.3-39ubuntu2), 22.04 (2.3-31ubuntu2).

**Unconfirmed / not verified here**
- Who planted the backdoor and why (the commit author account "Henri P" is a name only).
- The actual payload contents (only the SHA-256 is public) and whether it was ever executed.
- **No known exploitation and no CISA KEV listing** (the 2026-12-23 catalog predates the CVE) · no USN, DSA or Kali advisory found.
- Number of exposed hosts in Korea · when Ubuntu 26.10 will actually ship the fixed package · Raspbian fix.
- Fedora, RHEL, Arch and other distributions (not named in the advisory).

**Sources**
- CVE.org — https://www.cve.org/CVERecord?id=CVE-2026-159651 · NVD — https://nvd.nist.gov/vuln/detail/CVE-2026-159651
- GitHub Advisory Database — https://github.com/advisories/GHSA-C8JF-MR46-QV4X
- oss-security — https://www.openwall.com/lists/oss-security/2026/12/24/12 · https://www.openwall.com/lists/oss-security/2026/12/24/24 · https://www.openwall.com/lists/oss-security/2026/12/25/1
- Debian commits — https://salsa.debian.org/debian/anacron/-/commit/2ae4c0027845700e4ac8a9031c1804a0b318c8eb · https://salsa.debian.org/debian/anacron/-/commit/1a02eb9a1b1adfa23c789dfcfadab5324d498ad7
- Debian changelog 2.3-53.1 — https://tracker.debian.org/media/packages/a/anacron/changelog-2.3-53.1 · https://tracker.debian.org/news/1842923/anacron-23-531-migrated-to-testing/
- Debian bug #1120956 — https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1120956
- Ubuntu Launchpad #2194102 — https://bugs.launchpad.net/ubuntu/+source/anacron/+bug/2194102

> **Newspic Partners**: no affiliate link was included (partner search returned `NO_LOGIN`).
