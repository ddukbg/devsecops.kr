# Hyundai Card merchant-owner data leak (~840,000 records) — a 2016 outsourced 'reward-rate lookup' API returned six personal fields (as of 2026-12-24)

[한국어](README.md) | [English](README_en.md)

The cause of the **Hyundai Card** merchant-owner data leak has been confirmed as a **development error in the 'merchant reward-rate lookup' service built by an outside contractor in 2016**. The public, no-login lookup page called an API that was supposed to return only the **merchant name and reward rate**, but a coding error left **six merchant-owner fields — name, account-holder name, phone number, home address, email and bank account number — in the response**. The screen did not show them, but pressing **F12 (developer tools) → Network** and searching a merchant revealed the whole response.

> One line: **Hiding data on the screen is not protection.** The UI only draws part of the response; the full JSON the server sent reaches the user's browser (Excessive Data Exposure, OWASP API3). On 2026-12-24 the Personal Information Protection Commission (PIPC) submission named the cause as a **'development mistake'** (News1, 13:15). KBS's 12-23 exclusive reported that the attacker also **decrypted the encrypted bank account numbers** (the company says it is investigating; method and key-management cause are unconfirmed).

## At a glance

| Item | Detail |
| --- | --- |
| **Cause (official)** | Listed as a **'development mistake'** in the PIPC submission (Rep. Kim Hyeong-yeon's office; News1 2026-12-24 13:15) |
| **Service** | 'Merchant reward-rate lookup' — **public, no login** · **built by an outside contractor in 2016**, managed in-house since |
| **What leaked** | Response was designed to carry **merchant name and rate** only → a development error added **6 merchant-owner fields** |
| **6 exposed fields** | Merchant-owner name · account-holder name · phone number · home address · email · bank account number |
| **Not exposed (company)** | Resident registration number · card payment details · individual member data |
| **Exposure path** | Repeated calls to the no-login lookup API · **F12 → Network** shows fields not rendered on screen |
| **Scale (units differ by outlet)** | ~**800,000 people** (deduplicated merchant owners) · ~**840,000 records** (PIPC submission, News1) · ~**1.54 million records** (KBS count) |
| **Timeline** | 12-04 incident → 12-06 12:00 mass lookups detected → 12-06 12:40 malicious IP blocked, extra fields removed → 12-08 report → 12-10 FSS on-site inspection → 12-22 vice-chairman apology → 12-23 KBS exclusive (decryption) → 12-24 PIPC submission |
| **Unconfirmed** | How the account numbers were decrypted and any key-management cause · attacker identity · second-stage harm · exact victim count |
| **Practitioner checks** | Response field allowlist · separate response DTO · rate limits on no-login lookups · response logs and caches |
| **Check script** | Read-only `check_api_excessive_exposure.sh` (`--self-test` **27/27**, `--json`, `--dir`, exit codes 0/1/2) |
| **DM keyword** | `F12API` |

## 1. What happened

News1 (via Financial News, 2026-12-24 13:15, updated 13:45) quoted materials the **Personal Information Protection Commission (PIPC)** submitted to Rep. Kim Hyeong-yeon of the National Assembly's Political Affairs Committee.

- The affected service is the **'merchant reward-rate lookup' page**, open to anyone **without a separate login**; users can search a **merchant name, address, phone number and point reward rate**.
- The service was **built by an outside contractor in 2016** and has been **managed by Hyundai Card itself** since then.
- Per the report, the incident occurred on **December 4**. An external attacker **repeatedly called the no-login reward-rate lookup API** and collected the merchant-owner data included in the response.
- **By design the response was supposed to include only the merchant name and rate.** A **development error** left merchant-owner personal data in the response as-is.
- News1: "Opening developer tools with **F12** and searching a merchant showed personal data in the response that was not displayed on the screen."
- Hyundai Card said the attacker appears to have exploited an error where **the API returned more output than input** (pulling more data than was entered using a specific program).
- On **December 6 at noon** the company **detected a mass of lookups in monitoring**, analysed logs to spot signs of a leak, and at **12:40 PM the same day** blocked the malicious IP and **deleted the unnecessary output fields from the API response**.

### Exposed fields and scale

| Item | Detail |
| --- | --- |
| **6 fields** | Merchant-owner name · account-holder name · phone number · home address · email · bank account number |
| **Not queried or exposed (company)** | Resident registration number · card payment details · individual member data (the target was a merchant-related site) |
| **Scale** | ~**840,000 records** (PIPC submission, News1) · ~**800,000 deduplicated merchant owners** (Hyundai Card, Alpha Economy, Newsis via SecuBrief) · ~**1.54 million records** (KBS 12-23 exclusive) |

The units differ: **800,000** is a headcount after deduplication, **840,000** is what News1 reports from the PIPC submission, and **1.54 million** is KBS's count of information records (names, mobile numbers, account numbers, etc.). We list them side by side rather than picking one as "official".

### Timeline (12-04 to 12-24)

| Date | Event |
| --- | --- |
| 12-04 | Incident — repeated calls to the no-login reward-rate lookup API collected personal data (report) |
| 12-06 12:00 | Mass lookups spotted in monitoring → log analysis found signs of a leak |
| 12-06 12:40 | Malicious IP blocked · unnecessary output fields deleted from the API response |
| 12-08 | Reported to the FSS and PIPC (report basis; Alpha Economy says 12-08, Korea Herald 12-06) |
| 12-10 | FSS began an on-site inspection two days after the report (Korea Standard) |
| 12-22 | Vice Chairman Chung Tae-young apologised on social media — pipelines stopped and "zero-set" in a **positive** way, keeping only the pipelines that must stay open |
| 12-23 21:26 | KBS exclusive — "Hyundai Card broken by a mere 'F12'… encrypted account numbers also decrypted", ~1.54 million records; company "investigating" |
| 12-24 13:15 | News1 — PIPC submission names the cause as a 'development mistake' |

## 2. Why it happened — Excessive Data Exposure

SecuBrief (2026-12-24 08:43) frames this as **Excessive Data Exposure (OWASP API3)**: "handing the whole ledger to a customer who asked for a single order slip", and "**hiding on the screen is not protection**".

1. **Public, no-login lookup page** — the 'merchant reward-rate lookup' page is open without login, and the API behind it answers without authentication.
2. **Unneeded fields in the response** — the response was meant to carry only merchant name and rate; a development error added six merchant-owner fields.
3. **The UI draws only part of it** — even if the screen renders only name and rate, the **whole JSON response arrives in the browser** and is visible in F12 → Network.

```text
[By design]                                [Actual response (F12 → Network)]
GET /api/merchant/rate?name=...            {
{                                            "name": "diner",
  "name": "diner",                           "rate": "1.5%",
  "rate": "1.5%"                             "account_holder": "HONG",
}                                            "owner_name": "HONG",
                                             "owner_phone": "010-0000-0000",
                                             "owner_address": "Seoul ...",
                                             "owner_email": "x@x.xx",
                                             "account_no": "****-****-****"
                                           }
```

> The JSON above is an illustration. The real field names and values are not public.

## 3. Confirmed vs unconfirmed

| Confirmed | Unconfirmed / under investigation |
| --- | --- |
| PIPC submission names the cause as a **'development mistake'** (News1 13:15) | **How the account numbers were decrypted, key-management cause** — KBS says the attacker did it; the company is investigating. SecuBrief: "there is no basis to pin the cause on key management" |
| 'Merchant reward-rate lookup' built by an outside contractor in 2016, no-login public page, managed in-house since | **Attacker identity** — KBS links it to the KEPCO attacker, but authorities have not confirmed |
| Response should have carried merchant name and rate only → six fields added by error | **Report date** — Alpha Economy 12-08 vs Korea Herald 12-06 |
| 6 exposed fields: name, account-holder name, phone, home address, email, account number | **Exact victim count** — 800,000 / 840,000 / 1.54 million, different units |
| Not exposed: resident registration number, card payment details, member data (company) | **Second-stage harm / distribution** — no confirmed cases (company) |
| 12-06 12:40 malicious IP blocked, extra output fields removed | Actual API response schema and field names (not public) |

## 4. 3-minute check — response fields, DTO separation, rate limits

| Step | What to do | How to check |
| --- | --- | --- |
| ① Response fields | Does the public lookup API return fields the screen never uses? | F12 → Network or `curl -s '<url>' \| jq keys` |
| ② Response DTO | Put an allowlisted response DTO in front — only fields you intend to send | `res.json({ name: m.name, rate: m.rate })` / `response_model=` / a response DTO class |
| ③ No-login limits | Rate limit and alert on repeated calls from one source and response-size spikes | Gateway, WAF, API logs |
| ④ Response logs and caches | Did response logs or caches retain personal data? | Access logs, cache settings |
| ⑤ Keys | Key location, decrypt permissions, usage records | KMS, secret manager |

```bash
curl -s '<lookup-api-url>' | jq 'keys'          # which keys came back
bash check_api_excessive_exposure.sh --dir . --json   # local code / OpenAPI / JSON samples
```

## 5. Check script — `check_api_excessive_exposure.sh`

Reads local **OpenAPI (Swagger) YAML/JSON · Express/Node (JS/TS) · Spring (Java/Kotlin) · FastAPI (Python) code · JSON response samples** and reports (read-only, no execution, no network):

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/101_hyundaicard_f12_api_exposure_dec2026/check_api_excessive_exposure.sh
bash check_api_excessive_exposure.sh --self-test        # 27 self-test checks
bash check_api_excessive_exposure.sh --dir . --json
```

| Check | Meaning |
| --- | --- |
| `json_sensitive_fields` | A JSON response sample carries personal fields (owner_name, account_no, phone, email, address, jumin, rrn, …) |
| `openapi_sensitive_property` | OpenAPI schema declares sensitive properties |
| `openapi_public_sensitive` | OpenAPI has sensitive properties and no security definition |
| `entity_returned_directly` | Express `res.json(variable)` / `res.send(variable)` returns an object as-is |
| `fastapi_response_model_missing` | FastAPI route has no `response_model` |
| `fastapi_dict_return` | FastAPI returns ORM objects via `__dict__` / `vars()` |
| `jpa_entity_returned` | Spring controller returns `Repository.findAll()` results directly |
| `spring_entity_as_response` | Spring `@RestController` returns an entity type |
| `public_lookup_route` | Route with lookup keyword (lookup, search, public, rate, merchant, store…) and no auth middleware |
| INFO | `allowlist_object_literal` · `route_auth_likely` · `dto_present` · `fastapi_response_model_present` · `openapi_security_present` · `json_sample_clean` · `scan.files` |

- Output: `[WARN]`/`[INFO]` text or `--json` · `--quiet` hides INFO · exit code **0** (no WARN), **1** (WARN), **2** (usage/path error).
- Limits: static pattern checks. Verify the live response with F12 → Network or `curl`. Dynamically assembled responses, custom frameworks and custom field names may be missed.

## 6. Confirmed / unconfirmed

- **Confirmed (directly checked 2026-12-24 KST)**: News1/Financial News 13:15 (updated 13:45) · KBS 12-23 21:26 (updated 12-24 07:32) · SecuBrief 12-24 08:43 · Korea Standard 12-24 09:24 (report 12-08, FSS inspection 12-10) · News1 English translation.
- **Unconfirmed**: how the account numbers were decrypted and any key-management cause · attacker identity · second-stage harm and distribution · exact victim count (unit differences) · actual API schema/field names · report date (12-08 vs 12-06).
- Compiled from public reports. Apply patches and operational decisions per your organisation's security policy.

## 7. Sources

- News1 / Financial News (2026-12-24 13:15, updated 13:45) — https://www.fnnews.com/news/202612241315598326
- News1 English (2026-12-24) — https://www.news1.kr/en/economy/1000023783
- KBS News exclusive (2026-12-23 21:26 / 12-24 07:32) — https://news.kbs.co.kr/news/pc/view/view.do?ncd=8747082
- SecuBrief (2026-12-24 08:43) — https://secubrief.com/news/2026-12-24-hyundaicard-f12-api-exposure-key-management-check/
- Korea Standard (2026-12-24 09:24)
