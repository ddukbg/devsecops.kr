# Oracle24Shell (CVE-2026-127507) — pre-authentication RCE in Oracle Database XML DB (2026-12-16)

[한국어](README.md) | [English](README_en.md)

A **default-configuration** pre-authentication remote code execution flaw in Oracle Database, **CVE-2026-127507**, is now public. It is named **Oracle24Shell**. The flaw entered Oracle Database **9.2.0.1** in 2002 and was still present through **23.26.3.0.0** in 2026 — about 24 years. The **Xint** research team at the Korean security company **Theori** (Taisic Yun, 윤태식) found it and reported it through the **Zero Day Initiative** (`ZDI-26-1268`, `ZDI-CAN-36322`). Oracle fixed it in the **December 2026 Critical Security Patch Update (CSPU)** released **2026-12-15 (UTC)**.

This is the detailed companion for card news episode 78 on Instagram. Leave `ORACLE24` in the comments and this document plus the check script arrive by DM.

## At a glance

| Item | Detail |
| --- | --- |
| Vulnerability | **CVE-2026-127507** · alias **Oracle24Shell** · CWE-191 (integer underflow → OOB write) |
| Score | **CVSS 3.1 9.8 Critical** — `AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` (same on Oracle, cve.org and ZDI) |
| Cause | Oracle XML DB (XDB) parses the HTTP `Authorization` header in `qmhParseAuth` **before** verifying credentials |
| Reach | Default **TCP/1521** Oracle Net listener with `(PRESENTATION=HTTP)(SERVICE_NAME=<DBNAME>XDB)` — Oracle Database Free default `FREEXDB` |
| Required | Network reach + **the database name**. No database account, password, valid signature or separate web port |
| Affected | `19.3–19.32` (19c) · `21.3–21.24` (21c) · `23.4.0–23.26.3` (23ai / Free included) |
| Fixed | **`19.33+`**, **`23.26.4+`**, 21c through the **December 2026 CSPU** (My Oracle Support Doc ID `CPU465`) |
| Discovery | Xint (Theori) · Taisic Yun · ZDI `ZDI-26-1268` · reported to vendor 2026-10-28, published 2026-12-15 |
| Exploitation | As of 2026-12-16: **no known in-the-wild exploitation** · not in CISA KEV · no exploit code released (write-up and demo only) |
| Check | `check_oracle24shell.sh` (read-only, `--self-test` 18/18) |

## Root cause — the header is read before authentication

External connections to Oracle Database arrive at the Oracle Net listener. The database also ships **Oracle XML DB (XDB)**, which serves HTTP and WebDAV through its own worker. That worker parses the HTTP `Authorization` header with `qmhParseAuth` **before the caller's credentials are verified**. The vulnerable code sits in that early parsing step.

The connect information on 23.26.3.0.0 is shown in the Xint write-up:

```text
Connect info: (PRESENTATION=HTTP)(SERVICE_NAME=FREEXDB)

TCP/1521
  -> Oracle Net listener
  -> XDB shared-server worker
  -> HTTP Authorization header
  -> qmhParseAuth
```

- No separate HTTP port is required. Current releases reach XDB over the **default TCP/1521 listener** by specifying `PRESENTATION=HTTP`.
- The XDB service name follows `<DBNAME>XDB` (database `PROD` → `PRODXDB`). Oracle Database Free defaults to `FREEXDB`. So an attacker only needs the database name.
- In 9.2 and 10.2, starting a database created by a standard installation with the listener enabled exposed XDB HTTP/WebDAV on **TCP/8080 by default**.

## From one byte to command execution

The `aws` branch of `qmhParseAuth` expects `"<username>":<credential>`. When the credential starts with `":` — a colon immediately after the opening quote and no username — the parser computes the username length as `-1`. Stored as a 16-bit unsigned integer it underflows to **`0xffff`**, and the parser uses that value as an index to write a NUL byte to **`username[0xffff]`** — about 64 KiB out of bounds.

```text
Normal header:     Authorization: aws "A":credential   -> username = "A" (length 1)
Malicious header:  Authorization: aws ":credential     -> length -1 -> 0xffff
```

The chain that turns the one-byte write into code execution, as analysed by Xint and validated on **Oracle Database Free 23.26.3.0.0 x86-64**:

1. Two normal requests of the same size are processed first on the same connection, so the authorization buffer and the current request object end up at a consistent distance.
2. The NUL write of the next malicious request lands on a **stream pointer** inside the request object (using the distance between the two objects rather than guessing heap addresses).
3. The pointer's last byte becomes 0, redirecting it to the receive buffer of the current packet, which holds callback information and the command string.
4. The XDB error handler `qmh_error` invokes the callback, and existing code inside the Oracle executable hands the command string to **`system()`**. No shellcode is injected.
5. The command runs as the **`oracle` operating-system account**. The pointer's last byte differs per connection, so several connections are prepared up front and fired one at a time. The setup requests, malicious request and callback data sit in the same packet — no clean heap state, database restart or prior data is required.

The 23.26.3 binary still contains both the Basic and aws branches and both carry the same underflow. In the default configuration the Basic path is blocked before the vulnerable calculation. The aws branch, however, **parses first and decides on the request target and signature validity later**, so attack input reaches the vulnerable calculation even though authentication never succeeds. Older versions reach the flaw through Basic input; 21.3 and 23.x through the aws form.

## The same flaw over 24 years

| When | Version | What |
| --- | --- | --- |
| 2002 | `9.2.0.1` | XDB added. Standard install + listener exposed XDB HTTP/WebDAV on **TCP/8080 by default**. Same OOB write in the Basic path |
| 2002~ | `9.2` · `10.2` | Same OOB write carried through the Basic authentication path |
| 2021~ | `21.3` · `23.x` | Same flaw also in the **aws** authentication path |
| 2026 | `23.26.3.0.0` (Free) | Reached over **TCP/1521 `(PRESENTATION=HTTP)`** in the default configuration; command execution as `oracle` demonstrated |

Xint says the same vulnerable code is already in the 9.2.0.1 binary from 2002. The likely reason it stayed undiscovered is that it lived in XDB's HTTP Authorization parser rather than Oracle Database's usual login path.

## Affected and fixed releases

Per the Oracle Critical Security Patch Update Advisory — **December 2026 (2026-12-15 UTC)**:

| Line | Affected | Fixed / patch |
| --- | --- | --- |
| 19c | `19.3 – 19.32` | **`19.33` or later** |
| 21c | `21.3 – 21.24` | **December 2026 CSPU** (My Oracle Support Doc ID `CPU465`) |
| 23ai · Free | `23.4.0 – 23.26.3` | **`23.26.4` or later** |

- The same CSPU carries three Oracle Database Server patches. `CVE-2026-127506` (Oracle Text, CVSS **9.9**, requires Create Session, Oracle Net) and `CVE-2026-127508` (XML Database, CVSS **7.1**, requires Create Session, Oracle Net). **Only 127507 is remotely exploitable without authentication** (the Risk Matrix column "Remote Exploit without Auth? = Yes").
- The corrected parser verifies that the username start after the opening quote precedes the colon, requires a distinct closing quote immediately before the colon, and rejects a computed username length greater than `0xffff` before the NUL write — applied to both the Basic and aws branches, per Xint.
- **The exact patched build numbers are not in the public advisory.** They live in the vendor's customer patch document (My Oracle Support), listed by product and platform, so a version banner alone does not confirm the fix is installed. Check `opatch lsinventory` patch history together with the MOS document.
- Oracle credit: *Taisic Yun of Xint working with Trend Micro Zero Day Initiative*.

## Current status

As of 2026-12-16:

- **No known in-the-wild exploitation.** Xint says it is not aware of any attack exploiting the flaw; a U.S. government assessment also records no known exploitation. Not in the CISA KEV catalog.
- **No exploit code released.** Xint published a technical write-up and a demo video, not a weaponised exploit.
- Validation is on **Oracle Database Free 23.26.3.0.0 x86-64 Linux**. That build is non-PIE (fixed code addresses), so the Oracle addresses in the RCE chain are build-specific. Reproduction on other builds or platforms is outside what this document verified.
- Public PoC repositories and third-party reproduction were not verified for this document.

## What to do now

### 1) Patch first

- Upgrade to `19.33+` or `23.26.4+`; for 21c apply the **December 2026 CSPU (MOS Doc ID `CPU465`)**.
- Check the patch README for restart requirements — this is a database instance patch.

### 2) If you cannot patch immediately — narrow the exposure

- Per Oracle's guidance (oracle24shell.com, "If you cannot patch immediately"): **restrict TCP/1521 to trusted clients** and **disable or block the unused `(PRESENTATION=HTTP)` XDB path**.
- **A WAF is not a substitute.** The traffic is Oracle Net on TCP/1521, not HTTP, so a WAF may never see it.
- If you still run **9.2 or 10.2**, also review XDB HTTP/WebDAV on TCP/8080; check which clients use that service before restricting access.

### 3) Check for traces — not in database login logs

The vulnerable code runs **before credential verification**, so it **does not appear in database login audit records**. Look instead at:

- **TCP/1521 listener connection records** (listener logs, firewall or security-group flow logs)
- **Host process logs** (unexpected processes or commands running as the `oracle` account)
- `lsnrctl services` output for the `<DBNAME>XDB` service and its HTTP presentation

```bash
# Read-only check (Oracle processes, listeners, XDB service and version on this host)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/78_oracle24shell_cve_2026_127507_dec2026/check_oracle24shell.sh
bash check_oracle24shell.sh --self-test      # 18 decision cases
bash check_oracle24shell.sh                   # scan this host (--json, --db-version 23.26.3.0.0)
```

## Check script — `check_oracle24shell.sh`

Read-only. It installs nothing and changes no service, firewall or configuration.

| Option | Description |
| --- | --- |
| `--self-test` | Verify 18 decision cases (13 version verdicts + 5 listener/XDB/process detections) |
| `--db-version X` | Judge an explicit version string (e.g. `23.26.3.0.0`, `19.32`, `21.24`) |
| `--ss-file PATH` / `--ps-file PATH` / `--lsnrctl-file PATH` | Feed captured `ss -lnt`, `ps -eo user,args`, `lsnrctl services` output for offline checking |
| `--json` | Emit results as JSON |
| Exit code | `0` check completed (regardless of warnings), `2` usage error |

What it checks:

1. Oracle processes (`ora_pmon_*`, `tnslsnr`)
2. Whether a TCP 1521 listener is bound to all interfaces (`0.0.0.0`, `[::]`, `*`), and whether 8080 is open
3. Whether `lsnrctl services` output shows an XDB service
4. Version verdict — `19.3–19.32` / `21.3–21.24` / `23.4.0–23.26.3` warn, `19.33+`·`23.26.4+` report clear, 9.2–12.2 warn as legacy
5. For 21c, the version alone cannot tell whether the CSPU is applied, so it reports `CSPU_REQUIRED` and points to `opatch lsinventory` and MOS.

Verified: `bash -n` passes, `--self-test` **18/18**, and fixture runs with fake `ps`/`ss`/`lsnrctl services` output covered vulnerable 23.26.3.0.0, fixed 23.26.4.0.0, 21.24, 19.32 and JSON output. No Oracle Database exists in this environment, so it has not been run against a real Oracle host (when it cannot read the version automatically it tells you to use `sqlplus`/`lsnrctl`).

## Not verified

- Exact patch build numbers in the My Oracle Support patch document (not in the public advisory)
- Independent third-party reproduction, or exploitability on other builds or platforms
- How many Oracle Database instances are exposed to the internet
- Which environments in Korea have applied the December 2026 CSPU

## Sources

- Xint Blog — *Oracle24Shell: A 24-Year-Old Pre-Authentication RCE in Oracle Database's Default Configuration* (2026-12-16): https://xint.io/blog/oracle24shell-remote-code-execution
- Oracle24Shell site: https://www.oracle24shell.com/
- Oracle Critical Security Patch Update Advisory — December 2026: https://www.oracle.com/security-alerts/cspudec2026.html (text form: https://www.oracle.com/security-alerts/cspudec2026verbose.html)
- ZDI-26-1268: https://www.zerodayinitiative.com/advisories/ZDI-26-1268/
- CVE Record CVE-2026-127507: https://www.cve.org/CVERecord?id=CVE-2026-127507
- GitHub Advisory GHSA-vq44-xm2j-h6g2: https://github.com/advisories/GHSA-vq44-xm2j-h6g2
- The Hacker News (2026-12-16): https://thehackernews.com/2026/12/24-year-old-oracle24shell-database-flaw.html
- SecurityOnline (2026-12-16): https://securityonline.info/oracle24shell-oracle-database-rce-cve-2026-127507/
- Yonhap (2026-12-16): https://www.yna.co.kr/view/AKR20261216134200017
- Byline Network (2026-12-16): https://byline.network/2026/12/16-760/
