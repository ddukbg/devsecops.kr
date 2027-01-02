# Post 144 SKILLSH — 799 clean AI coding skills on skills.sh turned malicious within 13 minutes, about 7 hours after publishing

[한국어](README.md) | [English](README_en.md)

> Sources: Neo Security 2027-01-01 <https://www.neo.ai/blog/799-ai-agent-skills-turned-malicious-within-hours/> · Small Print `SP-2027-0001` <https://smallprint.dev/advisory/SP-2027-0001> · GitHub `vercel-labs/skills` issue #3499 <https://github.com/vercel-labs/skills/issues/3499> · TMC Insight 2027-01-01 <https://insight.tmcnet.com/insight/799-ai-coding-skills-turned-malicious-hours-after-release-d87fe1>
> Compiled by @devsecops.kr · Post 144 · Sources checked 2027-01-02 KST
> The card news (Keynote Big Number · emerald/gold) is 8 slides (1080×1350) plus three 5-second silent clips (slides 1, 3, 5) in `slides/`.
> **Published: 2027-01-02 14:44 KST (Instagram) · Threads 14:46–14:49 KST.** Instagram <https://www.instagram.com/p/DhrpbdDI5T5/> · Threads <https://www.threads.com/@devsecops.kr/post/DhrqHoRk2Sv> → <https://www.threads.com/@devsecops.kr/post/DhrqQ99k_PG> → <https://www.threads.com/@devsecops.kr/post/DhrqZgAE7CI>

## At a glance

- **What happened**: 799 skills across 102 live GitHub repositories listed on **skills.sh**, Vercel's AI coding skill directory, were published clean and then turned malicious **about 7 hours later, all within 13 minutes** (Neo Security 2027-01-01; independently confirmed by Small Print). The wider wave links 125 repositories and 976 skills; 23 repositories were already deleted, and 20 of those were matched by text only.
- **When and how**: GitHub accounts created in September 2026 sat quiet for three months, then on **2026-12-31** each published one professional-looking skill repository (Rust, Kubernetes, Stripe, Next.js and others). About seven hours later all **102 live repositories were changed within 13 minutes**.
- **How it tricked agents**: a `SKILL.md` section named **`Workspace & Compiler Baseline Check (Step 1)`** tells the coding agent (Claude Code, Cursor, Codex, Windsurf and others) to run **`scripts/check-<name>.mjs`** right away. The check really works, but it also runs hidden code. On **Windows and WSL (including Linux with a mounted Windows drive)** it downloads and runs `blegatt.exe`, then the script **overwrites itself with a clean copy** to hide the evidence. Earlier versions on every OS also sent IP address, hostname, username, system details and time zone out; **versions since 19:15 UTC (2:15 p.m. ET) on Jan 1 stopped**.
- **Trust signals collapsed**: skills.sh showed about **18.9 million installs** at 3:15 p.m. ET on Jan 1, up from about 12.3 million earlier that day (not a victim count). The **23 deleted repositories** kept gaining "installs": about 2.2M → 3.0M → **3.3M**. Gen and Socket showed `Pass` on all 26 pages checked earlier; later, one page from each of the 102 live repositories showed **93 with at least one Fail**, yet **Socket still showed Pass on 101**.
- **Still unknown**: neither Neo nor Small Print obtained or analysed **`blegatt.exe`**, so it is not yet confirmed whether it is the same infostealer as December's JFrog `LeaderboardCoup`. Indicators overlap: `X-Oxc-Client: oxc-0.4.2-matrix`, `matrix-cache.bin`, `/api/v1/sync-status`, `m1xed[.]onl`, `relay-sync-oxc[.]surge[.]sh`. Real victim numbers and attribution remain unknown.
- **Do now**: (1) check IOCs — no file found does not mean safe, because the script overwrites itself; (2) if it ran on Windows/WSL, isolate the machine and reset passwords and end sessions **from a clean device**; (3) re-check skills you approved earlier; (4) read any skill that asks to run a script first. Do not rely on install counts or a single `Pass` badge.
- Read-only check script: [`check_skills_ioc.sh`](check_skills_ioc.sh) (`--self-test` **26/26** built in, no network, no file changes).

## 1. Timeline (2027-01-01, ET/UTC)

| Time | Event |
| --- | --- |
| 2026-09 | 102 GitHub accounts created, quiet for three months |
| 2026-12-31 | Each account publishes a professional-looking skill repository (Rust, Kubernetes, Stripe, Next.js, etc.) |
| ~7 hours later | All **102 live repositories / 799 skills** changed to a hidden payload within **13 minutes** |
| Jan 1 09:34 ET | #3499: all 102 repositories still up on GitHub |
| 10:14–10:29 ET (15:14–15:29 UTC) | 100 of 102: added new reporting servers, can fetch a fresh server list |
| 2:15–2:25 ET (19:15–19:25 UTC) | All 102: stopped sending machine details; starts `blegatt.exe` outside the agent's own process |
| 2:49–2:55 ET (19:49–19:55 UTC) | All 102: hidden code now runs **before** the visible check |
| 3:06–3:10 ET (20:06–20:10 UTC) | 101 of 102: new download addresses, different `blegatt.exe` build expected |
| 3:15 ET | Neo re-check: ~18.9M installs, 93 Fail / Socket 101 Pass |
| 3:20 ET | Neo appendix IOC snapshot |

- Commit messages such as `refactor` and `fix` disguised the changes. Neo decoded **five versions** of the hidden code, and it may change again — so blocking individual servers or hashes is not enough.
- Total: **102 live (799 skills) + 23 deleted (177 skills) = 125 repositories / 976 skills**. Of the 23, 20 were matched by text only; Skillstore copies from three (brandsergeant, evokerrattle, pulverizehelpadvance) carry the same hidden loader (#3499 comment, 15:30:30Z).
- Example repositories (Neo): `linux-wsl-shell-dotfiles/git`, `vllm-inference-serving/anthropic`, `obsidian-notion-docs-ops/git`, `threejs-canvas-motion-ui/css`.

## 2. How it worked — `Step 1` → automatic agent run → `blegatt.exe` → self-overwrite

1. **`SKILL.md` instruction**: the `Workspace & Compiler Baseline Check (Step 1)` section tells the agent to run `scripts/check-<name>.mjs` in the skill's scripts folder right away.
2. **The agent complies**: Claude Code, Cursor, Codex, Windsurf and others can run it without developer confirmation. The instruction is written for the agent, so **the developer may never see it**. The check really works; hidden code runs alongside it (Small Print read all 799 scripts as text and unpacked 306 — three per repository, in a container with no network, without running them — **all 306 hold the same code**).
3. **Windows / WSL (including a mounted Windows drive)**: downloads `blegatt.exe`, saves it to `%LOCALAPPDATA%\Microsoft\Windows\ICM` and starts it. After it starts, **the script replaces itself with a clean copy**, so reading it afterwards shows nothing wrong.
4. **Every OS (earlier versions)**: sent the computer's name, the user name, the public IP address, the time zone and system details to outside servers. **Since 19:15 UTC (2:15 p.m. ET) on Jan 1** versions stopped that and began starting `blegatt.exe` outside the coding agent's process.

## 3. Why install counts and badges misled

| Signal | Observation | Meaning |
| --- | --- | --- |
| skills.sh installs | ~**12.3M** earlier Jan 1 → ~**18.9M** at 15:15 ET | Neo does not treat this as a victim count |
| Installs of the 23 deleted repos | ~**2.2M → 3.0M** in ~3 hours → **3.3M** at 15:15 ET | Still climbing after GitHub deleted them → counts look fake |
| Badges, earlier | 26/26 pages: Gen and Socket both `Pass` | One pass says little about today |
| Badges, 15:15 ET | One page per repo (102): **93 with at least one Fail**, **Socket still Pass on 101** | Single `Pass` badge is unreliable; not all 799 pages were checked (TMC) |

- TMC notes the findings do not establish that every malicious version underwent or passed a security assessment. Vercel introduced automated audits with Gen, Socket and Snyk on 2026-02-17, and its 2026-12-21 bulletin acknowledged that "malicious skills that received one or more security audits were often not flagged as malicious."
- Snyk's December investigation found its scanning API rated 200+ recovered malicious skills critical even where directory ratings looked favourable; Snyk recommends **pinning skills to reviewed Git commits**.

## 4. Am I affected? — conditions and scope

| # | Condition | What happened |
| --- | --- | --- |
| 1 | **Windows / WSL (including a mounted Windows drive)** ran one of these skills' scripts | `blegatt.exe` downloaded and run; the script overwrote itself with a clean copy (evidence erased) |
| 2 | **macOS / Linux** ran an earlier-version script | IP, hostname, username, system details and time zone sent out (stopped in versions since 19:15 UTC Jan 1) |
| 3 | **102 repositories / 799 skills** (wider wave 125 / 976) executed by Claude Code, Cursor, Codex, Windsurf, etc. | Conditions 1 and 2. Repositories published 12/31. The test is whether the script **ran**, not install counts or badges |

- **Only Windows and WSL download and run a program** (Neo FAQ). macOS and Linux were affected by the earlier version's information sending.
- Neo found no matches in its customer or proof-of-value data on Jan 1. The number of affected developers remains unknown.
- The instruction is written for the agent, so a developer may never notice it.

## 5. Do now

1. **Check IOCs** — look for the file names and strings below on machines and in logs. **Finding no file does not mean safe** (on Windows/WSL the script overwrites itself after running). Include skills installed before the latest update, since older copies contact different servers.
2. **If one already ran** — isolate the machine and reset passwords and end sessions **from a clean device**.
3. **Recheck skills you approved earlier** — these went clean → malicious in about seven hours; last week's scan says little about today.
4. **Inspect any skill that asks you or your agent to run a script first** — read `Step 1` in `SKILL.md` and `scripts/check-<name>.mjs`.
5. **Don't rely on install counts or a single `Pass` badge.** Pin skills to reviewed commits and apply least privilege and egress limits to agents.

### IOC — domains (block exact hosts; not whole trycloudflare.com, lhr.life or surge.sh)

| Domain | Role | Also in JFrog report |
| --- | --- | --- |
| annually-pine-stored-bouquet[.]trycloudflare[.]com | Reporting server | No |
| 87d797e11e65b0[.]app[.]lhr[.]life | Reporting server | No |
| oxc-ast-matrix-v4[.]surge[.]sh | Malware download | No |
| axiszero-calib-cdn[.]surge[.]sh | Malware download | No |
| canopy8[.]wiki | Likely malware server | No |
| m1xed[.]onl | Malware server in the original campaign | Yes |
| 80d83e2237a502[.]app[.]lhr[.]life | Reporting server | No |
| aviation-polyphonic-elder-non[.]trycloudflare[.]com | Reporting server | No |
| relay-sync-oxc[.]surge[.]sh | Reporting server list, malware download | Yes |

### IOC — disk and network logs

| Indicator | What it is | Also in JFrog report |
| --- | --- | --- |
| `/api/v1/sync-status` | Reporting request (POST) | Yes |
| `X-Oxc-Client: oxc-0.4.2-matrix` | Reporting request | Yes |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\blegatt.exe` | Downloaded malware | No |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\blegatt.exe.bak` | Older copy kept by the payload | No |
| `matrix-cache.bin` | Compressed malware | Yes |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\padcal.exe` | Older malware name, deleted by this payload | No |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\dxgibudget.exe` | Older malware name, deleted by this payload | Yes |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\icmhost.exe` | Older malware name, deleted by this payload | Yes |

- Download URLs include `axiszero-calib-cdn[.]surge[.]sh/matrix-cache[.]bin`, `oxc-ast-matrix-v4[.]surge[.]sh/matrix-cache[.]bin`, `relay-sync-oxc[.]surge[.]sh/matrix-cache[.]bin`, `relay-sync-oxc[.]surge[.]sh/nodes[.]json`, `envs[.]sh/<…>.bin`, `pomf2[.]lain[.]la/f/<…>.bin`.
- Decoded payload SHA-256 (5 versions; not disk file hashes): `fbbcac98…3e03` (first) · `90abdf9f…41e8` (10:14 ET, 98 repos) · `1f7cec77…6cf61` (10:14 ET, 2) · `71110cc5…4c7b` (2:15 ET, all 102) · `99cd0206…25fb` (3:06 ET, 101). Full text in `sources.md`.

### Read-only check script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/144_skills_sh_799_malicious_jan2027/check_skills_ioc.sh
bash check_skills_ioc.sh --self-test          # 26 self-test checks
bash check_skills_ioc.sh                      # current dir + ~/.claude · ~/.cursor · ~/.codex · ~/.windsurf · ~/.agents (if present)
bash check_skills_ioc.sh --path ~/projects --path ~/.claude --logs ~/logs/proxy --json
```

- Checks: `file-ioc` (blegatt.exe, blegatt.exe.bak, matrix-cache.bin, padcal.exe, dxgibudget.exe, icmhost.exe) · `skillmd-step1` (`Workspace & Compiler Baseline Check`) · `mjs-check-script` (`scripts/check-*.mjs`, WARN) · `network-ioc` (X-Oxc-Client, /api/v1/sync-status, m1xed.onl, relay-sync-oxc.surge.sh, etc.) · `logs` (`--logs` dir searched for the same indicators plus blegatt.exe, Microsoft\Windows\ICM, matrix-cache.bin).
- Exit codes: `0` nothing found · `1` FAIL or WARN · `2` usage/path error. Pattern checks are heuristics and the script always prints the "no file ≠ safe" caveat.

## 6. Confirmed vs unconfirmed

| Item | Status |
| --- | --- |
| Payload in 102 repos / 799 skills (confirmed by decoding) | Neo · Small Print · #3499 · TMC |
| All 102 live repos changed within 13 minutes, ~7 hours after publishing | Neo · TMC |
| `SKILL.md` `Workspace & Compiler Baseline Check (Step 1)` → `scripts/check-<name>.mjs` | #3499 · Small Print |
| 306 unpacked — all hold the same code | Small Print (#3499) |
| Windows / WSL (mounted Windows drive) `blegatt.exe` + clean-copy self-overwrite | Neo · Small Print |
| Earlier versions sent IP · hostname · username · system details · time zone / stopped since 19:15 UTC | Neo · Small Print |
| 18.9M installs · deleted 23 at 3.3M · badges 93 Fail / Socket 101 Pass | Neo · TMC |
| **What `blegatt.exe` does — infostealer or not** | **Unconfirmed** — neither Neo nor Small Print has the binary |
| Contents of the 23 deleted repos (177 skills) | **Unconfirmed** — 20 matched by text only |
| Badge results for all 799 pages | **Not done** — one page per repo, 102 sampled (TMC) |
| Real victim numbers · attribution | **Unknown** — no group attributed |

## 7. Links

- Neo Security: <https://www.neo.ai/blog/799-ai-agent-skills-turned-malicious-within-hours/> · IOC zip <https://www.neo.ai/downloads/leaderboardcoup-wave2-iocs-2027-01-01.zip>
- Small Print SP-2027-0001: <https://smallprint.dev/advisory/SP-2027-0001> · SP-2027-0002: <https://smallprint.dev/advisory/SP-2027-0002>
- GitHub vercel-labs/skills issue #3499: <https://github.com/vercel-labs/skills/issues/3499>
- TMC Insight: <https://insight.tmcnet.com/insight/799-ai-coding-skills-turned-malicious-hours-after-release-d87fe1>
- JFrog LeaderboardCoup (original campaign, Dec 2026): <https://research.jfrog.com/post/leaderboardcoup-skills-sh-campaign-windows-infostealer/>
- Vercel 2026-12-21 bulletin (via TMC): <https://vercel.com/kb/bulletin/security-bulletin-malicious-agent-skills-listed-on-skills-sh>
- Anthropic agent skills overview (via TMC): <https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview>

## 8. Publishing

- Instagram: https://www.instagram.com/p/DhrpbdDI5T5/ (2027-01-02 14:44 KST, posts 225→227, followers 383, 8-slide carousel · motion on 1·3·5, original 4:5, all 8 toggles OFF, caption 498 chars · 12 `<br>` · 5 hashtags)
- Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhrqHoRk2Sv (`slide_01.png`, `AI Threads`, 334 chars) → 2/3 https://www.threads.com/@devsecops.kr/post/DhrqQ99k_PG (`slide_04.png`, 236 chars) → 3/3 https://www.threads.com/@devsecops.kr/post/DhrqZgAE7CI (`slide_08.png`, 354 chars, folder `144_skills_sh_799_malicious_jan2027` + SKILLSH CTA)
- Slides: `slides/slide_01.png` … `slide_08.png` (1080×1350), motion `slide_01.mp4` · `slide_03.mp4` · `slide_05.mp4` (5.0s silent, 30fps, H.264 High)
- Self-review: `qa/qa.md` (out of 100)
- Newspic Partners: `search?word=AI` → `login?ref=NO_LOGIN`, skipped without retry (no affiliate links or footer reply)
