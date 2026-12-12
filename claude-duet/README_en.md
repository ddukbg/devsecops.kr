# Claude Duet — general availability on 2026-12-10

[한국어](README.md) | [English](README_en.md)

On 2026-12-10 Anthropic took its proactive work agent **Claude Duet** out of research preview and released it generally. The waitlist is gone, and Pro, Max, Ultra and Team plans can use it right away in 153 countries, Korea included.

- **DM keyword**: `DUET` (Reel 23)
- **Verified**: 2026-12-12 (KST) / **Released**: 2026-12-10
- **Primary sources**:
  - [Announcement — the Claude Duet waitlist is lifted](https://claude.com/resources/articles/claude-duet-waitlist-lifted)
  - [Changelog — Claude Duet out of research preview](https://claude.com/changelog/claude-duet-out-of-research-preview)
  - [Product page](https://claude.com/product/claude-duet)
  - [Getting started (Help Center)](https://support.claude.com/en/articles/17631495-get-started-with-claude-duet)
  - [Safety, privacy and security](https://claude.com/resources/articles/claude-duet-safety-privacy-and-security)
  - [Official demo video](https://www.youtube.com/watch?v=Gydc63v6a5I)

## What it is

It is not a chatbot waiting for a prompt. It periodically checks the tools you connect (mail, calendar, messenger, documents) and goes looking for work to finish before you ask.

| Item | Detail |
| --- | --- |
| Default model | Claude Opus 5.5 (Max and Ultra; some Team Premium seats can use Fable 5.2 or adjust effort) |
| Runtime | A cloud-only computer plus a remote browser; work continues after you close the app |
| Integrations | 15,000+ connectors and plugins in Claude Marketplace (Gmail, Calendar, Slack, Drive, Stripe, HubSpot and more); sites without a connector go through the remote browser |
| Output | Morning briefings, reply drafts, documents, slides, financial models, dashboards, prototypes, and starting and messaging Claude Code sessions |
| Apps | iOS, Android, Mac, web (claude.ai/duet) |
| Plans | Pro, Max, Ultra, Team (Team turns on automatically on 2026-12-17; an owner can switch it on or off earlier). Enterprise is a private-beta request |

## Security and permission design (the part practitioners read)

1. **Approval cards**: before an action that is hard to undo — sending mail, paying, deleting — it shows the action, the target and the full recipient list, then waits for approval.
2. **An out-of-model classifier**: a separate system extending the Claude Code auto-mode classifier judges whether the action matches what the user asked for. Because text hidden on a page can sway that judgment, it is not a single line of defense; it runs in layers with the approval cards.
3. **Actions approval cannot unlock**: brokerage trades, bank transfers and access to other people's accounts do not run even when approved. Payments, order deletion and account creation are never covered by a "don't ask again" rule.
4. **Approval frequency**: approval requests before email, calendar and document work dropped by about one third compared with the research preview. That figure covers those three kinds of work only; it does not mean total task time fell by a third. Standing rules can allow repeated work such as posting to a specific Slack channel without approval, and scheduled tasks may run without approval.
5. **Credential isolation**: a password typed into a login form travels through a separate path the model cannot see (single-use key to the browser machine) and the model cannot store or repeat it. Cookies and connector tokens are separated the same way and are not kept in memory. 1Password is supported.
6. **Payment instruments**: checkout uses Link (Stripe) or Shop Pay with a single-use card limited to the approved amount and merchant. The real card number is never passed (currently US Pro, Max and Ultra only).
7. **Outbound data control**: outgoing messages classify sensitive data in two tiers. Credentials, card numbers, account numbers and government IDs are never shared even on request; health and financial information goes out only with explicit consent.
8. **Visibility**: the Tasks tab lists running, waiting and finished work, and you can watch the browser live and take over control yourself. It supports deleting conversation history and resetting memory, and asks before learning your writing style.

## Checklist for team admins

- Decide first whether to let the 2026-12-17 automatic activation happen: Organization settings > Products > Claude Duet. Organizations using network egress blocking or trusted-device policies will not have it switch on automatically.
- Set the scope for whether each user's chats, projects, Claude Code sessions and Cowork work may be accessed.
- Review the connected apps and turn off connectors the work does not need, per user.
- Write a guide on how far standing rules (for example posting to a specific channel) may go.
- Payment features (Link, Shop Pay) are currently US-only, so Korean organizations can treat them as not applicable.
- Agree a high-risk task list and who approves it, so that clicking through approval cards does not turn into approval fatigue.

## Limits

- It checks accounts on a schedule, so an urgent item may not be seen immediately.
- The Free plan is not eligible, and the EEA, the UK and Switzerland are pending.
- Pro and Team Standard seats cannot choose a model.
- Information it has already read can remain in conversations and memory after you disconnect an app (reset memory to clear it).
- If you take over the browser, type something yourself and hand control back, the screen at that moment (including values left in forms) is visible to the model. Submit or clear sensitive values before handing back.

## Related coverage

- WikiTree, "Anthropic's Claude Duet launches in 150 countries — no waitlist, but Europe left out" (2026-12-12) — https://im.newspic.kr/Cf9cbxK

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

## Sources

Cross-checked against the official documents linked above and Korean press (Yonhap, Maeil Business, Newsis, MoneyToday, 2026-12-11). Figures (153 countries, 15,000+ connectors, one-third fewer approval requests, Team on 12-17) follow the official announcement and the Help Center.
