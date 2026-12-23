# Korea Credit Card Settlement (KOCES) SmartRPA breach — encrypted card numbers and a decryption function ran together (as of 2026-12-23)

[한국어](README.md) | [English](README_en.md)

**Korea Credit Card Settlement Co., Ltd. (KOCES)**, a Korean payment specialist providing VAN (value-added network for card payments) and PG (payment gateway) services, disclosed that its merchant settlement system **SmartRPA** was accessed without authorization. Per the KOCES notice, the unauthorized access began around **11:24 KST on 2026-12-12**, was discovered around **18:51 KST on 2026-12-16**, and the notice states: “the **encrypted credit card numbers managed by SmartRPA and a decryption-related function were executed together**.” This is a case where encryption at rest alone did not protect card numbers: the same system account that could decrypt them was compromised.

> In one line: **the vault (encryption) and the key (decryption function) sat in the same room.** A settlement/RPA account that needs plaintext card numbers must touch the decryption path; when that account falls, ciphertext becomes plaintext.

## At a glance

| Item | Detail |
| --- | --- |
| **Company** | Korea Credit Card Settlement (KOCES) — founded 1999; VAN and PG business. Recently became an NHN KCP subsidiary (NHN says unrelated to NHN Cloud / PAYCO incidents) |
| **Compromised system** | **SmartRPA** — payment/settlement management used by some merchants. Supplied by **Hanwoori IT** and **owned by KOCES as its own asset**; **Hanwoori IT runs it as an outsourced operator**. Operated separately from the VAN system inside KOCES’s data center |
| **When** | **2026-12-12 11:24** unauthorized access → **2026-12-16 18:51** discovered (about 4 days 7.5 hours) → **12-17** reported to FSS, KISA, and PIPC |
| **Notice** | Posted 12-19 (`SmartRPA 시스템 침해사고 발생 안내`); **updated 12-22 17:46** (`(내용추가)…`); media coverage on 12-23 |
| **Confirmed leaked items** | Customer number · name · **credit card number** · mobile phone number related to cash receipts (may differ per data subject) |
| **Card number** | Stored and managed in encrypted form. **The encrypted card numbers managed by SmartRPA and a decryption-related function were executed together** → actual card numbers may partially have leaked; scope under investigation |
| **Not in the leaked-items list** | Card **expiry** · back-side **CVC** — not included in the confirmed leaked items so far (per company) |
| **Hospitals** | Several hospitals that outsourced payment processing had partial patient data (name, address, etc.) leaked; hospitals sent SMS notices to patients. **The notice does not name hospitals** (a Financial News exclusive names Seoul Paik Hospital) |
| **Service status** | **VAN payment service operates normally** (separate system) · vulnerability review and penetration testing underway; continuing operation and access restrictions under review |
| **Confirmed scale** | **Unknown** — exact scope and number of victims still being checked |
| **Check script** | Read-only `check_payment_key_separation.sh` (`--self-test` **26/26**, `--json`, exit 0/1/2) |
| **Primary sources** | KOCES notice `https://koces.co.kr/bbs/?so_table=notice` · Yonhap 18:23 · ETNews 17:28 · Edaily 19:12 · SBS Biz 18:32 (all 2026-12-23 KST) |

## 1. What happened (per the KOCES notice)

### 1.1 Timeline

| Time (KST) | Event |
| --- | --- |
| **2026-12-12 11:24** | Unauthorized access by an external party leaked personal data managed in **SmartRPA**, used for some merchants’ settlement work |
| **2026-12-16 18:51** | KOCES discovered the incident (about **4 days 7 hours** later) |
| **2026-12-17** | Reported to the Financial Supervisory Service, KISA and the Personal Information Protection Commission |
| **2026-12-19** | Notice #18 “SmartRPA 시스템 침해사고 발생 안내” posted |
| **2026-12-22 17:46** | Notice #19 “(내용추가)…” posted with an update |
| **2026-12-23 14:35–19:12** | Financial News exclusive (14:35) → ETNews (17:28) → Yonhap (18:23) → SBS Biz (18:32) → Edaily (19:12) |

### 1.2 What the notice says (quotes, translated)

> “SmartRPA is a system used for settlement work of some merchants, and KOCES delivers transaction information through SmartRPA. Around 11:24 on 12 December 2026, unauthorized access by an external attack leaked the personal data managed in the system, and we became aware of the incident around 18:51 on 16 December 2026.”

> “The leaked items confirmed so far are as follows, and actual leaked items may differ per data subject. · Merchant settlement information: customer number, name, credit card number · Cash receipt information: mobile phone number”

> “**Credit card numbers have been managed in encrypted form, but SmartRPA confirmed that the encrypted credit card numbers it manages and a decryption-related function were executed together.**”

**Response actions (notice summary)**
- Deleted the compromised account on SmartRPA
- Blocked overseas IP access and restricted allowed IPs (whitelist) for SmartRPA
- Vulnerability review and penetration testing; reviewing whether to keep operating the service and further access limits
- Card members: individual notifications via card companies, overseas payment blocking and stronger FDS (Yonhap)
- Damage reporting and individual remedy guidance (inquiry email added in the 12-22 update)

### 1.3 What the press adds

- **Yonhap (18:23)**: encrypted card numbers leaked and a decryption-related function in the system was confirmed to have run → actual card number exposure cannot be ruled out. “The scope of actually decrypted card numbers is being checked; card expiry and CVC are not among the confirmed leaked items.” SmartRPA supplied by Hanwoori IT, KOCES asset, outsourced operation by Hanwoori IT. “The VAN payment service operates normally.” Several hospitals that outsourced payment processing had partial patient data leaked and sent SMS notices.
- **ETNews (17:28)**: “both the encrypted card numbers and the decryption-related function that can read them in unencrypted form were leaked” — wording differs from the notice/Yonhap (“executed together”); both are recorded here.
- **Edaily (19:12)**: managed encrypted, but the function used to decrypt was confirmed to have run; exact scope not confirmed.
- **SBS Biz (18:32)**: same as Yonhap.
- **Financial News exclusive (14:35)**: non-authorized access to the merchant service system provided to **Seoul Paik Hospital**; confirmed leaked items were patient number and name; card data and medical records not confirmed. **The official notice names no hospital, only “several hospitals.”**

## 2. Why encryption at rest was not enough

| Step | What happened |
| --- | --- |
| ① Encrypted storage | Card numbers kept as ciphertext cannot be read from the ciphertext alone without a key. |
| ② Plaintext is needed somewhere | Settlement, cash receipts and merchant notices need the original number, so a decryption path (function, key, permission) exists in the system. |
| ③ The decryption function ran in the same system | Per the notice, the ciphertext managed by SmartRPA and a decryption-related function were executed together. That account held decryption permission; keys and plaintext live in the memory of the server/account running the function. |
| ④ Result | Ciphertext leaked and actual card number exposure cannot be ruled out. Expiry and CVC were not in the confirmed list, but a plain card number is still enough for phishing or fraudulent-payment attempts when combined with other data. |

### Key-separation principles for practitioners

1. **Do not keep encryption and decryption keys on the same server/account.** Put the KEK in an HSM/KMS, wrap DEKs per version/purpose/tenant.
2. **The default should be to not store the PAN at all.** Keep only tokenized values (PG/card-network tokens) and masked values (last 4); isolate any plaintext feature behind a dedicated decrypt service with a minimal caller list.
3. **Decryption must be a controlled function, not an open service.** Require separate permission, mTLS, rate limits, per-call audit logs (who, when, what, how many), and alerts on bulk or repeated overnight calls.
4. **Do not give plaintext rights to RPA/batch/settlement accounts.** If unavoidable, expose only read-only masked/token values, separate from admin accounts; block overseas IPs, use IP allowlists and MFA by default.
5. **Apply the same standard to suppliers and outsourced operators.** Inventory supplier accounts, network paths and change rights; keep them from pivoting into other systems (e.g. VAN); keep change logs.
6. **Start notification and blocking at the “possible leak” stage.** Pre-define criteria for card-company-assisted notification, overseas payment block, FDS tuning and reissue recommendations.

## 3. Practitioner checklist (outsourced settlement / RPA systems)

| Area | Question | Action now |
| --- | --- | --- |
| ① Card data inventory | Where are PAN/CVC/track2 stored — plaintext columns, logs, backups, staging? | Search schemas/ORM/logs for `card_no`, `cvv`, `track2`; delete unnecessary plaintext; mask logs |
| ② Key separation | Are encrypt and decrypt keys on the same file/server/account? In code or config (.env, application.yml)? | Move to KMS/HSM/Vault, split KEK/DEK, remove and rotate keys in code/config |
| ③ Decrypt control | Who can reach the decrypt function? Are calls audited? | Split a dedicated decrypt service, per-caller permissions and rate limits, audit logs, bulk-call alerts |
| ④ RPA/admin accounts | Do RPA/batch/settlement accounts have admin/root/broad rights? Are overseas IPs open? | Least-privilege read-only accounts, block overseas IPs, IP allowlist, MFA, rotate passwords and keys |
| ⑤ Outsourcing/supply chain | Which accounts/paths do suppliers use? Is it separated from VAN/core networks? | Inventory supplier accounts and paths, network/permission separation, change logs, security obligations in contracts |
| ⑥ Detection/response | How fast do you see bulk decrypt calls or odd IPs? What are notify/block criteria? | Detector for decrypt calls and IP anomalies, FDS integration, documented card-company notification/overseas-block/reissue criteria |

## 4. Check script — `check_payment_key_separation.sh`

Scans repositories and config files **read-only** for card decryption paths and key-separation gaps. It executes, modifies and transmits nothing.

```bash
bash check_payment_key_separation.sh --self-test
bash check_payment_key_separation.sh --dir ./repo
bash check_payment_key_separation.sh --dir ./repo --json
```

- Exit codes: `0` no WARN (INFO only) · `1` WARN found · `2` usage/execution error
- WARN checks: `decrypt_call_site`, `encrypt_decrypt_same_file`, `hardcoded_key`, `plaintext_pan`, `cvc_or_track_storage`, `ip_allow_all`, `secret_in_config`, `decrypt_without_audit`, `rpa_admin_account`
- INFO: `decrypt_no_keyservice`
- Self-test: `--self-test` **26/26**

## 5. Confirmed / Unconfirmed

**Confirmed (KOCES notice 12-19, updated 12-22 17:46; Yonhap, ETNews, Edaily, SBS Biz on 12-23)**
- Unauthorized access at 11:24 on 12-12 → discovered 18:51 on 12-16 → reported 12-17 to FSS, KISA and PIPC.
- Leaked items: customer number, name, credit card number, mobile number for cash receipts. May differ per data subject.
- Card numbers were stored encrypted; encrypted card numbers managed by SmartRPA and a decryption-related function were executed together.
- Expiry and CVC are not in the confirmed list. Scope of actually decrypted numbers under investigation.
- SmartRPA: supplied/outsourced-operated by Hanwoori IT, owned by KOCES, separate from the VAN system. VAN payment service normal.
- Several hospitals with outsourced payment processing had partial patient data leaked and sent SMS notices.
- NHN KCP subsidiary, but unrelated to NHN Cloud / PAYCO incidents (per NHN).
- Actions: account deletion, overseas IP block, IP allowlist, vulnerability review/pen test, review of service continuation, card-company notifications, overseas payment block, FDS strengthening.

**Unconfirmed**
- Exact scope/count of victims.
- How the admin account was taken (phishing, credential stuffing, vulnerability, etc.).
- Whether actually decrypted card numbers leaked, and the scope.
- Abuse/secondary harm (smishing, voice phishing, fraudulent payments).
- Hospital names (not in the notice; Financial News exclusive names Seoul Paik Hospital).
- Outsourcing contract/permission scope; additional merchant/hospital notifications.

## 6. Sources (viewed directly, 2026-12-23 KST)

- KOCES notice list `https://koces.co.kr/bbs/?so_table=notice` — #18 (2026-12-19), #19 (2026-12-22 17:46:04)
- KOCES notice body `https://koces.co.kr/bbs/?so_table=notice&mode=VIEW&num=1910`
- Yonhap 2026-12-23 18:23 `https://www.yna.co.kr/view/AKR20261223165100017`
- ETNews 2026-12-23 17:28 `https://www.etnews.com/20261223000453`
- Edaily 2026-12-23 19:12 `https://www.edaily.co.kr/News/Read?mediaCodeNo=257&newsId=05395606645681472`
- SBS Biz 2026-12-23 18:32 `https://biz.sbs.co.kr/article/20000354732`
- Financial News 2026-12-23 14:35 (exclusive) `https://www.fnnews.com/news/202612231431216233`

## 7. Copyright and disclaimer

- Screenshots quote public notices and news pages for review/summary purposes; copyright remains with each publisher.
- Compiled from public notices and press as of 2026-12-23. Figures and items may change as the investigation continues.
- Patch, account and operational decisions should follow your organization’s security policy and legal/privacy review.
