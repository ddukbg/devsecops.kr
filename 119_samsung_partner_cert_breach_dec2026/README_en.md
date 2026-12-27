# Why Samsung's internal cloud stayed open for 53 hours — a certificate stolen from a partner's code repository (2026-12-27)

[한국어](README.md) | [English](README_en.md)

A Hankyoreh exclusive on 2026-12-27 reported that an outside partner of Samsung Electronics' Device Solutions (DS, semiconductor) division was hacked, exposing **1,625 records** of employee contact information in the work cloud Samsung uses. The attacker breached the partner's source-code repository, stole a **certificate that grants access to Samsung Electronics systems**, used it to pass account authentication, then entered a document-sharing platform and downloaded files stored in the cloud. The exfiltration ran for **about 53 hours from December 6 to 8**.

> One-line summary: **The Samsung access certificate (key) kept in a partner's code repository was stolen and the internal cloud door stood open for about 53 hours. What leaked was not customer data but 1,625 employee contact records, and Samsung rotated the certificates, blocked external-IP logins and tightened its rule so operational private keys are generated in-house.**

## At a glance

| Item | Detail |
| --- | --- |
| What | Partner's source-code repository hacked → Samsung system-access certificate stolen → account authentication passed → files downloaded from the cloud storage of a document-sharing platform |
| Leaked | **975** mobile numbers (**145** also with names) + **642** office numbers = **1,625 records**. Samsung employee contact data, **not customer data** |
| Window | **12/6–12/8, about 53 hours**. Noticed on the evening of 12/9 → reported to the PIPC and authorities on 12/11 → PIPC investigation opened 12/23 |
| Response | 12/8 certificate rotated and all replaced copies deleted; 12/10 external-IP login blocked; rule tightened so operational private keys are generated and stored in Samsung's controlled internal environment; security audit and training for the partner |
| Source of confirmation | Material the office of Rep. Kim Hyung-yeon (Rebuilding Korea Party) received from the Personal Information Protection Commission (PIPC) + Samsung's breach report (as cited by Hankyoreh) |
| Unconfirmed | Partner name, attacker identity, exact permissions of the stolen certificate, KISA investigation result (Samsung: "awaiting the results of the Korea Internet & Security Agency's investigation") |
| Original | Hankyoreh, 2026-12-27 15:38 KST exclusive (reporter Seo Hye-mi) https://www.hani.co.kr/arti/economy/economy_general/1293821.html |
| Fact-check & sources | [sources.md](sources.md) (primary article read directly 2026-12-27 16:31–16:45 KST, cross-checked with Newming and BeLoud) |
| DM keyword | `SAMSUNGKEY` |

## In five plain steps

1. **The key was left in a partner's warehouse** — The digital key that opens Samsung systems, a **certificate**, sat inside a partner's source-code repository (code warehouse). The attacker did not go through Samsung itself; they broke into that warehouse first and stole the key.
2. **They opened the door with the stolen key** — The certificate itself was accepted by the account authentication system. The attacker passed authentication, entered the document-sharing platform and downloaded files kept in the cloud.
3. **The door stayed open for about 53 hours** — Exfiltration ran from December 6 to 8. Samsung noticed only on the evening of the 9th and reported to authorities on the 11th; the PIPC opened its investigation on the 23rd.
4. **What left was 1,625 employee contact records** — 975 mobile numbers (145 with names attached) and 642 office numbers. Employee contacts, not customer data.
5. **What Samsung changed afterwards** — Replaced the used account certificate and deleted all certificates, blocked logins from external IPs, and tightened the rule so **operational private keys are created and kept only in Samsung's controlled internal environment**. It also ran a security audit and training at the affected partner.

## Timeline (2026, KST)

| When | What |
| --- | --- |
| 12/6 | Exfiltration begins |
| 12/8 | Exfiltration ends (about 53 hours). The certificate for the account used is replaced with a new one and all certificates, including replaced ones, are deleted |
| 12/9 evening | Samsung detects the leak |
| 12/10 | External login blocked (policy blocking unauthorised access from external IPs) |
| 12/11 | Reported to the PIPC and other authorities |
| 12/23 | PIPC opens an investigation into the Samsung Electronics breach |
| 12/27 | Hankyoreh exclusive (based on material Rep. Kim's office obtained from the PIPC) |
| 12/28 | Rep. Kim's office to hold a National Assembly forum on supervision standards for outsourced personal data |

## The recurring "someone we trusted" pattern — three other Korean incidents the same month

| Incident | Where it was entrusted | Confirmed impact |
| --- | --- | --- |
| Samsung Electronics (reported 12/27) | Certificate in an outside partner's source-code repository | 1,625 employee contact records |
| Toss (12/24–27) | Integration access key of US DLP vendor Nightfall, stolen | 4,507 affiliate and partner-company employees |
| NHN Cloud (11/29–12/6) | Cloud provider's data centre compromised (GPU driver flaw, patch lag) | NHN Payco 5.7M individual members + 360K merchants = about 6.06M people |
| MetaM (11/12–) | System hack at a customer-service outsourcing vendor | ~150 companies and ~200 contact centres (Samsung Fire & Marine 18, Bungaejangter 49, Mega MGC Coffee 30, Coinone, etc.) |

Korea's Personal Information Protection Act requires the company that entrusts personal-data processing to **supervise** its contractor — training, checking how the data is handled — and the entrusting company can be fined if it neglects this. The four incidents are not connected to each other; what they share is that each began at a place the data or access was entrusted to (a partner, a cloud provider, an outside vendor).

## Three checks for your company today (checklist)

| # | Check | In practice |
| --- | --- | --- |
| ① | **Are certificates or keys left in partner code?** | Run secret scanning on partner and contractor repositories, CI configs and environment files for certificates, API keys and service-account keys that access your systems. If a key was ever issued there, revoke and reissue it |
| ② | **Are external-IP logins blocked?** | Check whether admin and work cloud accounts can log in from the internet without an allowed-IP, internal-network or VPN condition. Where possible add an IP allowlist and separate admin consoles alongside MFA |
| ③ | **Is there an expiry and rotation cycle?** | Keep a list of certificates and keys issued to partners and automation with owner, scope and expiry; generate and store operational private keys only in an internally controlled environment; document the rotation procedure for a leak |

> In an incident, **when you noticed (53 hours)** matters more to the damage than when it started. Watch alerts on authentication systems and document-sharing platforms together with issuing and usage logs for certificates given to outside partners.

## Confirmed · unconfirmed (as of 2026-12-27)

**Confirmed (Hankyoreh exclusive; second reports match)**
- Samsung DS partner's source-code repository → Samsung access certificate stolen → account authentication passed → files downloaded from the document-sharing platform's cloud storage.
- 1,625 records = 975 mobile numbers + 642 office numbers; 145 mobile numbers also had names. Employee contacts, not customer data.
- Exfiltration 12/6–12/8, about 53 hours; noticed 12/9 evening; reported 12/11; PIPC investigation opened 12/23.
- 12/8 certificate rotated and all deleted; 12/10 external-IP login blocked; operational private keys generated and kept in Samsung's controlled internal environment; audit and training for the partner.
- Second reports (Newming 15:34, BeLoud 07:39) carry the same figures (1,625 · 975 · 642 · 145 · 53 hours · 12/9 · 12/11 · 12/23).

**Unconfirmed / not disclosed**
- Partner name, attacker identity, exact permission scope of the stolen certificate.
- Samsung's official position is "awaiting the results of the Korea Internet & Security Agency's investigation"; no KISA result yet.
- IT Chosun's 12-11 report of "thousands of documents, tens of GB" is an estimate and separate from the 1,625 personal records here — not used on the slides or in the caption.
- Exact start and end times were not disclosed, so only "about 53 hours" is stated.

## Sources

- **Hankyoreh (2026-12-27 15:38, updated 16:14) exclusive** — "[Exclusive] Samsung Electronics was breached too: 1,625 personal records leaked… fallout of semiconductor partner hack" https://www.hani.co.kr/arti/economy/economy_general/1293821.html
- Newming (2026-12-27 15:34) https://newming.io/news-block/bb00305a3645546b8752ff75152d4a1b
- BeLoud (2026-12-27 07:39) https://www.beloud.com/news/154310920
- Background: IT Chosun 12-11 exclusive as summarised by IAX 12-15 https://news.iax.kr/2026-12-15/samsung-cloud-chain/ · IT-News 12-12 · CyberTissue 12-12/26 https://cybertissue.ai/2026/12/12/samsung-electronics-cloud-leak/
- Related incidents: Toss notice https://toss.im/notices/26426 · Hankyung TV 12-27 · Hankyoreh NHN Payco 12-08 https://www.hani.co.kr/arti/economy/it/1291093.html · Yonhap 12-08 https://www.yna.co.kr/view/AKR20261208106300017 · DailySecu MetaM 12-02 https://www.dailysecu.com/news/articleView.html?idxno=209912
- Full slide-by-slide fact check and quoted original text: [sources.md](sources.md)
