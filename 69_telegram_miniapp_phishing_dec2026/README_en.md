# Telegram "chat is moving" fake Mini App phishing — why people type a genuine 5-digit login code into a fake screen

[한국어](README.md) | [English](README_en.md)

> KISA Bohonara advisory, 2026-12-12 · internal notices from the Korean National Police Agency, Ministry of the Interior and Safety (MOIS) and the Office of National Security · compiled 2026-12-14

## In one line

A work Telegram group receives **"the chat is moving"** together with an invitation to a fake **Telegram Mini App**. The link opens a page that looks like a Mini App and asks for a phone number. **At the moment the input is requested, the attacker also triggers a real Telegram login**, so the victim's phone receives a **genuine 5-digit login code** — and the victim, assuming the flow is normal, types that code into the fake screen. Once the account is taken over, **the stolen account (a colleague's name) re-sends the same message to other rooms.**

The point is not that the fake screen is elaborate. The fake screen and the real notification **appear at the same moment**. The code is genuine; only the destination is the attacker.

## What happened

### 1. Delivery — "the chat is moving" in a work group

- The attacker posts in a work Telegram group: **"The chat (link-based room) is moving!"**, **"Press the button below to move to the new chat"**, and a **Mini App invitation card** with `Open` / `Start` buttons.
- Moving a room is routine in many organizations, so clicking is reasonable. In the message Yonhap News published on 2026-12-12, the bot's Mini App card was attached to the text.

### 2. The trap — the fake screen and the real code arrive together

| Step | What happens |
| --- | --- |
| ① | The link opens a **fake verification screen** styled as a Mini App and asks for a **phone number** |
| ② | The moment the number is entered, **the attacker requests a real Telegram login** |
| ③ | The victim's **real Telegram app** receives a **5-digit login code** |
| ④ | The victim assumes "a code screen appeared, so this is the flow" and enters the **5-digit code — which is the login code for the attacker's session** |
| ⑤ | The attacker's session opens and the **account is taken over** |

KISA's advisory marks this exact point as **"the fake Mini App code-entry screen and the real Telegram login-code notification are sent at the same time."** Maeil Business Newspaper and Money Today describe the same mechanism: when the fake screen asks for a code, a real Telegram login code is issued, so the user mistakes it for the normal flow.

The fields requested are **phone number, verification code (the 5-digit code), and QR code**. Some variants ask for QR, so **scanning a QR code is the same kind of input**.

### 3. Spread — the stolen account re-sends the message

- The stolen account keeps posting the same phishing message **under a colleague's name** to the rooms that account belongs to. Recipients see a message from someone they know.
- One victim therefore spreads the campaign across an organization, and **the "move the room" instruction itself becomes contaminated**.

### 4. Response — notices on 2026-12-12

| Date | Body | Content |
| --- | --- | --- |
| 2026-12-12 | **KISA Bohonara** | Advisory "Caution: account-takeover phishing abusing Telegram Mini App" — overview, mechanism, a four-step response table, hardening settings |
| 2026-12-12 | **KNPA Future Security Policy Bureau** | Notice to all staff — unsolicited messages claiming the room was destroyed and must be moved, containing unknown links; clicking risks compromise |
| 2026-12-12 | **Ministry of the Interior and Safety** | Repeated malicious messages in work chats — do not press `Open`/`Start`, do not enter phone number, verification code or QR; suspend rooms where the message appeared |
| 2026-12-12 | **Office of National Security** | Urgent notice to Blue House staff, "caution on malicious Telegram messages and chat-room cleanup" (reported by Maeil Business on 12-13) |

- Some Blue House staff also received the move message and link, and **several working-level group chats were destroyed and re-created**.
- **No actual account-takeover damage has been confirmed.** MOIS said the notice was not sent because of an internal incident, and police staff account takeover was not confirmed either. The notices are **preventive**.
- The Office of National Security asked that **announcements about a new room not be made through the old room** but through phone calls or another work messenger.

## KISA four-step response

| Step | Situation | Action |
| --- | --- | --- |
| ① | Received the message, **did not click** | Do not click |
| ② | **Clicked only** | Stop: do not enter the 5-digit code, phone number or QR |
| ③ | Clicked and **entered the 5-digit code** | Change password + enable hardening settings |
| ④ | **The move message was sent from your account** | Change password + hardening settings + check devices and terminate suspicious sessions |

KISA also recommends **backing up important material and leaving or destroying the affected room**. MOIS asks users to **notify the information security team** if they already entered information, and to invite **only vetted people** to a new room.

## Hardening settings (Telegram)

| Item | Path |
| --- | --- |
| Two-step verification | Settings → Privacy and Security → Two-Step Verification |
| Passkey | Settings → Privacy and Security → Passkeys → Add Passkey → Face ID / fingerprint / PIN |
| Active sessions | Settings → Privacy and Security → Devices → unknown device or foreign login → Terminate Session |

**Two-step verification is the decisive control.** As MOIS explained through the press, with an additional password set, **a leaked login code alone is not enough to sign in**. Since the last step of this campaign is entering a 5-digit code, making the account resistant to a single leaked code is the most direct defense.

## IOC

- **Suspicious bot account published by KISA: `@psychoplus_bot`** (in the IOC section of the 2026-12-12 advisory)
- KISA did **not** publish the impersonated domains or Mini App names. There is no "block this domain" list, so the judgment has to be: **do not open links that are not on official Telegram domains** (`t.me`, `telegram.org`, and so on).

## Confirmed / not confirmed

| Type | Detail |
| --- | --- |
| Confirmed | The mechanism (fake Mini App → genuine 5-digit code → session takeover), the fields requested (phone, code, QR), re-distribution from stolen accounts, the 2026-12-12 KISA advisory and the police/MOIS/National Security notices, the destruction and re-creation of several working-level rooms, the bot `@psychoplus_bot` |
| Not confirmed | **Actual number and scale of account takeovers** (no reports), impersonated domains and Mini App names, the operator, victim count, total volume of messages sent from stolen accounts, platform-level action by Telegram |

## Practical checklist

**Individual**

1. If you did not click, leave it. **Confirm with the room owner by phone or another messenger.** Asking inside the same room means verifying through a contaminated channel.
2. If you clicked, **stop before the phone number, 5-digit code or QR.** Close the window and check **Devices** in Telegram settings.
3. If you entered the code, **change the password, enable two-step verification and a passkey**, terminate unknown and foreign sessions, then **tell your security team**.
4. For an exposed room, **back up the material and leave or destroy the room.** Invite **only vetted people** to the new room and announce it **through another channel**.

**Organization**

1. Define a **room-migration announcement procedure** — announce through an offline channel rather than a link, and use only official invite domains.
2. Make **two-step verification and passkeys the default** for work messengers, and train people that a screen asking for a 5-digit code is itself the anomaly.
3. Keep a **link-checking tool** for messages posted in rooms (script below). In a shared room, one person checking and reporting back is faster.
4. For a suspected takeover, **do not stop at a password change** — terminate sessions and review the account's rooms and recent outbound messages.

## Invite-link checker

`check_telegram_invite_links.sh` — offline judgement on whether a link posted in a work room is on an official Telegram domain, carries a Mini App launch parameter, or hides a shortener, lookalike domain, IP literal or `@` userinfo trick. It makes no network requests and changes no files.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/69_telegram_miniapp_phishing_dec2026/check_telegram_invite_links.sh

bash check_telegram_invite_links.sh --self-test        # 12 logic cases
bash check_telegram_invite_links.sh --guide            # KISA 4 steps, settings paths, IOC
bash check_telegram_invite_links.sh --url "https://t.me/example_bot/app?startapp=x"
bash check_telegram_invite_links.sh --file links.txt --json
```

| Exit code | Meaning |
| --- | --- |
| 0 | All input links are within official domains |
| 1 | At least one HIGH (suspicious) or MEDIUM (needs verification) link |
| 2 | Usage error / no input |

Verdicts: **HIGH** — not an official Telegram domain, lookalike token (`telegrm` etc.), Unicode or punycode host, IP literal, `https://t.me@evil.example` userinfo bypass, non-http(s); **MEDIUM** — shortener, resolve the final destination; **INFO** — Mini App parameter (`startapp`), invite link (`joinchat`, `t.me/+…`), web preview.

An **OK verdict does not prove safety.** Even inside an official domain's Mini App, **stop on the spot if a screen asks for a phone number, a 5-digit code or a QR code** — that is the core of the KISA advisory.

## References

- KISA Bohonara advisory (2026-12-12) — <https://www.boho.or.kr/kr/bbs/view.do?bbsId=B0000133&menuNo=205020&nttId=73324&pageIndex=1>
- Yonhap News (2026-12-12 16:59) — <https://www.yna.co.kr/view/AKR20261212040500530>
- Maeil Business (2026-12-12 16:37) — <https://www.mk.co.kr/news/politics/12232676>
- Maeil Business exclusive (2026-12-13 20:35) — <https://www.mk.co.kr/news/politics/12232848>
- Money Today (2026-12-12 16:23) — <https://www.mt.co.kr/society/2026/12/12/2026121216041057044>
- Edaily (2026-12-12) — [Newspic link](https://im.newspic.kr/X387DDW)

[Notice] Newspic Partners affiliate link; clicking may earn a commission.
