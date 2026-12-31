# PlayStation added an AI-training clause in September and told players on December 26 — with no opt-out (2026-12-31)

[한국어](README.md) | [English](README_en.md)

> **Published in the 2026-12-31 10:00 KST slot** — Instagram: <https://www.instagram.com/p/DhmE-kTI2sd/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhmFp2zn2p7) → [2/3](https://www.threads.com/@devsecops.kr/post/DhmFx9xnwui) → [3/3](https://www.threads.com/@devsecops.kr/post/DhmF-MvH5MY) · comment DM keyword **`PSAI`**.

Sony revised its PlayStation Privacy Policy effective **September 29, 2026**, adding wording that lets it use personal information (PI) to **"develop and train artificial intelligence and machine learning models."** Players were only emailed about it **after Christmas, on December 26** — and the email said, in so many words, **"No action is needed from you for these changes to take effect."** The Verge and The Record (Recorded Future News) reported the story on December 29. This repository summarizes everything cross-checked against both articles and the live policy text on playstation.com.

---

## At a glance

| Item | Detail |
| --- | --- |
| Subject | Sony Interactive Entertainment — PlayStation Privacy Policy (US page, Version 10, 08.2026) |
| What changed | New language under how PI is used: "…including developing and training artificial intelligence and machine learning models." |
| Effective date | **2026-09-29** (regional policies consolidated into one global policy) |
| User notification | **2026-12-26** (The Record also obtained a December 27 version) — **88 days after it took effect** |
| How users were told | One email. No consent flow. "No action is needed from you for these changes to take effect." |
| Opt-out | **None** — The Record: "The revision does not give consumers the ability to opt out of having their data used for model training." |
| Not disclosed | ① which data is used for training ② whether Sony is actually training on it right now |
| Sony's response | No reply to The Verge or The Record as of publication |
| Scale | About **127 million** monthly PlayStation users (Sony, September) |
| What you can do now | Device data collection → Limited Data · turn off Personalized Advertisements · disallow Voice data collection — **not confirmed to stop AI training itself** |
| DM keyword | `PSAI` |

---

## 1. Timeline

| Date | Event |
| --- | --- |
| **2026-03** | Previous policy — no language about AI (The Record: "reportedly did not feature any language about AI") |
| **2026-09-29** | Revised policy **takes effect** with the AI/ML training clause |
| **2026-12-24** | Inven Global first reports the policy change |
| **2026-12-26~27** | Sony emails users ("No action is needed from you…") |
| **2026-12-29** | The Verge and The Record publish |
| **2026-12-30** | This summary written; no official Sony response yet |

## 2. What the policy actually says

PlayStation Privacy Policy — **How we use the Personal Information we Collect or Receive > Services** (4th bullet):

> "To develop, understand, improve and enhance our Services and your experience, and to develop and enhance technologies: for example, we may use PI to develop and optimise user interfaces, game performance, or new technologies, **including developing and training artificial intelligence and machine learning models**."

Personal information listed in the policy includes **names, usernames, passwords, email addresses, physical addresses, date of birth, billing information, profile information**, and more.

⚠️ Note: being a collected item does not mean it is used for training. Sony has not said which fields feed model training.

## 3. The email (Dec 26–27)

The Verge published the full notification. Key sentence:

> "We have also expanded and clarified some parts of the policy to better explain how we may use your personal information to operate our services, including to develop, enhance, and optimize new technologies, such as AI powered tools and capabilities. **No action is needed from you for these changes to take effect.**"

The email states the update is "effective from 29 September 2026" — users were told roughly three months after the effective date, with no consent or refusal step.

## 4. No opt-out, and what the policy leaves out

- The Record: "The revision does not give consumers the ability to opt out of having their data used for model training."
- The Verge: "Sony hasn't provided a clear way for anyone to keep their personal information out of AI training datasets."
- Both outlets asked Sony; no response by publication.
- Not disclosed: **what data** can be used for model training, and **whether Sony is already training on it** ("The new policy does not include key details…").

## 5. What you can change now (reduce exposure)

From The Record and the policy's **Your Choices and Rights** section:

| Setting | Policy wording | What it does | Where |
| --- | --- | --- | --- |
| **Device data collection** | "…collect only the limited data that is necessary to provide our Services, or full data to provide a richer experience." | Switch Full Data → **Limited Data** | PS5: **About Device Data** screen; Web: Account Management → Privacy settings |
| **Personalized Advertisements** | "…use the PI … to serve you advertisements on our Services and third-party websites and applications." | Turn off personalized ads | Web: Account Management → Privacy settings / PS5: Settings > Users and Accounts > Privacy |
| **Voice data collection** | "…collect voice transcription (excluding spoken voice) to improve our Chat Transcription feature." | Disallow voice transcript collection | PS5: Settings > Users and Accounts > Privacy > Voice Data Collection → Don't Allow |

- ⚠️ None of these is labeled as an AI-training opt-out. The Record only says they "limit their exposure"; Sony has not said they stop AI training.
- Menu locations can vary by console software version. Sony Support lists PS5 `Settings > Users and Accounts > Privacy` and web `Account Management → Privacy settings`.

## 6. For practitioners — avoid the same pattern in your own AI features

1. **Align notice date and effective date.** Never let the effective date precede the notice; shipping "silently effective" policy changes is retroactive application. Keep both policy versions archived.
2. **Build an opt-out path and record it.** A real channel (settings, form, contact) plus intake/handling logs. "Not available" should not be the default.
3. **Document training-data scope and keep audit logs.** Maintain a field-level list of what enters training jobs, and log dataset version, outputs and approver for every run.

→ Actionable list: [`ai-privacy-optout-checklist.md`](ai-privacy-optout-checklist.md)

## 7. Sources

- The Verge, Jess Weatherbed, *"PlayStation has been training AI on your personal data for months"*, 2026-12-29 — https://www.theverge.com/games/1063188/sony-playstation-policy-update-ai-training
- The Record (Recorded Future News), Suzanne Smalley, *"Sony notifies players their data may be used for AI training, months after changing privacy policy"*, 2026-12-29 — https://therecord.media/playstation-privacy-policy-ai
- PlayStation Privacy Policy (US), Version 10 (08.2026) — https://www.playstation.com/en-us/legal/privacy-policy/
- PlayStation Support, *How to manage privacy settings on PlayStation* — https://www.playstation.com/en-us/support/account/privacy-settings/
- Inven Global, *"AI-powered tools and capabilities: PlayStation privacy policy says personal data may train AI"* (2026-12-24) — https://www.invenglobal.com/articles/30477/ai-powered-tools-and-capabilities-playstation-privacy-policy-says-personal-data-may-train-ai

### Unverified / caveats

- Whether Sony is actually training on the data today is **unknown**.
- Sony had not responded to media requests at the time of publication.
- "No AI language in the March policy" is as reported by The Record ("reportedly").
- The policy footer reads `Version 10 (08.2026)`; we do not infer the drafting date from this alone.
- South Korea residents are controlled by Sony Interactive Entertainment Inc. with a separate "South Korea addendum" (this summary covers the global policy).
