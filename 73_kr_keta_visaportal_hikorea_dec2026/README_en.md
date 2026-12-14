# Korea's K-ETA breach — visa portal and Hi Korea hit by the same type of attack (2026-12-13~15)

[한국어](README.md) | [English](README_en.md)

> Ministry of Justice notice "Visa Portal, Hi Korea and K-ETA website attack" (2026-12-14) · Yonhap 2026-12-14 19:55 KST · Hankyoreh 2026-12-14 20:35 KST · Chosun Biz 2026-12-14 21:16 KST · Compiled 2026-12-15 08:10 KST

## Summary

Korea's electronic travel authorization site (**K-ETA**), run by the Ministry of Justice's Korea Immigration Service, was attacked on **2026-12-13 at 15:50 KST** through an exploited security vulnerability. The ministry says the application data of **about 12,000 foreign nationals** is believed to have been leaked. The next day (12-14) the **Visa Portal (visa.go.kr)** and **Hi Korea (hikorea.go.kr)** were hit by **"the same type of attack"**; whether personal data was exposed there is still under investigation.

## Confirmed facts (per the Ministry of Justice notice)

| Item | Detail |
| --- | --- |
| First detection | 2026-12-13 (Sun) around 15:50 KST, exploited vulnerability on the K-ETA website |
| Estimated scope | K-ETA application data of about 12,000 foreign nationals |
| Follow-on attacks | 2026-12-14, same type of attack confirmed on the Visa Portal and Hi Korea (leak status under review) |
| Operator | Korea Immigration Service, Ministry of Justice |
| Response | Rapid response team led by Immigration Service Commissioner Yong-ho Cha, emergency security measures, individual notices to affected applicants, report to the Personal Information Protection Commission, police investigation requested |
| Visa Portal status | Maintenance notice and access blocked from 2026-12-14 16:30 (Hankyoreh) |

K-ETA was introduced in 2021. Nationals of **112 countries** who can enter Korea without a visa apply online before departure. The application form asks for **passport details, email address and a photo** (Chosun Biz).

## Not yet disclosed (as of 2026-12-15 08:10 KST)

- The exact number of affected people. "About 12,000" is the ministry's **estimate**; the precise scope and timeline are under investigation.
- Which fields were actually exposed. The form's contents are known; what left the system is not.
- The vulnerability class and intrusion path. Only "an attack exploiting a security vulnerability" has been stated — no CVE, no flaw description, no attribution.
- Whether the Visa Portal and Hi Korea leaked data. The attacks are confirmed; the leak is not.

No further statement from the Ministry of Justice or the Personal Information Protection Commission was found as of the compile time above.

## Practitioner view — why you check the whole family of sites

The practically useful part of this incident is that **three public-facing portals run by one organization were hit by the same type of attack within a day.** The root cause is not public, so the list below is not an explanation of this incident — it is what to check first in the same situation.

1. **Compare the stack.** If headers, attachments and application/status screens share templates and components, a flaw in one survives in the others. Compare response headers, static asset paths, form field names and error page wording.
2. **Check object-level authorization on unauthenticated lookups.** If changing an application or receipt number opens someone else's application, object-level authorization (BOLA/IDOR) is missing. Public portals often allow status lookups without login, and this is where it usually breaks.
3. **Check that bulk and automated lookups are throttled.** Rate limits, overseas-IP/bot blocking and upload validation (extension, MIME, executability) should be at the same level on all three sites.
4. **Close the gap everywhere at once.** If you blocked a parameter or path at the WAF for one site, deploy the same rule to the whole family.

## Check script

`check_family_portal_surface.sh` is a **read-only** surface checker. It collects response status, server headers, security headers, cookie flags and `robots.txt` reachability, then prints a comparison table so you can see whether several sites look like the same stack. It writes nothing to the server, does not log in, does not submit forms and does not enumerate paths.

```bash
# 1) self-test, no network needed
$ ./check_family_portal_surface.sh --self-test

# 2) run against sites you own or are authorized to test
$ ./check_family_portal_surface.sh https://www.k-eta.go.kr https://www.visa.go.kr https://www.hikorea.go.kr
$ ./check_family_portal_surface.sh --file targets.txt
$ ./check_family_portal_surface.sh --json https://example.go.kr > surface.json
```

Output lists each site's status code, `Server` and `X-Powered-By` headers, presence of four security headers, the number of `Set-Cookie` headers missing `Secure`/`HttpOnly`/`SameSite`, and a final **cross-site fingerprint summary**. A shared fingerprint is a signal that the stack may be shared — not proof that a flaw is shared.

## Secondary-harm warning

- The ministry says affected applicants will be **notified individually**. Contacts that impersonate that notice — "approval cancelled", "pay the fee again", "verify your application" links — may be phishing.
- K-ETA and visa authorities do not ask for card details or bank transfers by phone or text. Type the official address yourself instead of following a link.
- Applicants and travel-agency staff should also review sign-in history and passwords on the email account used for the application.

## Sources

- Ministry of Justice notice, 2026-12-14 — https://moj.go.kr/bbs/moj/183/613244/artclView.do
- Yonhap, 2026-12-14 19:55 KST — https://www.yna.co.kr/view/AKR20261214170600004
- Hankyoreh, 2026-12-14 20:35 KST — https://www.hani.co.kr/arti/society/society_general/1291995.html
- Chosun Biz, 2026-12-14 21:16 KST — https://biz.chosun.com/topics/law_firm/2026/12/14/PQ54X43FF5CJVHVDJPOUK6VRJE/
- OWASP API Security Top 10 (2023) — API1: Broken Object Level Authorization

## Related article (Newspic Partners)

- Aju Business Daily, 2026-12-14 20:20 KST — https://im.newspic.kr/9xOVEeR

[Notice] Newspic Partners affiliate link; clicking may earn a commission.

## Card news

- `slides/` — seven 1080×1350 slides (1 and 4 are MP4 animations)
- `caption.txt` — Instagram caption (comment keyword `KETA`)
