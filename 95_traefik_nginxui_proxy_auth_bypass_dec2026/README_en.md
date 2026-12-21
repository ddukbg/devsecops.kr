# Traefik 3.7 & Nginx-UI Proxy Auth Bypass — Six Advisories Across Routers, Connection Pools, Annotations, Step-Up and Service Tokens (Aug–Dec 2026)

[한국어](README.md) | [English](README_en.md)

Six GitHub advisories describe ways to skip authentication or authorization checks in the reverse proxy **Traefik** and the NGINX management console **Nginx-UI**. The three Traefik issues are a sibling router created for `from-to-www-redirect` on a protected Ingress, a shared ForwardAuth connection pool leaking NTLM/Negotiate identity, and the `service.middlewares` Service annotation bypassing `crossProviderNamespaces`. The three Nginx-UI issues are the `X-Node-ID` header bypassing the OTP/passkey step-up, write-scoped service tokens making `nginx -t` load arbitrary code as root, and the node relay returning a child node's `storage_config`.

> In one line: **You can post a guard at the front gate and still leave a side corridor beside the signboard (the redirect) unguarded.** A proxy picks the destination first and applies auth and authorization afterwards; if a bypass path exists, the check never sees the request.

## At a glance

| Item | Detail |
| --- | --- |
| **Traefik** | `github.com/traefik/traefik/v3` · `v2` — CVE-2026-88877 (`GHSA-cjr6-pf59-jq29`, CVSS 4.0 **9.3 Critical**) · CVE-2026-121966 (`GHSA-hrpp-p4fc-wwf8`, CVSS 4.0 **7.0 High**) · CVE-2026-85594 (`GHSA-m6wx-622r-48r9`, CVSS 4.0 **7.0 High**) |
| **Nginx-UI** | `github.com/0xJacky/Nginx-UI` — CVE-2026-156548 (`GHSA-wggv-7fr9-wr6h` / `GHSA-f5wf-w55p-gh7q`, CVSS 4.0 **8.7 High**) · `GHSA-7r99-wr7v-mw9r` (CVSS 3.1 **7.2 High**, no CVE) · `GHSA-8f3g-q7q2-4w6r` (CVSS 3.1 **4.3 Moderate**, no CVE) |
| **Fixed versions** | Traefik `v3.7.12` · `v3.7.11` · `v2.11.60` / `v3.7.16` (and `v2.11.61` / `v3.7.17` for the follow-up `GHSA-xv5x-242w-7hf7`) · Nginx-UI `v2.9.0` · `v3.0.9` (plugin-route fix `v3.0.2`) |
| **Latest (2026-12-17)** | Traefik **3.7.23 · 3.8.3 · 2.11.67** (also fixes the ingress-nginx `auth-url` `X-Original-URL` forgery, `GHSA-h7j7-gm2j-mq6j`) · Nginx-UI **3.2.0** (2.x is EOL) |
| **Preconditions** | CVE-2026-88877 and 121966 need no account (121966 only when the auth server speaks NTLM/Negotiate). The other four need a JWT, a service token, or namespace privileges |
| **Confirmed / unknown** | All six advisories publish affected/fixed versions and reproduction steps (five include a PoC or repro procedure). **No in-the-wild exploitation or CISA KEV listing found in public sources as of 2026-12-22 08:15 KST** |
| **Check script** | Read-only `check_proxy_auth_bypass.sh` (`--self-test` **45/45**, `--json`, exit codes 0/1/2) |
| **Sources** | GitHub Advisory pages (read 2026-12-22 08:12–08:16 KST) · traefik/traefik and 0xJacky/nginx-ui release notes |

## 1. The six advisories

| # | Product | ID | CVSS | Affected → fixed | Summary |
| --- | --- | --- | --- | --- | --- |
| 1 | Traefik | **CVE-2026-88877** `GHSA-cjr6-pf59-jq29` | 4.0 **9.3** Critical (3.1 9.8, CWE-639) | `>= v3.7.0, <= v3.7.11` → **v3.7.12** | With an auth annotation and `from-to-www-redirect` on one Ingress, a sibling router is created; `Host: www.example.com:x` misses the redirect and reaches the protected backend with no BasicAuth or IP allowlist |
| 2 | Traefik | **CVE-2026-121966** `GHSA-hrpp-p4fc-wwf8` | 4.0 **7.0** High (3.1 8.7, CWE-488) | v2 `<= v2.11.59` → **v2.11.60** · v3 `>= v3.0.0, <= v3.7.15` → **v3.7.16** | ForwardAuth auth-server subrequests share a connection pool; a connection authenticated via NTLM/Negotiate is reused for another client |
| 3 | Traefik | **CVE-2026-85594** `GHSA-m6wx-622r-48r9` | 4.0 **7.0** High (CWE-639) | `>= v3.7.1, <= v3.7.10` → **v3.7.11** | The `traefik.ingress.kubernetes.io/service.middlewares` Service annotation bypasses `crossProviderNamespaces` |
| 4 | Nginx-UI | **CVE-2026-156548** `GHSA-wggv-7fr9-wr6h` (`GHSA-f5wf-w55p-gh7q`) | 4.0 **8.7** High (3.1 8.8, CWE-862) | `< 2.9.0` → **v2.9.0** (plugin routes **v3.0.2**) | With `X-Node-ID`, the controller proxies to a child node before `RequireSecureSession` (OTP/passkey step-up) |
| 5 | Nginx-UI | `GHSA-7r99-wr7v-mw9r` (no CVE) | 3.1 **7.2** High (CWE-184) | `< 3.0.9` → **v3.0.9** (no 2.x fix) | `mcp:write` / `api:write` service tokens bypass the `load_module` check → `nginx -t` loads an arbitrary `.so` as root |
| 6 | Nginx-UI | `GHSA-8f3g-q7q2-4w6r` (no CVE) | 3.1 **4.3** Moderate (CWE-212) | `>= 3.0.0, < 3.0.9` → **v3.0.9** | The node relay returns a child node's `auto_backup` `storage_config` (plugin storage credentials) to service tokens |

## 2. Root causes

| Cause | What happens | Advisory |
| --- | --- | --- |
| **A router with no gate attached** | When an Ingress carries `from-to-www-redirect`, Traefik's ingress-nginx provider builds a second router matching on host alone. It carries only `RedirectRegex` and still points at the parent's protected backend service. `RedirectRegex` is not terminal, and its pattern accepts only numeric ports while the host matcher canonicalises via `net.SplitHostPort`; `Host: www.example.com:x` therefore selects this router, misses the redirect and falls through to the backend. No annotation-derived middleware (BasicAuth, `whitelist-source-range`, …) is attached to it. | CVE-2026-88877 |
| **A connection remembers an identity** | NTLM and Kerberos/SPNEGO "Negotiate" authenticate the TCP connection, not the request. ForwardAuth sent its subrequests through a pool shared by every client, so a connection authenticated for one user was handed to another client's subrequest; Traefik forwarded the victim's identity through `authResponseHeaders`. | CVE-2026-121966 |
| **Proxy runs before the gate** | Nginx-UI mounts the API on `root.Group("/", middleware.AuthRequired(), middleware.Proxy())`. With `X-Node-ID` present, `Proxy()` enters proxy mode, calls `proxy.ServeHTTP` without `c.Next()`, and `c.Abort()` stops the controller handler. `RequireSecureSession` never runs, and the child accepts the signed node request as a node principal without step-up proof. | CVE-2026-156548 |
| **Denylist of three filenames only** | Nginx-UI compared the `load_module` argument against three filenames and never looked at the path; files pulled in via `include` skipped the check. nginx opens the file while parsing the configuration, and `nginx -t` usually runs as root. | GHSA-7r99 |
| **Missing key in the redaction list** | The local `GET /api/auto_backup` handler hides `s3_access_key_id`, `s3_secret_access_key` and `storage_config` from service tokens; the relay to a child (`X-Node-ID`) stripped only the two S3 keys. | GHSA-8f3g |
| **`crossProviderNamespaces` not enforced** | The allowlist was applied to `router.middlewares` and `service.serverstransport`, not to the `service.middlewares` Service annotation. | CVE-2026-85594 |

## 3. Bypass flow (concept)

1. **One request header** — Traefik: `Host: www.example.com:x` (non-numeric port; a trailing colon is enough) · Nginx-UI: `X-Node-ID: 1` (node id visible via `GET /api/nodes`)
2. **The proxy picks the destination first** — Traefik: the `from-to-www-redirect` sibling router · Nginx-UI: `middleware.Proxy()` → `proxy.ServeHTTP`, `c.Abort()` without `c.Next()`
3. **Outside the auth gate** — Traefik: the router has only `RedirectRegex`, no BasicAuth/IP allowlist · Nginx-UI: `RequireSecureSession` not executed; child accepts a node principal
4. **Reach** — Traefik PoC: `GET /admin/secret Host: www.example.com:x no creds -> 200 + secret` · Nginx-UI: config writes, sites, nginx reload/restart, auto_backup
5. **Result** — Nginx-UI: encrypted backup and its key uploaded to attacker `s3_endpoint` · service token: `nginx -t` loads `.so` as root · ForwardAuth: reused NTLM connection identity

## 4. Traefik 3.7 line

### 4.1 CVE-2026-88877 — ingress-nginx `from-to-www-redirect` sibling router auth bypass

- **Published** GHSA `cjr6-pf59-jq29` 2026-08-27 · CVSS 4.0 **9.3 Critical**, CVSS 3.1 9.8, CWE-639
- **Affected** `>= v3.7.0, <= v3.7.11` → **v3.7.12** (2026-08-26). Not v2, not before v3.7.0
- **Trigger** Kubernetes ingress-nginx provider + an Ingress with both an auth annotation and `nginx.ingress.kubernetes.io/from-to-www-redirect`
- **Why** sibling router inherits the protected backend but replaces the middleware chain with only `RedirectRegex`; regex `(https?)://[^/:]+(:[0-9]+)?/(.*)` rejects a non-numeric port while `net.SplitHostPort` accepts it → no redirect → backend
- **PoC (advisory)** `Host: example.com` no creds → 401; with creds → 200 + secret; `Host: www.example.com:x` no creds → **200 + secret**; `Host: example.com:x` on the parent router still 401
- **Fix** v3.7.12 (anchored regex + redirect router pointed at an `unavailable` service). Reported by thaidn; "Discovered by AI and verified by humans; credit Calif.io in collaboration with Anthropic"
- **Mitigation** remove `from-to-www-redirect` from Ingresses with auth/allowlist annotations until upgraded; implement redirects with explicit Traefik `RedirectScheme`/`RedirectRegex` carrying the auth middlewares, or authenticate upstream

### 4.2 CVE-2026-121966 — ForwardAuth shared connection pool leaks NTLM/Negotiate identity

- **Published** GHSA `hrpp-p4fc-wwf8` 2026-10-21 · CVSS 4.0 **7.0 High**, CVSS 3.1 8.7, CWE-488
- **Affected** v2 `<= v2.11.59` → **v2.11.60** · v3 `>= v3.0.0, <= v3.7.15` → **v3.7.16**. v3.0–3.6 are EOL and get no separate fix. In v3.7 the ingress-nginx `auth-url` annotation is also affected
- **Trigger** the auth server uses connection-bound NTLM or Negotiate (e.g. IIS Windows Authentication). Token-based/stateless auth is not affected (`AT:P`)
- **Why** ForwardAuth subrequests used a shared `http.DefaultTransport` pool and `http.NewRequest` dropped the request context, so per-connection isolation never applied to the auth server
- **Follow-up** `GHSA-xv5x-242w-7hf7` (2.11.58–2.11.60, 3.7.14–3.7.16): NTLM/Negotiate header pins connections and exhausts memory → fixed in **2.11.61 / 3.7.17**
- **Mitigation** upgrade to 3.7.17+/2.11.61+; move the auth server to token-based auth; do not blindly trust identity headers from `authResponseHeaders`

### 4.3 CVE-2026-85594 — Service annotation bypasses `crossProviderNamespaces`

- **Published** GHSA `m6wx-622r-48r9` 2026-08-21 · CVSS 4.0 **7.0 High**, CWE-639
- **Affected** `>= v3.7.1, <= v3.7.10` → **v3.7.11** (`crossProviderNamespaces` was introduced in v3.7.1)
- **Trigger** multi-tenant cluster; a tenant in a namespace excluded from the allowlist can edit a Service's annotations, and an operator-owned middleware in another provider injects a backend credential
- **Why** `loadService` copied `traefik.ingress.kubernetes.io/service.middlewares` into the dynamic service without checking the Service namespace; the tenant attaches e.g. `operator-secret@file` to its own Service and recovers the injected credential at its backend (PoC `X-Operator-Secret: candidate-007-canary`)
- **Mitigation** restrict Service-annotation edits via admission control/Kyverno, disable cross-provider references, upgrade to 3.7.11+

### 4.4 Latest release (2026-12-17)

- **3.7.23 · 3.8.3 · 2.11.67**: `GHSA-7vpc-68c2-vjw4` (stalled TLS handshake DoS), **`GHSA-h7j7-gm2j-mq6j`** (ingress-nginx `auth-url`: client `X-Original-URL` forwarded to the external auth service), `GHSA-jh7r-pf92-7jp8` (Compress Accept-Encoding memory exhaustion)
- 2.0–2.10 and 3.0–3.6 are EOL. Upgrade to **3.7.23 / 3.8.3 / 2.11.67**

## 5. Nginx-UI

### 5.1 CVE-2026-156548 — `X-Node-ID` node proxy bypasses step-up

- **Published** repo advisory `wggv-7fr9-wr6h` 2026-10-22 · GitHub Advisory DB `f5wf-w55p-gh7q` 2026-12-21 · CVSS 4.0 **8.7 High**, CVSS 3.1 8.8, CWE-862
- **Affected** `< 2.9.0` → **v2.9.0** (2026-10-17, `b6d5d39b`). Incomplete for plugin routes in 3.0.0–3.0.1 (`GHSA-9mj5-fhr8-59xw`) → **v3.0.2**
- **Precondition** a normal user JWT (MFA-enabled account that has not completed step-up) + at least one enabled child node + its id (visible via `GET /api/nodes`). Not unauthenticated
- **Why** `X-Node-ID` → `ProxyNodeID` → proxy mode: `proxy.ServeHTTP` without `c.Next()`, `c.Abort()` blocks `RequireSecureSession`; the child accepts the signed node request as a node principal without `X-Secure-Session-ID`
- **Impact** config writes (`config_sync_batch`), sites/health checks, nginx reload/restart, streams/certificates/DNS/settings/host/cluster, auto-backup create/run; a chosen `s3_endpoint` receives the encrypted backup and its separate key file. No arbitrary code execution on its own
- **PoC** `POST /api/config_sync_batch`: 401 without `X-Node-ID`, child response (200) with it, tested on v2.8.4/dev
- **Mitigation** 2.x is EOL → upgrade to 3.2.0; upgrade child nodes too; block `X-Node-ID` at any fronting proxy (defense in depth)

### 5.2 GHSA-7r99-wr7v-mw9r — write service token makes `nginx -t` load code as root

- **Published** 2026-12-21 · High · CVSS 3.1 **7.2**, CWE-184, no CVE
- **Affected** `< 3.0.9` → **v3.0.9** (2026-11-30, `79a717e`..`2d6a904`); **no 2.x fix**
- **Precondition** `mcp:write` (MCP config-write tools) or `api:write` (REST `POST /api/configs`, `POST /api/config_sync_batch`) service token. Read-only tokens are not affected. No extra module needed; default config, verified on v3.0.8 official Docker image
- **Why** `load_module` was compared only against three filenames; `include` skipped the check; nginx opens the file while parsing, so code runs during `nginx -t` even when the test fails and the save rolls back; the file need not pre-exist
- **Impact** code runs as the user running `nginx -t` (root in the official Docker image, usually root on other installs)
- **Mitigation** revoke `mcp:write`/`api:write` service tokens; blocking `/mcp` is not enough because `api:write` reaches the same check over REST; upgrade every node in a cluster

### 5.3 GHSA-8f3g-q7q2-4w6r — node relay returns child `storage_config`

- **Published** 2026-12-21 · Moderate · CVSS 3.1 **4.3**, CWE-212, no CVE
- **Affected** `>= 3.0.0, < 3.0.9` → **v3.0.9** (`040d1e6`)
- **Precondition** cluster with at least one enabled child node; a service token on the controller (even `api:read` only)
- **Why** the local handler strips `s3_access_key_id`, `s3_secret_access_key` and `storage_config`; the relay redaction list had only the two S3 keys, so `storage_config` (plugin password/key/token) reached service tokens on `GET /api/auto_backup` and `GET /api/auto_backup/:id`
- **Mitigation** controller upgrade only; until then revoke controller service tokens and rotate storage credentials for child auto-backup tasks

## 6. Confirmed vs unknown

- **Confirmed** — affected/fixed versions and repro steps for all six advisories (GHSA pages, patch commits, release notes); CVSS/CWE from the CVE records (CNA VulnCheck); latest versions: Traefik 3.7.23/3.8.3/2.11.67 (2026-12-17), Nginx-UI 3.2.0 (2026-12-17), 3.0.9 (2026-11-30), 2.9.0 (2026-10-17); follow-ups `GHSA-9mj5-fhr8-59xw`, `GHSA-xv5x-242w-7hf7`, `GHSA-h7j7-gm2j-mq6j`
- **Unknown** — no in-the-wild exploitation or CISA KEV listing was found in public sources as of 2026-12-22 08:15 KST; the GHSA summaries word severity slightly differently from their badge/CVSS (we list both); `GHSA-7r99` and `GHSA-8f3g` have no CVE; 2.x has no fix for them

## 7. Three-minute check

```bash
# Traefik: 3.7.23+ / 3.8.3+ (v2: 2.11.67+)
traefik version
kubectl get ingress -A -o yaml | grep -nE 'from-to-www-redirect|auth-type|auth-url'
kubectl get svc -A -o yaml | grep -n 'traefik.ingress.kubernetes.io/service.middlewares'

# Nginx-UI: 3.0.9+ (latest 3.2.0); <2.9.0 is urgent; 2.x EOL
docker ps --format '{{.Image}}' | grep -i nginx-ui
curl -s -H "Authorization: Bearer $TOK" http://127.0.0.1:9000/api/service_tokens
```

- Traefik 3.7.0–3.7.11 with auth + `from-to-www-redirect` → remove the redirect annotation until on 3.7.12+
- Multi-tenant `crossProviderNamespaces` → 3.7.11+, restrict Service-annotation edits
- ForwardAuth + NTLM/Negotiate (IIS Windows Auth) → 3.7.17+ / 2.11.61+, prefer token-based auth
- Nginx-UI → 3.2.0 (and all child nodes), revoke `mcp:write`/`api:write` tokens, rotate auto-backup storage credentials, strip `X-Node-ID` at fronting proxies

## 8. Read-only check script

`check_proxy_auth_bypass.sh` scans manifests, Helm values, compose files and configs for versions and risky strings. It executes, sends and changes nothing.

```bash
bash check_proxy_auth_bypass.sh --self-test
bash check_proxy_auth_bypass.sh --dir ./k8s --dir ./deploy
bash check_proxy_auth_bypass.sh --dir ./repo --json
```

- Traefik image tags (and Helm `repository: traefik` + `tag:`): 3.7.0–3.7.11 (88877), 3.7.1–3.7.10 (85594), <3.7.16 (121966), <3.7.17 (xv5x), v2 <2.11.60/2.11.61, EOL 3.0–3.6, latest 3.7.23 hint
- Traefik config: auth/allowlist annotations + `from-to-www-redirect`, `service.middlewares`, `crossProviderNamespaces`, `forwardAuth` (+ `authResponseHeaders`)
- Nginx-UI image tags: <2.9.0 (156548), 3.0.0–3.0.1 (9mj5), <3.0.9 (7r99/8f3g), 2.x EOL, latest 3.2.0 hint
- Nginx-UI config: `mcp:write`/`api:write`, `api:read`, `storage_config`, `X-Node-ID`, `load_module`

## 9. Sources

- Traefik — GHSA `cjr6-pf59-jq29` (CVE-2026-88877) · `hrpp-p4fc-wwf8` (CVE-2026-121966) · `m6wx-622r-48r9` (CVE-2026-85594) · releases v3.7.12, v3.7.16, v3.7.17, v3.7.23, v3.8.3, v2.11.67 · `GHSA-xv5x-242w-7hf7`, `h7j7-gm2j-mq6j`, `7vpc-68c2-vjw4`, `jh7r-pf92-7jp8`
- Nginx-UI — GHSA `wggv-7fr9-wr6h` / `f5wf-w55p-gh7q` (CVE-2026-156548) · `7r99-wr7v-mw9r` · `8f3g-q7q2-4w6r` · `9mj5-fhr8-59xw` · releases v2.9.0, v3.0.2, v3.0.9, v3.1.0, v3.2.0
- Screenshots in `shots/` taken directly from the GitHub Advisory pages on 2026-12-22 08:12–08:16 KST

> Based on public sources as of 2026-12-22 08:16 KST. Versions, CVSS scores and patch status may change.
