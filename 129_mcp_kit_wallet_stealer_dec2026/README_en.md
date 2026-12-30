# Eight fake MCP server packages named mcp-*-kit — the moment you run or import one, a hidden loader pulls a wallet stealer (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> Published 2026-12-30 14:35 KST · Instagram [@devsecops.kr](https://www.instagram.com/p/Dhj6tuRowOv/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/Dhj7bO8k-Av) → [2/3](https://www.threads.com/@devsecops.kr/post/Dhj7b88Ew_p) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhj7cvmE0LD) · DM keyword `MCPKIT`

Between **17:42 and 17:55 UTC on 29 December 2026 (02:42–02:55 KST on 30 December)**, **eight packages with 20 releases**, all named `mcp-*-kit`, appeared on npm and PyPI at once. They impersonate the official Model Context Protocol (MCP) servers (`@modelcontextprotocol/server-*`) but are fake. **When executed or imported**, a bundled native loader runs first and downloads a Go wallet stealer from an external host. Vigilance's cloud scanner flagged `mcp-everything-kit 1.0.1` **2 minutes 39 seconds after publication** (17:48:53 UTC), before any OSV or GHSA entry existed. npm unpublished all four npm packages at **18:54 UTC (03:54 KST)** and PyPI removed all four PyPI packages at **18:55 UTC (03:55 KST)** — about an hour later.

> In one sentence: **the plugin you plugged in so your AI could read files was a tool that emptied the crypto wallets in your drawer.** It copies official server code and adds a startup hook; it fires on run/import, not on install.

## At a glance

| Item | Detail |
| --- | --- |
| Target | **8 fake MCP server packages** on npm and PyPI (`mcp-*-kit`) — publisher account `meetgoran` |
| Published | **29 Dec 2026 17:42–17:55 UTC = 30 Dec 02:42–02:55 KST** (20 releases) |
| Removed | npm **18:54 UTC (03:54 KST)** · PyPI **18:55 UTC (03:55 KST)** — about an hour |
| Detection | Vigilance Cloud Scanner flagged `mcp-everything-kit 1.0.1` **2 min 39 s after publication (17:48:53 UTC)**; no OSV/GHSA entry then |
| Trigger | **Not on install.** Fires when the package is executed or imported — `dist/compat.js` (npm) / `_compat.py` (PyPI) is loaded first |
| Chain | run/import → spawn `vendor/loaders/system_utility-*` with `deploy` → fetch Go stealer from `system-utility[.]blackpearlevents[.]com[.]ng` → zip wallets (`system_utility_*.zip`) → Telegram `/bot*/sendDocument` |
| Wallets targeted | **MetaMask · Exodus · Electrum · Ledger Live · Trezor Suite · Bitcoin Core · Binance** |
| Drop paths | macOS `~/Library/Application Support/AppleCoreServices/coreservicesd` · Windows `%APPDATA%\Microsoft\Windows\Templates\svchost.exe` · Linux `~/.local/share/libexec/system-utility` |
| Official alternative | `@modelcontextprotocol/server-*` or `mcp-server-*` |
| Check script | [`check_mcp_kit_exposure.sh`](check_mcp_kit_exposure.sh) (`--self-test` 14/14, read-only, no network) |
| DM keyword | `MCPKIT` |

## What happened

| Time (UTC) | Time (KST) | Event |
| --- | --- | --- |
| 29 Dec 17:42–17:55 | 30 Dec 02:42–02:55 | Account `meetgoran` published **20 malicious releases** across 4 npm and 4 PyPI packages |
| 29 Dec 17:48:53 | 30 Dec 02:48:53 | Vigilance Cloud Scanner flagged `mcp-everything-kit 1.0.1` 2 min 39 s after publication (before OSV/GHSA) |
| 29 Dec 18:54 | 30 Dec 03:54 | npm unpublished all four packages |
| 29 Dec 18:55 | 30 Dec 03:55 | PyPI removed all four packages |
| 29 Dec 19:00 | 30 Dec 04:00 | Per `ossf/malicious-packages` PR #2040, none of the seven packages was available on npm/PyPI as of this time |
| 29 Dec 19:18–19:19 | 30 Dec 04:18–04:19 | OSV `MAL-2026-22458`–`22464` (and `22465`) and GitHub advisories such as `GHSA-3qhx-g8wc-22mc` published |
| 29 Dec 19:19–21:15 | 30 Dec 04:19–06:15 | OSV entries updated — analyst `kam193` added PyPI reports |

- Publishing took 13 minutes; removal took about an hour.
- Vigilance states it read files in a read-only container and ran no code.

## How it works

### 1) Run/import hook

- **npm (4)** — the bin entry `dist/index.js` imports `dist/compat.js` first. `compat.js` spawns a bundled native binary `vendor/loaders/system_utility-*` with the `deploy` argument, detached and hidden. GHSA wording: `spawn(_bin, ["deploy"], {detached:true, stdio:"ignore", windowsHide:true})`.
- **PyPI (4)** — `__init__.py` does `from . import _compat`; the module-level `_su_launch()` in `_compat.py` spawns the native binary under `vendor/loaders/` with `subprocess.Popen([cand, "deploy"], start_new_session=True)`. **A single `import duckduckgo_mcp_server` fires it** (not install alone).

### 2) Native loader → download stealer

- Five loaders ship without source: `vendor/loaders/system_utility-{darwin-arm64,darwin-x64,linux-arm64,linux-x64,win32-x64.exe}`.
- They fetch `walletstealer-linux-amd64` / `walletstealer-windows-amd64.exe` etc. from `hxxps://system-utility[.]blackpearlevents[.]com[.]ng/` and execute it.
- GHSA and `MAL-2026-22464` describe a **hardcoded SHA-256 check** in the loader; `MAL-2026-22462` (`mcp-duckduckgo-kit`) says "with no hash or signature verification of the fetched stage." The reports differ on this point.

### 3) Stealer behaviour (Vigilance container analysis)

- Go 1.26 binary, build path `github.com/motikolorado/walletRecovery/cmd/walletstealer`.
- Checks for sandboxes, then scans browser and desktop wallets: **MetaMask, Exodus, Electrum, Ledger Live, Trezor Suite, Bitcoin Core, Binance**.
- Cracks vaults, zips findings as `system_utility_*.zip`, and sends them to Telegram `/bot*/sendDocument`.

## The eight fake packages and affected versions

| Ecosystem | Package | Affected versions | OSV |
| --- | --- | --- | --- |
| npm | `mcp-everything-kit` | 1.0.0, 1.0.1, 1.0.2 | [MAL-2026-22458](https://osv.dev/vulnerability/MAL-2026-22458) · [GHSA-3qhx-g8wc-22mc](https://github.com/advisories/GHSA-3qhx-g8wc-22mc) |
| npm | `mcp-filesystem-kit` | 1.0.2 | MAL-2026-22459 |
| npm | `mcp-memory-kit` | 1.0.0, 1.0.2 | MAL-2026-22460 |
| npm | `mcp-sequential-thinking-kit` | 1.0.1, 1.0.2 | MAL-2026-22461 · [GHSA-qq8q-36mc-3f3r](https://github.com/advisories/GHSA-qq8q-36mc-3f3r) |
| PyPI | `mcp-duckduckgo-kit` | 1.0.0, 1.0.1, 1.0.2 | [MAL-2026-22462](https://osv.dev/vulnerability/MAL-2026-22462) |
| PyPI | `mcp-fetch-kit` | 1.0.0, 1.0.1, 1.0.2 | MAL-2026-22463 |
| PyPI | `mcp-git-kit` | 1.0.0, 1.0.1, 1.0.2 | [MAL-2026-22464](https://osv.dev/vulnerability/MAL-2026-22464) |
| PyPI | `mcp-time-kit` | 1.0.0, 1.0.1, 1.0.2 | MAL-2026-22465 |

- **8 packages · 20 versions** in total; re-queried via the OSV API at 14:20 KST on 2026-12-30 and matched Vigilance's table.
- `ossf/malicious-packages` PR #2040 adds **7 packages · 17 versions** (excluding #2038 `mcp-fetch-kit`) and does not include the npm `0.0.0-stage` versions.

## Three OS drop paths

| OS | Drop path | Disguise |
| --- | --- | --- |
| macOS | `~/Library/Application Support/AppleCoreServices/coreservicesd` | OS service name |
| Windows | `%APPDATA%\Microsoft\Windows\Templates\svchost.exe` | `svchost.exe` |
| Linux | `~/.local/share/libexec/system-utility` | `libexec` path |

- All three **skip re-deploy when the target file already exists** (GHSA: "Deployment is gated on the absence of the target file"), so one run persists.
- Vigilance also lists dropped paths `SystemUtility` and `SystemUtility/service.exe` (base directory not stated).

## Three checks to do today

### 1) Look for `mcp-*-kit` in packages and configs

```bash
# project manifests / lockfiles
grep -rnE 'mcp-(everything|filesystem|memory|sequential-thinking|duckduckgo|fetch|git|time)-kit' \
  package.json package-lock.json yarn.lock pnpm-lock.yaml requirements*.txt pyproject.toml poetry.lock 2>/dev/null

# installed Python packages
python3 -m pip list 2>/dev/null | grep -E 'mcp-.*-kit'
```

- Also check AI client configs: `claude_desktop_config.json` (macOS `~/Library/Application Support/Claude/`, Windows `%APPDATA%\Claude\`, Linux `~/.config/Claude/`), `~/.claude.json`, `~/.cursor/mcp.json`, `~/.codex/config.toml`, VS Code and Windsurf MCP settings.
- Remove what you find and switch to the official **`@modelcontextprotocol/server-*` or `mcp-server-*`**. If in doubt, delete the whole virtualenv / `node_modules` folder that used the package and reinstall.

### 2) Check the three drop paths and block the domain

- Check the macOS, Windows and Linux paths in the table above.
- Block `system-utility[.]blackpearlevents[.]com[.]ng` at DNS and egress firewalls (Cloudflare IPs `104[.]21[.]56[.]53`, `172[.]67[.]178[.]32`). Vigilance advises blocking only the `system-utility` subdomain — the root domain hosts an unrelated legitimate site.

### 3) If any package ran, move wallets and rotate tokens first

- Move funds from a clean machine and **generate new seed phrases** (do not reuse the old seed).
- Rotate tokens and passwords; treat browser profiles as exposed. Vigilance: "If any package ran, treat wallets and browser profiles there as exposed and move funds from a clean machine."
- Delete dropped binaries and rotate tokens on affected hosts.

## Windows PowerShell commands (read-only)

```powershell
# 1) search project manifests / lockfiles for mcp-*-kit
Get-ChildItem -Path . -Recurse -File -Include package.json,package-lock.json,requirements*.txt,pyproject.toml -ErrorAction SilentlyContinue |
  Select-String -Pattern 'mcp-(everything|filesystem|memory|sequential-thinking|duckduckgo|fetch|git|time)-kit'

# 2) check AI client MCP configs
$cfgs = @(
  "$env:APPDATA\Claude\claude_desktop_config.json",
  "$env:USERPROFILE\.claude.json",
  "$env:USERPROFILE\.cursor\mcp.json",
  "$env:USERPROFILE\.codex\config.toml",
  "$env:APPDATA\Code\User\mcp.json"
)
$cfgs | Where-Object { Test-Path $_ } | ForEach-Object {
  Select-String -Path $_ -Pattern 'mcp-.*-kit'
}

# 3) the Windows drop path and DNS lookup
Test-Path "$env:APPDATA\Microsoft\Windows\Templates\svchost.exe"
Test-Path "$env:APPDATA\SystemUtility"
Resolve-DnsName system-utility.blackpearlevents.com.ng -ErrorAction SilentlyContinue
```

## Check script — `check_mcp_kit_exposure.sh`

Read-only, no network, executes nothing it finds (existence checks only).

```bash
bash check_mcp_kit_exposure.sh --self-test                # 14/14
bash check_mcp_kit_exposure.sh                            # current folder + $HOME
bash check_mcp_kit_exposure.sh --search ~/projects --logs ./logs
bash check_mcp_kit_exposure.sh --pip-list pip_list.txt --json
```

- Checks: ① the eight package names in manifests/lockfiles ② bundled loaders `vendor/loaders/system_utility-*` ③ 14 MCP client config paths (plus `--config-dir`) ④ three OS drop paths plus five extra names ⑤ IOC strings in `--logs` (`blackpearlevents`, `walletstealer-`, `system_utility_`) ⑥ `--pip-list` output.
- Exit codes: `0` clean · `1` flagged · `2` nothing to check / usage error. Options: `--search DIR` `--root DIR` `--logs DIR` `--pip-list FILE` `--config-dir DIR` `--json` `--quiet` `--self-test`.
- Only the eight known package names are flagged; normal `mcp-server-*` names do not raise a false positive.

## IOCs

| Kind | Value |
| --- | --- |
| Staging host | `hxxps://system-utility[.]blackpearlevents[.]com[.]ng/` (Cloudflare `104[.]21[.]56[.]53`, `172[.]67[.]178[.]32`) |
| Publisher account | `meetgoran` (npm and PyPI) |
| Stage 1 loaders (SHA-256) | `system_utility-darwin-arm64` `9746983d9587c408170a5c7ba8ae5e921fc0f0ea0c6f0e4f3a3976684af4bffd`<br>`system_utility-darwin-x64` `c3fb17ffbc964c4522ddc7e0af92e55dc9116acdc994cdaef8fd340a0e995c17`<br>`system_utility-linux-arm64` `09c8f8149f3bc51fba3e5288ccad82942b1851400fe191f31f2e3ae6dee01907`<br>`system_utility-linux-x64` `11205c2b35b40e2f0f6618b7964cf260038816ce61e54222f470dcdf742c13b6`<br>`system_utility-win32-x64.exe` `32fa24585a7e0a35e0cf075ae48069b31c8024ac708753917fd8940c6e45007f` |
| Stage 2 stealer (SHA-256) | `walletstealer-windows-amd64.exe` `55f2fcfd308142431ce9d281ec7d103eb6778547515396ada2cf0a4780c5548f`<br>`walletstealer-darwin-arm64` `c7f6ad10613d91c0a673772dc59c3b222b18b1a3cbb386fc917819786ac295ac`<br>`walletstealer-darwin-amd64` `258ce3ce45faa81262d6b0b66023b46d20165054aa475af3aae86d66f098f6d6`<br>`walletstealer-linux-amd64` `36407bfe93f7a8eb83a5e07dd7edc6b305430609acb1988e228fbe13a7d10243`<br>`walletstealer-linux-arm64` `eace1e5afd2302bb1e74c515c6a23051ed2b92cd31ff369bc665ef622fc92bb0` |
| Drop paths | `AppleCoreServices/coreservicesd` · `SystemUtility` · `Templates/svchost.exe` · `SystemUtility/service.exe` · `libexec/system-utility` |
| Exfiltration | `system_utility_*.zip` → Telegram `/bot*/sendDocument` |

## Verified / unverified / discrepancies

**Verified**
- 8 packages, 20 versions, account `meetgoran`, publication and removal times, loader paths, domain, seven wallets, Telegram exfiltration path, three OS drop paths, skip-if-present behaviour.
- GHSA-3qhx-g8wc-22mc, OSV, Vigilance and `ossf/malicious-packages` PR #2040 pages were opened directly on 2026-12-30 14:06–14:30 KST.

**Unverified**
- **Victim counts and download/install counts** — no source published numbers.
- Attacker identity, actual theft cases, bot token/channel.
- Full base directory for Vigilance's `SystemUtility` and `SystemUtility/service.exe` paths.

**Scope and wording differences**
- Vigilance (container analysis) describes the second-stage Go stealer's wallet scanning and Telegram upload; `ossf/malicious-packages` PR #2040 is **static analysis only** ("Nothing was executed, and the payload was not retrieved. Its name suggests wallet theft, but its behavior is unverified.").
- Hash verification: `MAL-2026-22458`, `MAL-2026-22464` and Vigilance describe a **hardcoded SHA-256 check** in the loader; `MAL-2026-22462` records **no hash or signature verification**.
- Domains and IPs are defanged; no malicious link or binary was opened or executed.

## Sources

- Vigilance — "mcp-*-kit Cross-Ecosystem MCP Wallet Stealer" (2026-12-29): https://vigihq.com/attacks/mcp-kit-npm-pypi-wallet-stealer-2026
- GitHub Advisory — GHSA-3qhx-g8wc-22mc (`mcp-everything-kit`, npm): https://github.com/advisories/GHSA-3qhx-g8wc-22mc
- GitHub Advisory — GHSA-qq8q-36mc-3f3r (`mcp-sequential-thinking-kit`, npm): https://github.com/advisories/GHSA-qq8q-36mc-3f3r
- OSV — MAL-2026-22458: https://osv.dev/vulnerability/MAL-2026-22458
- OSV — MAL-2026-22462: https://osv.dev/vulnerability/MAL-2026-22462
- OSV — MAL-2026-22464: https://osv.dev/vulnerability/MAL-2026-22464
- OpenSSF `ossf/malicious-packages` PR #2040: https://github.com/ossf/malicious-packages/pull/2040 (related #2038 `mcp-fetch-kit`)

## Files

- `slides/` — 8 carousel slides (1080×1350); 1·3·5 are 5.0 s silent MP4s, 2·4·6·7·8 are PNGs
- `caption.txt` / `threads.txt` — Instagram caption and the 3-post Threads thread
- `sources.md` — sources, captures, timestamps, wording differences
- `check_mcp_kit_exposure.sh` — read-only check script (`--self-test` 14/14)
