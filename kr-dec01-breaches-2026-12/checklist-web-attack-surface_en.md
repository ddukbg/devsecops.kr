# Web attack-surface checklist for financial services — unauthenticated lookup, overseas IPs, VOC attachments

This turns the contact-point patterns behind the five Korean incidents disclosed on 1 December 2026 into internal checks. None of the five has published a vulnerability class or intrusion path, so this is **not a reproduction guide**; it is a procedure for finding the same structure in your own services.

## 0. Start with the inventory

Fill this table per service, then work top-down from the rows whose key is guessable.

| Service | Screen | Login required | Input key | Response fields | Rate limit | Owner |
| --- | --- | --- | --- | --- | --- | --- |
| e.g. loan result | `/loan/result` | no | name + last 4 digits of phone | date, status, product | none | lending IT |

- Screens keyed on **name, phone, date of birth, tracking number or customer number** are enumeration targets.
- A response that carries **another person's data or internal identifiers** is itself a leak path.
- "Requires login" is not "enforces authorization". After login, change the object ID in the URL and check again.

## 1. Object-level authorization (BOLA/IDOR)

1. Prepare two accounts, A and B.
2. As A, request A's resource and confirm 200.
3. Change only the ID to B's. **403 or 404** must come back.
4. On a 200, check whether the body is B's data. For list endpoints, total count and the first item ID are enough to tell.
5. Do the same for attachments and download URLs. For signed URLs check the expiry and whether the signature covers the path.

```bash
# Object authorization on a single-record endpoint (using account A's session)
curl -s -o /dev/null -w '%{http_code}\n' -b "SESSION=$A_SESSION" \
  "https://svc.example.com/api/consult/10001"
curl -s -o /dev/null -w '%{http_code}\n' -b "SESSION=$A_SESSION" \
  "https://svc.example.com/api/consult/10002"   # other customer's record → expect 403/404
```

In server code, always include the owner key in the lookup.

```sql
-- Wrong: id only
SELECT * FROM consult WHERE id = ?;
-- Better: subject from the session is part of the predicate
SELECT * FROM consult WHERE id = ? AND customer_id = ?;
```

## 2. Rate limits and enumeration detection

- Verify the limit on **many different keys from one IP, session or device**, not just repeats of the same key. A same-key limit does not stop enumeration.
- Look at the response-code mix. A normal user does not alternate 200 and 404. A burst of 404/403 in a short window is scanning.

```bash
# Top IPs by 403/404 count in the recent window
awk '{print $1, $9}' /var/log/nginx/access.log | grep -E ' (403|404)$' \
  | sort | uniq -c | sort -rn | head -20
```

nginx example, per-path limit keyed on IP:

```nginx
limit_req_zone $binary_remote_addr zone=lookup:10m rate=10r/m;

location /loan/result {
    limit_req zone=lookup burst=5 nodelay;
    limit_req_status 429;
    proxy_pass http://app_backend;
}
```

- Apply limits to endpoints that **return a result**, not to static assets or health checks.
- Return 429 consistently, and escalate repeat offenders to an account-level limit.

## 3. VOC-style attachments

Customer-uploaded attachments are often stored as-is, and the board is reachable from the internet.

- **Download authorization** — change the attachment ID and expect 403. The post–attachment–author relationship must be checked server-side.
- **Link expiry** — signed URL lifetime, whether the signature covers the path and filename, whether it can be replayed.
- **Masking** — resident registration numbers, account numbers and licence numbers still in the file. Detect and mask on upload, redact per permission on download.
- **Upload limits** — extension, size, count, no executables, storage outside the web root.
- **Retention and disposal** — how long attachments survive after the case closes. Old attachments enlarge every future incident.
- **Search and preview** — indexing attachment bodies adds one more path for personal data to leak.

```bash
# Are uploads directly reachable under the web root?
grep -rn "alias\|root" /etc/nginx/conf.d/ | grep -i upload
```

## 4. Pitfalls of overseas IP blocking

The savings-bank sector blocked overseas IP access on 27 November for 67 banks on the shared system, keeping the SB Talk Talk+ mobile app available. Exceptions for convenience are also bypasses.

- **Scope** — if only the web is blocked and the app API is open, check whether the app API exposes the same lookup.
- **Proxies, VPNs, cloud ranges** — country-level blocking lets requests through a domestic proxy pass.
- **Where the block lives** — WAF, load balancer or application; and who trusts `X-Forwarded-For`.
- **Restart criteria** — if no unblock date is set, write down the condition (remediation complete, reproduction test passed) in advance.

```nginx
# Country-level block example (GeoIP2 module)
map $geoip2_data_country_code $allowed_country {
    default no;
    KR      yes;
}
if ($allowed_country = no) { return 403; }
```

## 5. Verify after blocking (reproduction test)

Blocking IPs and suspending a service stops the incident. Whether the cause is fixed is answered by **sending the same request again**.

1. Copy the incident request from the log (path, query, headers, body).
2. Re-send the same request to the test environment after the change.
3. Confirm the response is now 403/404/429, or that an authentication step was added.
4. If it still passes, the fix is incomplete. If only an IP block stands in the way, the same request works from another IP.

## 6. Items for the incident runbook

- **Decision owner** — who decides to suspend and restore, and the time threshold (e.g. first decision within 30 minutes of detection).
- **Record** — decision time, rationale, suspension scope, customer notice time. Long suspensions need a notice cadence.
- **Number management** — keep the first figure and each correction separately. Samsung Securities went 8,241 → 12,168; Korea Post 113,855 → about 730,000.
- **Log retention** — at least 90 days of access logs to answer "since when". Without logs that question cannot be answered.
- **Secondary-harm guidance** — prepare the wording for impersonation calls, address changes, extra delivery fees and fake compensation links.

## 7. Confirmed and unconfirmed in these five cases

| Item | Status |
| --- | --- |
| Scale, data fields, timing | published |
| Vulnerability class (CVE/CWE) | **not published** (all five) |
| Intrusion path, attacker | **not published** (NH Investment & Securities could not confirm AI use) |
| Authentication structure | **not published** |
| Reproducible PoC | none |

So these checks are for finding the same type of contact point in your estate, not for reproducing the incidents. Nothing here asserts an unconfirmed detail.

## 8. References

- Incident summary: [README_en.md](README_en.md)
- Script: `check_public_surface.sh`

[한국어](checklist-web-attack-surface.md)
