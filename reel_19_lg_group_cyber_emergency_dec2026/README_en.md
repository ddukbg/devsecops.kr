# LG Group Cascading Cyber Emergency — LG Energy Solution Global Plant Halt & LG CNS Cloud PC (VDI) Suspected Intrusion (2026-12-07)

[한국어](README.md) | [English](README_en.md)

> Verified as of `2026-12-07 13:30 KST` via DART regulatory filing and five independent Korean news outlets. Confirmed facts and unconfirmed details (such as direct correlation between the two incidents, data exfiltration, and initial attack vector) are strictly separated.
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

---

## 3. Confirmed vs. Unconfirmed

- **Confirmed**: Global plant production halt (DART filing); suspected VDI intrusion reported to KISA by LG CNS; temporary VDI shutdown across LG Electronics, LG Display, and LG Innotek; partial system recovery already underway at LG CNS and some affiliates.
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
