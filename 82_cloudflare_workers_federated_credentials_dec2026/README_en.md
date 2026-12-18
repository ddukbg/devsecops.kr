# Cloudflare Workers OIDC bindings — keeping tokens out of Worker memory with `federated_credentials` (open beta, 2026-12-16)

[한국어](README.md) | [English](README_en.md)

On **2026-12-16** Cloudflare put two OIDC bindings for Workers into **open beta**. `federated_credentials` lets a Worker call AWS, Google Cloud, Anthropic and OpenAI without storing API keys, and keeps both the OIDC JWT and the exchanged short-lived provider credential outside Worker memory. `oidc_tokens` is the `getToken()` binding for any other OIDC provider (Azure, HashiCorp Vault, Kubernetes, your own APIs).

This is the detailed companion to Instagram card news No. 82. Comment `CFOIDC` and we DM you this document and the check script.

## At a glance

| Item | Detail |
| --- | --- |
| Release | **Open beta, 2026-12-16** (Cloudflare blog · Developers Changelog · Docs) |
| Bindings | `federated_credentials` → `env.<BINDING>.fetch()` · `oidc_tokens` → `env.<BINDING>.getToken()` |
| Built-in providers | **AWS · Google Cloud · Anthropic · OpenAI** (others via `oidc_tokens`) |
| OIDC JWT | **Five-minute** lifetime · `ES256` (`oidc_tokens` defaults to `ES256`, `RS256` optional) |
| AWS STS session | **15 minutes** (runtime refreshes when under five minutes remain) · `RoleSessionName = worker-<WORKER_ID>` |
| Issuers | `federated_credentials` = `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated` / `oidc_tokens` = `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>` |
| Check script | `check_cf_oidc_trust.sh` (read-only · `--self-test` 38/38) |

## Root cause: why this exists

A static API token stays valid until someone notices and revokes it. OIDC workload identity narrows that window with short-lived tokens, but it still leaves **two secrets in the hands of the application (or egress proxy)**:

1. the **OIDC JWT** signed by the identity provider, and
2. the **short-lived credential** exchanged for it at the external provider (AWS STS, Google Cloud, OpenAI, etc.).

Cloudflare's blog lists three leak paths:

- **Accidental logging**: debug logs, error traces or observability pipelines capture an `Authorization` header or token payload.
- **SSRF and redirect replay**: a mismatched host allowlist or a 302 redirect forwards a live credential to an attacker-controlled domain.
- **Supply chain and prompt-injection exfiltration**: a compromised npm package, a malicious MCP tool or an injected instruction reads the credential out of memory and sends it elsewhere.

Cloudflare positions `federated_credentials` as a credential-injecting egress proxy's guarantees built into the Workers runtime, with no sidecar, no CA to manage and no static keys.

Official comparison table (summarised):

| Approach | Static API keys stored | Secrets in app/sandbox memory | Secrets in egress proxy memory | Token exchange & SigV4 | Cloud-enforced non-extractability |
| --- | --- | --- | --- | --- | --- |
| Static keys in app or sandbox | Yes | Yes | N/A | Manual / SDK | No |
| DIY egress proxy with static keys | Yes | No | Yes | Usually static headers only | No |
| Standard OIDC in app or proxy | No | Yes (if run in app) | Yes (if run in proxy) | Manual / heavyweight SDK | No |
| **`federated_credentials` binding** | **No** | **No** | **No** | **Built in** | **Yes (`/federated` issuer)** |

## How `federated_credentials` works

The Worker isolate never shares memory with the code that signs OIDC JWTs or exchanges provider credentials. Cloudflare handles signing, token exchange, caching and request authentication **outside the Worker's execution context**. The Worker only receives `env.<BINDING>.fetch(request)`, usable only against the configured provider.

When your Worker calls `env.<BINDING>.fetch(request)`:

1. **Validate the destination first** — before signing or calling a token endpoint, the binding rejects non-HTTPS URLs, custom ports, URL userinfo, hosts outside the provider allowlist, and credential-minting endpoints such as AWS STS or Google Cloud IAM Credentials.
2. **Sign and exchange on a cache miss** — if there is no fresh credential in the binding isolate's in-memory cache, Cloudflare signs a **five-minute OIDC JWT** and exchanges it at the provider token endpoint.
3. **Strip caller credentials and block redirects** — every request is forced to `redirect: "manual"`. The binding removes caller-supplied `Authorization`, provider-specific headers (AWS `X-Amz-Security-Token`, Anthropic `x-api-key`, etc.) and signature/token query parameters, so an upstream 302 can never replay an authorization header against another domain.
4. **Authenticate and forward** — AWS requests are signed with **SigV4** (`Authorization`, `X-Amz-Date`, `X-Amz-Security-Token`); Google APIs, Anthropic and OpenAI get the access token in `Authorization`; Cloud Run gets the Google-signed ID token in `X-Serverless-Authorization`. Request and response bodies stream without buffering.

### Configuration example

```ts
// cloudflare.config.ts
import { bindings, defineConfig } from "cf/config";
import * as entrypoint from "./src/index.ts" with { type: "cf-worker" };

export default defineConfig({
  worker: {
    name: "orders-worker",
    entrypoint,
    compatibilityDate: "2026-12-18",
    env: {
      ORDERS_AWS: bindings.federatedCredential({
        provider: "aws",
        roleArn: "arn:aws:iam::123456789012:role/orders-worker",
        region: "eu-west-1",
      }),
    },
  },
});
```

```ts
// src/index.ts
export default {
  async fetch(_request: Request, env: Env): Promise<Response> {
    const s3Response = await env.ORDERS_AWS.fetch(
      "https://orders-bucket.s3.eu-west-1.amazonaws.com/latest.json",
    );
    return Response.json({ s3Status: s3Response.status });
  },
} satisfies ExportedHandler<Env>;
```

The same binding can be declared in Wrangler configuration:

```jsonc
{
  "name": "orders-worker",
  "main": "src/index.ts",
  "compatibility_date": "2026-12-18",
  "federated_credentials": [
    {
      "binding": "ORDERS_AWS",
      "provider": "aws",
      "role_arn": "arn:aws:iam::123456789012:role/orders-worker",
      "region": "eu-west-1"
    }
  ]
}
```

For the Anthropic and OpenAI SDKs, pass a placeholder API key and the binding's `fetch`:

```ts
import Anthropic from "@anthropic-ai/sdk";

const anthropic = new Anthropic({
  apiKey: "oidc-managed",          // the binding strips this and adds the real token
  fetch: (url, init) => env.CLAUDE.fetch(url, init),
});
```

## Runtime guards

- **Destination validation**: non-HTTPS URLs, custom ports, URL userinfo, hosts outside the allowlist and credential-minting endpoints (AWS STS, GCP IAM Credentials) are rejected before any signing or exchange.
- **Redirects and headers**: `redirect: "manual"` is enforced; caller `Authorization`, `x-api-key`, `X-Amz-Security-Token` and signature/token query parameters are removed.
- **Isolated cache**: exchanged credentials are cached only in **isolated runtime memory per Worker version**, never at rest. If the provider API returns HTTP `401` and the cached credential is at least 60 seconds old, the binding drops it and exchanges a fresh one on the next request.
- **Signing and key management**: five-minute `ES256` JWTs signed with Cloudflare-managed keys. Cloudflare handles key rotation, JWKS publication and token exchange.
- **JWT claims**: `iss`, `sub` (`worker:<WORKER_ID>`), `aud`, `iat`, `nbf`, `exp` (`iat+300`), `jti` (unique UUID), `execution` (`deployed`/`preview`), `worker_id`, `version_id`. Header: `alg`, `kid` (RFC 7638 JWK thumbprint), `typ`.
- **Errors**: binding failures throw an `Error` whose message starts with a stable code such as `aws_assume_role_denied:` or `authorization_error` and **never contains tokens**. Uncaught errors fail with 1101. Provider `4xx`/`5xx` responses come back as ordinary `Response` objects.

## Issuer separation and the trust policy

`federated_credentials` and `oidc_tokens` deliberately sign with **separate OIDC issuers**. Both publish keys from the same account JWKS and emit the same `sub` (`worker:<WORKER_ID>`), but at different paths.

| Binding | Runtime API | OIDC issuer (`iss`) |
| --- | --- | --- |
| `federated_credentials` | `fetch()` (and `handle()` for AWS SDK v3) | `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated` |
| `oidc_tokens` | `getToken()` | `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>` |

If the cloud IAM trust policy trusts **only the `/federated` issuer**, someone with Worker deployment access cannot add an `oidc_tokens` binding, call `getToken()`, exchange the JWT for STS credentials and exfiltrate them. If the role also trusts the account root issuer, that bypass is open, and host allowlists, redirect blocks and role-chaining restrictions are bypassed with it. Register only `/federated`.

### AWS IAM trust policy example (from the Cloudflare docs)

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::<AWS_ACCOUNT_ID>:oidc-provider/oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated:aud": "sts.amazonaws.com",
          "oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated:sub": "worker:<WORKER_ID>"
        },
        "Bool": {
          "sts:RoleAuthorizedByIdp": "true"
        }
      }
    }
  ]
}
```

- **Exact `sub`**: pin `worker:<WORKER_ID>` with `StringEquals`. Never use a prefix or wildcard such as `worker:<WORKER_ID>*` — it also accepts every Preview of that Worker (`worker:<WORKER_ID>:preview:<PREVIEW_ID>`). Do not use `StringLike`.
- **Worker ID**: assigned permanently on the first deploy. Renaming keeps it; deleting and recreating produces a new ID, so a new Worker with the old name cannot inherit the role.
- **`sts:RoleAuthorizedByIdp`**: AWS sets it to `true` for tokens that carry the `https://aws.amazon.com/roles` claim, which AWS binding tokens have. Without this condition, tokens without that claim (such as `oidc_tokens`) may also pass.
- **`execution`**: Preview deployments carry `execution: "preview"` and `preview_id`. Where the provider supports attribute conditions, add `execution == "deployed"` as well.

## `oidc_tokens` and a gateway Worker

- `oidc_tokens` returns a raw signed JWT to **Worker memory** via `env.<BINDING>.getToken()`. Each token has a unique `jti` and is signed with `ES256` (default) or `RS256`.
- Because `getToken()` puts a JWT in memory, **do not add `oidc_tokens` bindings to every application Worker**. The docs recommend a dedicated **gateway Worker** that holds `oidc_tokens`, with other Workers calling it through a **Service binding** (Workers RPC methods or a host-allowlisted `fetch()` handler). Application Workers then get the same non-extractable boundary as `federated_credentials`, for any provider.
- Set `workersDev: false` / `workers_dev = false` on the gateway so it has no public URL. Typical targets are Azure (Microsoft Entra ID), HashiCorp Vault, Kubernetes and internal APIs.
- **Previews do not inherit** production `federated_credentials`/`oidc_tokens` bindings. Declare Preview bindings under `previews.federated_credentials` / `previews.oidc_tokens`, or branch on `isPreview` in `cloudflare.config.ts`. Preview tokens have `sub` `worker:<WORKER_ID>:preview:<PREVIEW_ID>`, so a production policy with an exact match rejects them.
- **Local development**: neither binding has a local signer. Remote binding connections are not yet supported in Wrangler 4.173.1, Cloudflare Vite plugin 2.0.3 or `@cloudflare/vitest-plugin` 1.11.3. `wrangler dev --remote` rejects both bindings because it has no deployed Worker identity. Test real trust policies with a **Preview** (`cf previews deploy` / `npx wrangler preview`) or a staging Worker, and offline tests with a fake binding (`withEnv()` or the handler's `env` argument).

## Beta limits (2026-12-16 docs)

- **`compatibility_date`**: every docs example carries `// Set this to today's date` with a deploy-date value such as `2026-12-18`. This document says **set it to the deployment date** (the docs do not state a numeric minimum date — see "Unverified" below).
- **AWS limitations**: the AWS binding for `federated_credentials` does not support:
  - Presigned URLs (S3 presigned links, presigned WebSocket URLs)
  - SigV4a (e.g. S3 Multi-Region Access Points)
  - Bidirectional HTTP/2 event streams
  - AWS China (`aws-cn`) and AWS GovCloud (`aws-us-gov`) partitions
  - Custom domains outside AWS-owned hostnames (e.g. custom domains in front of API Gateway)
  - Role chaining via STS
  - Allowed hosts are HTTPS `*.amazonaws.com`, `*.api.aws`, `*.on.aws`; `sts`/`sts-fips` hosts (including VPC endpoints) are blocked.
  - WebSocket upgrades with SigV4 are supported (the `Upgrade` header is not signed); STS sessions last 15 minutes and refresh when under five minutes remain.
  - For the unsupported features, use an `oidc_tokens` binding in a custom provider gateway with a separate AWS IAM OIDC provider and role trusting the **account root issuer**, while keeping the `federated_credentials` role trusting only `/federated`.
- **Platform limits**:
  - Workers with these bindings **do not receive Version URLs** (so undeployed versions cannot execute or mint tokens with the deployed Worker identity).
  - **Workers for Platforms** dispatch namespaces are not supported for user Workers.
  - In Wrangler configuration both bindings are **non-inheritable** across named environments; declare them in each environment that needs them.
- **Post-quantum**: today `ES256`/`RS256`. Under Project Quantum Leap, Cloudflare aims to be fully post-quantum by the end of 2027, with post-quantum JWT support across its interfaces by the end of Q2 2027. Because Cloudflare manages signing, key rotation and JWKS, moving to `ML-DSA` (RFC 9964) requires no Worker code change — although major cloud and AI providers do not yet verify `ML-DSA` OIDC tokens.
- **Pricing and plan limits**: not mentioned in the blog, changelog or docs pages read (independent reviews also mark it unknown). It is an open beta; config names may change.

## Practical rollout checklist

1. **Inventory** the Workers that hold AWS, Google Cloud, Anthropic or OpenAI keys as `Workers secrets`.
2. **Start small**: move one low-risk Worker to `federated_credentials` on a staging copy.
3. **Trust policy**: only the `/federated` issuer, exact `sub` (`worker:<WORKER_ID>`), `aud` (`sts.amazonaws.com`), and `sts:RoleAuthorizedByIdp=true` for AWS.
4. **Least privilege**: grant only the APIs the Worker needs; avoid permissions that mint long-lived credentials such as `iam:CreateAccessKey`.
5. **Rotate keys**: keep the old static key until the new path has run in production for a while, then delete and rotate it.
6. **Test path**: verify on a Preview with a separate staging trust policy instead of locally, and pin the production `sub` exactly.

## Check script

`check_cf_oidc_trust.sh` is read-only and changes nothing. It looks for bindings, providers, `compatibility_date`, Preview and gateway public-URL settings; reports only the **names** (never values) of static credentials in `.env`/`.dev.vars`; and, with `--trust-policy`, evaluates the issuer, `sub`, `aud` and `sts:RoleAuthorizedByIdp` conditions of an AWS IAM trust policy JSON.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/82_cloudflare_workers_federated_credentials_dec2026/check_cf_oidc_trust.sh
bash check_cf_oidc_trust.sh --self-test       # 38 rule checks
bash check_cf_oidc_trust.sh --dir ./app --trust-policy trust-policy.json
bash check_cf_oidc_trust.sh --dir ./app --trust-policy trust-policy.json --json
```

- Exit codes: `0` no FAIL, `1` at least one FAIL, `2` usage error. `--strict` treats WARN as exit 1.
- Example verdicts: non-`/federated` issuer → FAIL; `StringLike` or `*` in `sub` → FAIL; missing `sub` → FAIL; Preview subject → WARN; missing `sts:RoleAuthorizedByIdp` → WARN; missing `aud` → WARN.

## Card news layout (No. 82 · `CFOIDC`)

| # | Slide | Content |
| --- | --- | --- |
| 1 | Cover (MP4) | `Cloudflare Workers` · `토큰 없는 OIDC` · 2026-12-16 open beta · official blog screenshot |
| 2 | `01 / ROOT CAUSE` | OIDC still leaves tokens in app memory · three leak paths · official comparison table |
| 3 | `02 / HOW IT WORKS` (MP4) | Only `fetch()` exposed · five-step flow · 0 tokens in Worker memory |
| 4 | `03 / ISSUER SPLIT` | `/federated` vs account root issuer · trust-policy diagram |
| 5 | `04 / RUNTIME GUARDS` | Destination validation · redirect/header stripping · isolated cache |
| 6 | `05 / BETA LIMITS` | Four built-in providers · AWS limits · dev/platform limits · three trust-policy rules |
| 7 | `06 / CHECK & DM` | Three checks before rollout · `CFOIDC` keyword |

## Official sources and cross-checks

- Cloudflare Blog (2026-12-16): <https://blog.cloudflare.com/oidc-workers-bindings/>
- Cloudflare Developers Changelog (2026-12-16): <https://developers.cloudflare.com/changelog/post/2026-12-16-federated-credential-bindings/>
- Federated credentials (OIDC) docs: <https://developers.cloudflare.com/workers/configuration/federated-credentials/>
- Reference and security model: <https://developers.cloudflare.com/workers/configuration/federated-credentials/oidc-identity/>
- AWS provider docs: <https://developers.cloudflare.com/workers/configuration/federated-credentials/aws/>
- OIDC tokens docs: <https://developers.cloudflare.com/workers/configuration/federated-credentials/oidc-tokens/>
- Custom provider gateways: <https://developers.cloudflare.com/workers/configuration/federated-credentials/custom-provider-gateways/>
- Independent reviews (cross-check): <https://rubankarthick.com/blog/cloudflare-workers-can-now-call-aws-google-cloud-anthropic-and-openai-without-st> (2026-12-17) · <https://blog.manig.dev/cloudflare-oidc-bindings-workers-no-api-keys> (2026-12-18)

## Unverified / caveats

- **Pricing and plan limits**: not stated in the blog, changelog or docs; an independent review (12-17) also marks them unknown.
- **Minimum `compatibility_date`**: every docs example says "Set this to today's date" (e.g. 2026-12-18) and does not state a numeric minimum. The card news and this document say "set to the deployment date"; the check script only raises a WARN for dates before the release date (2026-12-16) as a reference, not as a documented rule.
- **Token lifetime details**: only the AWS STS 15-minute session (refresh under five minutes) was verified directly. Check each provider's docs for Google Cloud and others.
- This document and the card news reflect the **open beta docs as of 2026-12-18**. Config names and defaults may change before GA.

## Related articles (Newspic Partners)

- **None directly related**: on 2026-12-18 a Newspic Partners search for `클라우드플레어` (13 results), `Cloudflare` (1), `OIDC` (0), `Cloudflare Workers` (0) and `클라우드플레어 워커스` (0) returned no article about this OIDC binding release (the Cloudflare articles found were earnings, CEO and AI-shopping pieces). No affiliate link was added.
