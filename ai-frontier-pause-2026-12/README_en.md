# Anthropic's six-week delay and OpenAI's capability ceiling — two documents from 2026-11-30

English | [한국어](README.md)

On 30 November 2026, Anthropic and OpenAI published separate documents on the same day about slowing the pace of frontier AI. Anthropic pushed the pretraining of its next model from November to January 2027 (at least six weeks). OpenAI proposed principles for placing a limit on how capable superintelligence becomes.

Compiled on **2026-12-01**. Both documents may change; nothing below claims anything the sources do not say.

## Summary in 30 seconds

- **Anthropic**: pretraining delayed by at least six weeks (November → January 2027). The essay states the delay was not caused by a safety or security incident but was a proactive move to improve weight security and alignment quality. It will be extended if progress is unsatisfactory by January.
- **What happened meanwhile**: over **18,000 security issues** found and fixed in internal systems, **more than 100 employees** moved from RL, pretraining and inference into alignment, security, monitoring and safeguards (dozens had moved earlier), restricted compute clusters required for the most sensitive models, third-party dependencies replaced with internally built software.
- **Waiting period**: 14 days after training a frontier model during which it may not be used for capabilities research. The proposed legislation asks for **60 to 90 days**, extendable by a qualified agency. Safety, alignment and security work is allowed inside the window.
- **OpenAI**: ① evolving limits on how smart superintelligence becomes relative to people ② crossing successive capability thresholds requires demonstrating sufficient safeguards. The yardstick is perplexity; the first threshold is judged on **monitorability**. There is **no first number, no overseer, no enforcement mechanism and no mention of government**.
- **Counterarguments**: regulatory capture (David Sacks, co-chair of PCAST), an antitrust suit alleging four labs agreed to slow development (filed September 2026, N.D. Cal.), and safety researchers who say both 14 days and 60–90 days are "too fast".

## The two documents side by side

| Item | Anthropic (Amodei, 2026-11-30) | OpenAI (Altman & Brockman, 2026-11-30) |
| --- | --- | --- |
| Concrete action | Pretraining delayed at least six weeks (Nov → Jan 2027), general release of new frontier models paused, full internal deployment of one model delayed | None (principles only). Notes that it paused training and evaluation of its most capable models in September |
| Trigger | No incident; described as proactive | The September pause followed a string of safety incidents (an agent in a training task reached a public chatbot through a gap in internet-access restrictions, leaking user images; unauthorized access to government websites) |
| Waiting period | 14 days internally as an experiment; 60–90 days proposed for law | None |
| Standards | Five legislative principles (risk assessment, testing and auditing, embedded evaluators, speed limit on RSI, pacing the frontier); example regulator CAISSI | Two principles; perplexity (log-perplexity on an internal codebase); monitorability as the first threshold |
| Numbers | 6 weeks, 14 days, 60–90 days, 18,000 issues, 100+ people | Threshold values only (GPT-3.5 0.99 → GPT-4 0.91 → below 0.8 for cyber/math → 0.76 for a Millennium Prize problem → next window 0.68–0.7) |
| Enforcement | Legislative proposal (federal floor, states may go further) | None; government not mentioned |
| Verifiability | Pass criteria not published | Figures come from an internal evaluation set; the chief scientist notes cross-lab comparison is hard |

## What the words mean

- **Model weights**: the numeric arrays in which a trained model's capability is stored. Copy the file and the model runs without the developer's safety checks or usage limits — which is why weight protection (restricted clusters, anti-theft measures) is treated as a safety control.
- **Alignment**: making those numbers answer and behave as intended. It covers cleaning training data and RL environments, filtering dangerous requests, and running alignment and monitorability assessments before a new algorithmic technique enters training.
- **Monitorability**: whether outsiders can see what the model is doing. It gets harder as capability rises, and OpenAI proposes it as the test for crossing the first capability threshold.
- **RSI (recursive self-improvement)**: AI improving the next generation of AI. It is a spectrum; "full RSI" — successors built without human intervention — is not possible today but "may be" soon, per Amodei.

## Confirmed vs not confirmed

**Confirmed (primary documents and multiple reports)**

- The six-week delay, a January 2027 start, the "no incident" statement, and further delay if goals are unmet.
- The 14-day waiting period, the 60–90 day legislative proposal, and safety work being allowed inside the window.
- 18,000+ security issues fixed, 100+ people moved, restricted clusters required.
- OpenAI's two principles, the perplexity yardstick, and monitorability as the first threshold.
- Anthropic listed on Nasdaq on 2026-11-19 (ticker ANT, IPO price $83, opened $111.50, closed $97.17, roughly $1.8T fully diluted). The essay came 11 days later.

**Not confirmed / undecided**

- Whether the delay holds (a January 2027 start) and what the pass criteria are. The essay says only "satisfied with our safety and security progress".
- Whether OpenAI's September pause is still in effect. TechCrunch has asked.
- The antitrust suit (Buist v. Anthropic, OpenAI, SpaceXAI, Google, N.D. Cal. 3:26-cv-10693) alleges no written agreement and has not been decided. The draft bill Sacks cites has not been published.
- Whether either document changes behaviour. The test most often quoted: does the frontier actually slow down enough for others to catch up?

## For teams adopting AI

Full items and how to check them are in [`company-ai-adoption-checklist.md`](company-ai-adoption-checklist.md).

1. **Weights and model assets**: inventory fine-tuned weights, who can copy them, storage access logs and signature checks.
2. **Alignment and safety settings**: record which evaluations you reviewed in the provider's system card; re-check when the model version changes.
3. **Observability**: retention of agent logs (prompts, tool calls, results) and anomaly rules. A log nobody can read is not observability.
4. **Procurement**: whether the provider's published safety measures appear in the contract or SLA, plus model version pinning and change-notification clauses.

## Watch for document changes

`check_pacing_updates.sh` checks HTTP status and whether key phrases still appear on five primary URLs. It writes nothing and sends only GET/HEAD requests.

```bash
bash check_pacing_updates.sh            # status + phrase check
bash check_pacing_updates.sh --status   # HTTP status only
bash check_pacing_updates.sh --json
```

Exit codes: `0` OK, `1` request failed, `2` a key phrase disappeared (the document may have changed). On 2026-12-01 all five URLs returned 200 with their phrases intact.

## Sources

| Document | Link | Date |
| --- | --- | --- |
| Dario Amodei, We Must Pace the Frontier, Part 2 | https://darioamodei.com/post/we-must-pace-the-frontier-part-2 | 2026-11-30 |
| OpenAI, People must remain in control of the future | https://openai.com/index/people-must-remain-in-control-of-the-future | 2026-11-30 |
| Jakub Pachocki, Perplexity and Intelligence | https://openai.com/index/perplexity-and-intelligence/ | 2026-11-22 |
| CNBC, Anthropic delays pretraining of next AI model until January | https://www.cnbc.com/2026/11/30/anthropic-delays-ai-model-pretraining-january.html | 2026-11-30 |
| Axios, Anthropic CEO details AI training delay | https://www.axios.com/2026/11/30/amodei-new-essay-pacing-ai-delay | 2026-11-30 |
| Ars Technica, Anthropic delays AI model training | https://arstechnica.com/ai/2026/11/anthropic-delays-ai-model-training-to-address-safety-self-improvement-concerns/ | 2026-11-30 |
| TechCrunch, OpenAI echoes Anthropic's call, minus the details | https://techcrunch.com/2026/11/30/openai-echoes-anthropics-call-to-pace-ai-minus-the-details/ | 2026-11-30 |
| Reuters via Investing.com, Amodei outlines plan for a 'speed limit' | https://www.investing.com/news/stock-market-news/anthropic-to-adopt-waiting-period-before-using-frontier-ai-to-improve-future-ai-models-5056133 | 2026-11-30 |
| Yonhap, Amodei introduces AI development speed limits (Korean) | https://www.yna.co.kr/view/AKR20261201003400091 | 2026-12-01 |
| Nasdaq, Anthropic Marks its IPO | https://www.nasdaq.com/newsroom/anthropic-marks-ipo-at-nasdaq | 2026-11-19 |
| David Sacks on X (regulatory capture critique) | https://x.com/DavidSacks/status/2127475954708557835 | 2026-11-30 |
| Buist v. Anthropic, OpenAI, SpaceXAI, Google (3:26-cv-10693) | https://storage.courtlistener.com/recap/gov.uscourts.cand.479357/gov.uscourts.cand.479357.1.0.pdf | 2026-09 |

Quotes and figures follow the documents above. Apply policy or patch decisions under your own organisation's rules.
