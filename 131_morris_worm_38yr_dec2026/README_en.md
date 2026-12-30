# MORRIS — The Morris Worm's Original Source Code, Recovered After 38 Years (1988 → 2026)

[한국어](README.md) | [English](README_en.md)

> **Published in the 06:00 KST slot on 2026-12-31** — Instagram: <https://www.instagram.com/p/DhlmTpJI1Ll/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhlnC81EziZ) → [2/3](https://www.threads.com/@devsecops.kr/post/DhlnWjyEySp) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhlnv8mE3Q8) · comment DM keyword **`MORRIS`**.

On 2 November 1988 the Morris Worm knocked out the Internet. For 38 years, no researcher and no textbook had ever seen its **original source code**. On 28 December 2026, **Sebastian Garcia (`eldraco`)** of Stratosphere Laboratory presented the original source and files at 40C3 (40th Chaos Communication Congress) and released them through the Internet Archive: a package of roughly 300 files, including six backup versions of the worm. This is the companion write-up for card-news post 131.

## At a glance

| Item | Detail |
| --- | --- |
| Primary source | [Hunting for the Worm. The recovery of the Morris Worm's original source code, after 38 years](https://www.stratosphereips.org/blog/2026/12/26/hunting-for-the-worm) — Sebastian Garcia, 2026-12-28 |
| Talk | [40C3 Day 2, 2026-12-28 20:00–21:00 CET (54 min)](https://events.ccc.de/congress/2026/hub/en/event/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years/) · recording [media.ccc.de](https://media.ccc.de/v/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years) |
| Release | [Internet Archive `morris_worm_source_code_release`](https://archive.org/details/morris_worm_source_code_release) — uploaded 2026-12-27 by Jason Scott; `exp/thing.dir` 17 files + `morris_worm_source_code.tar` |
| The 38-year "original" | A single decompilation on the Purdue CERIAS FTP site. `crypt()` and two host functions emptied on purpose, missing network/routing code, **11 of 432 built-in passwords missing**, sendmail attack non-functional |
| Recovery | The same e-mail sent to 30+ people involved in 1988 → two magnetic tapes (a 9-track ½" reel, an 8mm data cartridge) kept in an anonymous organisation's trial-record boxes (about 2,000 cubic inches) → a copy, `morris.tgz` |
| Scale | **~300 files**, **six backup versions of the worm** (1988-10-15 to 11-02); `exp/thing.dir` inside `morris.tgz` holds 17 files |
| Backup password | Encrypted with Unix `crypt`; in November 1988 **Dean Krafft** at Cornell broke it without the password by guessing the first 8 bytes were `#include` (known plaintext, Crypt Breakers' Workbench). At the January 1990 trial the real password turned out to be **`simple`** |
| First buffer overflow | `fhack.c` (1988-10-07): a **536-byte request into a 512-byte `fingerd` buffer** — 400-byte NOP sled + 28 bytes of VAX `execve("/bin/sh")` + zeros + 24 bytes rebuilding a valid VAX call frame. **The first buffer overflow exploited in the wild** |
| Myth busted | "A 1/7 reinfection bug killed the Internet" — **wrong**. A 60,000-host 1988 simulation still collapses with the ratio set to **0/7** (every worm checks every time) |
| Real cause | A worm marked to "die" keeps attacking and needs **about 23 minutes** to actually die (15.5 min main-loop wait + 2–7 min password cracking). New infections arrived faster than old worms died |
| Practical checklist | [retry-storm-checklist.md](retry-storm-checklist.md) (Korean) — graceful shutdown, retry storms, backup restore, default passwords; read-only checks |
| DM keyword | `MORRIS` |

## 1. What everyone had been reading was one decompilation

- There is exactly one decompilation of the worm on the Internet (Purdue CERIAS FTP); every other copy is a copy of it.
- It is censored (`crypt()` and two host functions emptied on purpose), missing pieces (interface/route reading, host resolution, sendmail reply parsing), and broken on purpose (every password hash thrown away, 11 of 432 built-in passwords missing, sendmail attack cannot work).

## 2. The hunt

- The author wrote to more than 30 people from 1988 with the same opening: *"Hi. You don't know me, and this is going to sound weird, but I'm searching for the original source code of the Morris worm of 38 years ago."*
- Dead ends: Gene Spafford's tape had become unreadable; Mark Eichin and Keith Bostic did not have it; Phil Lapsley's three VAX `gcore` dumps lacked the text segment.
- Trial records held the lead: an anonymous organisation had two tapes (9-track ½" reel, 8mm cartridge) among trial papers that "fit in about 2,000 cubic inches". Only they could touch the originals, so they sent a copy: `morris.tgz`.
- The package held around 300 files — original binaries, the Berkeley decompilation, encrypted files, programs, articles, letters — and six versions of the worm from tar backups (15 Oct – 2 Nov 1988).
- The source code, binaries and files were released for the first time at the Internet Archive.

## 3. The lock and the password `simple`

- Backups were encrypted with Unix `crypt`. In November 1988 Dean Krafft at Cornell broke the encryption without knowing the password: C files start with `#include`, so the first 8 encrypted bytes had to be `#include`. Enough guessed letters rebuild the `crypt` machine (Crypt Breakers' Workbench).
- At the January 1990 trial, asked what the password had been, Robert Morris said *"It's in the dictionary."* The password was `simple`.

## 4. What the original code showed

- **`fhack.c` (1988-10-07)** — working remote `fingerd` exploit: 536 bytes into a 512-byte buffer (400-byte NOP sled, 28 bytes VAX `execve("/bin/sh")`, zeros, 24-byte call frame). First in-the-wild buffer overflow; also the first recorded NOP sled.
- **The worm hid inside its own code** — three `gcore` files captured at Berkeley at 20:51 on 2 Nov 1988 contained unexplained binary blocks: `sun3.o` and `vax.o`, XOR-obfuscated. With the first 10 bytes of the XOR function as key, six new binaries were recovered.
- **A second coder?** — 1,318 control statements look like one author, except the inner loop of `don.o` (a `crypt()` more than 10% faster than standard). The source's verdict: *"Maybe. We don't know… It is inconclusive."*

## 5. The 1/7 myth and the ~23 minutes

- Textbooks repeat that one copy in seven skipped the reinfection check, filling computers with worms. The team built a calibrated simulation of the 1988 Internet (60,000 hosts) and set the ratio to 0/7: **"The Internet still dies."**
- Why: when two worms meet, one is marked to "die", but it keeps attacking with its exploits and cracked passwords before quitting. It needs **about 23 minutes** to actually die.
  - Footnote (rough estimate): ~15.5 min waiting in the main loop (Donn Seeley, 1989) + password cracking ~2–7 min (271 accounts, ~18 guesses each ≈ 4,900 `crypt()` calls: ~2 min on a VAX 8600, ~7 min on a typical 1988 VAX-11/780 or Sun-3).
- *"The real bug was not the 1/7 ratio. The real bug was that the worm was doing too many things that took too long; meanwhile other worms got in, saturating the compromised hosts."*

## 6. From the 23 minutes to today's shutdown and retry settings

| Morris Worm, 1988 | Today's counterpart |
| --- | --- |
| A "die"-marked worm keeps attacking for 23 min | Long **graceful shutdown** / request draining lets new traffic and retries pile onto the same instance |
| Fixing the ratio to 0/7 still collapses the network | **Retry storms**: retries without exponential backoff, jitter, caps, retry budgets or `Retry-After` keep a struggling service alive in the worst way |
| "Why didn't he simulate it?" (1988) | Load- and failure-mode simulation before launch |
| Tapes became unreadable | **A backup only counts once restored** |
| Password `simple` | No default or dictionary credentials; use a secrets vault |

See [retry-storm-checklist.md](retry-storm-checklist.md) (Korean) for read-only checks that map these lessons onto current systems.

## 7. Unconfirmed and caveats

- **23 minutes is a rough estimate** (the source says so; based on 271 accounts).
- **Simulation**: calibrated to reproduce known outcomes of the real 1988 event, not a rerun of the actual Internet.
- **Scope of the Internet Archive release**: the blog describes a package of ~300 files; the public item's file listing shows the 17 `exp/thing.dir` files plus `morris_worm_source_code.tar` (150 KB). A blog comment argues the archive release is not complete compared with the package received (reader claim). The card news separates "~300 files / 6 versions = received package" from "original source code = released at the Internet Archive".
- **Anonymous organisation**: not named in the source ("I cannot name now because I don't have the authorisation"). A blog comment names Cornell University Library RMC; not confirmed by the source.
- **Second coder for `don.o`**: "inconclusive".
- **1988 infection share (e.g. ~10%)**: not stated in the blog body, so not used in the card news or caption.

## Sources

- Stratosphere Laboratory (Sebastian Garcia, 2026-12-28): <https://www.stratosphereips.org/blog/2026/12/26/hunting-for-the-worm>
- 40C3 Fahrplan: <https://events.ccc.de/congress/2026/hub/en/event/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years/>
- 40C3 recording: <https://media.ccc.de/v/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years>
- Internet Archive: <https://archive.org/details/morris_worm_source_code_release>
- Hacker News: <https://news.ycombinator.com/item?id=51095312> · <https://news.ycombinator.com/item?id=51096981>
