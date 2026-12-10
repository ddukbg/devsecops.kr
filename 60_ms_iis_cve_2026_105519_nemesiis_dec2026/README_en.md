# Microsoft IIS zero-days back to back — `CVE-2026-105519` + NemesIIS `CVE-2026-142748` (2026-12-11)

[한국어](README.md)

On 2026-12-10 Microsoft shipped an out-of-band (OOB) security update for IIS. It is a **different vulnerability** from **NemesIIS** (`CVE-2026-142748`), fixed two days earlier in the December Patch Tuesday, and both are being exploited in the wild and are in CISA KEV. Verified **2026-12-11 06:00 KST**.

> **Short version: install both updates and finish the restart, and on classic ASP.NET servers rotate machine keys and hunt for web shells.** Microsoft: "You are not protected until the restart is complete."

## At a glance

| Item | `CVE-2026-105519` | NemesIIS `CVE-2026-142748` |
| --- | --- | --- |
| Fix | **2026-12-10 OOB** Windows cumulative update | **2026-12-08** .NET Framework security update |
| CVSS 3.1 | 8.1 (`AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:H`) | 9.8 (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`) |
| CWE | `CWE-41` Improper Resolution of Path Equivalence | `CWE-94` Improper Control of Generation of Code |
| Cause | IIS and the access rule disagree on which paths are the same file | The request path lands unescaped in dynamically compiled ASP.NET source |
| Preconditions | Endpoints using **ASP.NET Forms authentication + configuration-based access restrictions** | **Classic ASP.NET (.NET Framework)**; a default `web.config` already qualifies, plus the WinSxS carrier page |
| Auth | None | None |
| Impact | Access-restriction bypass → data exposure, protected functionality, DoS, RCE | Arbitrary code execution in one request, as the app-pool account |
| KEV | Added 2026-12-10, due **12-13** | Added 2026-12-09, due **12-12** |
| Public exploit | Exploited after public disclosure (MSRC `E:F`) | VulnCheck root-cause + basic PoC (12-08), Searchlight write-up (12-09) |

## Timeline

- **12-08** — Patch Tuesday fixes `CVE-2026-142748`; reported by Adam Kues of Searchlight Cyber on 12-02. CVSS 9.8, CWE-94.
- **12-09** — Huntress observes exploitation (first request matched the public PoC apart from its marker). CISA adds it to KEV (due 12-12).
- **12-10** — Microsoft ships the OOB update for `CVE-2026-105519`, citing public disclosure and active exploitation. CISA alert and KEV entry (due 12-13).
- **12-10 17:00 UTC** — Huntress reports **3,157 servers / ~2,863 organizations / 1,641 partners** (532 at 12-09 16:37 → 1,579 at 21:00 → 3,004 at 12-10 14:34 → 3,157 at 17:00). About 100 hosts fell in ten minutes (15:40–15:50 UTC).

## How it works

**NemesIIS.** ASP.NET turns a page into VB source the first time it is requested and writes the page's file name, taken from the request path, into that source as a comment. The value is not escaped, so a typographic quote (U+201D) closes the comment and U+2028 opens a new line where attacker code sits. Three details get the request through: a path longer than 259 characters skips the suspicious-path check, the compressed WinSxS `aspnet_webadmin…/default.aspx` has no language declaration and compiles as VB.NET, and the injected code runs in a type initializer before the 500 response is raised.

Every exploit request Huntress analysed started with `/:",1)` in the path. A compile makes `w3wp.exe` start `vbc.exe` twice (182 processes for 91 compile events).

**`CVE-2026-105519`.** Path-equivalence resolution (`CWE-41`) between the normalised request path and the access rules goes wrong, so a request that should be blocked is judged to be outside the protected path and reaches an endpoint guarded by Forms authentication and configuration-based access restrictions.

## Traps that survive the patch

1. **Two updates.** KB5143579 states it is *separate* from the 12-08 .NET Framework cumulative update and that both are required. Nothing is protected until the restart completes.
2. **Stolen machine keys.** Attackers read explicit `validationKey`s in `web.config`/`machine.config` and auto-generated keys under `HKLM\SOFTWARE\Microsoft\ASP.NET\4.0.30319.0\AutoGenKeys`. With them they can forge ViewState and auth cookies and get back in after patching. **Installing the .NET Framework update does not change existing machine keys** (Field Effect). Rotate keys, invalidate sessions, restart IIS.
3. **Web shells stay.** Huntress found keyed `_vti_<6hex>.aspx` shells under `aspnet_client`, `system_web`, `Config` and `App_Start`. A restart recycles the worker but not the file. Patch the separate `http.sys` key-leak (`iis2bleed`, `CVE-2026-145705`) from the December cumulative update as well.

## Do now

1. Install the 12-10 Windows OOB (KB5143579, KB5143583, KB5143584, KB5143580–582, 578; hotpatch 5143587/5143588) **and** the December .NET Framework cumulative update (KB5137287, 5137295, 5137290, 5137289 and others, per OS and version).
2. Confirm the restart actually completed — an RMM reporting "installed" with a reboot pending is not protection.
3. Order: internet-facing IIS on 443 **and** 80 → Exchange, SharePoint, RD Web Access, Citrix, WSUS → internal servers.
4. Run the read-only script below; preserve IIS logs and `C:\Windows\TEMP\o_XXXXXX.txt` before cleaning if you find exploitation.
5. Interim mitigations (never a substitute): Azure Front Door/WAF custom rules, Akamai/Cloudflare rules, put admin portals behind VPN or allowlists, disable legacy path handling where compatible.

## Read-only check script

`check_iis_zeroday_2026_12.ps1` reads state only and changes nothing.

```powershell
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -SelfTest
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -Json
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -WebRoot D:\sites -LogRoot D:\logs\LogFiles -LogDays 30
```

Checks: IIS role/service → .NET Framework `Release` and `System.Web.dll` version → OOB and .NET KB presence → reboot-pending flags → AutoGenKeys and explicit `validationKey` → `_vti_*.aspx` shells → IIS log patterns (`/:”,1)`, `%E2%80%A8`, `aspnet_webadmin`, `NEMESIIS-RCE`).

Exit codes: `0` clean/patched, `1` findings (FAIL), `2` items that could not be checked (UNKNOWN).

> **Validation limit**: the Linux environment that built this repository has no PowerShell runtime, so the script was **not executed**. Braces and quotes were statically checked and the `-SelfTest` cases are built in; run `-SelfTest` and one normal pass on a test server before using it in production.

## Not confirmed

- The exact path-normalisation failure in `CVE-2026-105519` (MSRC publishes only CWE-41).
- Whether the two flaws share an actor. Microsoft replaced the initial Defender detection names (which referenced NemesIIS) with `Exploit:Win32/IISMemLeak.BT`; no answer to BleepingComputer's query as of this writing.
- Per-provider exposure on managed IIS-based PaaS — check each provider's advisory.
- Huntress figures are its own customer telemetry, not a global victim count.

## Sources

MSRC blog (2026-12-10) and Security Update Guide entries for both CVEs · Microsoft KB5143579 (2026-12-10) · CISA alert (2026-12-10) and KEV catalog · Huntress Update #5 (2026-12-10 17:00 UTC) · Field Effect (2026-12-09) · Canadian Centre for Cyber Security AL26-030 · Tenable FAQ · BleepingComputer (2026-12-10)
