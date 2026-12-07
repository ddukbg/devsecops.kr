# LG Group Cascading Cyber Emergency — LG Energy Solution Global Plant Halt & LG CNS Cloud PC (VDI) Suspected Intrusion (2026-12-07)

[한국어](README.md) | [English](README_en.md)

> Verified as of `2026-12-08 05:00 KST` via DART regulatory filing, five independent Korean news outlets, and a Dec 7 evening follow-up report on production restarts and the police probe. Confirmed facts and unconfirmed details (such as direct correlation between the two incidents, data exfiltration, and initial attack vector) are strictly separated.
> Prior report: [`lgensol-global-it-shutdown-2026-12`](../lgensol-global-it-shutdown-2026-12)

---

## 1. Plain-Language Analogy

Imagine a large apartment complex where one building's **backup power generator (LG Energy Solution's global manufacturing plants)** shuts down, and on the same day the **shared elevator system (LG CNS-operated Cloud PC / VDI)** detects suspicious activity and suspends service across neighboring buildings.

Because shared VDI environments centralize access across multiple affiliates, security teams proactively cut access first to prevent lateral movement before completing forensic verification.

---

## 2. 36-Hour Timeline (KST)

- **`Dec 6 (Early AM)` — LG Energy Solution**: Detected suspected external cyberattack (ransomware suspected) and proactively isolated global networks within ~2.5 hours.
- **`Dec 6` — LG CNS**: Detected suspected cyber intrusion in Cloud PC (VDI) environments operated for certain LG affiliates; immediately blocked access and reported to KISA.
- **`Dec 7 10:04` — LG Energy Solution (DART Filing)**: Officially disclosed production halt across all domestic (Ochang Plants 1 & 2) and overseas (North America, Europe, China) manufacturing sites; restart date undetermined *(disclosed domestic entity annual revenue figure: KRW 7.6616T — regulatory baseline, not actual loss)*.
- **`Dec 7 11:38–11:52` — Affiliates**: LG Electronics suspended VDI and shifted employees to local PCs; LG Display detected abnormal external access attempts and blocked external/VDI connections; LG Innotek paused Cloud PC operations.
- **`Dec 7 15:00` — LG Energy Solution / Police**: The company's own investigation found **no direct hacking damage so far — no technology or information theft and no loss of plant control**. At the same time 7 of 15 global sites finished system checks and resumed production (about 32 hours after detection). The National Office of Investigation's Cyber Terrorism Investigation Unit opened a preliminary probe, citing the severity of the case *(Ajunews, Dec 7 19:09 KST)*.
- **`Dec 7 22:00` — LG Energy Solution**: **10 of 15 global sites back in production** (7 at 15:00, three more within seven hours). The remaining five will restart after safety checks; a full-normalization date is undetermined *(Ajunews, Dec 7 22:59 KST)*.

---

## 3. Confirmed vs. Unconfirmed

- **Confirmed**: Global plant production halt (DART filing); suspected VDI intrusion reported to KISA by LG CNS; temporary VDI shutdown across LG Electronics, LG Display, and LG Innotek; partial system recovery already underway at LG CNS and some affiliates; production restarted at 7 of 15 global sites by 15:00 and 10 by 22:00 local Korean time on Dec 7; police preliminary investigation opened.
- **Unconfirmed**: Direct correlation between the LG Energy Solution attack and LG CNS VDI intrusion; customer/personal data exfiltration (none confirmed as of official statement); initial access vector, malware family, and full restart timeline.

---

## 4. Practical DevSecOps Audit Script

Run the included read-only script [`check_vdi_ot_isolation.sh`](check_vdi_ot_isolation.sh) to audit risky VDI/lateral ports, dual-homed routes, log retention, and AWS immutable backup locks:

```bash
chmod +x check_vdi_ot_isolation.sh
./check_vdi_ot_isolation.sh
```

---

## 5. Sources

- DailySecu (2026-12-07 11:38 KST): https://www.dailysecu.com/news/articleView.html?idxno=210017
- Edaily (2026-12-07 11:41 KST): https://www.edaily.co.kr/News/Read?newsId=02171366645676224&mediaCodeNo=257
- IT Chosun (2026-12-07 11:50 KST): https://it.chosun.com/news/articleView.html?idxno=3000000002742
- MoneyToday (2026-12-07 11:51 KST): https://www.mt.co.kr/tech/2026/12/07/2026120711485060878
- Ajunews (2026-12-07 11:52 KST): https://www.ajunews.com/view/20261207114755255
- Ajunews (2026-12-07 19:09 KST), police probe: https://www.ajunews.com/view/2026120719090567030
- Ajunews (2026-12-07 22:59 KST), 10 of 15 sites restarted: https://www.ajunews.com/view/2026120722593821035

---

## 6. Related Korean Coverage (Newspic Partners)

- [LG Energy Solution restarts 10 of 15 halted production sites (Ajunews, Dec 7 22:59 KST)](https://im.newspic.kr/sxAEhGc)
- [Police open preliminary probe into the LG Energy Solution cyberattack (Ajunews, Dec 7 19:09 KST)](https://im.newspic.kr/99IKORn)
- [LG CNS says suspected hacking of affiliate Cloud PCs (Edaily, Dec 7 11:41 KST)](https://im.newspic.kr/n8Ge7k0)
- [LG Energy Solution halts all plants at home and abroad after cyberattack (Ajunews, Dec 7 11:52 KST)](https://im.newspic.kr/Nrz5flS)

> [안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.
