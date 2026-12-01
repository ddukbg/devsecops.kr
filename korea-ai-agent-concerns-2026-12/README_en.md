# 'Moeui AI' launch (15 Dec) and Korea's financial-sector AX plan — December 2026, concerns first

[한국어](README.md) | [English](README_en.md)

This page collects the 1 December 2026 announcements by the Ministry of Science and ICT (MSIT, reported at the 51st Cabinet meeting) and the Financial Services Commission (FSC, "Financial Sector AX Promotion Plan"), checked against the primary documents and same-day reporting. It leads with what is **not yet decided** and with the order in which the rules arrive, not with the expected benefits. Facts as of 2026-12-01.

## What was announced

| Item | 'Moeui AI' (national AI service) | Financial-sector AI agents |
| --- | --- | --- |
| Announced by | MSIT, Cabinet report 2026-12-01 | FSC, meeting at Korea Financial Telecommunications and Clearings Institute, 2026-12-01 |
| Starts | Public release 2026-12-15, free for all residents | 2027-01, planned regulatory sandbox (stage 1) |
| Operators | Three consortia: SK Telecom, Kakao, KT (selected 2026-08-28) | Banks, card issuers, fintechs; K-Agent protocol by the clearing institute |
| Scope | Chatbot plus an agent that links public and private services | Stage 1 own-account transfers, payment-date changes, rights exercise → stage 2 (H2 2027) transfers to others within limits and low-risk product sign-up → stage 3 mid-risk products under review |
| Performance claim | "90% of paid overseas services" (comparison targets and method not published) | Not applicable |
| Public services | 46 tasks from 27 institutions: 31 in 2026, 15 in 2027 | Not applicable |
| New licence | Not applicable | Payment instruction business (working name): instructs transfers and payments without holding or settling funds. The EU and Japan already operate this |
| Rules | Personal data processing, administrative procedures | Wider network-separation exceptions, full removal for firms with high security capability, relaxed prior consent for individual credit information, information sharing with affiliates and strategic partners |
| Money | 2027 budget proposal KRW 250bn (GPU purchase/lease 170bn, consortium operations 30bn, agent ecosystem 50bn) | National Growth Fund KRW 10tn+ a year for AI and infrastructure (KRW 8tn committed by November 2026) |

## Sequence: when functions arrive versus when the rules arrive

| When | What |
| --- | --- |
| 2026-12-15 | 'Moeui AI' goes public; chatbot functions first, public services linked in stages |
| 2027-01 | Financial AI sandbox stage 1 (own-account transfers, payment-date changes); payment instruction business piloted |
| H1 2027 | AI authority and liability guidelines, financial-firm security governance guideline, agent privilege-misuse checklist, network-separation removal plan, prior-consent reform, amendments to the Electronic Financial Transactions Act and the Credit Information Act |
| H2 2027 | Stage 2 (transfers to others within limits, low-risk product recommendation and sign-up), data API standardisation |
| End of 2027 | Completed form of 'Moeui AI' (public and private services connected inside one conversation) |

The launch date is fixed. Most of the documents that define the authority and liability around it arrive in the first half of 2027.

## Concern 1 — data used for training, and exposure

**Direction of deregulation**

- The FSC will relax **individual, prior consent** for using individual credit information in AI training and analysis, and allow **information sharing among affiliates and strategic partners** on a prior-consent basis. The consent reform and Credit Information Act amendments are both scheduled for H1 2027.
- 'Moeui AI' is reviewing a **"data dividend"** and mileage conversion that assigns economic value to usage data. This was proposed at the 2026-12-01 Cabinet meeting and is not a settled scheme.
- The Personal Information Protection Commission chair said at the same meeting that "there are considerable aspects where it is difficult to confirm how data is stored and protected".

**Breaches confirmed on the same day (reporting of 2026-12-01)**

| Organisation | Scale | Data |
| --- | --- | --- |
| Korea Post internet post office | ~730,000 people | Sender and recipient name, address, phone (2026-11-17~24, delivery-location change service) |
| KT Skylife | ~70,000 records | Customer management number, mobile number (name and address for ~50 customers, masked) |
| NH Investment & Securities | 5,102 people | 5,042 employees and partners (name, employee number, department), 60 customers (name, management number) |
| Hanwha Life | 288 people | 169 customers and 119 agents: name, date of birth, sex, address |
| Korea Exchange (KIND) | 138 people | Disclosure officers' names and office phone numbers |
| Korea Financial Investment Association | 16 people | Member-company staff names, mobile numbers, e-mail (working system with two-factor authentication enabled) |
| FnGuide | Under investigation | Four retail web services |

Personal Information Protection Commission reports reached 1,019 in January–October 2026, more than double the 447 filed in all of 2025.

**Gap on the user side (Korea Consumer Agency and Fair Trade Commission, 2,000 adults, 2026-11-30)**

| Measure | Value |
| --- | --- |
| Overall AI competency score | 62.8 / 100 |
| Can judge whether they can delete data or withdraw consent | 38.8% |
| Can tell an AI-generated virtual person from a real one | 49.5% |
| Received any AI-related education | 25.5% |
| Practical AI skill, age 60s vs 20s | 53.9 vs 69.9 |

## Concern 2 — hallucination and liability

The FSC stated in the plan that **"at present, AI cannot be used to explain financial products because of the risk of mis-selling arising from hallucination"**. Instead, by H1 2027 it will build:

- use of the AI's **recommendation-reason log** in suitability assessments
- **prior disclosure** to consumers of the main grounds for a recommendation and possible conflicts of interest
- **mandatory user approval before final execution** of an instructed transaction
- **stage-by-stage liability** rules covering the scope of delegated authority and errors
- a **consumer education** scheme explaining error risk and liability before delegation (modelled on the investor-education requirement for high-risk products)

**An approval button does not carry the liability**

- At a 2026-11-30 policy forum, a proposal was made to **presume operator negligence** when an AI acts on its own without prior user confirmation and causes damage.
- At a 2026-11-27 financial AI agent seminar, participants noted that using user approval as a basis for operator immunity is not always reasonable, because the person pressing the final button may have no practical ability to control the AI's judgment.
- If the operator holds the conversation and operating records, the user cannot easily prove a design defect or causation. The same forum proposed a **retention and access duty for operating logs**.
- Hypothetical case from the seminar: asked to lower a premium, an AI cancelled a cerebrovascular rider and added a colorectal one, saving KRW 30,000 a month; a year later the user had a cerebral infarction and could not claim on the cancelled rider.

**On the 'Moeui AI' side** — 24-hour tax consultation, personalised health guidance and certificate issuance through the AI national secretary attach a wrong answer directly to an administrative act.

## Concern 3 — network separation and boundary control

| When | Measure |
| --- | --- |
| 2013-12 | Network separation introduced (internal and external networks cut) |
| 2026-04 | Exception for SaaS use on the internal work network |
| 2026-06 | Emergency relaxation limited to security-purpose AI |
| 2026-12 | Blockchain-related exception granted as a sandbox special case |
| H1 2027 | Wider exceptions for AI and SaaS, and **full removal for firms with high security capability**; removal plan published |

**The FSC's own diagnosis**: "as fast and wide-ranging cyberattacks using AI become possible, a security system that assumes human hacking has limits." The plan also records that "from late September 2026, customer data leaks caused by AI-enabled hacking occurred at banks and other financial companies".

**Incidents in the same period as the relaxation**

- The Korea Financial Investment Association's working system, protected by two-factor authentication, was breached; it was blocked within 10 minutes of a notification from the financial security institute. Authorities believe AI was used to find the weakness.
- According to Hankyung on 2026-12-01, an AI hacking tool targeted weak links at KB, Shinhan and Hana banks — staff mobile systems, loan-solicitor pages, outsourced sales support networks — exposing up to 100,000 personal records and 2,200 corporate records.
- The joint incident-response system, vulnerability checks and zero-trust infrastructure support announced alongside the relaxation carry **no budget figure or schedule** in the plan.

**Logs to keep when the boundary moves**

- Boundary control: destination, prompt size and attachment presence for every request leaving the internal network to an external model, recorded at the proxy
- DLP: block individual credit information patterns from leaving inside prompts; record exceptions as per-case approvals
- Audit log: agent session, tool calls, model version, with a retention period

## Concern 4 — the performance claim and the structure

**Published**

- Three consortia with different channels: SKT (app, web, phone, SMS), Kakao (KakaoTalk), KT (portal, Genie TV).
- 46 public-service tasks from 27 institutions (31 in 2026, 15 in 2027).
- The 2027 budget proposal is KRW 250bn, of which GPU purchase and lease is KRW 170bn — more than five times consortium operations at KRW 30bn.

**Not published**

- The name and version of the overseas model used for comparison
- What was measured (reasoning, coding, Korean, tool use)
- The test set and scoring method
- When it was measured and whether anyone independent verified it

**The release format was still open** — at the 2026-12-01 Cabinet meeting, an alternative was raised: a public beta instead of a formal launch. The President said expectations may be too high, the Prime Minister said internal testing and the market differ, and the Vice Minister replied that a red team and a feedback response team are in place.

## Not confirmed as of 2026-12-01

- Whether 15 December is a formal launch or a public beta — the Cabinet meeting did not settle it.
- The comparison target, items and method behind the 90% claim.
- The scope of using user data for training in 'Moeui AI', and the withdrawal or deletion path.
- The criteria for choosing firms that get full network-separation removal.
- The budget and schedule for the security measures attached to the relaxation.
- The vulnerability class and intrusion path for most of the six breaches confirmed on 1 December.

## Four practical checks

| Area | What to verify |
| --- | --- |
| DATA | Masking or tokenising personal data in prompts and attachments, separate authority and audit logs for functions that need raw values, and contract wording on training use |
| SCOPE | Agent identity, delegated authority, amount limits, and how to revoke or stop the agent, written into settings and the contract |
| LOG | Retention of recommendation reasons and cited sources, tool calls and execution results, with a path for the user to read them |
| APPROVAL | A human approval gate for irreversible actions (transfer, cancellation, product sign-up), showing grounds and amount on the approval screen |

Contract clauses are listed in [`agent-delegation-checklist.md`](agent-delegation-checklist.md) (Korean).

## Check script

```bash
bash check_ai_agent_guardrails.sh --path .
bash check_ai_agent_guardrails.sh --path . --csv
```

The script counts four things: agent and MCP configuration files, tool declarations with write, transfer or cancellation semantics, model-provider credential environment variable names, and traces of audit or logging configuration. It then prints what to verify for each gate. **It never prints file contents or reads secret values.** Findings are based on configuration text, so the actual approval-gate behaviour still needs its own test.

## Sources

- FSC press release, 2026-12-01 — https://www.fsc.go.kr/no010101/88286 (attachment 2, the AX promotion plan)
- Yonhap, 2026-12-01 12:04 — https://www.yna.co.kr/view/AKR20261201099700017
- Newspim, 2026-12-01 16:00 — https://www.newspim.com/news/view/20261201000396
- News1, 2026-12-01 — https://www.news1.kr/it-science/internet-platform/6371935
- Money Today, 2026-12-01 (public beta option); Digital Daily, 2026-12-01 (overseas data handling question)
- Yonhap, 2026-11-30 (consumer AI competency) — https://www.yna.co.kr/view/AKR20261129029100030
- Boannews, SBS, The Public, Yonhap, 2026-12-01 (breaches); Financial Economy News, 2026-12-01 (two-factor breach); Hankyung, 2026-12-01 — https://www.hankyung.com/article/2026120127051
- Aju Economy, 2026-11-30 (AI agent user-protection forum); Money Today, 2026-12-01 (financial agent stages)
- The KRW 250bn 2027 budget proposal and the data dividend review follow reporting that cites MSIT's September 2026 budget proposal (ANG25, 2026-12-01). The proposal still needs National Assembly review.
