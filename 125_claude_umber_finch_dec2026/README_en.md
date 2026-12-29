# Claude Desktop `umber-finch.bin` — notes (2026-12-29)

> Everything public about the encrypted `umber-finch.bin` module found inside Claude Desktop in December 2026, collected in one place.
> Sources and timestamps are in the "Sources" section. Written from public material only, as of 2026-12-29 13:00 KST.

## At a glance

| Item | Detail |
|---|---|
| Name | `umber-finch` (file: `resources/umber-finch.bin`) |
| Where | Claude Desktop packages for **Windows and macOS** (not in Linux) |
| Versions seen | Windows `19.39161.4` (191,337 B), `20.3155.1` (255,597 B); macOS `19.39161.7` series |
| Format | AES-256-GCM container with several mutually exclusive encrypted blocks (4 in 20.3155.1); no key shipped in the app |
| Trigger | **First-party (1p) account sign-in only** (3p / third-party excluded) · about 30 s after sign-in · at most once per account per day for normal launches · behind remote gate `4002574122` |
| Endpoint | `POST /api/organizations/{org}/device_check_token` — server returns challenge `c`, check list `v`, block selector `u`, and a `grant` |
| Key | First 32 bytes of `grant` are the AES-256-GCM key (one grant also opened block 1 of 19.39161.4 → key is not per-version) |
| Removed in | `20.3155.2` (stable), `19.39161.8` (staggered), `20.9373.0+` (latest channel) |
| Status | Anthropic says the test is ended, data is being deleted, and the code is being removed (Claude Help Center, updated 2026-12-29 KST) |

## Timeline

- **2026-12-15** — per Anthropic's help article, the test began running in Claude Desktop.
- **2026-12-25 21:59 CST (05:59 PT / 13:59 UTC)** — LiteLoaderCC captured a `device_check_token` round trip from Windows Claude Desktop `20.3155.1` just after a 1p sign-in.
- **2026-12-26–27** — LiteLoaderCC published `claude-risk-control-report` on GitHub; `@WildVariable01` posted a summary on X (153 queries · 136 fields).
- **2026-12-27 19:55 UTC (14:55 ET)** — Addy Osmani (Anthropic, Claude Code) replied on his personal X account: "a test on some Claude Desktop accounts… to catch account farms and people who resell access… didn't read your chats and we've turned off the test."
- **2026-12-28** — LiteLoaderCC confirmed `umber-finch` is gone in `20.3155.2` (macOS arm64, Windows x64). BleepingComputer and others reported it.
- **2026-12-29 ~00:52 UTC** — Claude Help Center article "Removing a fraud prevention test from Claude" published: Dec 15–27, fewer than 10% of Free/Pro/Max/Ultra accounts, data being deleted, "this code was broader than the test required."

## The file and the exchange

### 1) File

- Path: `<Claude Desktop install>/resources/umber-finch.bin` (next to `app.asar`)
- Size: 191,337 bytes in `19.39161.4`, 255,597 bytes in `20.3155.1` (fixed per version)
- Structure: several candidate blocks shaped `u32_be(L) | nonce[12] | ciphertext[L-28] | tag[16]`. 4 blocks in 20.3155.1, 3 in 19.39161.4. The captured `grant[0:32]` authenticated **only block index 1**. Plaintext in 20.3155.1 is 62,530 bytes = 814-byte descriptor + 61,712-byte wasm.
- The same grant also opened block 1 of `19.39161.4` (plaintext 62,265 B, wasm 61,447 B, identical descriptor). How keys are distributed (cohort/account/rotation) is unknown.

### 2) Captured round trip (2026-12-25)

```
21:59:53  POST /api/organizations/{org}/device_check_token  -> HTTP 200, 1,136 bytes
          c: 64-char challenge · v: 26 requested checks · u: [1] · g: 894 base64url chars = 670-byte grant
21:59:55  final submission (a:2)  -> HTTP 204
          r: 20 direct facts · n: worker output 11,055 base64url chars = 8,291 bytes · k: d39 TPM attestation (tag umber-finch-p384) · e: []
```

- `v` is the server's check list for that round (26 items); the outer wrapper implements a whitelist and does not collect fields not named in `v`.
- `n` is always **8,291 bytes** — even when every query was fed fake answers in a control run. Length says nothing about content.
- The `sign_in`/`grant` path is not throttled by the once-a-day rule; the normal `launch` path is about once per 24 h per account.

### 3) Offline run: 153 queries, 136 fields

The researchers rebuilt the worker host bridge as an offline harness and ran the wasm under plain **`node.exe`**. Result: **153 native `ask` queries** and a **136-field report JSON**.

> The researchers' own note: the report "does not represent any real Claude run" — the process was `node.exe` and some `given` inputs were placeholders. It shows what the component **can ask**, not what Claude actually **reported**.

Categories it could query:

- **Device & identity**: `MachineGuid`, `SQM MachineId`, Windows product ID, TPM endorsement/storage-root public keys, CPU/GPU/disk/board/firmware, install date, boot ID
- **Security state**: Secure Boot, BitLocker, Defender service/real-time/tamper/signature, Windows Security Center providers, code integrity, license/activation, developer mode/Insider
- **Runtime environment**: loaded modules (DLLs), process command line, environment variables, session type, local/admin user names, Node/Electron versions
- **Traces & behaviour**: VM/cloud-host signatures (VMware, VirtualBox, QEMU, Parallels, AWS, GCE, Azure…), hooking/debugging tools (Frida, MinHook, EasyHook, Sandboxie, Proxifier…), hosts file edits, NIC IP table, listening TCP ports, DNS/RDP/SSH/domain join, **5-second keyboard/mouse event counts** (not which keys, not mouse coordinates)

## Anthropic's answer

### Addy Osmani (Anthropic, Claude Code) — personal X account, 2026-12-27 19:55 UTC

> "This was a test on some Claude Desktop accounts to help us catch account farms and people who resell access to Claude, which is against our policy. It didn't read your chats and we've turned off the test. We'll share more about how it works if we decide to make this part of our abuse prevention."

Follow-up the same day:

> "I was not involved in the set of changes here being made, but did push for them to be turned off as soon as I learned about them today. I've asked that we hold a higher bar in the future."

### Claude Help Center — "Removing a fraud prevention test from Claude" (updated 2026-12-29 KST)

- **Scope**: ran Dec 15–27, 2026 on **fewer than 10% of Free, Pro, Max and Ultra accounts** using Claude Desktop. Never ran on Team or Enterprise, API accounts, Claude Code in the terminal, third-party Claude or Claude for Government. A personal plan on a work device could be included.
- **Mobile**: the iOS and Android apps "also included code related to a similar test" — turned off, no longer collecting, and that data is being deleted; upcoming app updates remove the code.
- **What it says it collected**: device identifiers (Machine IDs, hardware serial numbers, TPM public keys — hashed on the device before sending), hardware (processor, memory, graphics card, disk model), system and security settings (OS version, disk encryption status, antivirus status), network settings (connection type incl. whether VPN/proxy was in use), region settings (time zone, language, country), device setup (remote access, managed by employer/school), presence of specific tools such as device-disguising tools.
- **What it says it did not collect**: chats, documents, anything typed. The check could not control the device.
- **Self-assessment**: "this code was broader than the test required, and could have allowed for access to data that we did not collect."
- **Actions**: test ended for all users, collected data being deleted (except where legally required to keep), code removed from the app.

### Removed versions

| Channel | Version | Evidence |
|---|---|---|
| stable (default) | **20.3155.2** | LiteLoaderCC searched the official macOS arm64 DMG and Windows x64 package byte by byte — no `resources/umber-finch.bin`, and 0 hits in `app.asar` for `umber-finch`, `umberFinch`, `sendUmberFinch`, `umberFinchAsk`, `device_check_token`, `4002574122` |
| staggered | **19.39161.8** | Reported removed together; the help article lists 19.39161.8 or higher for this channel |
| latest | **20.9373.0+** | Per the help article |

- The `20.3155.2` release note does not mention the removal ("This is an update to 20.3155.1.").
- Official FAQ: seeing an Umber Finch file on your computer **does not mean the device check ran or that any data was collected** — the app creates it before asking the server for permission.
- A missing file is not proof nothing ran either (logs rotate).

## Still open (`anthropics/claude-code` Issue #121066)

The official article covers dates, share and deletion, but these remain unanswered:

1. How many of the 136 fields were ever transmitted from a real account? What were the 26 requested checks in the captured session?
2. Exactly how many accounts? How long are reports retained? Did they play any role in bans or enforcement?
3. Only 1 of 4 encrypted blocks was opened — what do the other three do?
4. Does the Privacy Policy cover antivirus state, loaded modules, TPM keys and open ports? Was a DPIA done for EU/UK users?
5. What happens to users still on older builds such as 20.3155.1?

## What to do

1. **Update Claude Desktop**
   - Mac: `Claude > Check for Updates` · Windows: `Help > Check for Updates`
   - Check that you are on `20.3155.2` (stable) or later, `20.9373.0` (latest channel) or later, `19.39161.8` (staggered channel) or later.
   - Linux (apt): `sudo apt update && sudo apt upgrade`
2. **Check your machine for traces** (read-only script; changes nothing, sends nothing)

```bash
# macOS / Linux (including Git Bash on Windows)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/125_claude_umber_finch_dec2026/check_umber_finch.sh
bash check_umber_finch.sh --self-test   # built-in self test
bash check_umber_finch.sh               # scan this computer
```

```powershell
# Windows PowerShell
powershell -ExecutionPolicy Bypass -File .\check_umber_finch.ps1 -SelfTest
powershell -ExecutionPolicy Bypass -File .\check_umber_finch.ps1
```

What it checks:

- Whether `<resources>/umber-finch.bin` exists and its size
- Occurrence counts inside `app.asar` for `umber-finch`, `umberFinch`, `sendUmberFinch`, `umberFinchAsk`, `device_check_token`, `4002574122`
- Whether `umber-finch.json`, `umber-finch-2.json`, `umber-finch-3.json` exist in the Claude user-data folder, and `[umber-finch] worker forked` lines under `logs/`
- Exit codes: `0` nothing found · `1` something found · `2` no Claude Desktop folder located
- Custom paths: prefix `CLAUDE_RESOURCES_DIR=... CLAUDE_USER_DATA_DIR=...` for the bash script, or pass `-ResourcesDir ... -UserDataDir ...` in PowerShell

> Reading the result: **no** trace does not prove nothing happened (log rotation); **a trace** does not prove a report was collected (official FAQ).

## Files here

| File | Description |
|---|---|
| `README.md` / `README_en.md` | Korean notes / this English version |
| `check_umber_finch.sh` | Read-only checker for macOS, Linux and Git Bash (with `--self-test`) |
| `check_umber_finch.ps1` | Same logic for Windows PowerShell (with `-SelfTest`) |

## Sources

- [BleepingComputer — Anthropic removes Claude app system scanner after privacy backlash](https://www.bleepingcomputer.com/news/security/anthropic-removes-claude-app-system-scanner-after-backlash/) (Bill Toulas, 2026-12-28 10:23 AM ET)
- [LiteLoaderCC/claude-risk-control-report](https://github.com/LiteLoaderCC/claude-risk-control-report) — [README.en.md](https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/README.en.md), [evidence/umber-finch/README.md](https://github.com/LiteLoaderCC/claude-risk-control-report/blob/main/evidence/umber-finch/README.md), [docs/device-check-umber-finch-conclusions.md](https://github.com/LiteLoaderCC/LiteloaderCC/blob/main/docs/device-check-umber-finch-conclusions.md) (2026-12-25–28)
- [anthropics/claude-code Issue #121066](https://github.com/anthropics/claude-code/issues/121066) (CTCycle, opened 2026-12-28 12:19 UTC, open)
- Addy Osmani X post: <https://x.com/addyosmani/status/2137276318526148657> (2026-12-27 19:55 UTC) and his follow-up reply
- [Claude Help Center — Removing a fraud prevention test from Claude](https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude) (checked 2026-12-29 KST)
- Cross-checks: Lali Publications (2026-12-28 18:37 UTC), Tom's Hardware (2026-12-28 15:05 UTC), Cybernews (2026-12-28 11:15 UTC), Traictory (2026-12-29 12:00 UTC), steamdb.com (2026-12-28), The Next Web (2026-12-28), Business Insider (2026-12-28), sysnote (2026-12-28)
- Community checker (separate implementation): [LayoutXML/Umber-Finch-check](https://github.com/LayoutXML/Umber-Finch-check)

## Caveats

- Based on LiteLoaderCC's public reverse-engineering and capture (their own accounts and machines) and Anthropic's public statements. No server code or per-account transfer logs are public.
- `153 queries · 136 fields` come from an offline `node.exe` run and are not evidence of what any real account sent. `26 checks · 20 direct facts · 8,291-byte ciphertext` are the numbers from the single captured session on 2026-12-25.
- Unofficial; not affiliated with Anthropic.
