# "AI Out of the Chat Window" — December 2026's Big Three: phone approvals, chip design, lab conjectures

[한국어](README.md) | [English](README_en.md)

Three AI announcements landed in the same week (Dec 17–21, 2026). All three point the same way: **AI is leaving the chat window and doing work outside it.** Google lets you approve agents from a phone (Antigravity Mobile), OpenAI opened a chip-design model to invited companies (GPT-Ada), and Anthropic published hundreds of genomics conjectures with a grant program (Claude Conjectures).

> One-line summary: all three **keep a human approval and verification step**. What can be approved and by whom, where data goes, and not treating pre-experiment claims as facts — those are the practical points of this week.

## At a glance

| Item | Google Antigravity Mobile | OpenAI Voyager · GPT-Ada | Anthropic Claude Conjectures |
| --- | --- | --- | --- |
| Announced | 2026-12-21 | 2026-12-21 | 2026-12-17 (updated 12-18) |
| In one line | Approve remote and cloud agents from your phone | First model for invited companies and research organizations only | Open catalog of conjectures mined from public genomic data + up to $100M in grants |
| Access | Personal Google accounts on all plans (Remote Agents: Free, AI Plus, Pro, Ultra) · eligible Gemini Team / Workspace accounts with remote features opt-in by admin (off by default) · **Gemini Enterprise not supported** | **Invitation only** — not included in ChatGPT Plus, Pro or Business; approved Enterprise workspaces only; no individual applications | Catalog is public. Grants for researchers at academic/nonprofit institutions (with institutional approval) with Claude Enterprise or Team |
| Devices / regions | Android 14+, iOS/iPadOS 26+ · not available in the EEA, UK or Switzerland | — | — |
| Key numbers | encrypted WebRTC · QR pairing · biometrics/screen lock on by default | 64-bit RISC-V core: 90% met all criteria, 5.0× average throughput · GDPx 37.1 vs 15.6 | Tens of thousands of candidates → several hundred published · $120,000 cash + $100,000 credits per project |
| Status / caution | Released 12-21 on the app stores | Price, public release date and independent reproduction not published; partner quotes are early results in the announcement | Conjectures are **claims not yet confirmed by experiment** — some will be false or already known |
| Practical doc | [`ai_agent_rollout_checklist.md`](ai_agent_rollout_checklist.md) | Same doc, section 2 | Same doc, section 3 |
| DM keyword | `AIBIG3` | `AIBIG3` | `AIBIG3` |

- Carousel: `slides/` (9 slides, 1080×1350; slides 1 and 3 are silent MP4)
- Caption: `caption.txt` · Threads copy/live links: `threads.txt` · BGM suggestions: `bgm.txt`

---

## 1. Google Antigravity Mobile — approving agents from a phone (2026-12-21)

- Official blog: <https://antigravity.google/blog/antigravity-mobile/>
- Official docs: [Antigravity Mobile overview](https://antigravity.google/docs/mobile/overview/) · [Remote Control](https://antigravity.google/docs/remote-control/) · [Mobile workflows and UI](https://antigravity.google/docs/mobile/workflows/) · [Get started](https://antigravity.google/docs/mobile/getting-started/) · [Product page](https://antigravity.google/product/antigravity-mobile/)
- Checked and captured live on 2026-12-26 20:14–20:17 KST (`raw/ag_*.png`, `shots/ag_hero.png`)

### What shipped
- Native Android, iOS and iPadOS app sharing **account state, conversation history and the agent harness** with the desktop Antigravity App, Antigravity CLI and web dashboard.
- Opens to a unified dashboard grouped by status (Pinned, Unread, Running, Idle) or project, with `Needs you` and `Archived` filters.
- Two execution modes:
  - **Remote Agents** — autonomous work in an isolated, Google-managed cloud sandbox. Connect GitHub repos/branches, follow live tool calls, tests, `localhost` previews and browser-subagent frames. No need to keep a laptop awake.
  - **Remote Control** — direct connection over **encrypted WebRTC** to your workstation's Antigravity desktop app, Googlebook or CLI host. Pair with the built-in QR scanner or an `antigravity.google.com` `/r/` or `/remote/` link.
- On the phone: **approve or deny terminal commands** (desktop and remote sessions), `Watch live` → `Take control`/`Hand back` on browser-subagent cards, inspect diffs and test results, answer clarifying questions, send mid-task follow-ups.

### Plans, accounts and devices (per docs)
| Item | Details |
| --- | --- |
| Android | Android 14 (API 34)+ (phones, foldables, tablets) |
| iOS / iPadOS | iOS/iPadOS 26+ (iPhone, iPhone Duo, iPad) |
| Accounts | Personal Google accounts + eligible **Gemini Team / Google Workspace pay-as-you-go** accounts. Remote features must be **enabled by an admin in the Gemini Admin Console (off by default)**. **Gemini Enterprise accounts are not supported on mobile** (desktop app, CLI, IDE extensions only). |
| Remote Control | All personal plans. Work accounts: admin enablement + host Antigravity App **2.40.0+** or CLI **1.5.28+** |
| Remote Agents | Free, Google AI Plus, Pro, Ultra (higher limits/model access on Pro/Ultra). Work accounts with Hosted remote agents enabled. **GitHub repo connections and OAuth Marketplace plugins require a personal Google account** |
| Regions | Same as Antigravity except **the EEA (all EU member states, Iceland, Liechtenstein, Norway), the UK and Switzerland**. There, desktop, web, IDE and CLI remain available |
| Not on mobile | The file tree, terminal and Git UI are desktop-only; live voice mode is not available on mobile |

### Security defaults (per docs)
- Remote Control sessions are protected **by default with biometrics or device screen lock** (`Require authentication` under Settings > Connected machines / Connected Machines). Turning it off requires a fresh biometric, passcode or screen-lock check.
- Pairing via built-in QR scanner or `/r/`/`/remote/` link. Hosts show status badges (Locked, Offline, Reconnecting…).
- Notifications fire only when an agent is blocked or finished, and **sensitive details are redacted on locked screens**.
- If an organization disables Remote Control by policy, reverse tunnels are blocked and remote handoff options are disabled.
- Optional: Antigravity Apps on Google AI Pro/Ultra personal accounts can publish to Google Cloud Run (up to 10 no-cost apps per Google Cloud Starter Tier project, `.cloud.run` domains).

### Where launch coverage and the docs disagree (unverified)
- 9to5Google (12-21) and Android Headlines (12-21) reported **iOS Workspace support as "coming soon"**; the official docs list Workspace accounts on Android, iOS and iPadOS (with remote features opt-in by an admin).
- Android Authority (12-21) said iPhone users "need a Google AI Pro or Ultra plan to have access to remote agents"; the official docs say Remote Agents is available across **all personal plans including Free**.
- → The table above follows the **official docs**. Verify the actual app store rollout and account eligibility on a device.

---

## 2. OpenAI Voyager · GPT-Ada — a model for invited companies only (2026-12-21)

- Announcement: <https://openai.com/index/voyager/>
- OpenAI Help Center: [Requesting access to Voyager for your organization](https://help.openai.com/en/articles/20001760-requesting-access-to-voyager-for-your-organization)
- Checked and captured live on 2026-12-26 20:17 KST (`raw/openai_voyager_*.png`)

### Program and access
- **OpenAI Voyager** gives companies and research organizations early access to frontier capabilities; in some cases OpenAI researchers run experiments on a partner's behalf with models still in development.
- The first model is **GPT-Ada** (named after Ada Lovelace).
- Help Center: **invitation-only**. "Does my ChatGPT Plus, Pro or Business plan include Voyager? **No.**" ChatGPT and Codex access is limited to **approved Enterprise workspaces**; there is no public application for individuals, and registering interest does not guarantee an invitation.
- Announcement: "We're starting OpenAI Voyager with a small group of these companies and research organizations." Customers can use GPT-Ada in **Codex, through the OpenAI API and through partner platforms**. OpenAI plans to bring new models/capabilities to Voyager partners and many of them to broadly available models later.
- Coverage: The Next Web (12-21) — "The public and ChatGPT subscribers will not get the model." Axios reported both OpenAI and Anthropic floated selling access to unreleased frontier models to partners, and some firms see the pitches as coercive (separate context).

### Partners and early results (vendor-provided numbers)
| Area | What the announcement reports |
| --- | --- |
| Chip design | From a written spec, GPT-Ada designed a **64-bit out-of-order RISC-V (RV64GC) CPU core** from scratch within a fixed area limit. At maximum reasoning effort, **90% of designs met all three criteria** and beat the reference core on every held-out workload. Average **estimated throughput 5.0×** (GPT-6.3 Astra passing designs 2.1×, GPT-6.2 Astra 1.6×). The simulated core boots Linux and passes a memory test. |
| Chip benchmark | **GDPx** (SemiAnalysis) chip-design score **37.1** in persistent mode vs Claude Fable 5.2 15.6 (Max reasoning). |
| Kernel optimization | Kimi K3.1-Pro on NVIDIA GB300 NVL72 (72 GPUs/rack) and AMD Instinct MI355X (8 GPUs/server). SemiAnalysis-validated benchmarks suggest cutting a **$100M hardware bill to as little as $28M**. Training next-gen models for AMD MI455X and NVIDIA Vera Rubin kernels. |
| Animation & games | Blender rally-car 3D scene (480 road-surface checks per second per tire, 12 audio tracks generated in code); CRITTERZ Island turned into a playable Unreal Engine game; top score on Higgsfield's code-based video-generation benchmark. |
| Robotics | 50 real/simulated tasks; vase from a 3D printer (~73 minutes across four sessions, 58-second video); piano "Dance of the Sugar Plum Fairy": 12 of 59 notes wrong at first → all 59 correct in under 20 minutes. |
| Physical engineering | Mazda collaboration: design cutting simulated CX-5 **drag by 9.3%**. Diode **PCB Gym** placement/routing benchmark: best score, more than 2× the best competitor model. Laptop designed from scratch in 3D. |
| Forecasting | Backtest on 824 ForecastBench questions: **14.5% lower error** than market/community consensus. |
| Software engineering | One engineer built a JavaScript engine (jillclimb) in two days: **375,000+ lines** of code and tests (excluding blank lines), 99,162 tests, 88 messages / 2,130 words from the engineer (178 messages / 4,157 words total), ~70 agents at a time, 3,000+ agent-hours, 12,000 vCPU-hours. |

### Safety and caveats
- OpenAI says GPT-Ada went through safety, security and alignment testing including external evaluators and reached **"Critical" for cybersecurity and "High" for biological/chemical capabilities and AI self-improvement** under its Preparedness Framework. Access is granted for specific use cases depending on the partner's problem.
- **Not published / unverified**: price, public release date, independent reproduction. The figures above are from the announcement and "SemiAnalysis-validated" benchmarks; partner quotes (AMD's Alex Starr, Shopify's Tom Pritchard, etc.) are early testimonials in the announcement.

---

## 3. Anthropic Claude Conjectures — hundreds of conjectures from genomics (2026-12-17, updated 12-18)

- Announcement: <https://www.anthropic.com/conjectures>
- Checked and captured live on 2026-12-26 20:18–20:20 KST (`raw/anthropic_*.png`)

### What was published
- Over **two months**, the molecular biology team and **teams of Claude agents** analyzed **publicly available genomics data** to produce **tens of thousands of candidate discoveries**; a curated list of **several hundred** is now the **Claude Conjectures** open catalog. A grant program of **up to $100 million** starts alongside it.
- Examples: genetic codes read **eight letters at a time** instead of three; a previously overlooked gene active in the human brain; naturally occurring gene editors; RNA splicing in human cells possibly linked to postviral autoimmune disease; a new family of shark olfactory receptors.
- **"Conjecture"** = a statement supported by strong evidence but **not yet confirmed by experiment**; more developed than a hypothesis and refined by human scientists. Each entry gives a claim, evidence, why it matters and ideas for further research.
- The announcement is explicit: "**Some will undoubtedly prove false; others may already be known to scientists.**"
- In-house tests: preliminary evidence supporting four (a new family of RNA-guided DNA-cutting enzymes named **FRIDGE**, a bacterial enzyme that puzzled scientists for 50 years, a DNA-cutting enzyme in corals, and possibly the first "self-splicing" proteins in animals), reported in a **preprint** posted the same day.

### Method
- Teams of thousands of Claude agents given only high-level guidance, organizing themselves into coordinating and specialist roles.
- **Genome gazing**: feed Claude up to **64,000 letters of raw DNA** and ask it to find noteworthy patterns without specialist software.
- Anthropic's protein/DNA database **mgdb** (a public connector) and an open-source shape-comparison tool **VIA-align**.
- Review loop: other agents critique, check novelty against literature, attempt to reproduce, grade importance, post to a forum, then human scientists challenge and refine.

### Grant terms (per announcement)
| Item | Details |
| --- | --- |
| Size | Up to $100M; **one grant per conjecture** |
| Initial award | **$120,000 in cash** (includes up to $20,000 indirect costs) + **$100,000 in Claude credits** through the AI for Science program (12-18 update: credits are *in addition to* the cash) |
| Eligibility | Academic or nonprofit affiliation with institutional approval; **Claude Enterprise or Team plan** (including Claude Team plan for scientists) |
| Application | Form beside each conjecture; **no fixed deadline**; review starts the first week of January |
| Additional funding | Grantees who share progress publicly within six months (paper, preprint or public dataset) can apply for more; unused indirect costs may be repurposed toward research |
| Results | Labs design and run experiments and **own the results**. Anthropic has no say over publication but asks for public results (including null results) within six months |

---

## 4. Practical / security checklist

→ **[`ai_agent_rollout_checklist.md`](ai_agent_rollout_checklist.md)** (Korean) covers:

1. **Remote agent approval authority** — which account types can use Antigravity Mobile (Enterprise unsupported), Workspace admin policy (off by default), host app 2.40.0+/CLI 1.5.28+, keeping biometrics/screen lock on, lock-screen notification redaction, scope of terminal approvals and browser-subagent handoff.
2. **Data boundary for invitation-only models** — Voyager eligibility (not in Plus/Pro/Business; approved Enterprise workspaces), contract/usage terms (stricter than standard policies), approved use cases, logging for high-risk capabilities.
3. **Validating AI conjectures** — label as pre-experiment claims, check evidence/preprints/falsifiability, grant eligibility and terms, result ownership and publication.

---

## 5. Confirmed / unconfirmed

### Confirmed (official pages checked live 2026-12-26 20:14–20:20 KST)
- **Google**: Antigravity Mobile released 12-21 (blog, docs). Android 14+, iOS/iPadOS 26+; personal accounts and eligible Gemini Team/Workspace accounts (remote features opt-in by admin, off by default); Gemini Enterprise unsupported on mobile; EEA/UK/Switzerland excluded; Remote Control over encrypted WebRTC with QR pairing and biometrics on by default; Remote Agents cloud sandbox; terminal approve/deny; browser-subagent control; locked-screen notification redaction; work-account host version requirements.
- **OpenAI**: Voyager announced 12-21; first model GPT-Ada; invitation-only (not in Plus/Pro/Business); five partners; RISC-V 90% / 5.0× / GDPx 37.1 vs 15.6; kernel $100M → $28M (SemiAnalysis-validated); JS engine numbers; Preparedness Framework ratings.
- **Anthropic**: Claude Conjectures published 12-17, updated 12-18; tens of thousands of candidates → several hundred; definition of conjecture; four in-house tests with preliminary evidence and preprint; grants of $120,000 + $100,000 credits, one per conjecture, no deadline, review starts the first week of January.

### Unconfirmed / conflicting
- Voyager price, public release date and independent reproduction — **not published**.
- Antigravity Mobile **iOS Workspace support**: docs say supported; launch-day coverage (9to5Google, Android Headlines) says "coming soon". Android Authority's claim that iPhone Remote Agents need AI Pro/Ultra conflicts with the docs (all personal plans).
- Truth of the catalog conjectures — pre-experiment claims; some may be false or already known (the announcement says so).
- Partner/vendor numbers are not independently reproduced yet.

---

## 6. Sources

**Official**
- Google Antigravity Blog — Introducing Google Antigravity on Android and iOS (2026-12-21): <https://antigravity.google/blog/antigravity-mobile/>
- Google Antigravity Docs — Antigravity Mobile overview: <https://antigravity.google/docs/mobile/overview/>
- Google Antigravity Docs — Remote Control: <https://antigravity.google/docs/remote-control/>
- Google Antigravity Docs — Mobile workflows and UI: <https://antigravity.google/docs/mobile/workflows/>
- Google Antigravity Docs — Get started with Antigravity Mobile: <https://antigravity.google/docs/mobile/getting-started/>
- OpenAI — Introducing OpenAI Voyager (2026-12-21): <https://openai.com/index/voyager/>
- OpenAI Help Center — Requesting access to Voyager for your organization: <https://help.openai.com/en/articles/20001760-requesting-access-to-voyager-for-your-organization>
- Anthropic — Introducing Claude Conjectures (2026-12-17, updated 12-18): <https://www.anthropic.com/conjectures>

**Independent coverage**
- 9to5Google — Google releases Antigravity app on Android and iPhone (2026-12-21): <https://9to5google.com/2026/12/21/google-antigravity-android-iphone/>
- Android Authority — Google rolls out Antigravity mobile app for Android and iOS (2026-12-21): <https://www.androidauthority.com/google-antigravity-mobile-app-3748845/>
- Android Headlines — Google Launches Antigravity App on Android, iOS (2026-12-21): <https://www.androidheadlines.com/2026/12/google-antigravity-mobile-app-android-ios.html>
- Tom's Hardware — OpenAI Voyager debuts for AI-assisted chip design (2026-12-21): <https://www.tomshardware.com/tech-industry/artificial-intelligence/openai-voyager-debuts-for-ai-assisted-chip-design-and-the-next-generation-of-game-development-amd-and-epic-games-among-first-customers-using-new-gpt-ada-model>
- The Next Web — OpenAI opens its unreleased GPT-Ada model to select partners via Voyager (2026-12-21): <https://thenextweb.com/news/openai-voyager-gpt-ada-unreleased-model-partners-axios>
- The Verge — OpenAI's new 'Voyager' program will give businesses early access to its new AI models (2026-12-21): <https://www.theverge.com/ai-artificial-intelligence/1060112/openais-new-voyager-program-will-give-businesses-early-access-to-its-new-ai-models>
- BBC — Anthropic offers $100m in grants to test AI-generated biology (2026-12-18): <https://www.bbc.com/news/articles/cq8e00j065nro>
- Scientific American — Claude mined genetic data for possible discoveries (2026-12-17): <https://www.scientificamerican.com/article/claude-mined-genetic-data-for-possible-discoveries-anthropic-is-asking-scientists-to-help-test-them/>
- The Verge — Anthropic's AI Claude has made thousands of biological 'discoveries' it needs human scientists to check (2026-12-18): <https://www.theverge.com/ai-artificial-intelligence/1059029/anthropic-claude-conjectures-biology-hypotheses>
- WIRED — Anthropic Wants to Solve Biology. It Needs Scientists' Help (2026-12-17): <https://www.wired.com/story/anthropic-wants-to-solve-biology-it-needs-scientists-help/>
- SiliconANGLE — Anthropic launches Claude Conjectures biology catalog with up to $100M in grants (2026-12-17): <https://siliconangle.com/2026/12/17/anthropic-launches-claude-conjectures-biology-catalog-with-up-to-100m-in-grants/>
- Engadget — Anthropic Puts Up $100 Million For Scientists To Test Possible AI Biology Discoveries (2026-12-18): <https://www.engadget.com/2350237/anthropic-puts-up-100-million-for-scientists-to-test-possible-ai-biology-discoveries/>

**Newspic Partners**: checked once on 2026-12-26 (`partners.newspic.kr/search/searchWord?word=AI`) — redirected to the login page (`login?ref=NO_LOGIN`), so skipped without retry (no affiliate link).

---

## 7. Files in this folder

| File | Description |
| --- | --- |
| `README.md` · `README_en.md` | This document |
| `ai_agent_rollout_checklist.md` | Practical/security/verification checklist (remote approval authority · data boundary for invitation-only models · AI conjecture validation) — Korean |
| `slides/` | 9 carousel slides (1080×1350) — includes `slide_01_cover.mp4` (6.5 s, silent), `slide_03_three_ways.mp4` (12 s, silent), `threads_cover.png` |
| `caption.txt` | Instagram caption (Korean, 499 chars, five hashtags, `AIBIG3` CTA) |
| `threads.txt` | Threads three-post copy + live links |
| `bgm.txt` | Two BGM suggestions for the Instagram app |

*Prepared 2026-12-26. Patch levels, contract terms and plan eligibility change — check the official docs again before rollout.*
