# California AB 1609 — the 'Right to Human Customer Service' law (effective 2027-01-01)

[한국어](README.md) | [English](README_en.md)

> **Published in the 06:00 KST slot on 2027-01-01 (shared 06:13)** — Instagram: <https://www.instagram.com/p/DhoKqYMI2jV/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhoLT3qE6lg) → [2/3](https://www.threads.com/@devsecops.kr/post/DhoLfDjE84A) → [3/3](https://www.threads.com/@devsecops.kr/post/DhoLsnrk74b) · GitHub: `137_ab1609_human_cs_jan2027` · DM keyword `AB1609`

> California Business & Professions Code §§ 22625–22628 · Stats. 2026, Ch. 733 (AB 1609) · Governor approved 2026-09-28 · **Effective 2027-01-01**
> Compiled by @devsecops.kr · Post 137 · Primary sources checked 2027-01-01 KST
> Card news v2 (AI chat UI mock-up) consists of 8 slides in `slides/` and three 5-second silent motion clips (slides 1, 3, 5). The quoted passages below are taken verbatim from the official leginfo page print-outs (PDF).

## At a glance

- A **California** state law only. It applies to large businesses with **more than $500 million** in annual nationwide revenue serving customers who reside in California.
- **It does not ban AI chatbots.** A chatbot must disclose it is AI, and the business must keep a path to a human open during regular business hours.
- When a customer asks to connect to an agent during regular business hours, the business must make a **good faith effort** to **connect them within 15 minutes** or **offer a specific appointment time within one business day**.
- Violations can draw a civil penalty of **up to $5,000 for an initial violation and up to $10,000 for each subsequent violation**, brought by a public prosecutor. **Consumers cannot sue on their own (no private right of action).**

## 1. Who is covered (§ 22625)

| Item | Threshold | Provision |
|---|---|---|
| Revenue | **More than $500,000,000** in gross annual revenue nationally | § 22625(g) |
| Customer | A natural person **residing in California**; residence is based on the **customer's account address** | § 22625(b)(1)–(2) |
| Regular business hours | Includes a 10-hour period per day over a five-day week or 8 hours per day over a seven-day week | § 22625(i) |
| Customer service chatbot | An AI system with a natural-language interface that gives adaptive, human-like responses and is used to interact with or support customers | § 22625(d) |

## 2. Core obligations

### 2-1. AI chatbot disclosure (§ 22626)
- A business **shall not represent that a customer service chatbot is a human** — § 22626(a)
- If a reasonable person interacting with the chatbot is likely to be misled into believing they are talking to a human, the business must give a **clear and conspicuous disclosure that it is artificially generated and not human** — § 22626(b)
- The disclosure must be provided through the **same medium** the chatbot interacts on — § 22626(c)

### 2-2. Feature to request a human agent (§ 22627(a))
- During regular business hours, every customer service platform (including online chat and phone) must offer a simple feature to request connection to an agent
- The request must work through **commonly understood commands, prompts, menu selections or verbal requests**

### 2-3. Connect within 15 minutes or an appointment within one business day (§ 22627(b))
- On a request, the business must make a **good faith effort** to provide one of the following:
  - **(A)** Connection to a customer service agent **within 15 minutes** of the request
  - **(B)** A **specific appointment time within one business day** of the request at which an agent will call or connect with the customer
- Exception: businesses subject to CCR Title 16 § 1707.2 may satisfy this by calling back **within one business hour** — § 22627(b)(2)

### 2-4. Hold limits after connection (§ 22627(c))
- After connecting with an agent, make a good faith effort **not to keep the customer on hold or waiting for more than 15 minutes at any time**
- Make a good faith effort so **cumulative hold, wait or escalation-queue time does not exceed one hour in total**

### 2-5. Posting a phone number (§ 22627(d))
- A large business that serves customers online **and has a telephone customer service platform** must post its phone number **clearly and conspicuously** on its website

## 3. Enforcement and penalties (§ 22628)

| Item | Detail | Provision |
|---|---|---|
| Enforcement | Only a **public prosecutor** may bring an action | § 22628(a) |
| Civil penalty | Up to **$5,000** for an initial violation / up to **$10,000** for each subsequent violation | § 22628(b) |
| Good faith defence | Using **commercially reasonable and practicable standards** designed and intended to achieve compliance satisfies the good faith requirement | § 22628(c) |
| Private lawsuits | **Not available** (no private right of action) | § 22628(d) |
| No phone service | A business with no telephone customer service as of 2027-01-01 has no duty to create one (provided customers have a way to reach an agent promptly) | § 22628(e) |

## 4. Exceptions and exemptions

**§ 22627(e) — no 15-minute duty**
- Requests made through or handled by **electronic mail, web-based contact form or voicemail**
- No duty to offer a communication platform the business did not offer customers as of 2027-01-01

**§ 22628(f) — not a violation**
- Unforeseen circumstances beyond reasonable control
- Extraordinary or emergency situations: local/statewide emergencies, **grid emergencies**, public safety power shut-offs (PSPS), **IT or telecommunications outages**

**§ 22628(g) — exempt services and entities**
1. Services subject to and complying with CPUC **General Order 133** (telecommunications) or **General Order 103-A** (water)
2. **Exclusive business lines** — employee or B2B only
3. **Hospitals** — communications directly related to patient care, clinical services, appointments, registration, referrals, care coordination, emergency, prior authorization, discharge planning, follow-up, billing, insurance and patient finances
4. **Consumer reporting agencies** as defined in the FCRA (15 U.S.C. § 1681 et seq.)

## 5. Engineering & operations checklist

1. **Escalation button**: an 'connect to agent' menu button on every chatbot screen plus free-text/voice command recognition (§ 22627(a)). Record the request time on the server.
2. **AI disclosure badge**: an 'AI chatbot · not a human' label on the opening screen and on every screen (§ 22626(b)(c)). Embedded widgets and voice bots (TTS) must disclose in their own medium.
3. **Wait-time measurement**: instrument request→connect 15 minutes, 15 minutes max hold after connection, and 1 hour cumulative wait/queue, with SLA alerts and routing fallback (§ 22627(b)(c)).
4. **Callback appointment mode**: if no agent is free, confirm and record a specific callback time within one business day (§ 22627(b)(1)(B)).
5. **Phone number posting**: if you serve online and have phone support, post the number clearly and conspicuously in the site footer or support page (§ 22627(d)).
6. **Document compliance standards**: keep commercially reasonable standards and operating records as evidence of good faith (§ 22628(c)).
7. **Emergency mode**: non-compliance during outages and similar emergencies is not a violation (§ 22628(f)) — keep outage logs and a notice procedure.

## 6. Korean companies and Korean customers

- This is a **California state law**; it does not apply directly to Korean businesses serving Korean customers.
- However, a company that serves customers **residing in California (account address)** and exceeds **$500 million in gross annual revenue nationally** may be covered even if headquartered outside the US (the text sets no headquarters limit — verify with counsel).
- Whether Korea has an equivalent statute was not examined for this compilation.

## 7. Sources

- Bill Text (Chaptered, 09/28/26): https://leginfo.legislature.ca.gov/faces/billTextClient.xhtml?bill_id=202520260AB1609
- BPC § 22625: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22625.
- BPC § 22626: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22626.
- BPC § 22627: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22627.
- BPC § 22628: https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=BPC&sectionNum=22628.
- Press release (2026-09-29): https://zbur.asmdc.org/press-releases/20260929-californians-gain-right-human-customer-service-under-new-zbur-law

### Key quoted passages

> **(b)(1)** A large private business shall make a good faith effort to provide a customer who requests to connect to a customer service agent through the feature described in subdivision (a) with one of the following:
> (A) Connection to a customer service agent within 15 minutes of the request.
> (B) A specific appointment time within one business day of the request at which a customer service agent will call or connect with the customer. — § 22627(b)(1)

> **(c)** A large private business shall make a good faith effort to ensure a customer is not placed on hold or made to wait for more than 15 minutes at any time after connection with a customer service agent, and that cumulative hold or wait times or escalation queues do not exceed more than one hour total. — § 22627(c)

> **(b)** A large private business that violates this chapter shall be liable for a civil penalty not exceeding five thousand dollars ($5,000) for an initial violation, and ten thousand dollars ($10,000) for each subsequent violation. — § 22628(b)

> **(d)** This chapter does not establish a private right of action. — § 22628(d)

> **AB 1609 does not prohibit businesses from using AI or automated customer service.** Instead, the new law ensures those technologies do not become a barrier between consumers and meaningful human assistance. — Assemblymember Zbur's office press release (2026-09-29)

## 8. Folder layout

- `slides/slide_01.png`–`slide_08.png` (1080×1350 · AI chat UI mock-up)
- `slides/slide_01.mp4`, `slide_03.mp4`, `slide_05.mp4` (5.0s silent motion · 1080×1350 · 30fps · H.264 High)
- `sources.md` — slide-by-slide fact/source cross-check and scope cautions (Korean)
- `caption.txt` · `threads.txt` · `bgm.txt` — Instagram caption, 3-post Threads copy and BGM picks (Korean)

> This document is not legal advice. Any compliance decision should go through your own counsel.
