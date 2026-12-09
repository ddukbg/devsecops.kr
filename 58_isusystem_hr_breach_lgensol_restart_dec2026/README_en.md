# ISU System recruiting-solution breach & LG Energy Solution's 15 plants back online in 87 hours (2026-12-10)

[한국어](README.md)

Two incidents from the same week, in one document. **ISU System**'s hosted recruiting solution was compromised, taking down the hiring sites of HMM, Hyundai Corporation, Hyundai Newvis and EcoPro. **LG Energy Solution** stopped all 15 plants in six countries after a malware install attempt was caught at Ochang, then restarted every line within 87 hours. In both cases the damage spread through **one place everything was gathered into** (a single vendor hiring portal, a single plant IT backbone), so the practical checklist below targets that boundary. Facts checked **2026-12-10 08:30 KST**.

> **The ISU System item rests on a single report**: CEOSCOREDAILY, 2026-12-10 07:00 (exclusive). Leak volume, the full set of leaked fields and the intrusion path are not public. Only the HMM hiring-site notice (service suspension time) was verified directly on the operator's own page. The LG Energy Solution item was cross-checked against Yonhap, Hankyung, Seoul Shinmun, iNews24, ETNews and Chosun Ilbo.

## At a glance

| Item | ISU System (recruiting) | LG Energy Solution (production) |
| --- | --- | --- |
| Nature | Hosted recruiting solution compromised, personal data leaked | Preemptive shutdown after a suspected ransomware attack |
| Attack / signal | 11-27 05:51 | 12-06 04:30, malware install attempt on Ochang systems |
| Detected | 12-01 17:20 (about four days later) | 12-06 04:30, same moment |
| Service impact | Four hiring sites down from 11-28 19:00 | 15 plants in 6 countries stopped, 87 hours |
| Current state | HMM reopening undecided; others moved channels | All 15 restarted by 12-09 22:00 |
| Direct damage | Personal data suspected in **file names** of attachments | Company review: no exfiltration or loss of control found |

## 1) ISU System — breached 11-27, noticed 12-01

- ISU System is the IT solutions arm of ISU Group and has **operated hiring sites on behalf of** multiple companies.
- The attack was reported at **2026-11-27 05:51**; ISU System noticed the problem at **12-01 17:20**, roughly four days later.
- The affected companies' hiring sites were already down from **11-28 19:00**. The HMM hiring-site popup says service has been suspended since 2026-11-28 (Sat) 19:00, with reopening "announced separately after the inspection." **Applicants noticed before the operator did.**
- ISU System's HR service team: **"some personal information in the file names of attachments applicants submitted during the hiring process was confirmed to have been leaked,"** with individual notices and a site notice under the relevant law.
- Fields suspected to have leaked: **name, date of birth, resident registration number, phone number**. **Volume and detailed contents are not confirmed.**
- ISU System and the affected companies blocked the intrusion path and attacker access and applied emergency fixes, and **reported the incident to the Personal Information Protection Commission and KISA**.

### Why the "file name" matters

Services that accept résumés and portfolios as files turn **file names into personal-data carriers**. Saving `Hong_900101-1234567_resume.hwp` or `010-1234-5678_career.pdf` makes the whole upload directory a personal-data store, where one permission to list files becomes a bulk leak. Encrypting file contents does not help: **the name stays in plaintext**.

## 2) Affected companies — intake closed, channels changed

| Company | Action |
| --- | --- |
| HMM | Hiring support service suspended. **0 postings** for new-grad/intern, experienced and contract roles (checked 2026-12-10 08:25); reopening date undecided |
| Hyundai Corporation / Hyundai Newvis | Experienced-hire postings moved to **Saramin**; existing applicants asked to reapply; application deadline extended |
| EcoPro | Hiring site suspended. The EcoPro HN production role closing on 12-20 takes applications through a separate contact channel |

- HMM's hiring front page shows a **"hiring support service suspended"** popup, citing an emergency security inspection.
- For applicants the urgent question is whether a submission still exists. Hyundai Corporation asked for reapplication; HMM cannot say when the site returns.

## 3) LG Energy Solution — all 15 plants back in 87 hours

- At **12-06 04:30** the Ochang plant in Cheongju, North Chungcheong, saw signals of a **suspected ransomware malware install attempt**. Ochang is the mother factory that validates new processes for overseas plants and hosts the FMCC that monitors every line in real time.
- At **12-06 07:00**, about **two and a half hours** after the signal, the company cut its domestic and overseas network entirely. **15 plants in six countries** — Korea, the US, China, Poland, Canada and Indonesia — stopped together.
- Restarts followed in stages.
  - 12-07 15:00: seven US plants (North American ESS base)
  - 12-07 22:00: Nanjing plant 1, Binjiang and Wrocław
  - 12-08: Ochang energy plants 1 and 2, Ultium Cells Ohio, Windsor Canada
  - 12-08 evening: HLI Green Power in Indonesia (Hyundai Motor Group JV)
  - **12-09 22:00: Nanjing plant 2 last — all 15 back, 87 hours after the stop**
- Nanjing plant 2 came last because **its data backup work ran slower** than at other sites.
- The company's own review found the malware was stopped **before it activated**, so **no exfiltration of technology or information, and no loss of control over production equipment**, has been confirmed so far.
- The **National Office of Investigation cyber terror unit** opened a preliminary review on 12-07 and **converted it to a formal investigation on 12-08**. The attacker and intrusion path are unknown. NOI said it views the incident as **"related to a cloud service."**
- Loss size is undetermined. Analysts estimate **about KRW 104.8 billion of daily revenue** at risk (Hanwha Investment & Securities, based on Q3 revenue); the company says per-site inventory and restart speed differ too much to calculate.

### Confirmed / not confirmed

| Type | Item |
| --- | --- |
| Confirmed | ISU System attack and detection times (11-27 05:51 / 12-01 17:20), four hiring sites down from 11-28 19:00, file-name personal data, reports to PIPC and KISA |
| Confirmed | LG Energy Solution: all 15 plants restarted within 87 hours (12-09 22:00), full network cut 2.5 hours after the Ochang signal, formal police investigation, no direct damage found in the company review |
| **Not confirmed** | ISU System: leak volume, full field list, intrusion path, attacker. LG Energy Solution: intrusion path, attacker, encryption/exfiltration, loss size |
| **Single source** | The ISU System item rests on one CEOSCOREDAILY report (2026-12-10 07:00); figures may change with follow-up reporting |

## Three things to check inside your own organisation

1. **Do upload file names carry personal data?** Normalise names at write time (for example `{applicationId}_{docType}.{ext}`) and move the original name to an encrypted column or separate store, so list-level permission no longer exposes personal data.
2. **Does one account reach many places?** Separate accounts per vendor, customer and site; no shared administrator accounts. When plants sit on one network as at LG Energy Solution, a signal in one place becomes a full stop — the cut was fast (2.5 hours), but it cost a total shutdown.
3. **How long until detection?** ISU System took four days, and HMM's applicants hit the outage a day earlier. Alert on upload/download spikes, mass creation of suspicious file names and overnight bulk queries, to turn "four days" into "hours."

### Read-only check script

`check_vendor_upload_hygiene.sh` checks personal-data patterns in file names, executable extensions in upload directories (.php, .jsp, .sh and so on), world-writable directories and upload paths inside the web root. It creates and deletes nothing.

```bash
# verify behaviour (temp directories only)
bash check_vendor_upload_hygiene.sh --self-test          # 9/9 pass

# production check
bash check_vendor_upload_hygiene.sh --dir /srv/uploads --webroot /var/www
bash check_vendor_upload_hygiene.sh --dir /srv/uploads,/data/attach --csv
```

- Exit codes: `0` nothing found, `1` findings, `2` usage error or missing path
- Name patterns cover **resident registration numbers (6-7), mobile numbers and 8-digit birth dates** only. Names alone produce too many false positives to judge automatically, so review `--csv` output by hand.

## Sources

- CEOSCOREDAILY, exclusive report on the hiring-service suspension (2026-12-10 07:00) — https://ceoscoredaily.com/page/view/2026120909050915633
- HMM hiring site notice, service suspended from 2026-11-28 19:00 — https://careers.hmm21.com/
- Yonhap, "LG Energy Solution restarts all 15 global plants… 87 hours after shutdown" (2026-12-09 22:17) — https://www.yna.co.kr/view/AKR20261209061551003
- Hankyung (2026-12-09) — https://www.hankyung.com/article/2026120903727
- iNews24 (2026-12-09) — https://www.inews24.com/view/2035794
- Chosun Ilbo on the formal police investigation (2026-12-09) — https://www.chosun.com/national/incident/2026/12/09/YN3HS2PCORF7JBKKP4GL6HCPWA/

**Newspic Partners**: WikiTree, "LG Energy Solution restarts all 15 plants 87 hours after the stop; intrusion path still unknown" (2026-12-10 00:26) — https://im.newspic.kr/Qm8Mnns

[Notice] Newspic Partners affiliate link; clicking may earn a commission.
