# Skip the all-nighter and sleep? The "Big Sleep Theory" put to the math in a December 23 arXiv paper

[한국어](README.md) | [English](README_en.md)

A meme that started in China — **"The Big Sleep Theory"** ("don't study AI all night; sleep and use the next model when it arrives") — was turned into a mathematical model by researchers at NUS and SUTD in Singapore, using 34 historical price series. The paper appeared on arXiv on **December 23, 2026**. Its conclusion is not "sleep blindly" but **"know when to wake up."** When the price of the same capability halves every 2.5 months, a 12-month model-tied job started after a 4.4-month nap finished in **7.9 months**. A team that slept the whole 12 months finished in **12.6 months — the slowest of all**.

> One-line summary: **You may wait only for "AI-tied" work that does not carry over to a new model, and only when it takes more than about seven months with today's tools. Problem definitions, data and evaluations — portable work that carries over — should start now, especially if you face competition.**

## At a glance

| Item | Detail |
| --- | --- |
| Paper | *The Big Sleep Theory: When to Sleep in the Era of AI?* — Zhiyang Liu (NUS) · Rui Zheng (SUTD), equal first authors |
| Publication | **arXiv:2612.38354v1** [cs.AI], 2026-12-23 05:15:58 UTC, 36 pages, CC BY 4.0 (preprint, not yet peer-reviewed) |
| Links | https://arxiv.org/abs/2612.38354 · https://arxiv.org/html/2612.38354v1 · https://arxiv.org/pdf/2612.38354v1 |
| Key numbers | Price halves every **2.5 months** (34 price histories, 119 price drops). 12-month tied job: start now **12.0 months**, nap 4.4 months then start **7.9 months**, sleep all 12 **12.6 months (slowest)** |
| Practical threshold | **Wait only for AI-tied work that takes more than about seven months with today's tools.** Paper Table 4: 7.2 months (3.6 months if working time is expensive) |
| Start today | Problem definitions, data, evaluation tables, scaffolds and skills — start now. Racing competitors may take the lead while you sleep |
| Limitation | A **counterfactual backtest** replaying past price paths — not a randomized experiment, not a guarantee of future savings |
| DM keyword | `BIGSLEEP` |

## Four steps for non-specialists

1. **It started as a meme** — In China, people joked that AI improves so fast you should skip studying overnight, sleep well, and use the new model when it comes out. On December 12, Feng Ji, producer of *Black Myth: Wukong*, wrote that the time AI saves should go to a walk; Anthropic co-founder Jack Clark said to get some sleep over Christmas. On December 17, Claude Code developer Boris Cherny said he sometimes defers a feature by a month or two.
2. **The spaceship analogy is the "wait calculation"** — Like the 1944 story *Far Centaurus*, people who leave later on a faster ship can arrive first. Gottbrath et al. (1999) calculated that a computer doubling every 18 months makes waiting worthwhile for any computation longer than about 26 months; Ethan Mollick brought the idea to AI in 2024.
3. **The paper simulates three teams** — In a world where the same capability halves in price every 2.5 months, who finishes a 12-month job and when? A team that naps 4.4 months wakes to a new model that cuts the remaining work to 3.5 months and finishes in **7.9 months**; the team that sleeps all 12 months finishes in **12.6 months**, the latest.
4. **What kind of work matters most** — Work that does not carry over to a new model (like retraining weights) can be worth waiting for. Problem definitions, data and evaluation tables that carry over to any model get later, not earlier, if you wait.

## The paper's three teams (Figure 1a · 12-month tied work, κ=0)

| Team | Strategy | Finish time | Cost (completion month + 1 × work months) |
| --- | --- | --- | --- |
| A | Early Bird — start now | 12.0 months | 24.0 |
| B | Sleeper — nap 4.4 months, wake for the new model | **7.9 months** (4.4 + 3.5) | 11.4 |
| C | Oversleeper — sleep all 12 months | **12.6 months** (12 + 0.6) | 12.6 (κ=0) · 13.2 (κ=1) |

- Figure 1a simulates 100,000 futures from historical release rates and 119 price drops, then draws the one closest to the median.
- On portable work (θ=0, Figure 1b, κ=0), A takes 6.6 months, B 6.8 and C 12.6 — **A is fastest**.

### Where the meme differs from the paper — "Team C sleeps 12 months and finishes in 3 weeks"

A popular Korean summary makes Team C sound like the winner: sleep 12 months, then finish in 3 weeks (0.6 months). That drops the 12 months of waiting. The paper's Oversleeper takes **12.6 months in total**, the latest of the three and the most expensive (12.6 / 13.2). The slides and this document state the correction: "Sleep all 12 months and it takes 12.6 months — the slowest."

The paper also does not "prove" the meme: it is a mathematical model (Theorems 1–3) plus a **counterfactual backtest on 34 historical price series**. The authors state: "the theory is right for some work, but only for a limited time: a smart sleeper knows when to wake up" and "not a randomized test … not a guarantee of future savings."

## Numbers verified directly from the paper

| Item | Value |
| --- | --- |
| Price halving time | **2.5 months** (95% interval 2.2–2.8 months), monthly growth g=0.28. 34 price histories, 119 drops (Epoch AI 14 · Aider 12 · SWE-bench 8) |
| How prices fall | In steps: about every 3.8 months a 53% cut (price to 47%) → step monthly saving g_J=0.14 (one month of waiting saves about 14% of tied work) |
| 12-month tied work (θ=1) | A 12.0 months / B 7.9 months / C **12.6 months (latest)** |
| Backtest on 34 histories | The release rule captures **71–82% of the best hindsight savings** on tied work vs 27–47% for a fixed-date rule; "not worse than starting now" in 92%. Median completion time for 12-month tied work shortened by 37% |
| Always waiting for the next model | A 1-month job takes 4.6× longer, a 4-month job 50% longer; break-even around 8 months; a 12-month job 19% faster |
| Competition (race) | On portable work, a team that sleeps alone loses to an earlier starter; both end up starting early, so excess effort burns up the prize. A release makes the race hurry portable work but barely changes tied work |
| Limitations | Counterfactual replay of past price paths — not a randomized test, no guarantee of future savings. Prices are held flat after the last observation, some periods use prices after the test start, and the gain on Aider code-editing history is only 23% |

## Work classification — AI-tied vs portable

| Type | Carries over to a new model? | Examples (paper §2 Table 1 · §5) | Strategy |
| --- | --- | --- | --- |
| **AI-tied work** (tied, θ=1) | No — trained weights, fixed hardware | Domain-model fine-tuning, robot policy training, pretraining | Wait if it takes more than **7.2 months** with today's tools (3.6 months if working time is expensive) |
| **Portable work** (θ=0) | Yes | Problem statements, verified proofs, data, evals, scaffolds (prompts · tools · workflows), skills | **Start now** (more so under competition) |
| Half-tied work (θ=0.5) | Partly | — | Threshold 13.9 months (κ=0) / 4.7 months (κ=1) |

## The seven-month playbook checklist

From §6 Table 4 and §6.1. Using price as the measure, the threshold for tied work is **7.2 months** (κ=0), or **3.6 months** if working time is expensive (κ=1). Other measures: METR task length 4.9 / 2.4 months, SWE-bench unresolved rate 10.8 / 5.4 months. The paper's summary: "about seven months (five on METR's faster measure, eleven on SWE-bench's slower one)."

- [ ] **① Wait only for AI-tied work longer than seven months** — Work that takes 7+ months with today's tools and does not carry over to a new model (weight training, fine-tuning, robot policies, pretraining). Teams with expensive working time use 3.6 months.
- [ ] **② Data, evals and problem definitions start today** — Portable work (problem statements, verified proofs, data, evals, scaffolds, skills) starts now. Measured lock-in for scaffolds is θ≈0 (using a conservative 0.25), so its threshold rises to 23.3 months (κ=0): effectively "start now."
- [ ] **③ If you are racing, a competitor takes it first** — On portable work, a team that sleeps alone loses to an earlier starter. Under competition, starting today beats waiting.
- [ ] **④ "Seven months" is not a universal number** — Price basis 7.2 months, METR 4.9, SWE-bench 10.8, half-tied 13.9, expensive working time 3.6. Recompute with the measure and cost structure your team actually uses.
- [ ] **⑤ Read the limitation with the result** — This is a replay of past price paths, not a randomized experiment, and it does not guarantee future savings. The release-timing rule beat a fixed-date rule (71–82% vs 27–47% of the best hindsight savings), but real team decisions were not controlled.

> As the paper concludes: **"The theory is right for some work, but only for a limited time: a smart sleeper knows when to wake up."**

## Confirmed · Unconfirmed

**Verified in the primary paper**
- arXiv:2612.38354v1, 2026-12-23 05:15:58 UTC, 36 pages, Zhiyang Liu (NUS) · Rui Zheng (SUTD), equal first authors.
- 34 price histories and 119 price drops, 2.5-month halving (95% CI 2.2–2.8), Figure 1a (A 12.0 · B 7.9 · C 12.6), Figure 1b (A 6.6 · B 6.8 · C 12.6), Table 4 thresholds (7.2 / 3.6 months; METR 4.9 / 2.4; SWE-bench 10.8 / 5.4; scaffold 23.3 / 5.2; θ=0.5 13.9 / 4.7; data/eval/skills start now).
- The authors' own limitation statements (counterfactual replay, not a randomized test, no guarantee of future savings).

**Cross-checked in secondary sources**
- Meme timeline: Oct 2026 Chinese "big water / big dish / big sleep" memes → Dec 12 Feng Ji → Dec 15 Jack Clark → Dec 17 Boris Cherny, Thibault Sottiaux, Wang Gaofei → Dec 18 Ethan Mollick quote → Dec 23 arXiv paper → Dec 26–27 press coverage and Korean community spread.
- Feng Ji's original post did not contain the phrase "Big Sleep Theory" (readers added the name); he suggested spending AI-saved time on walks, meeting people or idling.

**Unconfirmed / not in the paper**
- The paper does not guarantee actual future prices, model releases or team decisions.
- The meme summary "Team C sleeps 12 months and finishes in 3 weeks, so it wins" contradicts the paper.
- Korean translations of tied/portable vary by outlet ("모델 바인딩형·구속형·모델 종속형" / "이식 가능·이전 가능·전이 가능"); this material uses "AI에 묶인 일 / 그대로 옮겨지는 일" consistently.

## Sources

- **Primary**: Liu & Zheng, *The Big Sleep Theory: When to Sleep in the Era of AI?*, arXiv:2612.38354v1 (2026-12-23) — https://arxiv.org/abs/2612.38354 · https://arxiv.org/html/2612.38354v1 · https://arxiv.org/pdf/2612.38354v1
- Related work cited by the paper: A. E. van Vogt, *Far Centaurus* (1944) · Gottbrath et al. (1999), arXiv:astro-ph/9912202 · Ethan Mollick, "The lazy tyranny of the wait calculation" (2024-01-16) · Daniel Paleka, LessWrong (2025-01-07) · Boris Cherny X post (2026-12-17) https://x.com/bcherny/status/2133385146942529738 · 36Kr (2026-12-21) https://eu.36kr.com/en/p/4120443324682242
- **Secondary cross-checks**: ChainCatcher (2026-12-26) https://www.chaincatcher.com/ko/article/2315564 · PANews (2026-12-26) · TechFlow (2026-12-26) · Namuwiki "대수면 이론" https://namu.wiki/w/대수면%20이론 · Tistory summary (2026-12-21) https://skyjwoo.tistory.com/entry/ai-great-sleep-theory
- Full slide-by-slide fact check and meme-correction log: [sources.md](sources.md); v2 real-capture background notes: [sources_v2.md](sources_v2.md)

## Files in this folder

- `README.md` · `README_en.md` — paper summary and playbook checklist (this document)
- `sources.md` — primary/secondary source comparison, meme-vs-paper corrections, slide-by-slide evidence
- `sources_v2.md` — v2 real-capture background mapping (arXiv PDF 288 dpi, 36Kr, Namuwiki) and contrast measurements
- `caption.txt` — Instagram caption (432 characters, `BIGSLEEP` CTA)
- `threads.txt` — Threads 3-part copy (`AI Threads` topic tag)
- `slides/` — final seven cards (`slide_01.mp4` v1 cover motion, `slide_02.png`, `slide_03.mp4`, `slide_04.png`, `slide_05.mp4`, `slide_06.png`, `slide_07.png`) plus static PNGs (`slide_01.png`, `slide_03.png`, `slide_05.png`)
