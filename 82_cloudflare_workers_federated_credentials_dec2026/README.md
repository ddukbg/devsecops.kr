# Cloudflare Workers OIDC 바인딩 — `federated_credentials`로 Worker 메모리에서 토큰 빼기 (2026-12-16 오픈 베타)

[한국어](README.md) | [English](README_en.md)

2026-12-16 Cloudflare가 Workers용 OIDC 바인딩 두 개를 **오픈 베타**로 공개했습니다. `federated_credentials`는 AWS·Google Cloud·Anthropic·OpenAI를 부를 때 Worker에 API 키를 두지 않고, OIDC JWT와 교환된 단기 자격증명도 Worker 메모리 밖에서만 다루게 합니다. `oidc_tokens`는 그 밖의 OIDC 프로바이더(Azure·HashiCorp Vault·Kubernetes·사내 API)를 위한 `getToken()` 바인딩입니다.

인스타그램 카드뉴스 82편의 상세 정리본입니다. 댓글에 `CFOIDC`를 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 공개 | **2026-12-16 오픈 베타** (Cloudflare 블로그 · Developers Changelog · Docs) |
| 바인딩 | `federated_credentials` → `env.<BINDING>.fetch()` · `oidc_tokens` → `env.<BINDING>.getToken()` |
| 내장 프로바이더 | **AWS · Google Cloud · Anthropic · OpenAI** (그 외는 `oidc_tokens`) |
| OIDC JWT | **5분** 수명 · `ES256` (`oidc_tokens`는 `ES256` 기본, `RS256` 선택) |
| AWS STS 세션 | **15분** (5분 미만 남으면 런타임이 갱신) · `RoleSessionName = worker-<WORKER_ID>` |
| Issuer | `federated_credentials` = `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated` / `oidc_tokens` = `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>` |
| 점검 스크립트 | `check_cf_oidc_trust.sh` (읽기 전용 · `--self-test` 38/38) |

## 왜 필요한가 (Root Cause)

정적 API 키는 한 번 새면 알아채고 폐기할 때까지 계속 유효합니다. OIDC 워크로드 아이덴티티는 이 창을 단기 토큰으로 줄이지만, **여전히 두 가지 비밀을 애플리케이션(또는 이그레스 프록시) 메모리 안에** 들고 있습니다.

1. 아이덴티티 프로바이더가 서명해 준 **OIDC JWT**
2. 그 JWT를 외부 프로바이더에서 교환한 **단기 자격증명** (예: AWS STS, Google Cloud, OpenAI)

Cloudflare 블로그가 드는 유출 경로는 세 가지입니다.

- **로그 실수(accidental logging)**: 디버그 로그·에러 트레이스·옵저버빌리티 파이프라인이 `Authorization` 헤더나 토큰 페이로드를 그대로 남깁니다.
- **SSRF · 리다이렉트 재전송(redirect replay)**: 허용목록 오판이나 302 리다이렉트로 살아 있는 자격증명이 공격자 도메인으로 전달됩니다.
- **공급망 · 프롬프트 인젝션(supply chain / prompt-injection exfiltration)**: 오염된 npm 패키지·악성 MCP 툴·주입된 지시가 메모리에서 자격증명을 읽어 밖으로 보냅니다.

Cloudflare는 `federated_credentials` 바인딩을 **자격증명 주입 이그레스 프록시의 보장을 Worker 런타임 안에 내장**한 형태로 설명합니다. 사이드카도, 관리할 CA도, 정적 키도 없습니다.

공식 비교표 요약:

| 방식 | 정적 API 키 저장 | 앱·샌드박스 메모리에 비밀 | 이그레스 프록시 메모리에 비밀 | 토큰 교환·SigV4 | 클라우드 강제 비추출 |
| --- | --- | --- | --- | --- | --- |
| 앱/샌드박스에 정적 키 | 예 | 예 | 해당 없음 | 수동·SDK | 아니오 |
| 정적 키를 둔 DIY 이그레스 프록시 | 예 | 아니오 | 예 | 보통 정적 헤더만 | 아니오 |
| 앱/프록시에 표준 OIDC | 아니오 | 예(앱에서 실행 시) | 예(프록시에서 실행 시) | 수동·무거운 SDK | 아니오 |
| **`federated_credentials` 바인딩** | **아니오** | **아니오** | **아니오** | **내장** | **예(`/federated` issuer)** |

## `federated_credentials` 동작

Worker isolate는 OIDC JWT를 서명하거나 프로바이더 자격증명을 교환하는 코드와 메모리를 공유하지 않습니다. Cloudflare가 **Worker 실행 컨텍스트 밖**에서 서명·토큰 교환·캐싱·요청 인증을 처리합니다. Worker가 받는 것은 `env.<BINDING>.fetch(request)` 하나뿐이고, 그 바인딩은 설정한 프로바이더로만 호출할 수 있습니다.

`env.<BINDING>.fetch(request)`가 호출되면:

1. **대상 검증** — 토큰을 서명하거나 교환 엔드포인트를 부르기 전에 비-HTTPS URL, 커스텀 포트, URL userinfo, 프로바이더 허용목록 밖의 호스트를 거부합니다. AWS STS·Google Cloud IAM Credentials 같은 자격증명 발급 엔드포인트도 막습니다.
2. **캐시 미스 시 서명·교환** — 바인딩 isolate의 인메모리 캐시에 신선한 자격증명이 없으면, Cloudflare가 **5분짜리 OIDC JWT**를 서명해 프로바이더 토큰 엔드포인트와 교환합니다.
3. **호출자 자격증명 제거·리다이렉트 차단** — 모든 요청에 `redirect: "manual"`을 강제합니다. 호출자가 넣은 `Authorization`, 프로바이더별 헤더(AWS `X-Amz-Security-Token`, Anthropic `x-api-key` 등), 쿼리 문자열의 서명·토큰도 제거합니다. 업스트림 302가 와도 런타임이 `Authorization`을 공격자 도메인으로 재전송하지 않습니다.
4. **인증 후 전달** — AWS는 임시 STS 자격증명으로 **SigV4** 서명(`Authorization`·`X-Amz-Date`·`X-Amz-Security-Token`)을 붙이고, Google API·Anthropic·OpenAI는 `Authorization` 헤더에, Cloud Run은 Google 서명 ID 토큰을 `X-Serverless-Authorization`에 넣습니다. 요청·응답 본문은 버퍼링하지 않고 스트리밍합니다.

### 설정 예시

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

Wrangler 설정으로도 같은 바인딩을 선언합니다.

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

Anthropic·OpenAI SDK는 가짜 API 키 자리표시자와 함께 바인딩의 `fetch`를 넘깁니다.

```ts
import Anthropic from "@anthropic-ai/sdk";

const anthropic = new Anthropic({
  apiKey: "oidc-managed",          // 바인딩이 이 값을 지우고 진짜 토큰을 붙입니다
  fetch: (url, init) => env.CLAUDE.fetch(url, init),
});
```

## 런타임 가드 정리

- **대상 검증**: 비-HTTPS, 커스텀 포트, URL userinfo, 허용목록 밖 호스트, 자격증명 발급 엔드포인트(AWS STS·GCP IAM Credentials)를 서명·교환 전에 거부.
- **리다이렉트·헤더**: `redirect: "manual"` 고정, 호출자 `Authorization`·`x-api-key`·`X-Amz-Security-Token`과 서명·토큰 쿼리 제거.
- **격리 캐시**: 교환한 자격증명은 **Worker 버전별 격리 런타임 메모리**에만 캐시하고 저장(at rest)하지 않습니다. 프로바이더 API가 HTTP `401`을 주고 캐시가 60초 이상 지났으면 폐기하고 다음 요청에서 새로 교환합니다.
- **서명·키 관리**: `ES256` 5분 JWT를 Cloudflare 관리 키로 서명. 키 회전·JWKS 게시·토큰 교환을 Cloudflare가 맡습니다.
- **JWT 클레임**: `iss`(issuer), `sub`(`worker:<WORKER_ID>`), `aud`, `iat`, `nbf`, `exp`(`iat+300`), `jti`(고유 UUID), `execution`(`deployed`/`preview`), `worker_id`, `version_id`. 헤더는 `alg`·`kid`(RFC 7638 JWK 지문)·`typ`.
- **에러**: 바인딩 실패는 `aws_assume_role_denied:`·`authorization_error`처럼 안정적인 코드 접두어로 시작하는 `Error`를 던지고 **토큰을 메시지에 넣지 않습니다**. 잡지 않으면 1101 에러. 프로바이더의 `4xx`·`5xx`는 평범한 `Response`로 돌아옵니다.

## Issuer 분리와 신뢰 정책

`federated_credentials`와 `oidc_tokens`는 **일부러 다른 OIDC issuer**로 서명합니다. 두 issuer 모두 같은 계정 JWKS에서 키를 게시하고 같은 `sub`(`worker:<WORKER_ID>`)를 내지만, 경로가 다릅니다.

| 바인딩 | 런타임 API | OIDC issuer(`iss`) |
| --- | --- | --- |
| `federated_credentials` | `fetch()` (AWS SDK v3는 `handle()`) | `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>/federated` |
| `oidc_tokens` | `getToken()` | `https://oidc.cloudflare.com/accounts/<ACCOUNT_ID>` |

클라우드 IAM 신뢰 정책이 **`/federated` issuer만** 신뢰하면, Worker 배포 권한을 가진 사람이 `oidc_tokens` 바인딩을 추가해 `getToken()`으로 JWT를 꺼내 STS 자격증명을 밖으로 반출하는 우회가 막힙니다. 반대로 역할이 계정 루트 issuer까지 신뢰하면 그 우회가 열립니다. 호스트 허용목록·리다이렉트 차단·역할 체이닝 제한도 함께 우회되므로 반드시 `/federated`만 등록하세요.

### AWS IAM 신뢰 정책 예시 (Cloudflare 문서 기준)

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

- **`sub`는 정확 일치** — `worker:<WORKER_ID>`를 `StringEquals`로 고정합니다. `worker:<WORKER_ID>*` 같은 접두·와일드카드는 그 Worker의 모든 Preview(`worker:<WORKER_ID>:preview:<PREVIEW_ID>`)도 통과시킵니다. `StringLike`를 쓰지 마세요.
- **Worker ID** — 첫 배포 때 영구 부여됩니다. 이름을 바꿔도 유지되고, 지웠다 다시 만들면 새 ID가 됩니다. 같은 이름으로 다시 만든 Worker가 예전 역할을 물려받지 않습니다.
- **`sts:RoleAuthorizedByIdp`** — AWS 바인딩 토큰에 들어 있는 `https://aws.amazon.com/roles` 클레임을 근거로 AWS가 `true`로 설정합니다. 이 조건이 없으면 `oidc_tokens`처럼 이 클레임이 없는 토큰도 통과할 수 있습니다.
- **`execution`** — Preview 배포는 `execution: "preview"`·`preview_id`가 붙습니다. 프로바이더가 조건을 지원하면 `execution == "deployed"`도 함께 걸 수 있습니다.

## `oidc_tokens`와 게이트웨이 Worker

- `oidc_tokens`는 `env.<BINDING>.getToken()`으로 **서명된 원문 JWT를 Worker 메모리로** 돌려줍니다. 각 토큰은 고유 `jti`를 갖고 `ES256`(기본) 또는 `RS256` 서명을 씁니다.
- `getToken()`은 JWT를 Worker 메모리에 넣으므로 **모든 애플리케이션 Worker에 `oidc_tokens`를 붙이지 마세요.** `oidc_tokens` 바인딩을 가진 **별도 게이트웨이 Worker**를 만들고, 다른 Worker는 **Service binding**(Workers RPC 메서드 또는 호스트 허용목록을 건 `fetch()` 핸들러)으로 그 게이트웨이를 부르는 구조가 문서 권장입니다.
- 게이트웨이 Worker는 `workersDev: false` / `workers_dev = false`로 공개 URL을 없애는 것이 좋습니다. Azure(Microsoft Entra ID)·HashiCorp Vault·Kubernetes·사내 API가 이 경로의 예다.
- **Preview**는 프로덕션 `federated_credentials`·`oidc_tokens` 바인딩을 **상속하지 않습니다**. `previews.federated_credentials` / `previews.oidc_tokens`에 스테이징용으로 선언하거나 `cloudflare.config.ts`에서 `isPreview`로 분기하세요. Preview 토큰은 `sub`가 `worker:<WORKER_ID>:preview:<PREVIEW_ID>`라 프로덕션 신뢰 정책(정확 일치)이 거부합니다.
- **로컬 개발**: 두 바인딩 모두 로컬 서명기가 없습니다. 원격 바인딩 연결은 Wrangler 4.173.1·Cloudflare Vite plugin 2.0.3·`@cloudflare/vitest-plugin` 1.11.3에서 아직 지원하지 않습니다. `wrangler dev --remote`는 배포된 Worker 아이덴티티가 없어 두 바인딩을 거부합니다. 실제 신뢰 정책 검증은 **Preview 배포**(`cf previews deploy` / `npx wrangler preview`)나 별도 staging Worker로, 오프라인 테스트는 가짜 바인딩 주입(`withEnv()` 또는 handler의 `env` 인자)으로 하세요.

## 베타 제약과 한계 (2026-12-16 문서 기준)

- **`compatibility_date`**: 문서 모든 예시가 `// Set this to today's date`와 함께 배포 날짜(예: `2026-12-18`)를 적습니다. 이 문서에서는 **배포 날짜로 설정**하라고 정리했습니다(문서에 숫자로 된 최소 일자 규칙은 명시돼 있지 않음 — 아래 "미확인" 참고).
- **AWS 제약**: `federated_credentials`의 AWS 바인딩은 다음을 지원하지 않습니다.
  - Presigned URL(S3 presigned 링크·presigned WebSocket URL 포함)
  - SigV4a(S3 Multi-Region Access Point 등)
  - 양방향 HTTP/2 이벤트 스트림
  - AWS China(`aws-cn`)·AWS GovCloud(`aws-us-gov`) 파티션
  - AWS 소유 호스트명 밖의 커스텀 도메인(예: API Gateway 앞 커스텀 도메인)
  - STS를 통한 역할 체이닝(role chaining)
  - 허용 호스트는 HTTPS의 `*.amazonaws.com`·`*.api.aws`·`*.on.aws`이고 `sts`·`sts-fips` 호스트(VPC 엔드포인트 포함)는 막힙니다.
  - SigV4로 WebSocket 업그레이드 가능(업그레이드 헤더는 서명에서 빠짐), STS 세션 15분·5분 미만 남으면 런타임 갱신.
  - 이 기능들이 필요하면 별도 AWS IAM OIDC 프로바이더와 역할이 **계정 루트 issuer**를 신뢰하는 `oidc_tokens` 게이트웨이를 쓰고, `federated_credentials`용 역할은 `/federated`만 신뢰하게 두라는 것이 문서 안내입니다.
- **플랫폼 제약**:
  - 두 바인딩이 있는 Worker는 **Version URL을 받지 않습니다**(배포되지 않은 버전이 배포된 Worker 아이덴티티로 토큰을 발급하지 못하게).
  - **Workers for Platforms dispatch namespace** 안의 사용자 Worker에서는 지원되지 않습니다.
  - Wrangler 설정에서 두 바인딩은 **named environment에 상속되지 않습니다(non-inheritable)**. 필요한 환경마다 선언해야 합니다.
- **양자내성(PQC)**: 지금은 `ES256`/`RS256`. Cloudflare는 Project Quantum Leap으로 2027년 말까지 완전 양자내성 전환, 2027년 2분기 말까지 인터페이스 전반의 양자내성 JWT 지원을 목표로 한다고 밝혔습니다. 서명·키 회전·JWKS를 Cloudflare가 맡으므로 `ML-DSA`(RFC 9964)로 바뀌어도 Worker 코드는 고칠 필요가 없습니다. 다만 주요 클라우드·AI 프로바이더가 아직 `ML-DSA` OIDC 토큰을 검증하지 않습니다.
- **가격·플랜 한도**: 블로그·Changelog·읽은 문서에 언급이 없습니다(독립 리뷰도 미확인으로 표기). 오픈 베타라 설정 이름이 바뀔 수 있습니다.

## 실무 도입 체크리스트

1. **현황 파악**: AWS·Google Cloud·Anthropic·OpenAI 키를 `Workers secrets`로 들고 있는 Worker 목록을 뽑습니다.
2. **저위험 하나부터**: staging 복사본에서 `federated_credentials`로 옮깁니다.
3. **신뢰 정책**: `/federated` issuer만, 정확한 `sub`(`worker:<WORKER_ID>`)과 `aud`(`sts.amazonaws.com`), AWS는 `sts:RoleAuthorizedByIdp=true`까지.
4. **역할 최소 권한**: 필요한 API만 허용하고 `iam:CreateAccessKey` 같은 장기 자격증명 발급 권한은 붙이지 않습니다.
5. **키 교체**: 기존 정적 키는 새 경로가 프로덕션에서 한동안 돈 뒤 삭제·회전합니다.
6. **테스트 경로**: 로컬 대신 Preview(별도 스테이징 신뢰 정책)로 검증하고, 프로덕션 `sub`는 정확 일치로 고정합니다.

## 점검 스크립트

`check_cf_oidc_trust.sh`는 읽기 전용이며 아무것도 바꾸지 않습니다. 설정에서 바인딩·프로바이더·`compatibility_date`·Preview·게이트웨이 공개 여부를 찾고, `.env`/`.dev.vars`의 정적 자격증명 **이름만**(값 아님) 확인하고, `--trust-policy`로 넘긴 AWS IAM 신뢰 정책 JSON의 issuer·`sub`·`aud`·`sts:RoleAuthorizedByIdp`를 판정합니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/82_cloudflare_workers_federated_credentials_dec2026/check_cf_oidc_trust.sh
bash check_cf_oidc_trust.sh --self-test       # 판정 규칙 38건
bash check_cf_oidc_trust.sh --dir ./app --trust-policy trust-policy.json
bash check_cf_oidc_trust.sh --dir ./app --trust-policy trust-policy.json --json
```

- 종료 코드: `0` FAIL 없음, `1` FAIL 있음, `2` 사용법 오류. `--strict`는 WARN도 1로 처리합니다.
- 판정 예: `/federated` issuer 아님 → FAIL, `sub`에 `StringLike`·`*` → FAIL, `sub` 없음 → FAIL, Preview subject → WARN, `sts:RoleAuthorizedByIdp` 없음 → WARN, `aud` 없음 → WARN.

## 카드뉴스 구성 (82편 · `CFOIDC`)

| # | 슬라이드 | 내용 |
| --- | --- | --- |
| 1 | 표지 (MP4) | `Cloudflare Workers` · `토큰 없는 OIDC` · 2026-12-16 오픈 베타 · 공식 블로그 캡처 |
| 2 | `01 / ROOT CAUSE` | OIDC도 토큰은 앱 메모리에 남는다 · 유출 3경로 · 공식 비교표 |
| 3 | `02 / HOW IT WORKS` (MP4) | `fetch()` 하나만 노출 · 5단계 흐름 · Worker 메모리 토큰 0개 |
| 4 | `03 / ISSUER SPLIT` | `/federated` vs 계정 루트 issuer · 신뢰 정책 도식 |
| 5 | `04 / RUNTIME GUARDS` | 대상 검증 · 리다이렉트·헤더 제거 · 격리 캐시 |
| 6 | `05 / BETA LIMITS` | 내장 4곳 · AWS 제약 · 개발·플랫폼 제약 · 신뢰 정책 3줄 |
| 7 | `06 / CHECK & DM` | 도입 전 확인 3가지 · `CFOIDC` 키워드 |

## 공식 출처 · 교차 확인

- Cloudflare Blog (2026-12-16): <https://blog.cloudflare.com/oidc-workers-bindings/>
- Cloudflare Developers Changelog (2026-12-16): <https://developers.cloudflare.com/changelog/post/2026-12-16-federated-credential-bindings/>
- Federated credentials (OIDC) 문서: <https://developers.cloudflare.com/workers/configuration/federated-credentials/>
- Reference and security model: <https://developers.cloudflare.com/workers/configuration/federated-credentials/oidc-identity/>
- AWS 프로바이더 문서: <https://developers.cloudflare.com/workers/configuration/federated-credentials/aws/>
- OIDC tokens 문서: <https://developers.cloudflare.com/workers/configuration/federated-credentials/oidc-tokens/>
- 커스텀 프로바이더 게이트웨이: <https://developers.cloudflare.com/workers/configuration/federated-credentials/custom-provider-gateways/>
- 독립 리뷰(교차 확인): <https://rubankarthick.com/blog/cloudflare-workers-can-now-call-aws-google-cloud-anthropic-and-openai-without-st> (2026-12-17) · <https://blog.manig.dev/cloudflare-oidc-bindings-workers-no-api-keys> (2026-12-18)

## 미확인 · 주의

- **가격·플랜 한도**: 블로그·Changelog·문서에 없습니다. 독립 리뷰(12-17)도 미확인으로 적었습니다.
- **`compatibility_date` 최소값**: 문서 모든 예시는 `// Set this to today's date`로 배포 날짜(예: 2026-12-18)를 적을 뿐, 숫자로 된 최소 날짜를 명시하지 않습니다. 카드뉴스·이 문서에는 "배포 날짜로 설정"으로 표기했고, 점검 스크립트는 **릴리스일(2026-12-16) 이전 날짜를 WARN**으로만 표시합니다(문서에 명시된 규칙이 아닌 참고용).
- **토큰 수명 세부**: AWS STS 세션 15분·5분 미만 시 갱신만 문서에서 직접 확인했습니다. Google Cloud 등 다른 프로바이더의 캐시 갱신 세부는 각 프로바이더 문서에서 확인하세요.
- 이 문서와 카드뉴스는 **2026-12-18 기준 오픈 베타 문서**입니다. 정식 출시 전 설정 이름·기본값이 바뀔 수 있습니다.

## 관련 기사 (뉴스픽 파트너스)

- **직접 관련 기사 없음**: 2026-12-18 뉴스픽 파트너스에서 `클라우드플레어`(13건)·`Cloudflare`(1건)·`OIDC`(0건)·`Cloudflare Workers`(0건)·`클라우드플레어 워커스`(0건)를 검색했습니다. 나온 클라우드플레어 기사는 실적·CEO·AI 쇼핑 등 일반 기사뿐으로 이번 OIDC 바인딩 공개와 직접 관련이 없어 링크를 넣지 않았습니다.
