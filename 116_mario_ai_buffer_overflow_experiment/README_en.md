# AI beats Super Mario Bros. in 56 seconds — an 86-line overflow in a 63-slot buffer experiment (2026-12-27)

[한국어](README.md) | [English](README_en.md)

Around 2026-12-24 a post on Reddit r/ChatGPT — "AI found a way to beat Super Mario Bros in under a minute" — drew wide attention. Replaying the input found with `ratnes`, the NES formal model Mikola Lysenko built together with Claude, reached the ending screen **from World 1-2 in 3,416 frames (0:56.839)**. This is a **TAS experiment run on a virtual console (a cycle-accurate formal model / emulator)**; it has **not been verified on a real NES console**. It is a different category from the human real-time world record (4:54.299).

> In one line: **when several screen updates landed in the same frame (four enemies defeated at once), the game's 63-slot internal update list overflowed to 86 slots; the controller button bytes were then executed as CPU instructions and the game jumped straight to the ending mode. This is not a newly found bug — it is a long-documented 63-byte buffer overflow revisited with AI-guided search, and it is unverified on real hardware.**

## At a glance

| Item | Detail |
| --- | --- |
| What | An input found with AI guidance replayed on a virtual console takes Super Mario Bros. from World 1-2 to the ending screen in 3,416 frames (0:56.839) |
| Cause | Same-frame updates (four enemies defeated: score, coins, bricks) pushed the game's screen update list (VRAM) from 63 slots to 86 → the `$0300` list overwrote `$0340` → Mario's state value left the jump table |
| Sequence | For 7 frames the two controller button bytes (`$06FC`) were executed as 6502 CPU instructions → `JMP ($008C)` to World 8, `JMP ($0086)` to ending mode (`$82EE`) |
| Input | Combos impossible on a real NES pad — up+down together for 7 frames, left+right together for 21 frames, 2P controller used |
| Verification | Replay in ratnes (cycle-accurate formal model) · Mesen 2.1.1 (RAM matches 4,976/4,976 frames) · FCEUX · NesHawk (BizHawk) |
| Real NES console | **Not verified** — source says "Not yet tested on a real console"; not on TASVideos; not a minimal-time proof (proven lower bound is 372 frames ≈ 6.2 s, unfinished) |
| Human record | Real-time Any% **4:54.299** (Niftski, 2026-10-31) — a separate category (TAS/ACE); the human record stands |
| New discovery? | The 63-byte buffer overflow and the first JMP mechanism were documented earlier (negative-seven, Kan18). AI was in the exploration / script-steering layer; the tool (ratnes) was built with Claude |
| Original project | https://github.com/mikolalysenko/ratnes · mechanism trace https://github.com/ntuaha/mario_speedrun_2026 |
| Fact-check & sources | [sources.md](sources.md) (cross-checked 2026-12-27) |
| DM keyword | `MARIO` |

## 6 steps for non-experts — what happened

1. **Five minutes normally, 56 seconds with AI** — a person takes close to five minutes for this game. Replaying the input AI found reached the ending screen in **56.8 seconds (3,416 frames)**. Strictly speaking, it is a replay of an AI-found input on a virtual console.
2. **Squeezing 86 lines into a 63-slot notepad** — the game writes its screen-update list into a **63-slot notepad**. When four enemies are defeated in the same frame, score, coin and brick updates pile up and the list becomes **86 lines**; 23 lines spill over and overwrite the neighbouring game data. That is the **buffer overflow**.
3. **The buttons were misread as instructions** — because of the overflowed value, Mario's state left the range of the jump table; for **7 frames the two controller button bytes were executed not as buttons but as instructions (6502 CPU opcodes)**. The **up+down simultaneous press**, impossible for a human hand, is part of that sequence.
4. **Straight to the ending, no boss** — those instructions jump through World 8 into ending mode. So the game skips every middle stage and goes from 1-2 straight to the ending screen. The time is **56.8 seconds**.
5. **Hold on — that is not a real console** — Reddit spread it as "AI beat the game", but this was run on a **virtual console** (cycle-accurate model / emulator) and **has not been verified on real NES hardware**. It is not on TASVideos, and it is not comparable to the human record of **4:54** (real-time).
6. **Bank apps and servers are the same** — one unexpected input opened a hole. A bank app, a car or a server will break the same way if odd input is not validated. That is why **input validation and bounds checks** are basic.

## Facts at a glance — virtual console TAS / real NES / human record

| Category | Detail | Status |
| --- | --- | --- |
| **Virtual-console TAS experiment** | Replay of the 3,416-frame (0:56.839) input file (`runs/mario-3416.fm2`) found with `ratnes`; 1-2 → ending mode | Confirmed — replay in ratnes, Mesen 2.1.1, FCEUX, NesHawk |
| **Real NES console** | Source: "Not yet tested on a real console" | **Unverified** |
| **Human real-time record** | **4:54.299** (Niftski, 2026-10-31, Any%) — a different category (TAS/ACE) on a separate leaderboard | Separate category; human record stands |
| **New bug discovery?** | The 63-byte VRAM buffer overflow is not new (documented by negative-seven in 2021); the first JMP mechanism was described earlier by Kan18/smb1 | Beware of overstatement |
| **AI's role** | A formal model and search tool built by Lysenko with Claude. AI worked in the exploration / script-steering layer, not inside the emulator ("mostly claude 5.6") | Per press reports |
| **Minimal-time proof** | No — proven lower bound is 372 frames (≈ 6.2 s), unfinished | Confirmed |
| **Routes** | World 2-1 route (~91 s) and World 1-2 route (0:56.839) published | Confirmed |
| **Role of simultaneous input** | The overflow itself came from same-frame updates. Up+down (7 frames) and left+right (21 frames) were used later, when the controller bytes were executed as instructions | Partial — phrase with care |

### Timeline (KST, per press and repository)

| Time | Event |
| --- | --- |
| 2026-12-19 | Mikola Lysenko publishes `ratnes`, a cycle-accurate NES formal model (built with Claude, Rattle language, MIT) |
| 12-22 | Buffer overflow found → 4:24.514 → 4:16 → 1:59 → 1:27.652 and further route shortening |
| Around 12-24 | Reddit r/ChatGPT post ("AI found a way to beat Super Mario Bros in under a minute…") + Mastodon `@nep` summary |
| 12-24~25 | World 2-1 route (~91 s) and World 1-2 route **3,416 frames = 0:56.839** published |
| 12-25 | Tech write-up (pasqualepillitteri.it and others) — notes unverified on real hardware, TAS, not a minimal-time proof |
| 2026-12-27 | The 116th card news was published. No real-NES verification, TASVideos entry or completed proof confirmed |

## 5 input-validation and boundary checkpoints for developers and security practitioners

The experiment recreates an old textbook case: **when a bigger-than-expected input lands in a small fixed-size list, the overflowing value can change the meaning of what comes next (an instruction or an address).** Applied to ordinary services, the same ideas are: (general concepts only; no exploit code)

1. **Enforce a length limit before writing (bounds check)** — check the length on every path that writes into a fixed-size buffer, list or array; fail closed rather than overflow silently. Prefer length-aware APIs and safe containers, and treat manual index/offset arithmetic as a code-review checkpoint.
2. **Do not put data and instructions in the same slot** — remove paths where user input or state bytes are interpreted as an instruction, pointer or index. Accept only a type/range/enum whitelist, and never pass untrusted input to `eval`, deserialization, templates, a shell or dynamic loading.
3. **Re-validate on the server input a client could not produce** — a combo no gamepad can press (up+down together) can still arrive in a network request. Do not trust UI or client-side validation; re-check schema, range and combinations at the API/server boundary.
4. **Never let an out-of-range value become the next index or pointer** — in state machines, jump tables and index arrays "the value is the position"; reject out-of-range values immediately (default deny). Keep assertions and invariants in release builds too.
5. **Test for automated exploration (fuzzing, AI) and log/limit odd input** — fuzz boundary values, simultaneous updates and odd combinations with property-based tests and keep them as regression tests. Add request size and rate limits, logs and alerts for abnormal repetition or bulk updates, and a safe failure path (exception, connection close).

> The lesson is less "AI is scary" than **one small boundary can become a whole bypass**. Validate at the server and boundary, with whitelists, and fail closed.

## Confirmed · unconfirmed (as of 2026-12-27)

**Confirmed**
- `ratnes` released 2026-12-19 (built with Claude, MIT). Mario 3,416 frames = **0:56.839**, `runs/mario-3416.fm2`.
- Mechanism (1-2 route trace): at frames 3342–3343 enemy defeats, score, coin and brick updates collide → the screen update list `$0300` of 63 slots overflows to 86 (`$0340` overwritten) → frame 3448 Mario state 40 → 3449 leaves the jump table → frames 3450–3456 execute `$06FC` (P1/P2 button bytes) as instructions every frame → `JMP ($008C)` → `$82A0` World 8, `JMP ($0086)` → `$82EE` ending mode.
- The input file contains combos impossible on a real pad: left+right for 21 frames, up+down for 7 frames, 2P controller.
- Verification scope: ratnes, Mesen 2.1.1 (RAM matches all 4,976 frames), FCEUX, NesHawk replay.
- Human real-time Any% best **4:54.299** (Niftski, 2026-10-31) is a different category.

**Unconfirmed · overstatement to avoid**
- **Not verified on a real NES console** ("Not yet tested on a real console"), not on TASVideos, **not a minimal-time proof** (proven lower bound 372 frames ≈ 6.2 s, unfinished).
- "AI (alone) discovered a new bug" is overstated/contested. ratnes is a tool built with Claude and AI sat in the exploration/script-steering layer; the 63-byte buffer overflow and the first JMP mechanism were documented earlier by negative-seven and Kan18.
- "Left+right simultaneous input causes the buffer overflow" is only partly true: the overflow came from same-frame updates; simultaneous direction input was used later, when the controller bytes were executed as instructions.
- The original Reddit post could not be fetched directly (403); title and author were confirmed through mirrors and translations. Score and comment counts are not used.

## Sources

- Cross-check table and claim-by-claim verdicts: [sources.md](sources.md)
- Original project: https://github.com/mikolalysenko/ratnes (including `runs/README.md`)
- Mechanism trace: https://github.com/ntuaha/mario_speedrun_2026/blob/main/docs/faster-1-2.md
- Original Reddit post (confirmed via mirror): https://www.reddit.com/r/ChatGPT/s/gc2zHKuXA5
- Mastodon summary (2026-12-24 20:05): https://mstdn.ca/@nep/117844260629515756
- Tech write-up (2026-12-25): https://pasqualepillitteri.it/en/news/47024/claude-assisted-exploit-beats-super-mario-bros-57-seconds
- English summaries: https://www.eyerys.com/articles/timeline/how-ai-helped-finish-super-mario-bros-under-90-seconds-and-cut-three-minutes-best-time · https://aifrontierpost.com/articles/mario-ace-ratnes-formal-nes-model-video-dec24/
- Community reaction: https://digg.com/ai/cab1j2bn · https://www.speedrun.com/smb1/forums/brkwf
- Earlier research: https://negative-seven.github.io/smb1explained/ · https://negative-seven.github.io/smb1ace/ · Kan18/smb1

## Slides (7 · 1080×1350 · cover is a still PNG)

| Slide | No. | Title | Content |
| --- | --- | --- | --- |
| [1](slides/slide_01.png) | Cover | AI beats Super Mario in 56 seconds | Pixel ending scene (`THANK YOU MARIO!`), chip `AI 게임 실험` |
| [2](slides/slide_02.png) | 1 | 5 minutes normally, 56 seconds with AI | Person 5 min vs AI 56 s |
| [3](slides/slide_03.png) | 2 | 86 lines in a 63-slot notepad | Three lines spilling out of the 63-slot sheet (`86줄`) |
| [4](slides/slide_04.png) | 3 | Buttons misread as instructions | D-pad with ▲▼ pressed at once → `>_ 명령` terminal |
| [5](slides/slide_05.png) | 4 | Straight to the ending, no boss | `1-2` flag → dotted line → `THANK YOU MARIO!` castle |
| [6](slides/slide_06.png) | 5 | Hold on, not a real console | Virtual console (✓ experiment confirmed) vs real console (✕ not yet verified) |
| [7](slides/slide_07.png) | 6 | Bank apps and servers are the same | Input-filter door (normal input passes, only odd input slips through a cracked hole) + `MARIO` note |

## DM

Leave **`MARIO`** in a comment on the Instagram post and this summary and the practical checklist come to you by DM.
