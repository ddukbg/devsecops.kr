# Post 49 — Node.js undici · RabbitMQ OAuth2 · three MCP server patches

[한국어](README.md) | [English](README_en.md) · [Back to index](../README_en.md)

Three stacks patched between 2026-12-04 and 12-05, collected in one folder. All three share the same shape: **the next hop re-used the previous step's decision instead of verifying again**. No in-the-wild exploitation was reported as of 2026-12-05.

| Stack | Vulnerability | Affected | Fixed | Severity |
| --- | --- | --- | --- | --- |
| Node.js `undici` | CVE-2026-141996 (GHSA-fgj4-8x8v-fqhm) | 6.8.0–6.29.1 · 7.0.0–7.30.3 · 8.0.0–8.14.0 | 6.29.2 · 7.30.4 · 8.14.1 | CVSS 3.1 **7.4** High |
| Node.js `undici` | CVE-2026-139829 (GHSA-mf4q-95qj-5v8f) | 7.0.0–7.30.3 · 8.0.0–8.14.0 (6.x not remotely reachable) | 7.30.4 · 8.14.1 (fix also in 6.29.2) | CVSS 3.1 **7.5** High |
| RabbitMQ `management` | CVE-2026-144233 (GHSA-cfvg-5q96-8mhm) | 4.2.9–4.2.12 · 4.3.3–4.3.7 · 4.4.0 | 4.2.13 · 4.3.8 · 4.4.1 | CVSS 4.0 **9.1** Critical |
| `mcp-server-git` | no CVE (3 advisories + LFS fix) | below 2026.11.18 | 2026.11.18 (LFS: 2026.11.27) | High |
| `awslabs.aws-api-mcp-server` | CVE-2026-115413 | 1.3.0–1.5.x | 1.6.0 | CVSS 4.0 **7.3** High |
| `ruflo` (ruvocal chat app) | no CVE (ruvocal advisory) | 3.71.3 and earlier | 3.71.4 | High |

---

## 1. undici — the redirect carries the first host's TLS name

undici is the HTTP client inside Node.js and the engine behind `fetch()`.

### CVE-2026-141996 — certificate validation bypass (7.4)

- **What happened**: `interceptors.redirect()` builds each follow-up request from the previous request's options. On a cross-origin redirect it reset the origin and path and dropped credential headers, but kept the TLS `servername`. The redirect target's certificate was therefore checked against the first host's name. Anyone holding a valid certificate for the first host who can intercept traffic to the redirect target can impersonate that target and read or modify the request and response.
- **Trigger**: following redirects with `interceptors.redirect()` while the first request carries a `servername`, either as a request option or set by `interceptors.dns()` composed outside the redirect interceptor (`agent.compose(interceptors.redirect(), interceptors.dns())`). Requests through a `ProxyAgent` tunnel without `requestTls` behave the same way.
- **Not affected**: `fetch()`.
- **Fix**: 6.29.2 · 7.30.4 · 8.14.1. `servername` is cleared on cross-origin redirects and derived from the new host; same-origin redirects keep the caller's value.
- **Workaround**: compose the dns interceptor inside the redirect interceptor and do not pass `servername` on requests that follow redirects.

```js
import { Agent, interceptors } from 'undici'

// vulnerable: the servername filled by dns survives the redirect
const bad = new Agent().compose(interceptors.redirect(), interceptors.dns())

// workaround: dns inside redirect, so the new host is resolved and set again
const ok = new Agent().compose(interceptors.dns(), interceptors.redirect())
```

### CVE-2026-139829 — process exit on HTTP/2 streaming uploads (7.5)

- **What happened**: with `stream()` and a Node `Readable` request body over HTTP/2, a server that starts a response and then destroys the HTTP/2 session delivers the body `error` event to `StreamHandler.onResponseError` twice. The second call clears the stored callback and the writable's error handler runs `runInAsyncScope(null, ...)`, throwing an uncaught `TypeError` that terminates the process.
- **Trigger**: `stream()` with a streaming body that has not finished sending when the response starts. The attacker only controls the HTTP/2 server's behavior.
- **Not affected (remote trigger)**: `request()`, Buffer and generator bodies, HTTP/1.1 socket destruction. On 6.x the HTTP/2 client reports the session error first, so the remote trigger does not reach this path, but an application-triggered body error still crashes, which is why 6.29.2 carries the fix.
- **Fix**: 7.30.4 · 8.14.1. **Workaround**: use `request()` or fully buffered bodies when uploading to untrusted HTTP/2 servers.

> 8.14.1 fixes 13 vulnerabilities, 7.30.4 fixes 13, and 6.29.2 fixes 4. Node.js also has its regular security release for 26.x/24.x/22.x scheduled on 2026-12-09.

---

## 2. RabbitMQ — the proxy injects the broker's own client secret

- **Vulnerability**: CVE-2026-144233 (GHSA-cfvg-5q96-8mhm), CVSS 4.0 **9.1 Critical**, CWE-306
- **Affected**: 4.2.9–4.2.12 · 4.3.3–4.3.7 · 4.4.0
- **Fixed**: **4.2.13 · 4.3.8 · 4.4.1** (other lines such as 4.1.18 and 3.13.22 were patched too)

### Structure

The management plugin registers an OAuth2 token-endpoint proxy at `/js/oidc-oauth/token-endpoint/<resource-server-id>`:

- the route is registered in `rabbit_mgmt_dispatcher.erl:52-55` **without an authentication context**;
- `handle_token`/`forward_token_request` in `rabbit_mgmt_oauth_token_proxy.erl` never check the caller — the module does not implement the `is_authorized/3` callback every authenticated management resource has;
- `inject_client_secret` appends the configured `management.oauth_client_secret` whenever the caller did not supply one, and relays every other form parameter (including `scope`) verbatim.

So the broker acts as a confidential OAuth2 client **on behalf of any anonymous network peer**. With a permissive provider (such as the guide's reference setups that grant administrator scopes to the SPA client), an unauthenticated `POST` with `grant_type=client_credentials` (or `password`) returns a signed JWT with an attacker-chosen scope.

### Why it is critical

The minted token is accepted by the management API, and by the AMQP 0-9-1 listener when placed in the SASL PLAIN password position (audience validation resolves a resource server and is not bound to the listening plane). That allows persistent administrator account creation, plus declare/publish/consume/purge/delete on every vhost.

- **Trigger**: the documented OAuth2 management setup. This is not an operator misconfiguration — the documented configuration is the affected one.
- **In the wild**: no exploitation reported and not in CISA KEV as of 2026-12-05.
- **Fix**: PR #17937 adds `check_grant_type` and restricts relaying to `authorization_code`/`refresh_token`.
- **Interim**: remove `management.oauth_client_secret`, or put authentication in front of the management port (15672). Check exposure first.

> The GitHub repository advisory does not yet link a CVE ID, but VulnCheck registered CVE-2026-144233 on 2026-12-03 and the GitHub Advisory Database carries the same GHSA with the same CVSS 4.0 9.1.

---

## 3. Three MCP servers — the tool's authority executes as-is

Five findings from Alt Security's MCP(T), published 2026-11-24 and widely covered on 12-04. All rated High, all fixed; only the AWS one has a CVE.

### `mcp-server-git` — a read-only tool runs commands (2026.11.18, LFS 2026.11.27)

Git runs programs named in a repository's `.git/config`. Version 2026.11.11 stripped those settings before each tool call, but three paths remained:

1. **Empty filter name**: Git accepts `[filter ""]` and the check's pattern skipped it. A `.gitattributes` file can select it, so a read-only `git_status` call runs it.
2. **Timing**: a config `[include]` that appears during `git_merge` is not present when the check runs; its command runs on the follow-up `git merge --abort`.
3. **Promisor remote**: a lazy fetch during `git_show`, `git_diff` or `git_branch` starts a program the repository names.

The command runs as the server's OS user (environment variables, SSH keys, other repositories), and the output still looks routine.

- **Trigger**: the server reads an untrusted `.git` directory. A normal `git clone` does not copy `.git/config`, but an unpacked archive, a shared folder, a copied workspace or a CI artifact does.
- **Action**: 2026.11.27 or later (covers the Git LFS filter path). Until then, only point it at repositories you created.

### `awslabs.aws-api-mcp-server` — accepts a token issued to another app (CVE-2026-115413, 7.3 → 1.6.0)

- **Affected**: 1.3.0–1.5.x with the `streamable-http` transport and OAuth
- **Structure**: the server validated a token's signature, issuer and expiry but skipped the **audience**, the claim that says which application the token was issued to. A token from another app client in the same tenant (for example the same Amazon Cognito user pool) was accepted and could make AWS API calls with the credentials configured on the host. The researchers demonstrated Lambda function creation.
- **Not affected**: the default `stdio` transport
- **Action**: upgrade to **1.6.0** and set `AUTH_AUDIENCE`, or `AUTH_CLIENT_ID` for providers such as Cognito whose access tokens carry no audience claim. Patch forks and derivative code too.

### `ruflo` (ruvocal chat app) — a public chat window reaches the internal network (3.71.4)

- **Affected**: 3.71.3 and earlier, on a ruvocal instance **with login disabled and reachable publicly**
- **Structure**: a visitor supplies an MCP server URL and the chat server makes the connection. The URL check allowed `localhost`, `127.0.0.1`, `host.docker.internal` and short names such as `mongodb`, and only inspected literally written IP addresses, so a hostname resolving to a private address passed. The MCP connection also bypassed the component that keeps the checked address and the contacted address in sync.
- **Result**: an anonymous visitor can make requests from the server's network position and read responses or errors through the chat.
- **Action**: **3.71.4**. Request URLs must be public HTTPS and the destination is re-checked at connection time; operator-configured `MCP_SERVERS` can still use local servers.

---

## What to do now

1. **undici**: check `npm ls undici` or your lockfile — 8.x below 8.14.1, 7.x below 7.30.4, 6.x below 6.29.2 must be upgraded. If you compose redirect interceptors yourself, review the `Agent#compose` order.
2. **RabbitMQ**: move to 4.2.13 / 4.3.8 / 4.4.1. Before that, check whether `management.oauth_client_secret` is set and who can reach the management port.
3. **MCP**: `mcp-server-git` 2026.11.27, `awslabs.aws-api-mcp-server` 1.6.0 (+`AUTH_AUDIENCE`), `ruflo` 3.71.4. Also check which OS account each MCP server runs as and what it can reach.

## Check script

```bash
bash check_node_rabbitmq_mcp.sh --path /path/to/repo   # read-only
bash check_node_rabbitmq_mcp.sh --self-test            # logic self-test (13/13)
```

- Finds `undici`/`ruflo` versions in `package.json`, `package-lock.json`, `yarn.lock` and `pnpm-lock.yaml`, then compares them with the per-major fixed version.
- Reads `management.oauth_enabled` / `management.oauth_client_secret` from `*.conf`, and `rabbitmq:x.y.z` image tags from compose and deployment files.
- Uses `pip show` for `mcp-server-git` and `awslabs.aws-api-mcp-server`, and `npm ls -g` for a global `ruflo`.
- It changes nothing; output is OK/WARN/INFO only.

## Sources (checked 2026-12-05)

- GitHub Advisory GHSA-fgj4-8x8v-fqhm / GHSA-mf4q-95qj-5v8f (nodejs/undici, 2026-12-04) · undici releases v6.29.2, v7.30.4, v8.14.1
- CVE-2026-141996 / CVE-2026-139829 records (openjs CNA, 2026-12-05) · NVD, Tenable
- GitHub Advisory GHSA-cfvg-5q96-8mhm (rabbitmq/rabbitmq-server, 2026-11-27) · CVE-2026-144233 (VulnCheck, 2026-12-03) · PR #17937
- Alt Security, "MCP Turns Two. What's an Agent's Tool Worth to an Attacker?" (2026-11-24)
- AWS Security Bulletin 2026-152-AWS (CVE-2026-115413, 2026-10-27) · GHSA-4prq-p2x5-w9fh
- ruflo v3.71.4 release notes · 4tify summary, 2026-12-04
