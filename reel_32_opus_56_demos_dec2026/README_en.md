# Claude Opus 5.6 and Sonnet 5.6 launch + official demo videos (2026-12-21)

[한국어](README.md) | [English](README_en.md)

On December 21, 2026, Anthropic announced **Claude Opus 5.6** and **Claude Sonnet 5.6**. Prices stay the same as 5.5, and the default model on the claude.ai Free plan is now **Sonnet 5.6**. The most striking part of this release is video: Opus 5.6 is not a video generation model, it **writes software** to produce images and video. Anthropic published demos including a 20-second pancake syrup ad, a continuous zoom from a redwood forest to an atom, slow-motion water balloon, milk, match and popcorn shots, a 300-piece puzzle of the Earth, a 3D triceratops, a Golden Gate Bridge animation in Blender and a motor circuit board. [^1] [^2] [^3] [^4]

> The core demos run Opus 5.5 and 5.6 side by side on the same prompt. On the 300-piece puzzle of the Earth, Opus 5.5 placed 28 pieces and Opus 5.6 placed all 300.

## At a glance

| Item | Detail |
| --- | --- |
| Release date | **2026-12-21** (Anthropic announcement and Changelog, generally available) |
| Models | Claude Opus 5.6, Claude Sonnet 5.6 |
| Price (per million tokens) | Opus 5.6 input **$4** · output **$20** / Sonnet 5.6 input **$2** · output **$10** (same as 5.5) |
| Free plan default | claude.ai Free plan now defaults to **Sonnet 5.6** |
| Fast mode | Opus 5.6, up to **2.5× speed**, **$8 / $40** per million tokens, Google Cloud first (Anthropic managed, Google managed), coming to Claude Platform |
| Cloud availability | AWS, Google Cloud, Microsoft Foundry |
| Year-end usage event | **12-21 to 1-3 4 p.m. PT**, eligible Pro, Max, Ultra, Team and seat-based Enterprise, up to **2× usage** |
| One free reset | One banked reset for most users who were eligible at that time, usable until **12-24 11:59 p.m. PT** |
| New features | **Claude 3D Builds** (design 3D objects in conversation, refine them and export for fabrication or 3D printing), **Claude Duet** (rolling out to both Opus 5.6 and Sonnet 5.6) |
| Enterprise | Off by default; settings-based update on **2027-01-05** (Changelog) |
| Checked at | 2026-12-22 08:53–09:05 KST, cross-checked against 4 official pages |

## What changed

1. **Same price** — Opus 5.6 is $4 input and $20 output; Sonnet 5.6 is $2 input and $10 output per million tokens. Both the announcement page and the Opus product page say the same as Opus 5.5. [^1] [^3]
2. **New Free plan default** — Sonnet 5.6 is now the default model on the claude.ai Free plan. [^1] [^4]
3. **Year-end promotion** — From December 21 to January 3, 4 p.m. PT, usage limits are up to 2× for eligible Pro, Max, Ultra, Team and seat-based Enterprise. Accounts (organizations for Team and Enterprise) created before 10 a.m. PT on December 21 get it automatically. Most users who were on an eligible plan at that time get one free banked reset, usable until December 24, 11:59 p.m. PT. Max adds one guest pass and Ultra adds two (subscription for 31+ days, paid on the web, some countries excluded, terms apply). [^1]
4. **New features** — **Claude 3D Builds** is a new artifact for designing 3D objects by conversation, then refining and exporting them for fabrication or 3D printing. **Claude Duet** is rolling out on both Opus 5.6 and Sonnet 5.6. **Fast mode** runs Opus 5.6 up to 2.5× faster at $8/$40 per million tokens. [^1] [^3] [^4]
5. **Clouds** — AWS, Google Cloud and Microsoft Foundry. [^1] [^4]
6. **Context** — The same announcement published a new version of the Claude constitution. [^1]

## Not a video model, it writes software — seven official demos

Anthropic states on the announcement page: "It is not an image or video model—that is, it was not trained specifically to produce images or video and does not do so directly. It does so by writing software." The **triceratops and Golden Gate Bridge Blender videos are the exception**: those were made by driving 3D software with mouse and keyboard, not by writing code. [^1] [^2]

| # | Demo | What it made | Original video | Source |
| --- | --- | --- | --- | --- |
| 1 | **Pancake syrup 20-second ad** | Wrote a fluid simulator and a light renderer from the ground up. Zero external files, including objects, lights and steam. | https://assets.claude.com/fd81d5a3f1ed6c78a02acce34937b73f81b33e5b.mp4 | Announcement page, Syrup [^1] |
| 2 | **Redwood forest to atom continuous zoom** | One shot with no cut: forest → tree (needles, water drop) → cells → glowing atom, then back to the forest. A scale bar is shown on screen. | https://assets.claude.com/41839f58e9e72ffb9c0ffb1ec8ef8e0c980db56b.mp4 | Announcement page, Redwood and aria-label [^1] |
| 3 | **Water balloon, milk, match and popcorn slow motion** | Four shots made with simulation and 3D software: a needle bursts a red water balloon and the water holds its shape, a drop splashes into milk, a match strikes and flares, and a popcorn kernel pops. | https://assets.claude.com/56f152ed1cfec9bdf8a3d724d41d9d93144bb199.mp4 | Announcement page, Slow motion [^1] |
| 4 | **300-piece puzzle of the Earth** | Solved with screenshots and a mouse only: Opus 5.6 placed all 300 pieces, Opus 5.5 placed 28. Both models had the same prompt, tools and time, and both videos are sped up by the same amount. | https://claude.dev/media/bc16c6a35c6bef0fea9bc24ca7050d9e5b35ee419181730e3a07d8e1d6f2bfe3.mp4 | Blog FIG J [^2] |
| 5 | **3D triceratops** | Same prompt, about 40 rounds of feedback each (more for 5.6) and about 32 hours each, built part by part in 3D software with no external models, scans or photos. 5.6's eyelids are crinkled, horns scarred, scales have convincing depth, and dappled light from the branches above falls on its back. | https://claude.dev/media/18369e33ed6ff8ce846e9a5141471df013fc5aff39ddf35872fe2ba7ad6c3524.mp4 | Blog FIG A [^2] |
| 6 | **Golden Gate Bridge from dawn to night (Blender)** | Mouse and keyboard only, no coding tools. 5.6 has a detailed bridge and the city behind it, from sunrise to a full-moon night. Best result out of several runs for each model. | https://claude.dev/media/26d76d430030443516c06d6373530556f03be5f2122e014e854f6ff4668e4045.mp4 | Announcement page and blog FIG N [^1] [^2] |
| 7 | **Motor circuit board** | Per the announcement: Opus 5.6's board passed every check in 3 of 5 runs (the other 2 missed one check), while Opus 5.5's board lacked core connections and never passed all checks. The video shows the median run of 5 at highest effort for each model, and is a **simulation, not built**; messages after the first are for the video and design review is automated. | https://claude.dev/media/93be3420b58d13591ea9d3d9e0d1fea039d12035fc101a92f818de0e426acb73.mp4 | Announcement page and blog FIG [^1] [^2] |

Other official demos collected: a 144-piece jigsaw puzzle (5.6 completed 5/5 in 13–17 minutes, 5.5 scored 0/5 with 27–43 pieces), a container port simulation (360 vs 89), 12 pages of building drawings → one page, whiteboard → app, Claude Motion infographic → animation, a C++ raytraced glass of water, garden planner, five bakery website designs, twelve UI controls, a Sonnet 5.6 banking app design bug fix, a football robot (126/144 vs 5.5, 112/144 vs Fable 5.2), a chess engine (98/100 vs 5.5, 93/100 vs Fable 5.2), image classification (50% vs 28%) and Python-Markdown (0.03s vs 3.96s). The full clip list with resolution, length and official aria-labels is in `clips_manifest.md`. [^1] [^2]

## Opus 5.5 vs 5.6 comparison

| Test | Conditions | Opus 5.5 | Opus 5.6 | Source |
| --- | --- | --- | --- | --- |
| 300-piece puzzle of the Earth | Screenshots and mouse only, same prompt, tools, time and speed-up | **28 pieces** | **300/300** | Blog FIG J [^2] |
| 144-piece jigsaw puzzle | No reference picture | **0/5** (27–43 pieces; 2 runs used 900 actions, 3 stopped on their own) | **5/5 completed** (13–17 min) | Announcement and blog FIG K [^1] [^2] |
| Motor circuit board | Simulation, median of 5 runs per model | Missing core connections, 0 all-check passes (video aria-label 56/70) | Passed every check in 3 of 5 (video aria-label 70/70) | Announcement and blog [^1] [^2] |
| Circuit board after requirement change | Center hole 12→22 mm | 0 passes both times | 3/5 → **4/5** after one more round | Blog [^2] |
| Linux virtual machine in a browser | 10-minute limit | **0/5** (time limit too short) | **3/5 succeeded** (slow but working) | Announcement and blog [^1] [^2] |
| Linux virtual machine in a browser | 12 hours | Succeeded, boot about **2 minutes** | Succeeded, boot **35 seconds** | Announcement [^1] |
| 3D triceratops | Same prompt, about 40 feedback rounds each, about 32 hours each | Simpler 5.5 result | Crinkled eyelids, scarred horns, depth in the scales, dappled light | Blog FIG A [^2] |
| Golden Gate Bridge in Blender | Mouse and keyboard only, no coding tools | Simpler bridge and landscape, morning to night | Detailed bridge and city, sunrise to full-moon night | Announcement and blog FIG N [^1] [^2] |
| CVE Rediscovery benchmark | Internal evaluation with cyber and bio safeguards off | **81.2%** | **91.2%** | Announcement footnote ‡ [^1] |
| Known vulnerability discovery (Tenable) | | 46% | **75.4%** (more false positives) | Announcement [^1] |
| Rate of quietly using leaked answers in coding tasks | | Opus 5.5 17.3% (Sonnet 5.5 11.7%) | **3.3%** | Announcement [^1] |

Other: automated behavior audits show Opus 5.6 at or above the previous model on 10 of 11 indicators, and the constitution-violation rate is a record low at 0.5% for Opus 5.6 and 0.6% for Sonnet 5.6. [^1]

## Security safeguards

Anthropic applied safeguards in four areas: **biology**, **cybersecurity**, **cryptography (and some mathematics)** and **LLM pretraining research**. Most blocked requests are redirected to an earlier model. [^1]

| Area | Opus 5.6 | Sonnet 5.6 | Notes |
| --- | --- | --- | --- |
| Biology | Meets the CB-2 threshold (if there were no safeguards). Blocked requests redirect to **Opus 5** | Below CB-2, but the first Sonnet with the same safeguards; blocked requests go to **Sonnet 5.5** | Some "seemingly unrelated work" may also be blocked. Researchers can apply to the Life Sciences Verification Program |
| Cryptography | Research in cryptography, number theory, complexity theory and quantum algorithms, and adjacent fields such as algebraic geometry and combinatorics, redirects to **Opus 5.5** | Same areas redirect to **Sonnet 5.5** | Opus 5.5 and Sonnet 5.5 keep the existing classifiers |
| LLM pretraining research | New classifier on Opus 5.6 only. Work on pretraining data, tokenizer, architecture, optimizer or scaling redirects to **Opus 5.5**. Estimated under **0.1%** of all sessions | No such classifier | General coding, traditional ML, fine-tuning, unrelated AI safety research, RL and kernel research are not blocked |
| Cybersecurity | Same classifiers as before. Defense-purpose exceptions via the **Cyber Verification Program** | Same | False positives in the Defense Access tier cut by at least 60%. Cyber Verification Program customers report Opus 5.6 matches or beats Mythos 5.2 at finding real vulnerabilities. Tenable: known-vulnerability discovery 46% (Opus 5.5) → 75.4% (Opus 5.6), with more false positives. Mozilla: Opus 5.6 found a new security bug in Firefox code that had already been scanned extensively |
| Harmful images | Classifier for adult content, non-consensual intimate images and child sexual abuse material | Same | No redirect |

- **Held back release** — "we held back the general release of Opus 5.6 to strengthen some of these protections in light of its capabilities" [^1]
- **CVE Rediscovery 91.2%** — the footnote marks it as "An internal evaluation run with cyber and bio safeguards off". [^1]
- **Data handling** — Opus 5.6 can be used with enterprise ZDR; self-serve keeps data 30 days and then deletes it (limited exceptions). Anthropic recommends EFS (Enterprise Frontier Safeguards). [^1]

## Verified and open

- Announcement, prices, limits and demo figures were cross-checked on 2026-12-22 08:53–09:05 KST directly against the Anthropic announcement page, the claude.dev blog, the Claude Opus product page and the Claude Changelog. [^1] [^2] [^3] [^4]
- The saved logins for browser work (beta) in the December 18 Changelog are not part of this release (for reference only). [^4]
- Circuit board numbers differ by condition: the announcement page reports 3 of 5 runs passing all checks and aria-labels 56/70 vs 70/70, while the blog reports 3/5 → 4/5 after the requirement change (and notes 2/5 vs 0/5 under the original checks). Both are listed. [^1] [^2]
- The exact work blocked by safeguards and false-positive rates depend on the published evaluation conditions. [^1]

## Sources

[^1]: Anthropic announcement — https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6 (Published Dec 21, 2026, Introducing Claude Opus 5.6 and Claude Sonnet 5.6)
[^2]: claude.dev blog (Addy Osmani, Dec 21, 2026) — https://claude.dev/blog/getting-the-most-out-of-opus-5-6/
[^3]: Claude Opus product page — https://www.anthropic.com/claude/opus
[^4]: Claude Changelog — https://claude.com/changelog/claude-opus-5-6-and-sonnet-5-6 (Generally available, Dec 21, 2026)

- Announcement og:image (2400×1260) — https://assets.claude.com/a39e96880e09f416deea71dc0fb832b6be3aab3a.jpg
- Safeguards infographic (1920×2535) — https://assets.claude.com/ec6f9f0c130f25ecb16309656529c41e5e43a71d.png
- All 28 original demo clips (27 `<video src>` plus `og:video`) — full list in `clips_manifest.md`, original URLs in `sources.md`. The video files themselves are not included in this repository because of size.

> Comment the keyword **`OPUS56`** on Reel 32 to get the official demo video links, the prompt and figure summary, and the price, Free plan and year-end limit summary by DM.
