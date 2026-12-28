# How North Korean hackers used ChatGPT — WSJ's "one year of logs" analysis: fake video calls, AI-written malware, and AI-sorted stolen files (Reel 37 v3 · 2026-12-28)

[한국어](README.md) | [English](README_en.md)

On 2026-12-25 (US time), The Wall Street Journal reported that it had analyzed **data seized from a server tied to a North Korean hacking group** and found the operatives using US AI services (Gemini, ChatGPT, Claude, Grok) **across the whole scheme — from luring victims to building malware and sorting stolen data**. In Korea, etnews (2026-12-27 11:32) quoted the report. The seized data included **files of more than 1,400 victims**, **a year of the hackers' own internet history**, and **hundreds of AI conversation titles**. Across that year, Gemini was accessed on **121 days**, ChatGPT on **107**, Google AI Mode on **64**, Claude on **49**, and Grok on **39**.

> One-line summary: **They used AI to prepare fake video-call links and password-stealing code, and to pick out the money-making files from what they stole. When AI refused some requests, they posed as a company security officer to get around it. Anthropic and OpenAI said they shut down the related accounts.**

## At a glance

| Item | Detail |
| --- | --- |
| Report | WSJ, "North Korea's Hackers Used American AI to Steal Faces, Files and Crypto" — Sam Kessler and Emma Scott, 2026-12-25 (US). Korean citation: etnews, 2026-12-27 11:32 |
| Seized data | A server tied to a North Korean hacking group — **files of 1,400+ victims**, **a year of the hackers' web history** (2025.11–2026.11, 30,000+ web records), **hundreds of AI conversation titles** (some with content) |
| Days of access | Gemini **121** · ChatGPT **107** · Google AI Mode **64** · Claude **49** · Grok **39** (each service counted as one day even if several were used the same day; paid subscriptions included) |
| Use ① | **Fooling people** — preparing fake video-call links. They also built a tool that profiles victims' psychology to pick whom to impersonate (Symantec analysis cited by WSJ) |
| Use ② | **Building malware** — AI-written code that steals passwords and keys. They also asked AI directly whether the malware would be caught by antivirus |
| Use ③ | **Sorting stolen files** — picking the money-making information out of 1,400+ victims' files |
| Bypassing safeguards | When AI refused some requests, the hackers posed as a **company security officer (CTO)** to get around the refusal |
| Company responses | Anthropic and OpenAI: **shut down accounts tied to FaceStealer** earlier this year. Google spokesman: prohibits using its AI to facilitate cyberattacks. xAI: did not respond to a request for comment |
| FBI document | FBI IC3 FLASH **AC-111226-MS** (2026-11-12, TLP:CLEAR) — "900+ Tech Workers · $400M FaceStealer": **900+ victim webcam videos** seized by the FBI (public copy is redacted/blurred by the FBI) |
| Vendor material | Arctic Wolf Labs (2026-04-27, updated 09-03) — **fake Zoom meetings** and a **fake Teams SDK update (ClickFix)** used by BlueNoroff |
| Unconfirmed | Exact prompts (WSJ saw conversation titles and some content), Korean victim counts / direct Korean link, the exact relationship between the FBI's $400M estimate and this dataset |
| Verification date | 2026-12-27 KST (WSJ page, reprint screen, cross-reporting and official documents checked directly) |

## In plain words — what happened

1. **A year of logs came out of a hacker server** — The data WSJ seized from a server tied to a North Korean hacking group held files of 1,400+ victims, a year of the hackers' own internet history, and hundreds of AI conversation titles. Over that year, Gemini was accessed on 121 days, ChatGPT 107, Google AI Mode 64, Claude 49, and Grok 39 — each service counted as one day even when several were used on the same day.
2. **They used AI in three places** — ① Fooling people: preparing fake video-call links and profiling victims to choose whom to impersonate. ② Building malware: having AI write password-stealing code, and asking it "will this be caught by antivirus?" ③ Sorting stolen files: picking only what was worth money out of the files.
3. **When AI said no, they pretended to be a person** — After safeguards refused some requests (such as malware-style code), the hackers tried to get around them by claiming to be a company security officer (CTO) who had cleared it with legal and management.
4. **The companies shut the accounts down** — Anthropic and OpenAI said they had shut down accounts tied to FaceStealer earlier this year. A Google spokesman said the company prohibits the use of its AI services to facilitate cyberattacks; xAI did not respond. The FBI said in November it had disrupted FaceStealer infrastructure, but the server WSJ reviewed stayed online until Dec 12 and collected more than 50 new victims in its final week.

## The six real-material frames (Reel 37 v3)

The Reel is 1080×1920, 30fps, **29.2 seconds**, six cuts (4.8 s each, last 5.2 s). Every picture inside the frame is **real public material**, and the only overlay inside the frame is a tiny one-line source strip at the bottom. Still frames are in `slides/`.

| Cut | What is on screen | Material | Handling / note |
| --- | --- | --- | --- |
| 1 Cover (`slides/01_cover.png`) | `AI SECURITY` · **북한 해커가 / 챗GPT를 쓴 방법** (Korean headline) + WSJ headline clip (label, headline, subhead, date, byline, article photo) | WSJ 2026-12-25 → **tovima.com reprint screen** capture (photo KCNA/REUTERS) | wsj.com blocks automated access and is paywalled, so a full-text reprint page was captured. Strip says `원문 유료 · tovima.com 재수록 화면` |
| 2 ① WSJ analyzed a year of logs (`slides/02_ai_days_bars.png`) | Bar card: Gemini 121 days · ChatGPT 107 · Google AI Mode 64 · Claude 49 · Grok 39 (`2025.11–2026.11 · 30,000 web records`, footnote `WSJ 보도 수치 재구성`) | **Self-made** — figures cross-checked across TNW, Silicon Report, Cryptopolitan and Seoul Economic Daily English (all citing WSJ) | The original WSJ chart image was not available, so the bar card was rebuilt from the reported numbers and labelled |
| 3 ② Fooling people (`slides/03_fake_meeting.png`) | A **fake video meeting** captured from a real campaign (participant tiles, toolbar `Participants 4 · Chat · Reactions · Share · Security · More`) | Arctic Wolf Labs, "BlueNoroff Uses ClickFix, Fileless PowerShell, and AI-Generated Fake Zoom Meetings…" (2026-04-27, updated 09-03) **Figure 9** | Faces were **pixelated by the original publisher**; not altered or restored by us |
| 4 ③ Building malware (`slides/04_fake_sdk_clickfix.png`) | Fake Microsoft Teams meeting + ClickFix prompt (`Upgrade to latest SDK version if you're using the TeamsFx SDK…` · `Run this command on Terminal.` · `Bash` · `Copy`) | Same Arctic Wolf Labs report, **Figure 8** | 420×349 crop enlarged to 912×758. The `TeamsFx_API_KEY` values are decoy environment variables planted by the attacker (per the report) |
| 5 ④ Sorting stolen files (`slides/05_fbi_ic3_webcam.png`) | Page 1 of the FBI IC3 FLASH — header (`TLP:CLEAR` · `12 NOVEMBER 2026` · `FLASH Number AC-111226-MS`) · title `…Webcam Library of 900+ Tech Workers in $400M "FaceStealer" Crypto Theft Scheme` · **Figure 1** (thumbnails of 900 victim webcam videos) | FBI IC3 FLASH **AC-111226-MS** (2026-11-12, 7 pages), page 1 rendered from the PDF | US federal government work (distribution **TLP:CLEAR**). Faces were **redacted and blurred by the FBI** for public release |
| 6 ⑤ Hacking at AI speed (`slides/06_shutdown_and_check.png`) | WSJ paragraph capture with a cyan highlight — `Anthropic and OpenAI said they had shut down accounts tied to FaceStealer earlier this year…` | WSJ → tovima.com reprint screen capture | Short quotation with source. The highlight is a translucent box we drew (original text unchanged) |

### On-screen text ↔ evidence

| Cut | On-screen text (Korean) | Evidence |
| --- | --- | --- |
| 1 | 북한 해커가 / 챗GPT를 쓴 방법 · WSJ headline, subhead (1,400+ victims, $400M), byline, date | WSJ title/subhead/byline, TOVIMA reprint, TNW and Silicon Report citations |
| 2 | 해커 서버에서 확보한 흔적이에요 · 제미나이 121일·챗GPT 107일 접속이 남았어요 | Four outlets citing WSJ (121/107/64/49/39, 30,000+ web records) |
| 3 | AI로 가짜 화상통화 링크를 준비했어요 · 피해자 심리를 분석하는 도구까지 나왔어요 | WSJ (citing Symantec) — Calendly meetings swapped for fake links, victim psychology profiling tool. Arctic Wolf Figure 9 |
| 4 | 비밀번호 빼는 코드를 AI로 만들었어요 · 백신에 걸리는지도 직접 물어봤어요 | WSJ — keylogging-related Claude conversation titles; asking Google AI Mode whether the malware would be caught. Arctic Wolf Figure 8 |
| 5 | 피해자 1,400여 명의 파일 속에서 돈 되는 정보만 AI로 골라냈어요 | WSJ — AI-built tools sifted wallets and financially valuable data. FBI IC3 document (900+ webcams, $400M) |
| 6 | 오픈AI와 앤스로픽은 계정을 차단했어요 · 우리 회사는 AI 속도만큼 막고 있나요? | WSJ paragraph, TNW cross-check. The last line is interpretation/a question |

## Figures verified

| Item | Value | Note |
| --- | --- | --- |
| Victim files | **1,400+ victims** | WSJ subhead and body (TNW · Silicon Report) |
| Web records | **30,000+**, 2025.11–2026.11 | Silicon Report (citing WSJ) |
| AI conversation titles | **Hundreds** | Some include content (WSJ) |
| Gemini | **121 days** | TNW · Silicon Report · Cryptopolitan · Seoul Economic Daily English |
| ChatGPT | **107 days** | Same four outlets |
| Google AI Mode | **64 days** | Silicon Report · Cryptopolitan · Seoul Economic Daily English (all citing WSJ) |
| Claude | **49 days** | Same four outlets |
| Grok | **39 days** | Same four outlets |
| FBI FaceStealer | **$400M+ stolen over 18 months** · **900+ webcam videos** seized | DOJ press release (2026-11-12) · FBI IC3 FLASH. FBI estimate, not a tally of the WSJ dataset |
| After the FBI takedown | Server still online until Dec 12; **50+ new victims** in the final week | WSJ · TNW |

## Practical checklist

- [ ] **① Control what goes into AI** — DLP, browser policy and an internal AI gateway so employees do not paste passwords, API keys or customer data into chatbots and coding assistants.
- [ ] **② Know your AI accounts and logs** — separate work and personal accounts; check which AI services are in use and whether usage logs (conversation titles, access history) are retained.
- [ ] **③ Treat incoming video-call / meeting links with suspicion** — verify external meeting links (Calendly, Zoom, Teams) against official calendars and domains; report "SDK update" or "paste this command into a terminal" requests before running anything.
- [ ] **④ Assume AI-built malware and keep detection current** — keep EDR, antivirus definitions and script-execution policies (PowerShell, macros) up to date, and review alerts for abnormal script runs.
- [ ] **⑤ Have a person compare AI-sorted output with the original** — if AI can "pick only what is worth money", do not trust automated AI classification or summaries on our side without checking the source.
- [ ] **⑥ Check your handling of AI account shutdowns and terms** — know what your process does when an AI provider shuts down related accounts.

> This checklist is general guidance drawn from the reporting and official documents. Priorities and actual actions should follow your organization's security policy.

## Confirmed · Unconfirmed

**Confirmed in reporting and documents**
- WSJ (2026-12-25, Sam Kessler and Emma Scott) title, subhead, byline and body paragraphs — checked via the full-text reprint screen on TOVIMA.
- Access days 121/107/64/49/39, 30,000+ web records (2025.11–2026.11), 1,400+ victims — TNW · Silicon Report · Cryptopolitan · Seoul Economic Daily English.
- Three uses of AI (fake video-call links, password-stealing code, filtering stolen files), CTO impersonation to bypass refusals, Anthropic/OpenAI account shutdowns, Google/xAI responses — WSJ · TNW.
- FBI IC3 FLASH AC-111226-MS (2026-11-12, TLP:CLEAR) title, figures and Figure 1 — the PDF itself. Cross-checked with the DOJ press release (2026-11-12).
- Arctic Wolf Labs Figures 8 and 9 — report body and captions.

**Unconfirmed / caveats**
- **Exact prompts are not public.** WSJ saw conversation titles and some content/quoted translations. No prompts were invented for the Reel or caption.
- **Korean victim counts and any direct link to Korean victims** are not in the reporting.
- **$400 million** is the FBI's estimate of theft over 18 months, not a tally of the WSJ dataset.
- WSJ says there is no evidence linking FaceStealer to the October Binance theft.
- **Cuts 1 and 6 use the tovima.com reprint screen, not wsj.com** (automated access blocked, paywall). The on-screen strip says so.
- **Cut 2's chart is self-made.** The original WSJ chart image was not available; the bar card was rebuilt from the reported figures and labelled "WSJ 보도 수치 재구성".
- **Cuts 3 and 4 are from Arctic Wolf Labs' 2026-04-27 report** (the same BlueNoroff campaign as FaceStealer); cut 5's FBI IC3 document is dated 2026-11-12.
- Faces in cuts 3 and 5 are **as pixelated/blurred for public release by Arctic Wolf and the FBI**. We did not alter, restore or enlarge them. No other leaked personal data (emails, phone numbers, names) appears.
- **Rights**: WSJ and Arctic Wolf captures are **short screen captures with source attribution for news reporting/commentary**. FBI IC3 and DOJ documents are US federal government works (public). Full capture originals and rights notes are in [sources_v3.md](sources_v3.md).

## Sources

- **WSJ original** (2026-12-25, Sam Kessler and Emma Scott): <https://www.wsj.com/tech/cybersecurity/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto-64824c5b>
- **WSJ full-text reprint (TOVIMA)**: <https://www.tovima.com/wsj/north-koreas-hackers-used-american-ai-to-steal-faces-files-and-crypto/>
- **etnews** (2026-12-27 11:32): <https://www.etnews.com/20261227000066>
- **The Next Web** (2026-12-26): <https://thenextweb.com/news/north-korean-hackers-facestealer-us-ai-chatbots-wsj>
- **Silicon Report** (2026-12-26): <https://www.siliconreport.com/north-korean-hackers-used-chatgpt-gemini-to-steal-crypto-wsj-reports>
- **Cryptopolitan** (2026-12-26): <https://www.cryptopolitan.com/gemini-tops-north-korean-hackers-ai-logs/>
- **Seoul Economic Daily English** (2026-12-26): <https://en.sedaily.com/business/2026/12/26/north-korean-hackers-used-chatgpt-gemini-to-steal-crypto>
- **FBI IC3 FLASH AC-111226-MS** (2026-11-12, TLP:CLEAR): <https://www.ic3.gov/CSA/2026/261112.pdf>
- **US DOJ press release** (2026-11-12): <https://www.justice.gov/opa/pr/justice-department-announces-actions-disrupt-north-koreas-massive-theft-cryptocurrency>
- **Arctic Wolf Labs** (2026-04-27, updated 09-03): <https://arcticwolf.com/resources/blog/bluenoroff-uses-clickfix-fileless-powershell-and-ai-generated-fake-zoom-meetings-to-target-web3-sector/>
- **Per-cut URLs, collection dates, hashes and rights**: [sources_v3.md](sources_v3.md)

## Files in this folder

- `README.md` · `README_en.md` — summary and practical checklist (this document)
- `sources_v3.md` — per-cut source, collection date, quotation, rights and hash record
- `caption.txt` — Instagram Reel caption (Korean, WSJ and etnews credited, 5 hashtags)
- `threads.txt` — published Threads 3-post chain (`Cybersecurity` topic tag, live URLs)
- `cover.png` — Reel cover (1080×1920, 4:5 grid crop verified)
- `slides/` — six Reel still frames (1080×1920): `01_cover.png` · `02_ai_days_bars.png` · `03_fake_meeting.png` · `04_fake_sdk_clickfix.png` · `05_fbi_ic3_webcam.png` · `06_shutdown_and_check.png`
