# Authentik nginx forward-auth 경로 해석 차이 — 로그인 없이 보호된 앱 열림 (CVE-2026-160086 · GHSA-55mc-jpww-xm3p)

[한국어](README.md) | [English](README_en.md)

authentik은 오픈소스 SSO·IdP입니다. **Proxy Provider를 forward-auth 모드**로 두고 nginx의 `auth_request`로 연결하면, nginx가 요청마다 outpost(`/outpost.goauthentik.io/auth/nginx`)에 "이 요청 로그인했어?"를 묻고 **200이면 통과**시킵니다. 그런데 outpost는 넘겨받은 경로(`X-Original-URL`, nginx가 `$request_uri` 원문으로 채움)가 `/outpost.goauthentik.io`로 **시작하는지만** 보고 자체 엔드포인트라며 인증을 면제했고, nginx는 **정규화한 경로**로 어느 location에 보낼지 정합니다. 이 둘이 같은 경로를 다르게 읽어( CWE-436 해석 충돌), `/outpost.goauthentik.io/..%2fsecret/` 같은 요청이 nginx에는 `/secret/`으로 라우팅되고 outpost에는 접두어가 맞는 요청으로 보여 **세션 없이 200**을 받습니다. 계정 없이 보호된 앱을 읽고 고칠 수 있습니다.

> 한 줄 요약: **고정판은 2026-11-25에 나온 2026.5.9 · 2026.8.7이고 2026.11.x에는 이미 들어 있습니다. 임시 완화는 없습니다(권고: 업그레이드 전까지 nginx forward-auth 통합을 쓰지 말 것). CVE는 2026-12-26 VulnCheck가 부여(CVSS 4.0 9.3 · 3.1 9.1). 야생 악용·CISA KEV 등재는 아직 확인되지 않았습니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| GHSA | **GHSA-55mc-jpww-xm3p** (goauthentik/authentik, 2026-11-25 공개, emilburzo) — "Unauthenticated Access via Path Normalization Differential in Nginx Forward-Auth Mode" |
| CVE | **CVE-2026-160086** (CNA VulnCheck, 2026-12-26) · EUVD-2026-167330 · GitHub Advisory DB 미러 GHSA-9m75-x7w8-mxpp |
| 심각도 | **Critical** — CVSS 4.0 **9.3** `CVSS:4.0/AV:N/AC:L/AT:N/PR:N/UI:N/VC:H/VI:H/VA:N/SC:N/SI:N/SA:N` · CVSS 3.1 **9.1** `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N` · CWE-436 (권고에는 CWE-863도) |
| 영향 버전 | **< 2026.5.9** · **2026.8.0 ~ 2026.8.6** (권고 표기 `<= 2026.5.8`, `<= 2026.8.6`) |
| 고정 버전 | **2026.5.9** · **2026.8.7** (둘 다 2026-11-25 18:42/18:44 UTC) · **2026.11.x** (2026.11.0, 12-03) · 2026.5.10 (12-10) · 최신 2026.11.1 (12-17) |
| 영향 범위 | **nginx forward-auth 통합만**. Proxy Provider를 forward-auth 모드로 두고 nginx `auth_request` + `X-Original-URL = $request_uri`를 쓰는 구성. 문서의 nginx · Nginx Proxy Manager · ingress-nginx 설정이 해당(연구자 분석) |
| 영향 내용 | 보호된 리소스 **읽기·수정**, 익명 요청, **사용자 사칭 없음**. 신원 헤더(`X-authentik-username` 등)는 비어 있음 |
| 임시 완화 | **없음** — 권고는 업그레이드 전까지 nginx forward-auth 통합을 쓰지 말라고 권고 |
| 악용 상황 | CISA KEV 미등재(카탈로그 2026.12.23, 1,867건) · 야생 악용 보고 없음 · EPSS 점수 없음(2026-12-26) · 동작하는 공개 익스플로잇 미확인 |
| 같은 버전의 형제 CVE | **CVE-2026-160087** (OAuth2 연합 JWT 사용자명만으로 매칭, CVSS 4.0 9.4 · 3.1 8.7, CWE-287, GHSA-6v2c-352p-ghmw) — 같은 2026.5.9/2026.8.7에서 수정 |
| 점검 스크립트 | 읽기 전용 `check_authentik_forwardauth.sh` (`--self-test` **72/72**, `--root`, `--dir`, `--logs`, `--json`, `--quiet`, 종료 코드 0/1/2, 네트워크 없음) |
| DM 키워드 | `AUTHENTIK93` |

## 1. 무슨 일인가 — 원리

권고(GHSA-55mc-jpww-xm3p) Summary:

> In nginx forward-auth mode, the outpost exempts its own internal endpoints from authentication. The gateway and the outpost resolve the request path differently, so a crafted request can claim that exemption and be served as a protected resource instead.

기술 분석(johnjean.io, 2026-11-27 공개 · 제보자 `johnjean-io` 포함):

1. **문서 설정의 nginx**: 앱 location에 `auth_request /outpost.goauthentik.io/auth/nginx;`를 두고, `proxy_set_header X-Original-URL $scheme://$ak_http_host$request_uri;`로 **클라이언트가 보낸 원문(`$request_uri`)**을 헤더에 넣습니다. nginx는 **정규화된 URI**로 location을 고릅니다(`ngx_http_parse_complex_uri`는 `%2f`를 슬래시로 디코드하고 `..`를 풉니다).
2. **outpost의 면제 규칙**: auth_request 핸들러는 전달받은 경로가 `/outpost.goauthentik.io`로 **시작하면** outpost 자신의 엔드포인트(callback·start 등)라며 로그인 없이 **200**을 돌려줍니다. 2026.8은 Rust outpost(`url` crate, WHATWG), 2026.5는 Go outpost(`net/url`)입니다.
3. **같은 문자열, 다른 해석**:
   - 2026.8.x(Rust `url`): `%2f`를 구분자로 풀지 않아 `/outpost.goauthentik.io/..%2fsecret/`의 경로가 접두어를 유지 → 200. `//../`도 `merge_slashes` 기본값에서 nginx만 `/secret/`으로 라우팅하고 WHATWG 파서는 빈 세그먼트를 기준으로 `..`를 풀어 접두어 유지 → 200.
   - 2026.5.x(Go `url.Parse`): 퍼센트 디코드만 하고 dot segment를 풀지 않아 `/outpost.goauthentik.io/../secret/`이 접두어 유지 → 200.
   - nginx는 세 경우 모두 보호 location(`/secret/`)으로 라우팅하고 auth_request에서 200을 받아 **세션 없이 백엔드로 프록시**합니다.
4. **관찰 결과(연구자 실측, 2026.8.6 embedded outpost + 문서 설정)**: 보호된 정적 파일은 원래 경로면 302(로그인 리다이렉트), `/outpost.goauthentik.io/..%2f<path>`·`/outpost.goauthentik.io//../<path>`면 **200**. 같은 서버의 PHP(FastCGI) 페이지도 같은 결과. CDN 캐시를 피하려고 요청마다 고유 쿼리 문자열을 붙임. 보낸 메서드는 GET뿐, nginx 버전은 기록하지 않음.
5. **신원 헤더**: 우회 요청에서는 `X-authentik-username` 같은 신원 헤더가 **비어 있습니다**. 게이트만 믿는 앱은 그대로 열리고, `X-authentik-username`을 요구하는 앱은 익명 요청으로 처리합니다.

**비유**: 경비실(outpost)은 "경비실 주소로 시작하니 내 구역"이라며 통행증 없이 200 도장을 찍어 주는데, 정작 문(nginx)은 그 주소를 정리해서 안쪽 보호 구역으로 열어 준 셈입니다.

### 수정 내용 (2026.8.7 · 2026.5.9)

릴리스 노트에 `security: automated internal backport of patch 1987-nginx-forward-auth-path-normalisation.sec.patch`(PR #28125 · #28114)가 들어 있습니다. 연구자 분석에 따르면 수정은 세 가지입니다.

- `handle_nginx`(Rust)와 `forwardHandleNginx`(Go)가 **접두어 검사 대신 정확한 8개 엔드포인트 목록**(`/outpost.goauthentik.io/start`, `/callback`, `/sign_out`, `/ping`, `/auth/caddy`, `/auth/envoy`, `/auth/nginx`, `/auth/traefik`)과 비교합니다.
- Rust outpost는 받은 `X-Original-URL`을 퍼센트 디코드한 뒤 `.` 또는 `..` 세그먼트가 있으면 **401**을 돌려줍니다(`\`도 구분자로, `;` 파라미터 제거).
- `skip_path_regex`(`is_allowlisted` / `IsAllowlisted`)도 dot segment가 있는 경로를 패턴 대조 전에 거부합니다(proxy 모드·traefik/caddy/envoy 포함).

## 2. 영향

- **보호된 앱 읽기·수정**(권고 Impact). 익명 요청이며 **다른 사용자로 로그인되지는 않습니다**.
- **도달 범위는 백엔드에 따라 다름**: `proxy_pass http://app;`면 백엔드가 보낸 경로를 직접 처리하고, `proxy_pass http://app/;`처럼 URI 부분이 있으면 nginx가 정규화한 `/secret/`을 보냅니다. 연구자 분석으로는 백엔드가 `%2f`를 디코드하고 `..`를 풀면(예: 또 다른 nginx) 보호 경로에 닿고, URI 부분이 있는 `proxy_pass`면 **모든 백엔드**가 그렇습니다. 2026.5.x는 평범한 `../`만으로 대부분의 웹서버가 풉니다.
- **게이트만 믿는 앱**: 앱이 인증을 nginx/outpost의 200 응답에만 맡기면 우회 요청이 그대로 실행됩니다.

## 3. 발동 조건과 예외

- **Proxy Provider가 forward-auth 모드**이고 **nginx `auth_request`**로 outpost에 묻는 구성.
- **`X-Original-URL`이 `$request_uri` 원문**(문서 설정). 문서의 nginx, Nginx Proxy Manager, ingress-nginx 설정이 여기에 해당합니다.
- **embedded outpost·외부 outpost 모두**: 연구자는 2026.8.6의 **embedded outpost**에서 실제 200을 관찰했습니다.
- 계정·비밀번호·Provider 정보가 필요 없습니다(연구자 B항).
- **해당 없음**: 일반 Proxy Provider(proxy 모드), LDAP·RADIUS outpost, HAProxy 구성은 연구자가 시험하지 않음. 권고 기준 영향은 **nginx forward-auth 통합만**입니다.
- **임시 완화 없음**: 권고는 업그레이드 전까지 nginx forward-auth 통합을 쓰지 말라고 합니다.

## 4. 버전·패치 현황 (2026-12-26 19:43~19:55 KST 조회)

| 대상 | 상태 | 근거 |
| --- | --- | --- |
| authentik 2026.5 라인 | **2026.5.9** (2026-11-25 18:42:03 UTC) · 2026.5.10 (12-10) | 릴리스 노트 patch 1987 backport (PR #28114) |
| authentik 2026.8 라인 | **2026.8.7** (2026-11-25 18:44:08 UTC, 커밋 `37f6d5e`) | 릴리스 노트 patch 1987 backport (PR #28125) |
| authentik 2026.11 라인 | **2026.11.0** (12-03)에 포함(cherry-pick #28167) · 최신 **2026.11.1** (12-17) | docs releases/2026.11 `1987-nginx-forward-auth-path-normalisation` |
| CVE 부여 | **CVE-2026-160086** (VulnCheck, 2026-12-26) | CVE.org 기록 · NVD(Status Deferred, 12-26) · EUVD-2026-167330 · GHSA-9m75-x7w8-mxpp |
| GHSA 페이지 | 2026-12-26 시점에도 "No known CVE" 표기 (권고 11-25 시점 그대로) | goauthentik GHSA-55mc-jpww-xm3p |
| 같은 릴리스의 관련 패치 | `1819-forward-auth-allowlist.sec.patch` · `2044-jwt-federation-user-matching.sec.patch` | 2026.8.7 / 2026.5.9 릴리스 노트 |
| CISA KEV | 미등재 (카탈로그 2026.12.23, 1,867건) | CISA KEV · Rescana·Mallory 2026-12-26 |

## 5. 지금 할 일

```bash
# 1) authentik 버전 확인 (compose/.env/Dockerfile/Helm 중 실제 배포 방식)
grep -RE 'AUTHENTIK_TAG=|goauthentik/(server|proxy):' docker-compose.yml .env 2>/dev/null
docker image ls 'ghcr.io/goauthentik/*' 2>/dev/null
helm list -A 2>/dev/null | grep -i authentik

# 2) nginx에 forward-auth 통합이 있는지
grep -RE 'outpost\.goauthentik\.io/auth/nginx|auth_request|X-Original-URL' /etc/nginx 2>/dev/null

# 3) 접근 로그에서 우회 시도 흔적 (200 응답이면 실제로 지나갔을 수 있음)
grep -aEi '/outpost\.goauthentik\.io/(\.\.|%2e|\.\.%2f|//\.\.)' /var/log/nginx/access.log* 2>/dev/null | grep ' 200 ' | head

# 4) 설정 파일 점검 스크립트 (읽기 전용)
bash check_authentik_forwardauth.sh --root / --dir /srv/authentik --logs /var/log/nginx
```

- **먼저 업그레이드**: 2026.5.9 미만이면 2026.5.10, 2026.8.0~2026.8.6이면 2026.8.7, 또는 2026.11.1(최신). **서버·worker와 함께 outpost(proxy) 이미지도 같은 태그로** 올려야 합니다.
- **당장 올릴 수 없다면**: 권고대로 **nginx forward-auth 통합을 중지**합니다. `skip_path_regex` 관련 수정도 같은 패치에 있으니 별도 우회 규칙에 의존하지 마세요.
- **로그 확인**: `/outpost.goauthentik.io/..%2f`, `/outpost.goauthentik.io//../`, `/outpost.goauthentik.io/../` 요청이 200으로 찍혀 있으면 우회가 실행됐을 수 있으므로 무엇이 접근했는지 확인합니다.
- **형제 CVE-2026-160087**: OAuth2 연합 JWT를 사용자명만으로 매칭하던 문제(CVSS 4.0 9.4). 같은 2026.5.9/2026.8.7에서 수정됐고 12-26 공개됐습니다. OIDC 소스·JWT 연합을 쓰면 함께 점검하세요.

## 6. 점검 스크립트 — `check_authentik_forwardauth.sh`

읽기 전용·네트워크 없음·`docker`/`nginx` 실행 없음. `--root` 아래 설정 파일만 읽습니다.

```bash
bash check_authentik_forwardauth.sh --root /                       # 사람용 요약
bash check_authentik_forwardauth.sh --root / --dir /srv/authentik --json
bash check_authentik_forwardauth.sh --root / --logs /var/log/nginx --quiet
bash check_authentik_forwardauth.sh --self-test                    # 72/72
```

| 코드 | 의미 |
| --- | --- |
| `AK-VULN` (HIGH) | 취약 버전 발견 (< 2026.5.9 또는 2026.8.0~2026.8.6) — compose·`.env` `AUTHENTIK_TAG`·Dockerfile `FROM`·Chart.yaml·values.yaml·`__version__` |
| `AK-FIXED` (INFO) | 고정 버전 (2026.5.9+ / 2026.8.7+ / 2026.11.x) |
| `AK-VERSION-FLOATING` (WARN) | `latest`·`2026.8`·`AUTHENTIK_TAG=2026.8`처럼 패치 번호를 모르는 태그 |
| `NGINX-FORWARD-AUTH` (INFO) | `auth_request /outpost.goauthentik.io/auth/nginx` 설정 발견 |
| `NGINX-ORIGINAL-URL-URI` (INFO) | `X-Original-URL`에 `$request_uri` (우회 조건) |
| `NGINX-ORIGINAL-URL-NORM` (INFO) | `$uri`/`$document_uri` 사용 — 이 패턴은 우회 조건에 해당하지 않음 |
| `NGINX-ORIGINAL-URL-MISSING` (INFO) | forward-auth 파일에 `X-Original-URL` 헤더 라인 없음 |
| `NGINX-PROXY-PASS-URI` (INFO) | `proxy_pass`에 URI 부분 — 우회 시 모든 백엔드가 정규화 경로를 받음 |
| `AK-SKIP-PATH-REGEX` (INFO) | `skip_path_regex` 사용(고정판은 dot segment 거부 추가) |
| `FORWARDAUTH-EXPOSED` (HIGH) | 취약 버전 + nginx forward-auth 설정이 함께 발견 |
| `FORWARDAUTH-VERSION-UNKNOWN` (WARN) | forward-auth 설정은 있는데 버전 미확인 |
| `LOG-ATTACK-SIGNATURE` (HIGH) | `--logs`에서 `/outpost.goauthentik.io/` 뒤 `..`·`%2e`·`..%2f`·`//..`·`..%5c` 요청 |
| `LOGS-NO-SIGNATURE` (INFO) | 로그에서 패턴 없음 |

종료 코드: `0` HIGH/WARN 없음 · `1` HIGH/WARN 발견 · `2` 잘못된 옵션/루트 없음.

## 7. 확인된 것 · 미확인

**확인 (2026-12-26 19:43~19:55 KST 직접 조회)**
- GHSA-55mc-jpww-xm3p (2026-11-25, emilburzo): Critical 9.1, `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N`, CWE-436·CWE-863, 영향 `<= 2026.8.6`·`<= 2026.5.8`, 패치 2026.8.7·2026.5.9, "Only the nginx forward-auth integration is affected", "Resources behind the integration can be read and modified. Access is anonymous; no user is impersonated", Workarounds None.
- CVE-2026-160086 (CNA VulnCheck, 2026-12-26): CVSS 4.0 9.3, 3.1 9.1, CWE-436, 영향 `< 2026.5.9`·`2026.8.0 ~ < 2026.8.7`, 제보자 17명. NVD Status Deferred · EUVD-2026-167330 (9.3) · GitHub Advisory DB GHSA-9m75-x7w8-mxpp (Critical 9.3, Unreviewed).
- 릴리스 2026.8.7(18:44 UTC, `37f6d5e`)·2026.5.9(18:42 UTC)에 `1987-nginx-forward-auth-path-normalisation.sec.patch`(#28125·#28114) 포함. 2026.11.0(12-03)에 cherry-pick #28167 포함. 최신 2026.11.1(12-17)·2026.5.10(12-10).
- johnjean.io 기술 분석(작성 11-23, 공개 11-25, 페이지 공개 11-27): 2026.8.6 embedded outpost + nginx `auth_request` + `$request_uri`에서 무세션 GET 200 관찰(정적 파일·PHP FastCGI), 3개 경로 예시, 수정 diff 요지.
- CISA KEV 카탈로그 2026.12.23(1,867건) 미등재 · 야생 악용 보고 없음 · EPSS API 12-26 응답 `total: 0`(점수 없음) · Rapid7 DB 알려진 익스플로잇 0건(제3자 정리, 12-26).
- GitHub 저장소 검색(12-26 19:44 KST): `superslop/CVE-2026-160086`(2026-12-26 10:38:53 UTC 생성)은 README·`meme.jpg`·`patch.diff`만 있고 **`patch.diff`는 고정 커밋 `a751bc2`의 수정 diff**입니다. 익스플로잇 코드가 아닙니다. 형제 `CVE-2026-160087`을 표방하는 저장소 2개(googlesky·superslop)는 열거나 실행하지 않았습니다.

**미확인**
- CISA KEV 등재 · 실제 야생 악용 사례 · 국내 노출 규모·국내 피해 사례.
- CVE-2026-160086 공개 익스플로잇 코드(연구자 재현 curl은 있으나 독립 PoC·무기화 코드는 미확인).
- johnjean.io가 시험하지 않은 구성: 프록시된 백엔드, 2026.5.8 전체 체인, ingress-nginx·Nginx Proxy Manager·HAProxy, 2026.5.8보다 오래된 버전, 고정판 실행 검증.
- 고정판 업그레이드 후의 잔여 위험(별도 `skip_path_regex` 우회 등).

## 8. 출처

- GitHub Advisory — https://github.com/goauthentik/authentik/security/advisories/GHSA-55mc-jpww-xm3p
- authentik 보안 문서 — https://docs.goauthentik.io/security/advisories/GHSA-55mc-jpww-xm3p/
- CVE 기록 — https://www.cve.org/CVERecord?id=CVE-2026-160086 · https://nvd.nist.gov/vuln/detail/CVE-2026-160086
- EUVD — EUVD-2026-167330
- VulnCheck 권고 — https://www.vulncheck.com/advisories/authentik-before-2026.5.9-and-2026.8.7-authentication-bypass-via-nginx-forward-auth-path-normalization
- GitHub Advisory DB — https://github.com/advisories/GHSA-9m75-x7w8-mxpp
- 릴리스 2026.8.7 — https://github.com/goauthentik/authentik/releases/tag/version/2026.8.7
- 릴리스 2026.5.9 — https://github.com/goauthentik/authentik/releases/tag/version/2026.5.9
- 릴리스 노트 2026.8 / 2026.11 — https://docs.goauthentik.io/releases/2026.8 · https://docs.goauthentik.io/releases/2026.11
- 기술 분석 — https://johnjean.io/advisories/authentik-nginx-forward-auth-bypass/
- 형제 CVE-2026-160087 — https://www.cve.org/CVERecord?id=CVE-2026-160087 · GHSA-6v2c-352p-ghmw
- CISA KEV — https://www.cisa.gov/known-exploited-vulnerabilities-catalog

## 9. 참고

- 이 편 자산: `slides/` (9장, 1·3번 MP4), `caption.txt`, `threads.txt`, `check_authentik_forwardauth.sh`, `bgm.txt`.
- 인스타그램·Threads 라이브 URL은 `threads.txt` 끝에 기록합니다.
- 뉴스픽 파트너스: `partners.newspic.kr` 검색이 `login?ref=NO_LOGIN`으로 리다이렉트되어 제휴 링크는 넣지 않았습니다.
- 이 문서는 공개 권고·CVE 기록·릴리스 노트·연구자 분석을 정리한 것이며, 어떤 요청도 실제 대상에 보내지 않았습니다.
