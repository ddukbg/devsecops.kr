# AWS re:Invent 2026 — five keynotes and the security track, for practitioners

Las Vegas, November 30 – December 4, 2026. The 15th edition, with more than 2,200 sessions (about 70% interactive). This document puts the **keynote schedule in Korea Standard Time (KST)**, the **security sessions worth your calendar**, and the **checks to run inside your own organisation first** on one page.

- Verified: 2026-11-29
- Sources: AWS keynotes page, the AWS Security Blog guide to re:Invent 2026 (2026-11-19), Amazon's official news page (updated 2026-11-13)
- **Note**: AWS says session dates and venues can change. Times below are as announced; confirm in the event catalog before you attend or stream. Livestream registration is free.

## 1. Scale and free streaming

| Item | Detail |
| --- | --- |
| Dates | November 30 – December 4, 2026, Las Vegas (PST) |
| Scale | 60,000+ expected attendees, 2,200+ sessions (70% interactive), 15th year |
| Free livestream | All keynotes plus 50+ sessions streamed live; registration is free |
| On demand | Keynote and breakout recordings plus presentation PDFs after the event |
| Launch sessions | 90+ sessions to get hands-on with what is announced, the same week |

## 2. The five keynotes in KST

Announced times are PST (UTC-8), converted to KST (UTC+9). Three of the five land after midnight in Korea, so plan on recordings for those.

| KST | PST original | Keynote | Speakers | Focus |
| --- | --- | --- | --- | --- |
| Dec 1 (Tue) 12:30 | Nov 30 (Mon) 19:30–20:45 | Developer Keynote | Marc Brooker, Eric Johnson, Martin Beeby, Neha Rungta | Idea to live app, and trusting code AI writes |
| Dec 2 (Wed) 01:30 | Dec 1 (Tue) 08:30–10:45 | CEO Keynote | Matt Garman, Peter DeSantis, **Sam Altman (OpenAI)**, Tony Xu (DoorDash), Barbara Karuth-Zelle (Allianz) | Agentic-era AI infrastructure (custom silicon, quantum) and agents |
| Dec 3 (Thu) 01:30 | Dec 2 (Wed) 08:30–10:00 | Data & AI Keynote | Dr. Swami Sivasubramanian, Andy Warfield, Francessca Vasquez, Hannes Mühleisen, and customers | Getting agents into production — rethought databases, analytics and a new building block called `context` |
| Dec 3 (Thu) 08:00 | Dec 2 (Wed) 15:00–16:00 | Partner Keynote | Dr. Ruba Borno, Matt Garman, Matt Yanchyshyn | Where partners invest and how co-sell/marketplace works now |
| Dec 4 (Fri) 01:30 | Dec 3 (Thu) 08:30–10:00 | Technical Innovations Keynote | Dr. Matt Wood, **Amy Herzog (CISO)**, Colm MacCárthaigh, Ron Diamant (Trainium) | Silicon to storage to security, built for unpredictable agentic traffic |

- Keynote page: <https://aws.amazon.com/events/reinvent/sessions/keynotes/>
- Free livestream: <https://aws.amazon.com/events/reinvent/>

### How to read it

- If 2025 put agents on stage, **2026 is about running them**. The Data & AI keynote description says `get agents into production` outright.
- The CEO keynote covers custom silicon and quantum; the Technical Innovations keynote brings the CISO and the Trainium architect. Both are about operating conditions, not feature lists.
- The three 01:30 KST keynotes are best watched as recordings. The Developer (Dec 1 12:30) and Partner (Dec 3 08:00) keynotes are the ones you can catch live during a Korean workday.

## 3. The security track in numbers

From the AWS Security Blog guide (2026-11-19).

| Item | Detail |
| --- | --- |
| Security sessions | Nearly 120 across breakouts, chalk talks, workshops, code talks, builders' sessions and lightning talks |
| Thursday, Dec 3 | 78 sessions at the Wynn, 08:00–17:30, most at level 300 or above |
| Thursday mix | 12 workshops, 11 builders' sessions, 22 chalk talks — mostly hands-on |
| Sessions by day | Mon 12, Tue 16, Wed 9, Thu 78, Fri 3 (excluding repeats) |
| Five themes | Securing the agentic enterprise, building securely at shipping speed, one operating model everywhere, regulatory confidence and sovereignty, culture of security |

### Thursday main stage (Bandol 1)

| Time (PST) | Talk | Speaker |
| --- | --- | --- |
| 11:00 | The Future of Security | Chet Kapoor, AWS VP of Security, Search, and Observability |
| 13:00 | **The Old Security Playbook Is Dead** | Amy Herzog, AWS Chief Information Security Officer |
| 15:00 | Operationalizing security for the future with best practices today | Eric Brandwine, VP/Distinguished Engineer, AWS Security |

Amy Herzog's talk starts from the window between a vulnerability existing and being exploited shrinking **from years to minutes**, then covers what AWS changed in its own operations and what customers can change.

## 4. Sessions to put on your calendar first

| Session | Time (PST) | Format | Why |
| --- | --- | --- | --- |
| **SEC343** | Thu 12:00 | Builders' session | Watch an MCP tool-poisoning attack and build the defences |
| **SEC341** | Thu 15:00 | Workshop | Layer agent defences from prompt to tool execution |
| **SEC349** | Thu 08:30 | Workshop | Build a layered controls stack for a fleet of agents |
| **SEC342** | Thu 11:30 | Breakout | Lessons the AWS Office of the CISO learned from Project Glasswing |
| **SEC425** | Wed 09:00 | Breakout | Automated reasoning and neurosymbolic AI to prove security properties |
| **SEC362** | Thu 08:00 | Workshop | Build authentication, authorization and audit for AI agents |
| **SEC419** | Thu 11:30 | Chalk talk | OAuth delegation patterns for agents with Bedrock AgentCore Identity |
| **SEC328** | Tue 11:30 | Chalk talk | Enforce AI guardrails across an organisation without slowing teams |
| **SEC316** | Thu 16:00 | Builders' session | Post-quantum migration hands-on |
| **SEC303** | Wed 10:00 | Breakout | Network security capabilities for agentic workloads |
| **SEC313** | Thu 14:30 | Builders' session | Secure egress with the AWS Network Firewall proxy |
| **SEC427 / SEC384** | Mon 12:00 / Thu 14:30 | Code talk / Breakout | Threat-modeling agentic development and AWS Continuum fixing code |

Search the event catalog for a code such as `SEC343` to jump to its reservation page. Popular sessions fill up; favourite and reserve seats early. Lightning talks are walk-up only.

## 5. Check inside your organisation before the keynotes

1. **MCP server and tool inventory** — which agents connect to which MCP servers, and what each tool's delegated authority is (read, write, deploy). The attack surface in SEC343 begins at tool descriptions as a trust boundary.
2. **Agent identity** — are agents borrowing human accounts? Is delegation scoped, expiring, and audited (SEC362, SEC419)?
3. **Guardrail placement** — what is blocked at prompt, model response and tool execution (SEC341, SEC349, SEC328)?
4. **The boundary around AI-written code** — do review, commit signing and deploy rights still sit with people (the Developer Keynote's "trust the code AI writes")?
5. **Cost and capacity** — agent traffic is hard to predict. Compare the silicon and storage direction in the Technical Innovations keynote with your own workload cost structure.

## 6. Sources

- AWS re:Invent 2026: <https://aws.amazon.com/events/reinvent/>
- Keynote lineup and speakers: <https://aws.amazon.com/events/reinvent/sessions/keynotes/>
- Security, identity and governance guide (2026-11-19): <https://aws.amazon.com/blogs/security/your-aws-security-identity-and-governance-guide-to-reinvent-2026/>
- Scale and attendance expectations (updated 2026-11-13): <https://www.aboutamazon.com/news/aws/what-is-aws-reinvent>
- Know before you go: <https://aws.amazon.com/events/reinvent/know-before-you-go/>

> This is a summary of official public material. Session times and speakers can change; attendance and reservations are governed by the AWS events portal.
