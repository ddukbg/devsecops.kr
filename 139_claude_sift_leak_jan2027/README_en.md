# Post 139 · SIFT — Claude chat titles and location data were sent to Sift (June 2024 – December 2026 · 2027-01-01)

[한국어](README.md) | [English](README_en.md)

> **Published immediately on 2027-01-01 at 13:29 KST** (Instagram shared 13:29 · Threads 3 posts 13:32–13:34) — Instagram: <https://www.instagram.com/p/Dho8ixoo93_/> (8-slide carousel, clips on 1/3/5) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/Dho83EJH-Ca) → [2/3](https://www.threads.com/@devsecops.kr/post/Dho8_HtH5VZ) → [3/3](https://www.threads.com/@devsecops.kr/post/Dho9Gjanxn6) (`AI Threads` topic on all three) · GitHub commit `bc1c38a`

> Compiled by @devsecops.kr · Post 139 · Primary sources checked 2027-01-01 KST
> Primary sources: Claude Help Center articles `19350237` · `19289096` · X `@AnthropicAI` (Rahul Patil, Anthropic's Head of Engineering) 2027-01-01 02:24 UTC

## At a glance

- **Anthropic said in an official document on 2027-01-01 that it had been sending chat, project and artifact titles to `Sift`, a vendor used to detect fake accounts and fraud.** The period is **June 2024 – December 2026 (about 2 years and 6 months)**, and the scope is **Claude on the web and Claude Desktop, all plans**.
- Also sent: **page addresses (URLs)** (links with a pre-filled prompt, Console search text and usage filters, the start of a prompt in a shared Playground link) and **some mobile location data** (where location permission was granted, on apps released between September 2025 and July 2026).
- **Not sent**: **full conversations**, **API requests and responses**. The document says Sift confirmed to Anthropic that it does not use this title data to train its models. Titles were not shared from the Claude API, Amazon Bedrock, Google Vertex AI, Microsoft Foundry, Claude Code in the terminal (CLI), Claude Desktop in third-party (3P) mode, or Claude for Government.
- **Why a title is not safe**: most titles are short summaries written by Claude, but they can **quote the prompt word for word**, and **users can edit them directly**.
- **Apology**: at 11:24 KST the same day (02:24 UTC), Rahul Patil, Anthropic's Head of Engineering, posted on X. "You probably read about them somewhere else before you heard from us directly." He promised four things: publishing privacy principles, auditing every vendor, deleting unnecessary collection, and investing in people and infrastructure.
- **Do this now**: ① update the iOS·Android app to **1.260709 or later** and check location permission ② refresh open web·Claude Desktop·Claude Duet tabs and restart Claude Desktop ③ check whether your chat titles and share links hold sensitive information.

## 1. What went to Sift (official document 19350237)

| Item | Details | Notes |
|---|---|---|
| Chat, project and artifact titles | Mostly short summaries generated automatically by Claude. They **can quote the prompt word for word** and users can edit them directly | Sift confirmed it does not use this data for model training. **Full conversations were not shared** |
| Page addresses (URLs) | Links with a pre-filled prompt can carry that prompt; Claude Console addresses could include search text, usage filters, or the start of a prompt from a shared Playground link | **API requests and responses were not shared** |
| Mobile location (limited) | Where location permission was granted, on iOS·Android apps **released between September 2025 and July 2026** | Limited cases |

## 2. Scope and periods

| Surface | Period |
|---|---|
| Claude on the web · Claude Desktop (all plans) | **June 2024 – December 2026** |
| Claude Code on the web | January – May 2026 |
| Claude Code on Claude Desktop | January – December 2026 |
| Claude Duet (web · Claude Desktop) | September – December 2026 |
| Mobile location (apps 2025.09–2026.07, with location permission) | Limited |

**Titles were not shared from**: Claude API · Amazon Bedrock · Google Vertex AI · Microsoft Foundry · Claude Code in the terminal (CLI) · Claude Desktop in third-party (3P) mode · Claude for Government.

## 3. How it differed from post 125 `Umber Finch`

| | Post 125 Umber Finch | Post 139 SIFT |
|---|---|---|
| Period | 2026-12-15 – 12-27 (about 13 days) | **2024-06 – 2026-12 (2 years 6 months)** |
| Scope | Free·Pro·Max·Ultra accounts on Claude Desktop, **under 10%** | Claude web·Desktop **all plans** |
| What | Checked device identifiers, hardware, security settings (did not read chats, documents or input) | Chat titles, page addresses and some location sent to the vendor Sift |
| Action | Test stopped, collected data deleted, code removed (20.3155.2) | Deleting data with Sift, official document published, apology posted |

- Rahul Patil tied the two events together: "we disclosed two privacy incidents in the past week".
- Post 125 details: `19289096 Removing a fraud prevention test from Claude`.

## 4. What Anthropic says happens next (official document · Rahul Patil's apology)

1. **Mobile**: update the iOS·Android Claude app to **1.260709 or later**.
2. **Web·desktop**: if you use Claude or Claude Duet on the web or in Claude Desktop, **refresh any open tabs** and **restart Claude Desktop**.
3. **Data deletion**: working with Sift so that it promptly deletes the relevant data from its systems.
4. **Vendor audit**: auditing data shared with all other vendors, with further updates to follow.
5. **The four promises in the apology**: publish privacy principles / audit every vendor relationship and report the results / audit our own collection practices, remove unnecessary collection and be transparent / invest more in people and infrastructure.

## 5. 30-second checklist

- [ ] Check that the Claude app on your iPhone·Android is version **1.260709 or later** (Settings → About / App Store·Google Play updates)
- [ ] Check whether the Claude app's **location permission** is still needed (iOS: Settings → Claude → Location / Android: Settings → Apps → Claude → Permissions)
- [ ] **Refresh** any Claude / Claude Duet tabs left open on the web or in Claude Desktop
- [ ] **Quit Claude Desktop completely and restart it**
- [ ] Check whether the **title** of a chat where you asked something sensitive (health, finance, contracts, HR) shows the prompt text → edit the title if needed
- [ ] Check whether a **Playground link** you shared with someone carries the start of the prompt
- [ ] Team or company accounts: confirm that Claude Code in the terminal (CLI), the API, Bedrock, Vertex AI, Foundry and Government were not in scope for title sharing, and work through the surfaces above in order

## 6. Quotes (excerpts)

> "We recently discovered that we unintentionally sent chat, project, and artifact titles to Sift, a vendor we use to detect fake accounts and fraud. In some limited cases we also shared mobile location data. Sift doesn't need all this data, and we shouldn't have sent it. We're fixing the issue for all users, and Sift is working with us to promptly delete the relevant data from their systems." — Claude Help Center 19350237

> "Chat titles. In most cases these are short summaries automatically generated by Claude, but they can also quote prompts word-for-word, and be edited by users directly. Sift has assured us it does not use this title data to train its models. Full conversations were not shared." — same document

> "We didn't meet that bar on this front - we disclosed two privacy incidents in the past week, you probably read about them somewhere else before you heard from us directly, and we were too slow in our communication with you." — @AnthropicAI (Rahul Patil), 2027-01-01 02:24 UTC

> "If you use Claude on iOS or Android, make sure your app is version 1.260709 or later. If you use Claude or Claude Duet on the web or in Claude Desktop, refresh any open tabs and restart Claude Desktop." — same document, What happens next

## 7. Background (outside the official document · secondary reporting)

- The case surfaced on 2026-12-30~31 when researcher David Bellamy (@DavidRBellamy) showed that the macOS Claude Desktop was sending chat titles, URLs and more to `s-cdn.anthropic.com` (a CNAME to Sift) (Tom's Hardware 2026-12-31, The Next Web 2026-12-30, Traictory 2027-01-01).
- Tom's Hardware analyzes that a December update had already stopped title and some query-parameter sharing first, but Anthropic's official document does not state this timing.
- Anthropic had listed Sift as "fraud and abuse detection" on its public subprocessor list (TNW·StockAnalysis).
- This background mixes points not confirmed by the official document or the apology, so it is left out of the card-news slides.

## 8. Sources

1. Claude Help Center — Chat titles and location data erroneously shared with our fraud prevention provider: https://support.claude.com/en/articles/19350237-chat-titles-and-location-data-erroneously-shared-with-our-fraud-prevention-provider
2. Claude Help Center — Removing a fraud prevention test from Claude: https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude
3. X @AnthropicAI — Rahul Patil apology (2027-01-01 02:24 UTC): https://x.com/AnthropicAI/status/2138823724597948788
4. Tom's Hardware (2026-12-31): https://www.tomshardware.com/tech-industry/cyber-security/claude-desktop-sent-plaintext-chat-titles-to-third-party-tracker-sift-through-a-cloaked-subdomain-telemetry-included-hardware-details-timestamps-and-chat-urls-with-zero-exemptions-for-enterprise-customers
5. The Next Web (2026-12-30): https://thenextweb.com/news/claude-chat-titles-sift-mac-app-bellamy
6. Traictory (2027-01-01): https://traictory.com/news/2027-01-01-claude-desktop-sift-beacon

## 9. Folder contents

- `README.md` (KR) · `README_en.md` (EN)
- `slides/` — `slide_01.png`–`slide_08.png` (1080×1350) + `slide_01.mp4`, `slide_03.mp4`, `slide_05.mp4` (5.0s, 30fps, 150 frames, H.264 High, yuv420p, silent, faststart)
- Self-QA 94/100 (`qa/qa.md`); contact sheet, phone sheet and MP4 frame sheet are kept in the local asset folder (`downloads/post_139_claude_sift_leak_20270101/qa/`)
