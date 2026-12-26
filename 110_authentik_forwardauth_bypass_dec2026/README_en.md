# authentik nginx forward-auth path normalization bypass — unauthenticated access to protected apps (CVE-2026-160086 · GHSA-55mc-jpww-xm3p)

[한국어](README.md) | [English](README_en.md)

authentik is an open-source SSO / identity provider. With a **Proxy Provider in forward-auth mode** behind nginx `auth_request`, nginx asks the outpost (`/outpost.goauthentik.io/auth/nginx`) for every request and **lets it through on a 200**. The outpost exempted any forwarded path (`X-Original-URL`, filled by nginx from the raw `$request_uri`) that **starts with `/outpost.goauthentik.io`**, while nginx picks the location by the **normalized** URI. Because the two read the same path differently (CWE-436 interpretation conflict), `/outpost.goauthentik.io/..%2fsecret/` is routed by nginx to `/secret/` but looks like an internal outpost endpoint to the outpost, which returns **200 without a session**. Unauthenticated attackers can read and modify protected applications.

> TL;DR: **Fixed in 2026.5.9 and 2026.8.7 (both released 2026-11-25); 2026.11.x already includes the fix. No workaround — the advisory recommends not using the nginx forward-auth integration until upgrading. CVE assigned 2026-12-26 by VulnCheck (CVSS 4.0 9.3 · 3.1 9.1). No in-the-wild exploitation, no CISA KEV entry confirmed as of 2026-12-26.**

## At a glance

| Item | Detail |
| --- | --- |
| GHSA | **GHSA-55mc-jpww-xm3p** (goauthentik/authentik, published 2026-11-25 by emilburzo) — "Unauthenticated Access via Path Normalization Differential in Nginx Forward-Auth Mode" |
| CVE | **CVE-2026-160086** (CNA VulnCheck, 2026-12-26) · EUVD-2026-167330 · GitHub Advisory DB mirror GHSA-9m75-x7w8-mxpp |
| Severity | **Critical** — CVSS 4.0 **9.3** `CVSS:4.0/AV:N/AC:L/AT:N/PR:N/UI:N/VC:H/VI:H/VA:N/SC:N/SI:N/SA:N` · CVSS 3.1 **9.1** `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N` · CWE-436 (advisory also lists CWE-863) |
| Affected | **< 2026.5.9** · **2026.8.0 – 2026.8.6** (advisory: `<= 2026.5.8`, `<= 2026.8.6`) |
| Fixed | **2026.5.9** · **2026.8.7** (2026-11-25 18:42 / 18:44 UTC) · **2026.11.x** (2026.11.0, 12-03) · 2026.5.10 (12-10) · latest 2026.11.1 (12-17) |
| Scope | **Only the nginx forward-auth integration.** Proxy Provider in forward-auth mode with nginx `auth_request` and `X-Original-URL` built from `$request_uri`; the documented nginx, Nginx Proxy Manager and ingress-nginx configs all send `$request_uri` (researcher analysis) |
| Impact | Protected resources can be **read and modified**; access is **anonymous, no user is impersonated**. Identity headers (`X-authentik-username`, …) are empty |
| Workarounds | **None** — stop using the nginx forward-auth integration until upgrading |
| Exploitation | Not in CISA KEV (catalog 2026.12.23, 1,867 entries) · no in-the-wild report · no EPSS score (2026-12-26) · no working public exploit confirmed |
| Sibling CVE | **CVE-2026-160087** (OAuth2 federated JWT matched by username only; CVSS 4.0 9.4 · 3.1 8.7; CWE-287; GHSA-6v2c-352p-ghmw) — fixed in the same 2026.5.9 / 2026.8.7 |
| Check script | Read-only `check_authentik_forwardauth.sh` (`--self-test` **72/72**, `--root`, `--dir`, `--logs`, `--json`, `--quiet`, exit 0/1/2, no network) |
| DM keyword | `AUTHENTIK93` |

## 1. What happens

Advisory summary:

> In nginx forward-auth mode, the outpost exempts its own internal endpoints from authentication. The gateway and the outpost resolve the request path differently, so a crafted request can claim that exemption and be served as a protected resource instead.

Technical write-up (johnjean.io, public 2026-11-27; credited reporter `johnjean-io`):

1. **Documented nginx config**: `auth_request /outpost.goauthentik.io/auth/nginx;` on the app location and `proxy_set_header X-Original-URL $scheme://$ak_http_host$request_uri;` — the **raw client request line**. nginx selects the location by the **normalized URI** (`ngx_http_parse_complex_uri` decodes `%2f` as a slash and resolves `..`).
2. **Outpost exemption**: the forward-auth handler returned **200** to any forwarded path whose path **starts with** `/outpost.goauthentik.io` (its own callback/start endpoints). 2026.8 ships the Rust outpost (`url` crate, WHATWG); 2026.5 ships the Go outpost (`net/url`).
3. **Same string, two readings**:
   - 2026.8.x (Rust `url`): `%2f` is not treated as a separator, so `/outpost.goauthentik.io/..%2fsecret/` keeps the prefix → 200. `/outpost.goauthentik.io//../secret/` also works with no encoded character: nginx (default `merge_slashes`) routes it to `/secret/` while the WHATWG parser resolves `..` against the empty segment and keeps `/outpost.goauthentik.io/secret/`.
   - 2026.5.x (Go `url.Parse`): decodes percent-escapes but does not resolve dot segments, so `/outpost.goauthentik.io/../secret/` keeps the prefix → 200.
   - nginx routes all of them to the protected location, receives 200 from `auth_request` and proxies **without any session**.
4. **Observed (researcher, 2026.8.6 embedded outpost + documented nginx)**: a protected static file answers 302 on its own path and **200** via `/outpost.goauthentik.io/..%2f<path>` and `/outpost.goauthentik.io//../<path>`; the same for a PHP (FastCGI) page. A unique query string was added per request to bypass a CDN cache. Only GET was sent; nginx version not recorded.
5. **Identity headers**: empty on such requests. An app relying only on the gate is open; an app requiring `X-authentik-username` treats the request as anonymous.

### Fix (2026.8.7 · 2026.5.9)

Release notes include `security: automated internal backport of patch 1987-nginx-forward-auth-path-normalisation.sec.patch` (PR #28125 · #28114). Per the researcher:

- `handle_nginx` (Rust) and `forwardHandleNginx` (Go) no longer test a prefix; they compare against a fixed list of **eight endpoints** (`/outpost.goauthentik.io/start`, `/callback`, `/sign_out`, `/ping`, the four `/auth/*`).
- The Rust outpost returns **401** when the received `X-Original-URL` contains a `.` or `..` segment after percent-decoding (split on `\` too, `;` parameters dropped).
- `skip_path_regex` (`is_allowlisted` / `IsAllowlisted`) refuses paths with a dot segment before pattern matching (covers proxy mode and traefik/caddy/envoy).

## 2. Impact

- Protected resources can be **read and modified** (advisory Impact). Anonymous; **no user is impersonated**.
- **Reach depends on the backend**: with `proxy_pass http://app;` the backend receives the path as sent and resolves it itself; with a URI part (`proxy_pass http://app/;`) nginx sends the normalized `/secret/`. A backend that decodes `%2f` and resolves `..` (e.g. another nginx) serves the protected path, and with a URI part **every** backend does. On 2026.5.x the plain `..` form is enough for most web servers.
- **Gate-only apps** are open as-is because the identity headers are empty.

## 3. Conditions and exceptions

- Proxy Provider in **forward-auth mode** with nginx `auth_request`.
- **`X-Original-URL` from `$request_uri`** (documented config) — covers the documented nginx, Nginx Proxy Manager and ingress-nginx configs.
- **Embedded and external outpost**: observed 200 on 2026.8.6 with the **embedded outpost**.
- No account, password or provider knowledge needed.
- **Not affected**: normal Proxy Provider (proxy mode), LDAP/RADIUS outposts. HAProxy config uses the same endpoint but was not tested by the researcher. Per the advisory, **only the nginx forward-auth integration** is affected.
- **No workaround**: advisory recommends not using the nginx forward-auth integration until upgrading.

## 4. Patch status (checked 2026-12-26 19:43–19:55 KST)

| Item | Status | Evidence |
| --- | --- | --- |
| authentik 2026.5 line | **2026.5.9** (2026-11-25 18:42:03 UTC) · 2026.5.10 (12-10) | release notes patch 1987 backport (PR #28114) |
| authentik 2026.8 line | **2026.8.7** (2026-11-25 18:44:08 UTC, commit `37f6d5e`) | release notes patch 1987 backport (PR #28125) |
| authentik 2026.11 line | included in **2026.11.0** (12-03, cherry-pick #28167) · latest **2026.11.1** (12-17) | docs releases/2026.11 |
| CVE | **CVE-2026-160086** (VulnCheck, 2026-12-26) | CVE.org · NVD (Status Deferred) · EUVD-2026-167330 · GHSA-9m75-x7w8-mxpp |
| GHSA page | still shows "No known CVE" on 2026-12-26 | GHSA-55mc-jpww-xm3p |
| Related patches in the same releases | `1819-forward-auth-allowlist.sec.patch` · `2044-jwt-federation-user-matching.sec.patch` | 2026.8.7 / 2026.5.9 release notes |
| CISA KEV | not listed (catalog 2026.12.23, 1,867 entries) | CISA KEV · Rescana / Mallory, 2026-12-26 |

## 5. What to do now

```bash
# 1) authentik version (compose / .env / Dockerfile / Helm)
grep -RE 'AUTHENTIK_TAG=|goauthentik/(server|proxy):' docker-compose.yml .env 2>/dev/null
docker image ls 'ghcr.io/goauthentik/*' 2>/dev/null
helm list -A 2>/dev/null | grep -i authentik

# 2) is the nginx forward-auth integration in use?
grep -RE 'outpost\.goauthentik\.io/auth/nginx|auth_request|X-Original-URL' /etc/nginx 2>/dev/null

# 3) look for crafted traversal requests in the access log (200 = may have gone through)
grep -aEi '/outpost\.goauthentik\.io/(\.\.|%2e|\.\.%2f|//\.\.)' /var/log/nginx/access.log* 2>/dev/null | grep ' 200 ' | head

# 4) read-only config check script
bash check_authentik_forwardauth.sh --root / --dir /srv/authentik --logs /var/log/nginx
```

- **Upgrade first**: below 2026.5.9 → 2026.5.10; 2026.8.0–2026.8.6 → 2026.8.7; or 2026.11.1 (latest). Upgrade the **outpost (proxy) image to the same tag** as server/worker.
- **If you cannot upgrade now**: stop the nginx forward-auth integration as the advisory says. The same patch also tightens `skip_path_regex`, so do not rely on custom bypass rules.
- **Check the logs**: `/outpost.goauthentik.io/..%2f`, `/outpost.goauthentik.io//../`, `/outpost.goauthentik.io/../` with status 200 may mean the bypass ran.
- **Sibling CVE-2026-160087**: OAuth2 federated JWT matched by username only (CVSS 4.0 9.4), fixed in the same versions, published 12-26. Check it too if you use OIDC sources / JWT federation.

## 6. Check script — `check_authentik_forwardauth.sh`

Read-only, no network, does not run docker/nginx. Reads config files under `--root` only.

```bash
bash check_authentik_forwardauth.sh --root /                       # human summary
bash check_authentik_forwardauth.sh --root / --dir /srv/authentik --json
bash check_authentik_forwardauth.sh --root / --logs /var/log/nginx --quiet
bash check_authentik_forwardauth.sh --self-test                    # 72/72
```

| ID | Meaning |
| --- | --- |
| `AK-VULN` (HIGH) | affected version found (< 2026.5.9 or 2026.8.0–2026.8.6) from compose, `.env` `AUTHENTIK_TAG`, Dockerfile `FROM`, Chart.yaml, values.yaml, `__version__` |
| `AK-FIXED` (INFO) | fixed version (2026.5.9+ / 2026.8.7+ / 2026.11.x) |
| `AK-VERSION-FLOATING` (WARN) | `latest`, `2026.8`, `AUTHENTIK_TAG=2026.8` — patch level unknown |
| `NGINX-FORWARD-AUTH` (INFO) | `auth_request /outpost.goauthentik.io/auth/nginx` found |
| `NGINX-ORIGINAL-URL-URI` (INFO) | `X-Original-URL` uses `$request_uri` (the vulnerable pattern) |
| `NGINX-ORIGINAL-URL-NORM` (INFO) | `$uri` / `$document_uri` — not this pattern |
| `NGINX-ORIGINAL-URL-MISSING` (INFO) | no `X-Original-URL` header line in the forward-auth file |
| `NGINX-PROXY-PASS-URI` (INFO) | `proxy_pass` has a URI part — broader reach if bypassed |
| `AK-SKIP-PATH-REGEX` (INFO) | `skip_path_regex` in use (fixed builds reject dot segments) |
| `FORWARDAUTH-EXPOSED` (HIGH) | vulnerable version + nginx forward-auth config together |
| `FORWARDAUTH-VERSION-UNKNOWN` (WARN) | forward-auth config found but no version found |
| `LOG-ATTACK-SIGNATURE` (HIGH) | `--logs` shows `/outpost.goauthentik.io/` followed by `..`, `%2e`, `..%2f`, `//..`, `..%5c` |
| `LOGS-NO-SIGNATURE` (INFO) | no pattern in the logs |

Exit codes: `0` no HIGH/WARN · `1` HIGH/WARN found · `2` bad option / missing root.

## 7. Confirmed vs. unconfirmed

**Confirmed (direct lookups 2026-12-26 19:43–19:55 KST)**
- GHSA-55mc-jpww-xm3p (2026-11-25): Critical 9.1, CVSS 3.1 vector above, CWE-436 / CWE-863, affected `<= 2026.8.6` / `<= 2026.5.8`, fixed 2026.8.7 / 2026.5.9, only nginx forward-auth affected, anonymous read/modify, Workarounds None.
- CVE-2026-160086 (CNA VulnCheck, 2026-12-26): CVSS 4.0 9.3 · 3.1 9.1 · CWE-436 · 17 finders. NVD Status Deferred; EUVD-2026-167330 (9.3); GHSA-9m75-x7w8-mxpp (Critical 9.3, Unreviewed).
- Releases 2026.8.7/2026.5.9 include patch `1987-nginx-forward-auth-path-normalisation.sec.patch`; 2026.11.0 cherry-pick #28167; latest 2026.11.1 / 2026.5.10.
- johnjean.io write-up: 2026.8.6 embedded outpost, unauthenticated GET 200 on a static file and a PHP FastCGI page, three path forms, fix summary.
- CISA KEV catalog 2026.12.23 (1,867 entries) does not list it; no exploitation report; EPSS API returned `total: 0`; Rapid7 DB lists 0 known exploits (third-party summary, 12-26).
- GitHub repository search (12-26 19:44 KST): `superslop/CVE-2026-160086` (created 2026-12-26 10:38:53 UTC) holds README, `meme.jpg` and `patch.diff`, and **`patch.diff` is the vendor fix diff from commit `a751bc2`** — not exploit code. Two repositories claiming CVE-2026-160087 (googlesky, superslop) were not opened or run.

**Unconfirmed**
- CISA KEV listing, in-the-wild exploitation, domestic (KR) exposure or impact.
- A public working exploit for CVE-2026-160086 (researcher's curl reproductions exist; independent weaponized code not seen).
- Configurations the researcher did not test: proxied backend, full chain on 2026.5.8, ingress-nginx, Nginx Proxy Manager, HAProxy, versions older than 2026.5.8, running the fixed builds.
- Residual risk after upgrading (e.g. other `skip_path_regex` behaviour).

## 8. Sources

- GitHub Advisory — https://github.com/goauthentik/authentik/security/advisories/GHSA-55mc-jpww-xm3p
- authentik security docs — https://docs.goauthentik.io/security/advisories/GHSA-55mc-jpww-xm3p/
- CVE — https://www.cve.org/CVERecord?id=CVE-2026-160086 · https://nvd.nist.gov/vuln/detail/CVE-2026-160086
- VulnCheck — https://www.vulncheck.com/advisories/authentik-before-2026.5.9-and-2026.8.7-authentication-bypass-via-nginx-forward-auth-path-normalization
- GitHub Advisory DB — https://github.com/advisories/GHSA-9m75-x7w8-mxpp
- Releases — https://github.com/goauthentik/authentik/releases/tag/version/2026.8.7 · https://github.com/goauthentik/authentik/releases/tag/version/2026.5.9
- Release notes — https://docs.goauthentik.io/releases/2026.8 · https://docs.goauthentik.io/releases/2026.11
- Technical write-up — https://johnjean.io/advisories/authentik-nginx-forward-auth-bypass/
- Sibling CVE-2026-160087 — https://www.cve.org/CVERecord?id=CVE-2026-160087 · GHSA-6v2c-352p-ghmw
- CISA KEV — https://www.cisa.gov/known-exploited-vulnerabilities-catalog

## 9. Notes

- Assets for this post: `slides/` (9 slides, #1 and #3 are MP4), `caption.txt`, `threads.txt`, `check_authentik_forwardauth.sh`, `bgm.txt`.
- Instagram and Threads live URLs are recorded at the end of `threads.txt`.
- Newspic Partners: the search redirected to `login?ref=NO_LOGIN`, so no affiliate link was added.
- This document summarises public advisories, the CVE record, release notes and the researcher write-up; no request was sent to any target.
