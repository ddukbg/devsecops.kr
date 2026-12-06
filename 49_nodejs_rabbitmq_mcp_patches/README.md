# 49편 — Node.js undici · RabbitMQ OAuth2 · MCP 서버 3종 패치

[한국어](README.md) | [English](README_en.md) · [루트 목차](../README.md)

2026-12-04~05에 걸쳐 공개된 세 스택의 보안 패치를 한 폴더로 정리했습니다. 셋 다 **다음 단계로 넘길 때 검증을 다시 하지 않은** 문제이고, 야생 악용은 2026-12-05 기준으로 보고되지 않았습니다.

| 스택 | 취약점 | 영향 버전 | 수정 버전 | 심각도 |
| --- | --- | --- | --- | --- |
| Node.js `undici` | CVE-2026-141996 (GHSA-fgj4-8x8v-fqhm) | 6.8.0~6.29.1 · 7.0.0~7.30.3 · 8.0.0~8.14.0 | 6.29.2 · 7.30.4 · 8.14.1 | CVSS 3.1 **7.4** High |
| Node.js `undici` | CVE-2026-139829 (GHSA-mf4q-95qj-5v8f) | 7.0.0~7.30.3 · 8.0.0~8.14.0 (6.x는 원격 트리거 미도달) | 7.30.4 · 8.14.1 (6.x는 6.29.2에 수정 포함) | CVSS 3.1 **7.5** High |
| RabbitMQ `management` | CVE-2026-144233 (GHSA-cfvg-5q96-8mhm) | 4.2.9~4.2.12 · 4.3.3~4.3.7 · 4.4.0 | 4.2.13 · 4.3.8 · 4.4.1 | CVSS 4.0 **9.1** Critical |
| `mcp-server-git` | CVE 없음 (advisory 3건 + LFS 1건) | 2026.11.18 미만 | 2026.11.18 (LFS는 2026.11.27) | High |
| `awslabs.aws-api-mcp-server` | CVE-2026-115413 | 1.3.0~1.5.x | 1.6.0 | CVSS 4.0 **7.3** High |
| `ruflo` (ruvocal 채팅 앱) | CVE 없음 (ruvocal advisory) | 3.71.3 이하 | 3.71.4 | High |

---

## 1. undici — 리다이렉트가 TLS 이름을 물고 간다

undici는 Node.js의 HTTP 클라이언트입니다. `fetch()`의 구현체이기도 해서, Node 서비스라면 버전 확인이 먼저입니다.

### CVE-2026-141996 — 인증서 검증 우회 (7.4)

- **무슨 일이 있었나**: `interceptors.redirect()`는 다음 요청을 앞 요청의 옵션으로 다시 만듭니다. cross-origin 리다이렉트에서 origin과 경로를 바꾸고 인증 헤더를 지웠지만, **TLS `servername`은 그대로 남겼습니다**. 그래서 리다이렉트 대상의 인증서를 자기 이름이 아니라 첫 호스트 이름으로 검증합니다. 첫 호스트의 유효한 인증서를 가진 쪽이 리다이렉트 대상으로 가는 트래픽을 가로챌 수 있으면, 그 대상 서버 행세를 하고 요청·응답을 읽거나 바꿀 수 있습니다.
- **발동 조건**: `interceptors.redirect()`로 리다이렉트를 따라가면서 첫 요청에 `servername`을 넘길 때. `servername`은 요청 옵션으로 직접 줄 수도 있고, `agent.compose(interceptors.redirect(), interceptors.dns())`처럼 **dns 인터셉터를 redirect 바깥에** 조합하면 dns가 채운 값이 그대로 살아남습니다. `requestTls` 없이 `ProxyAgent` 터널로 보내는 요청도 같은 방식으로 영향받습니다.
- **영향 없음**: `fetch()`는 이 경로를 쓰지 않습니다.
- **수정**: 6.29.2 · 7.30.4 · 8.14.1. cross-origin 리다이렉트에서 `servername`을 지우고 새 호스트에서 다시 계산합니다. same-origin은 호출자가 준 값을 유지합니다.
- **임시 완화**: dns 인터셉터를 redirect 안쪽으로 옮기고, 리다이렉트를 따라가는 요청에는 `servername`을 넘기지 않습니다.

```js
import { Agent, interceptors } from 'undici'

// 취약: dns가 채운 servername이 리다이렉트 뒤까지 살아남는다
const bad = new Agent().compose(interceptors.redirect(), interceptors.dns())

// 완화: dns를 안쪽에 두면 리다이렉트 대상 호스트로 다시 조회·설정된다
const ok = new Agent().compose(interceptors.dns(), interceptors.redirect())
```

### CVE-2026-139829 — HTTP/2 스트리밍 업로드에서 프로세스 종료 (7.5)

- **무슨 일이 있었나**: HTTP/2에서 `stream()`에 Node `Readable` 요청 바디를 올려 보내는 중, 서버가 응답을 시작한 뒤 HTTP/2 세션을 끊으면 요청 바디의 `error` 이벤트가 `StreamHandler.onResponseError`에 두 번 도달합니다. 두 번째 호출이 콜백을 지운 상태에서 `runInAsyncScope(null, ...)`가 실행되어 `TypeError`가 미처리로 터지고 프로세스가 종료됩니다.
- **발동 조건**: 애플리케이션이 `stream()`을 쓰고, 스트리밍 바디가 다 전송되기 전에 응답이 시작되는 구조일 때. 공격자는 HTTP/2 서버 동작만 제어하면 됩니다.
- **영향 없음(원격 트리거 기준)**: `request()`, Buffer·generator 바디, HTTP/1.1 소켓 끊김. 6.x는 HTTP/2 클라이언트가 세션 오류를 먼저 보고해 원격 트리거가 도달하지 않지만, 애플리케이션 자체 바디 오류로는 같은 크래시가 나므로 6.29.2에 수정이 들어갔습니다.
- **수정**: 7.30.4 · 8.14.1. **임시 완화**: 신뢰할 수 없는 HTTP/2 서버로 스트리밍 업로드할 때는 `request()`를 쓰거나 바디를 버퍼로 만들어 보냅니다.

> 8.14.1은 취약점 13건, 7.30.4는 13건, 6.29.2는 4건을 함께 고쳤습니다. Node.js 본체의 12월 9일 정기 보안 릴리스(26.x·24.x·22.x)도 예고돼 있으니 같이 확인하세요.

---

## 2. RabbitMQ — 프록시가 브로커 시크릿을 대신 붙인다

- **취약점**: CVE-2026-144233 (GHSA-cfvg-5q96-8mhm), CVSS 4.0 **9.1 Critical**, CWE-306(중요 기능 인증 누락)
- **영향 버전**: 4.2.9~4.2.12 · 4.3.3~4.3.7 · 4.4.0
- **수정 버전**: **4.2.13 · 4.3.8 · 4.4.1** (4.1.18·3.13.22 등 다른 분기도 함께 패치)

### 구조

`management` 플러그인은 OAuth2 관리 UI를 붙일 때 `/js/oidc-oauth/token-endpoint/<resource-server-id>` 프록시를 엽니다. 이 경로는

- `rabbit_mgmt_dispatcher.erl:52-55`에서 **인증 컨텍스트 없이** 등록되고,
- `rabbit_mgmt_oauth_token_proxy.erl`의 `handle_token`/`forward_token_request`가 호출자 인증을 확인하지 않으며(다른 관리 리소스가 구현하는 `is_authorized/3` 콜백이 없음),
- `inject_client_secret`이 호출자가 시크릿을 주지 않으면 **설정된 `management.oauth_client_secret`을 대신 붙여** 프로바이더로 전달합니다. `scope`를 포함한 나머지 폼 파라미터는 그대로 중계됩니다.

즉 브로커가 **익명 네트워크 피어를 대신해** confidential OAuth2 클라이언트 역할을 합니다. 프로바이더가 관대하면(문서의 참조 구성처럼 SPA 클라이언트에 관리자 스코프를 주는 경우) 인증 없이 `grant_type=client_credentials`(또는 `password`)를 POST해 **공격자가 고른 scope의 서명된 JWT**를 받습니다.

### 왜 심각한가

발급된 토큰은 Management API가 받아들이고, AMQP 0-9-1 리스너도 SASL PLAIN의 password 자리에 넣으면 받아들입니다(audience 검증이 리스닝 플레인에 묶여 있지 않음). 관리자 계정 생성 같은 영구 변경과, 모든 vhost에서 큐 선언·발행·소비·삭제가 가능합니다.

- **발동 조건**: `management` 플러그인과 OAuth2를 함께 쓰는 문서화된 구성. 운영자 설정 실수가 아니라 **문서대로 붙인 구성**이 대상입니다.
- **야생 악용**: 2026-12-05 기준 보고·CISA KEV 등재 없음.
- **수정 내용**: PR #17937이 `check_grant_type`으로 중계 가능한 그랜트를 `authorization_code`·`refresh_token`으로 제한합니다.
- **즉시 조치**: 업그레이드가 어렵다면 `management.oauth_client_secret`을 제거하거나(토큰 프록시가 시크릿을 붙이지 못하게) 관리 포트(15672) 앞에 인증을 둡니다. 외부 노출 여부를 먼저 확인하세요.

> GitHub 저장소 advisory 페이지에는 CVE ID가 아직 연결돼 있지 않지만, VulnCheck가 2026-12-03 CVE-2026-144233으로 등록하고 GitHub Advisory Database에도 같은 GHSA로 반영됐습니다(CVSS 4.0 9.1 동일).

---

## 3. MCP 서버 3종 — 도구가 가진 권한이 그대로 실행된다

Alt Security가 MCP(T)로 찾은 5건입니다(2026-11-24 공개, 12-04 다수 매체 확산). 모두 High, 모두 수정본이 나왔고 CVE가 붙은 것은 AWS 1건입니다.

### `mcp-server-git` — 읽기 전용 도구가 명령을 실행 (2026.11.18, LFS는 2026.11.27)

Git은 저장소의 `.git/config`에 적힌 필터·드라이버를 실행합니다. MCP Git 서버는 2026.11.11부터 도구 호출 전에 설정을 훑어 외부 프로그램을 실행하는 항목을 지웠지만 세 가지 길이 남았습니다.

1. **빈 이름 필터**: `[filter ""]`를 Git이 받아들이는데 검사 패턴이 건너뜀. `.gitattributes`로 선택하면 `git_status` 같은 읽기 도구가 실행.
2. **타이밍**: 검사 시점에는 없던 `[include]` 설정이 `git_merge` 중에 생겨, 이어지는 `git merge --abort`에서 실행.
3. **promisor remote**: `git_show`·`git_diff`·`git_branch`가 없는 객체를 지연 fetch할 때 저장소가 지정한 프로그램이 실행.

명령은 서버를 돌리는 사용자 권한(환경변수·SSH 키·다른 저장소 접근)으로 실행되고, 출력은 "working tree clean"처럼 정상으로 보입니다.

- **발동 조건**: 신뢰할 수 없는 `.git` 디렉터리를 서버가 읽을 때. 일반 `git clone`은 `.git/config`를 복사하지 않지만, **압축 해제한 프로젝트·공유 폴더·복사한 워크스페이스·CI 산출물**은 들고 옵니다.
- **조치**: 2026.11.27 이상(LFS 필터 경로까지 막힘). 그 전까지는 직접 만든 저장소에만 붙입니다.

### `awslabs.aws-api-mcp-server` — 다른 앱 토큰을 받아준다 (CVE-2026-115413, 7.3 → 1.6.0)

- **영향**: 1.3.0~1.5.x, `streamable-http` 트랜스포트 + OAuth 구성
- **구조**: 서버가 토큰의 서명·발급자·만료는 확인했지만 **audience(어느 앱에 발급된 토큰인지)를 보지 않았습니다**. 같은 IdP(예: 같은 Cognito user pool)의 다른 앱 클라이언트가 발급한 토큰이 그대로 통과해, 서버에 설정된 AWS 자격증명으로 API를 호출할 수 있습니다. 연구팀은 Lambda 함수 생성까지 확인했습니다.
- **영향 없음**: 기본 `stdio` 트랜스포트
- **조치**: **1.6.0**으로 올리고 `AUTH_AUDIENCE`를 설정합니다. Cognito처럼 access token에 audience 클레임이 없는 IdP는 `AUTH_CLIENT_ID`를 씁니다. 포크·파생 코드도 같이 확인하세요.

### `ruflo` (ruvocal 채팅 앱) — 공개 채팅창이 내부망으로 (3.71.4)

- **영향**: 3.71.3 이하, **로그인을 끈 채 공개된 ruvocal 인스턴스**
- **구조**: 방문자가 MCP 서버 URL을 직접 넣고, 연결은 채팅 서버가 대신 맺습니다. 검사 규칙이 `localhost`·`127.0.0.1`·`host.docker.internal`·`mongodb` 같은 짧은 이름을 허용했고, 사설 IP는 **문자 그대로 적힌 IP만** 봤기 때문에 사설 주소로 해석되는 호스트명이 통과했습니다. 검사한 주소와 실제로 접속한 주소를 맞춰 주는 구성요소도 우회했습니다.
- **결과**: 익명 방문자가 서버 위치에서 내부 서비스에 요청을 보내고 응답·오류를 채팅으로 받습니다.
- **조치**: **3.71.4**. 요청으로 들어온 주소는 공개 HTTPS만, 연결 시점에 목적지 주소를 다시 검사합니다. 운영자가 직접 설정하는 `MCP_SERVERS`의 로컬 서버는 그대로 쓸 수 있습니다.

---

## 지금 할 일

1. **undici**: `npm ls undici` 또는 lockfile에서 8.x는 8.14.1, 7.x는 7.30.4, 6.x는 6.29.2 미만인지 확인하고 올립니다. 리다이렉트를 직접 조합했다면 `Agent#compose` 순서도 봅니다.
2. **RabbitMQ**: 4.2.13·4.3.8·4.4.1로 올립니다. 올리기 전에는 `management.oauth_client_secret` 사용 여부와 관리 포트 노출 범위를 확인합니다.
3. **MCP**: `mcp-server-git` 2026.11.27, `awslabs.aws-api-mcp-server` 1.6.0(+`AUTH_AUDIENCE`), `ruflo` 3.71.4. MCP 서버가 어떤 OS 계정으로 돌고 무엇에 접근하는지 함께 확인합니다.

## 점검 스크립트

```bash
bash check_node_rabbitmq_mcp.sh --path /path/to/repo   # 읽기 전용
bash check_node_rabbitmq_mcp.sh --self-test            # 로직 자체 검증 (13/13)
```

- `package.json`·`package-lock.json`·`yarn.lock`·`pnpm-lock.yaml`에서 `undici`·`ruflo` 버전을 찾아 major별 수정 버전과 비교합니다.
- `*.conf`에서 `management.oauth_enabled`·`management.oauth_client_secret`을, compose·deployment 파일에서 `rabbitmq:x.y.z` 이미지 태그를 확인합니다.
- `pip show`로 `mcp-server-git`·`awslabs.aws-api-mcp-server` 설치 버전을, `npm ls -g`로 `ruflo` 전역 설치를 확인합니다.
- 아무것도 수정하지 않습니다. 결과는 OK/WARN/INFO로만 출력합니다.

## 출처 (확인 기준일 2026-12-05)

- GitHub Advisory GHSA-fgj4-8x8v-fqhm / GHSA-mf4q-95qj-5v8f (nodejs/undici, 2026-12-04) · undici 릴리즈 v6.29.2·v7.30.4·v8.14.1
- CVE-2026-141996 / CVE-2026-139829 레코드(openjs CNA, 2026-12-05) · NVD·Tenable
- GitHub Advisory GHSA-cfvg-5q96-8mhm (rabbitmq/rabbitmq-server, 2026-11-27) · CVE-2026-144233(VulnCheck, 2026-12-03) · PR #17937
- Alt Security, "MCP Turns Two. What's an Agent's Tool Worth to an Attacker?" (2026-11-24)
- AWS Security Bulletin 2026-152-AWS (CVE-2026-115413, 2026-10-27) · GHSA-4prq-p2x5-w9fh
- ruflo v3.71.4 릴리즈 노트 · 4tify 2026-12-04 정리 기사
