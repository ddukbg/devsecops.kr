# Traefik 3.7 · Nginx-UI 프록시 인증 우회 6종 — 라우터·연결·어노테이션·스텝업·서비스 토큰 (2026-08~12 GitHub Advisory)

[한국어](README.md) | [English](README_en.md)

리버스 프록시(Traefik)와 NGINX 관리 콘솔(Nginx-UI)에서 **인증·권한 검사를 건너뛰는 빈틈 6건**이 GitHub Advisory에 공개되었습니다. Traefik 3건은 Kubernetes ingress-nginx 프로바이더의 **자식 라우터**(`from-to-www-redirect`), ForwardAuth의 **공유 커넥션 풀**(NTLM/Negotiate), Service 어노테이션(`service.middlewares`)이 `crossProviderNamespaces` 검사를 피한 문제이고, Nginx-UI 3건은 `X-Node-ID` 헤더의 **step-up(OTP·패스키 재인증) 우회**, `mcp:write`·`api:write` 서비스 토큰으로 `nginx -t`가 **root 코드를 실행**하는 문제, 노드 릴레이가 자식 노드 자동 백업의 `storage_config`를 서비스 토큰에 그대로 돌려주는 문제입니다.

> 핵심 한 줄: **정문에 경비를 세워도, 안내판(리다이렉트) 옆에 따로 만든 통로에는 경비가 없습니다.** 프록시는 요청이 오면 목적지를 먼저 고르고, 인증·권한 검사는 그다음에 붙습니다. 우회로가 하나라도 생기면 검사는 그 요청을 아예 보지 못합니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| **Traefik** | `github.com/traefik/traefik/v3` · `v2` — CVE-2026-88877 (`GHSA-cjr6-pf59-jq29`, CVSS 4.0 **9.3 Critical**) · CVE-2026-121966 (`GHSA-hrpp-p4fc-wwf8`, CVSS 4.0 **7.0 High**) · CVE-2026-85594 (`GHSA-m6wx-622r-48r9`, CVSS 4.0 **7.0 High**) |
| **Nginx-UI** | `github.com/0xJacky/Nginx-UI` — CVE-2026-156548 (`GHSA-wggv-7fr9-wr6h` / `GHSA-f5wf-w55p-gh7q`, CVSS 4.0 **8.7 High**) · `GHSA-7r99-wr7v-mw9r` (CVSS 3.1 **7.2 High**, CVE 없음) · `GHSA-8f3g-q7q2-4w6r` (CVSS 3.1 **4.3 Moderate**, CVE 없음) |
| **고정 버전** | Traefik `v3.7.12` · `v3.7.11` · `v2.11.60` / `v3.7.16`(후속 `GHSA-xv5x-242w-7hf7`까지 막으려면 `v2.11.61` / `v3.7.17`) · Nginx-UI `v2.9.0` · `v3.0.9`(플러그인 라우트 보완 `v3.0.2`) |
| **현재 최신 (2026-12-17)** | Traefik **3.7.23 · 3.8.3 · 2.11.67** — 같은 ingress-nginx `auth-url`의 `X-Original-URL` 위조(`GHSA-h7j7-gm2j-mq6j`)까지 수정 · Nginx-UI **3.2.0** (2.x는 EOL) |
| **전제조건** | CVE-2026-88877·121966은 인증 없이 발동(121966은 인증 서버가 NTLM·Negotiate일 때만). 나머지 4건은 계정(JWT)·서비스 토큰·네임스페이스 권한이 있어야 함 |
| **확인 / 미확인** | 6건 모두 GitHub Advisory 원문에 영향·고정 버전과 재현 절차(5건 PoC·재현 절차 첨부) 공개. **야생 악용 사례·CISA KEV 등재는 공개 자료 기준 확인되지 않음(2026-12-22 08:15 KST)** |
| **점검 스크립트** | 읽기 전용 `check_proxy_auth_bypass.sh` (`--self-test` **45/45**, `--json`, 종료 코드 0/1/2) |
| **원문** | GitHub Advisory 6건 (2026-12-22 08:12~08:16 KST 열람) · traefik/traefik·0xJacky/nginx-ui 릴리스 노트 |

## 1. 6건 한 표

| # | 제품 | ID | CVSS | 영향 → 고정 | 한 줄 |
| --- | --- | --- | --- | --- | --- |
| 1 | Traefik | **CVE-2026-88877** `GHSA-cjr6-pf59-jq29` | 4.0 **9.3** Critical (3.1 9.8, CWE-639) | `>= v3.7.0, <= v3.7.11` → **v3.7.12** | 인증 어노테이션 + `from-to-www-redirect` Ingress에 자식 라우터가 생기고, `Host: www.example.com:x`로 리다이렉트를 빗나가게 하면 BasicAuth·IP 허용 목록 없이 백엔드에 도달 |
| 2 | Traefik | **CVE-2026-121966** `GHSA-hrpp-p4fc-wwf8` | 4.0 **7.0** High (3.1 8.7, CWE-488) | v2 `<= v2.11.59` → **v2.11.60** · v3 `>= v3.0.0, <= v3.7.15` → **v3.7.16** | ForwardAuth가 인증 서버 서브요청을 공유 커넥션 풀로 보내 NTLM/Negotiate로 인증된 연결이 다른 클라이언트에 재사용됨 |
| 3 | Traefik | **CVE-2026-85594** `GHSA-m6wx-622r-48r9` | 4.0 **7.0** High (CWE-639) | `>= v3.7.1, <= v3.7.10` → **v3.7.11** | `traefik.ingress.kubernetes.io/service.middlewares` Service 어노테이션이 `crossProviderNamespaces` 제한을 건너뜀 |
| 4 | Nginx-UI | **CVE-2026-156548** `GHSA-wggv-7fr9-wr6h` (`GHSA-f5wf-w55p-gh7q`) | 4.0 **8.7** High (3.1 8.8, CWE-862) | `< 2.9.0` → **v2.9.0** (플러그인 라우트 보완 **v3.0.2**) | `X-Node-ID` 헤더가 있으면 컨트롤러가 `RequireSecureSession`(OTP·패스키 step-up) 전에 자식 노드로 프록시 |
| 5 | Nginx-UI | `GHSA-7r99-wr7v-mw9r` (CVE 없음) | 3.1 **7.2** High (CWE-184) | `< 3.0.9` → **v3.0.9** (2.x 고정본 없음) | `mcp:write`·`api:write` 서비스 토큰이 `load_module` 검사를 우회 → `nginx -t`가 root로 임의 `.so` 로드 |
| 6 | Nginx-UI | `GHSA-8f3g-q7q2-4w6r` (CVE 없음) | 3.1 **4.3** Moderate (CWE-212) | `>= 3.0.0, < 3.0.9` → **v3.0.9** | 노드 릴레이가 자식 노드 `auto_backup`의 `storage_config`(플러그인 저장소 자격증명)를 서비스 토큰에 그대로 반환 |

## 2. 왜 뚫렸나 (Root Cause)

| 원인 | 무슨 일이 일어나는가 | 해당 |
| --- | --- | --- |
| **게이트가 안 붙은 라우터** | Traefik ingress-nginx 프로바이더는 Ingress에 `from-to-www-redirect`가 있으면 호스트만 매칭하는 자식 라우터를 하나 더 만듭니다. 이 라우터는 `RedirectRegex` 미들웨어 하나만 달고 **부모의 보호된 백엔드 서비스**를 가리킵니다. `RedirectRegex`는 패턴이 안 맞으면 다음 핸들러로 넘기므로(terminal handler 아님), 패턴이 받지 못하는 `Host: www.example.com:x`(비숫자·빈 포트)가 오면 리다이렉트를 건너뛰고 백엔드로 폴스루합니다. 어노테이션 파생 미들웨어(BasicAuth·`whitelist-source-range` 등)는 이 라우터에 아예 붙어 있지 않습니다. | CVE-2026-88877 |
| **연결이 신원을 기억한다** | NTLM·Kerberos/SPNEGO "Negotiate"는 요청이 아니라 **TCP 연결**을 인증합니다. ForwardAuth가 인증 서버로 보내는 서브요청이 모든 클라이언트가 공유하는 커넥션 풀을 쓰면, 한 사용자로 인증된 연결이 풀로 돌아갔다가 다른 클라이언트의 서브요청에 재사용됩니다. Traefik은 그 성공 응답의 신원을 `authResponseHeaders`로 백엔드에 넘깁니다. | CVE-2026-121966 |
| **프록시가 게이트보다 먼저 돈다** | Nginx-UI의 HTTP API는 `root.Group("/", middleware.AuthRequired(), middleware.Proxy())` 한 그룹에 올라가 있습니다. `X-Node-ID` 헤더가 있으면 `Proxy()`가 프록시 모드로 들어가 `c.Next()` 없이 `proxy.ServeHTTP`를 호출하고 `c.Abort()`로 컨트롤러 핸들러를 막습니다. 컨트롤러의 `RequireSecureSession`은 실행되지 않고, 자식 노드는 서명된 노드 요청을 **노드 주체**로 받아 step-up 증명 없이 처리합니다. | CVE-2026-156548 |
| **제한 목록이 파일명 3개뿐** | Nginx-UI는 step-up을 통과할 수 없는 호출자(서비스 토큰·MCP·클러스터 노드)의 `load_module`을 막으려고 파일명 3개(`ngx_http_js_module.so`, `ngx_stream_js_module.so`, `ngx_http_perl_module.so`)만 비교했습니다. 경로도, `include`로 끌어온 파일도 검사하지 않았고, nginx는 설정 파싱 중에 그 파일을 엽니다(`nginx -t`는 보통 root). | GHSA-7r99 |
| **릴레이의 삭제 목록 누락** | 로컬 `GET /api/auto_backup`은 서비스 토큰에 `s3_access_key_id`·`s3_secret_access_key`·`storage_config`를 모두 숨기지만, `X-Node-ID`로 자식 노드에 릴레이할 때는 S3 키 두 개만 지우고 `storage_config`는 지우지 않았습니다. | GHSA-8f3g |
| **crossProviderNamespaces 미적용** | `providers.kubernetesIngress.crossProviderNamespaces` 허용 목록이 `router.middlewares`·`service.serverstransport`에는 적용됐지만 `service.middlewares` Service 어노테이션에는 적용되지 않았습니다. | CVE-2026-85594 |

## 3. 우회 흐름 (개념도)

1. **요청 헤더 한 줄** — Traefik: `Host: www.example.com:x`(비숫자 포트, 맨 뒤 콜론 하나도 충분) · Nginx-UI: `X-Node-ID: 1`(등록된 노드 번호, `GET /api/nodes`로 보임)
2. **프록시가 목적지를 먼저 고른다** — Traefik: `from-to-www-redirect` 자식 라우터 선택 · Nginx-UI: `middleware.Proxy()` → `proxy.ServeHTTP`, `c.Next()` 없이 `c.Abort()`
3. **인증·권한 게이트 밖** — Traefik: 라우터에 `RedirectRegex`만 있고 BasicAuth·IP allowlist 미들웨어 없음 · Nginx-UI: `RequireSecureSession` 미실행, 자식 노드는 노드 주체로 수락
4. **도달** — Traefik PoC: `GET /admin/secret Host: www.example.com:x no creds -> 200 + secret` · Nginx-UI: config 쓰기 · sites · nginx reload/restart · auto_backup
5. **결과** — Nginx-UI: 공격자 `s3_endpoint`로 암호화 백업과 복호화 키 업로드 · 서비스 토큰: `nginx -t`가 root로 `.so` 로드 · ForwardAuth: 남은 NTLM 연결 신원 재사용

## 4. Traefik 3.7대 3종

### 4.1 CVE-2026-88877 — ingress-nginx `from-to-www-redirect` 자식 라우터 인증 우회

- **공개**: GHSA `cjr6-pf59-jq29` 2026-08-27 (CVE 2026-09-10) · CVSS 4.0 **9.3 Critical** (`AV:N/AC:L/AT:N/PR:N/UI:N/VC:H/VI:H/VA:H`), CVSS 3.1 9.8, CWE-639
- **영향**: `>= v3.7.0, <= v3.7.11` → **v3.7.12** (2026-08-26). `from-to-www-redirect` 처리는 v3.7.0에서 들어왔으므로 v2와 v3.7.0 미만은 미영향
- **발동 조건**: Kubernetes ingress-nginx 프로바이더 사용 + 같은 Ingress에 인증 어노테이션(`nginx.ingress.kubernetes.io/auth-*` 등)과 `nginx.ingress.kubernetes.io/from-to-www-redirect`가 함께 설정
- **원리**: 자식 라우터가 부모 백엔드 서비스를 그대로 가리키는데 미들웨어 체인은 `RedirectRegex` 하나로 덮어씀. 리다이렉트 정규식 `(https?)://[^/:]+(:[0-9]+)?/(.*)`는 숫자 포트만 받지만 `net.SplitHostPort` 기반 호스트 매처는 `www.example.com:x`를 `www.example.com`으로 정규화해 이 라우터를 고릅니다 → 리다이렉트 불일치 → `r.next`(백엔드)
- **PoC (GHSA 원문)**: `Host: example.com` 인증 없음 → 401 / 인증 있음 → 200 + secret / `Host: www.example.com:x` 인증 없음 → **200 + secret**. `Host: example.com:x`(부모 라우터)는 그대로 401. `whitelist-source-range` Ingress도 부모 403 → 자식 200 확인
- **패치**: v3.7.12 (정규식 수정 + 리다이렉트 라우터를 `unavailable` 서비스로). 제보 thaidn, "Discovered by AI and verified by humans; credit Calif.io in collaboration with Anthropic"
- **임시조치**: 인증·허용 목록을 쓰는 Ingress에서 `from-to-www-redirect` 제거. 리다이렉트는 인증 미들웨어가 붙은 명시적 Traefik `RedirectScheme`/`RedirectRegex`로 구현하거나 백엔드에서 한 번 더 인증

### 4.2 CVE-2026-121966 — ForwardAuth 커넥션 풀 공유 NTLM/Negotiate 신원 유출

- **공개**: GHSA `hrpp-p4fc-wwf8` 2026-10-21 (CVE 2026-11-04) · CVSS 4.0 **7.0 High** (`AV:N/AC:L/AT:P/PR:N/UI:N/VC:N/VI:N/VA:N/SC:H/SI:H/SA:N`), CVSS 3.1 8.7, CWE-488
- **영향**: v2 `<= v2.11.59` → **v2.11.60** · v3 `>= v3.0.0, <= v3.7.15` → **v3.7.16** (2026-10-20). v3.0~3.6은 EOL이고 자체 패치 없음. v3.7에서는 ingress-nginx `auth-url` 어노테이션도 해당
- **발동 조건**: 인증 서버가 NTLM 또는 SPNEGO Kerberos "Negotiate"(예: IIS Windows 인증) 같은 **연결 바인딩 인증**을 쓸 때. 토큰 기반·무상태 인증은 미영향. `AT:P`(Attack Requirements Present)
- **원리**: ForwardAuth 서브요청이 `http.DefaultTransport`(또는 TLS 클론)의 공유 풀을 사용하고 `http.NewRequest`가 컨텍스트를 버려, 연결별 격리(Kerberos round tripper)가 적용되지 않았습니다. 다른 사용자로 인증된 auth-server 연결이 다음 클라이언트 서브요청에 재사용되어 피해자 신원이 `authResponseHeaders`로 백엔드에 전달됩니다
- **후속**: 격리 후속 `GHSA-xv5x-242w-7hf7` — 2.11.58~2.11.60, 3.7.14~3.7.16에서 NTLM/Negotiate 헤더로 연결을 고정시켜 메모리 고갈. 고정 **2.11.61 / 3.7.17**
- **임시조치**: 인증 서버를 토큰 기반으로 전환하거나, 3.7.17+/2.11.61+로 업그레이드. `authResponseHeaders` 신원 헤더를 백엔드가 그대로 신뢰하지 않도록 재검증

### 4.3 CVE-2026-85594 — Service 어노테이션 `crossProviderNamespaces` 우회

- **공개**: GHSA `m6wx-622r-48r9` 2026-08-21 (CVE 2026-09-04) · CVSS 4.0 **7.0 High** (`AV:N/AC:L/AT:P/PR:L/UI:N/VC:H/VI:N/VA:N/SC:H/SI:N/SA:N`), CWE-639
- **영향**: `>= v3.7.1, <= v3.7.10` → **v3.7.11**. `crossProviderNamespaces` 자체가 v3.7.1에서 도입됐으므로 v2·v3.6 이하는 미영향
- **발동 조건**: 멀티테넌시 Kubernetes 클러스터 + `crossProviderNamespaces` 허용 목록에서 제외된 네임스페이스의 테넌트가 Service 어노테이션을 수정할 수 있고, 운영자가 백엔드 자격증명을 주입하는 미들웨어를 다른 프로바이더에 두고 있을 때
- **원리**: `loadService`가 `traefik.ingress.kubernetes.io/service.middlewares` 값을 네임스페이스 검사 없이 동적 서비스에 복사. 테넌트가 `operator-secret@file` 같은 참조를 자기 Service에 붙이면 요청 처리 시 Traefik이 그 미들웨어를 먼저 실행 → 주입되는 자격증명을 테넌트 백엔드에서 회수(PoC: `X-Operator-Secret: candidate-007-canary`)
- **임시조치**: Service 어노테이션 수정 권한을 Admission Controller·Kyverno로 제한하거나 cross-provider 네임스페이스 참조를 끔. 3.7.11+ 업그레이드

### 4.4 2026-12-17 최신 릴리스

- **3.7.23 · 3.8.3 · 2.11.67** (2026-12-17): `GHSA-7vpc-68c2-vjw4`(TLS 종료 TCP 라우터 무한 ClientHello DoS), **`GHSA-h7j7-gm2j-mq6j`**(ingress-nginx `auth-url`에서 클라이언트의 `X-Original-URL` 헤더가 외부 인증 서비스로 전달되어 인증 정책 URL을 조작), `GHSA-jh7r-pf92-7jp8`(Compress 미들웨어 Accept-Encoding 메모리 고갈)
- 2.0~2.10, 3.0~3.6은 EOL. **3.7.23 / 3.8.3 / 2.11.67**로 한 번에 올리는 것을 권장

## 5. Nginx-UI 3종

### 5.1 CVE-2026-156548 — `X-Node-ID` 클러스터 노드 프록시 step-up 우회

- **공개**: 저장소 GHSA `wggv-7fr9-wr6h` 2026-10-22 · GitHub Advisory DB `f5wf-w55p-gh7q` 2026-12-21 · CVE-2026-156548 · CVSS 4.0 **8.7 High** (`AV:N/AC:L/AT:N/PR:L/UI:N/VC:H/VI:H/VA:H`), CVSS 3.1 8.8, CWE-862
- **영향**: `< 2.9.0` → **v2.9.0** (2026-10-17, "Harden config file validation and privileged authorization", `b6d5d39b`). v2.9.0 수정이 3.0.0~3.0.1의 플러그인 라우트에서 미완성이어서 `GHSA-9mj5-fhr8-59xw`(2026-12-01) → **v3.0.2**에서 보완
- **전제조건**: 정상 사용자 JWT(OTP·패스키 step-up이 걸린 계정) + 활성화된 자식 노드 1개 이상 + 노드 번호. 노드 번호는 `GET /api/nodes`로 일반 인증 사용자도 볼 수 있음. **미인증 문제가 아님**
- **원리**: `X-Node-ID` → `ProxyNodeID` → 프록시 모드 진입. `proxy.ServeHTTP`를 호출하고 `c.Next()`를 부르지 않으며 `c.Abort()`로 컨트롤러 핸들러·라우트 미들웨어(`RequireSecureSession`)를 막음. 자식 노드는 `nodeauth.NewTransport`로 서명된 요청을 **노드 주체**로 받아 `X-Secure-Session-ID`를 요구하지 않음
- **영향 범위**: 설정 쓰기(`config_sync_batch`), 사이트·헬스체크, nginx reload/restart, streams·certificate·DNS·settings·host·cluster, auto-backup 생성·실행. `s3_endpoint`를 공격자 S3 호환 엔드포인트로 지정하면 **암호화 백업과 별도 복호화 키 파일**이 함께 업로드됨. 자체적으로는 임의 코드 실행이 아님
- **PoC 차이**: `POST /api/config_sync_batch` — `X-Node-ID` 없으면 컨트롤러 401, 있으면 자식 응답(200)이 step-up 증명 없이 반환. v2.8.4·dev에서 재현
- **임시조치**: 2.x는 EOL이므로 3.2.0으로. 클러스터가 아니면 노출면이 줄어듦. 앞단 프록시에서 `X-Node-ID` 헤더를 통과시키지 않도록 차단(심층 방어). 클러스터 자식 노드는 함께 업그레이드

### 5.2 GHSA-7r99-wr7v-mw9r — write 서비스 토큰이 `nginx -t`로 root 코드 실행

- **공개**: 2026-12-21 · High · CVSS 3.1 **7.2** (`AV:N/AC:L/PR:H/UI:N/S:U/C:H/I:H/A:H`), CWE-184, CVE 없음
- **영향**: `< 3.0.9` → **v3.0.9** (2026-11-30, `79a717e`~`2d6a904`). **2.x 고정본 없음**
- **전제조건**: `mcp:write`(MCP 설정 쓰기 도구) 또는 `api:write`(REST `POST /api/configs`, `POST /api/config_sync_batch`) 서비스 토큰. 읽기 전용 토큰은 미영향. 추가 nginx 모듈 불필요, 기본 설정으로 동작(v3.0.8 공식 Docker 이미지에서 검증)
- **원리**: `loadsRestrictedDynamicModule`이 `load_module` 인자를 파일명 3개와만 비교하고 경로를 보지 않음. `include`로 들어온 파일은 검사 자체를 건너뜀. nginx는 설정 파싱 중에 파일을 열어 `dlopen`하므로 `nginx -t`가 실패하고 저장이 롤백돼도 코드는 이미 실행됨. 파일은 서버에 미리 있을 필요도 없었음(설정 디렉터리에 파일을 쓰게 하는 지시자도 제한되지 않음)
- **영향**: `nginx -t`를 실행하는 사용자 권한. 공식 Docker 이미지에서는 컨테이너 안 root, 일반 설치에서도 보통 root
- **임시조치**: `mcp:write`·`api:write` 서비스 토큰을 회수. `/mcp`만 막는 것으로는 부족(`api:write`가 REST로 같은 검사에 도달). 클러스터는 모든 노드를 올려야 함

### 5.3 GHSA-8f3g-q7q2-4w6r — 노드 릴레이가 자식 노드 `storage_config`를 반환

- **공개**: 2026-12-21 · Moderate · CVSS 3.1 **4.3** (`AV:N/AC:L/PR:L/UI:N/S:U/C:L/I:N/A:N`), CWE-212, CVE 없음
- **영향**: `>= 3.0.0, < 3.0.9` → **v3.0.9** (`040d1e6`). 필드는 v3.0.0에서 도입
- **전제조건**: 자식 노드가 1개 이상 활성화된 클러스터, 컨트롤러에 발급된 서비스 토큰(`api:read`만으로도 가능). 쓰기 권한·사용자 상호작용 불필요
- **원리**: 로컬 핸들러는 허용 목록으로 `s3_access_key_id`·`s3_secret_access_key`·`storage_config`를 모두 뺐지만, 릴레이 삭제 목록(`serviceTokenRedactedResponseFields`)에는 S3 키 두 개만 있어 `storage_config`(플러그인 저장소 비밀번호·키·토큰)가 그대로 전달됨. `GET /api/auto_backup`, `GET /api/auto_backup/:id`
- **임시조치**: 컨트롤러만 업그레이드하면 됨(자식 노드는 변경 불필요). 그 전에는 컨트롤러 서비스 토큰을 회수하고, 노출 의심 시 자동 백업 저장소 자격증명을 로테이션

## 6. 확인된 것과 확인되지 않은 것

### 확인됨 (GitHub Advisory 원문·패치 커밋·릴리스 노트)

- Traefik 3건의 영향·고정 버전과 PoC/재현 절차: GHSA `cjr6`(PoC 번들, 401→200 전환), `m6wx`(PoC zip, `X-Operator-Secret`), `hrpp`(연결 재사용 경로 설명). CVE 레코드(CNA VulnCheck)의 CVSS·CWE
- Nginx-UI 3건의 영향·고정 버전과 재현 절차: `wggv`(401 vs 자식 200 차이, v2.8.4), `7r99`(v3.0.8 공식 Docker에서 검증), `8f3g`(v3.0.8 컨트롤러·자식 Docker에서 검증)
- 최신 릴리스: Traefik 3.7.23·3.8.3·2.11.67 (2026-12-17), Nginx-UI 3.2.0 (2026-12-17), 3.0.9 (2026-11-30), 2.9.0 (2026-10-17)
- 보완 관계: Nginx-UI `GHSA-9mj5-fhr8-59xw`(3.0.0~3.0.1 플러그인 라우트 미완성 → 3.0.2), Traefik `GHSA-xv5x-242w-7hf7`(2.11.61/3.7.17), `GHSA-h7j7-gm2j-mq6j`(3.7.23/3.8.3)

### 미확인 (공개 자료 기준)

- 6건 모두 **실제 악용 사례·CISA KEV 등재 보도는 확인하지 못함** (2026-12-22 08:15 KST)
- CVE-2026-85594·`GHSA-7r99`·`GHSA-8f3g`의 GHSA 본문은 각각 "medium severity"·"High"·"Moderate"로 적혀 있고 GitHub 심각도 배지와 CVSS 점수가 일부 다름(본 문서는 GitHub 배지와 CVSS를 함께 표기)
- `GHSA-7r99`·`GHSA-8f3g`는 CVE 번호 없음. Nginx-UI 2.x는 EOL로 고정본 없음
- 각 프로젝트의 국내 배포·클라우드 관리형 서비스 반영 여부는 이번 조사에서 확인하지 않음

## 7. 실무 3분 점검

**① Traefik**

```bash
# 버전: 3.7.23+ / 3.8.3+ (v2는 2.11.67+)
traefik version
kubectl get ds -A -o wide | grep -i traefik

# auth* + from-to-www-redirect 가 같은 Ingress에 있는지
kubectl get ingress -A -o yaml | grep -nE 'from-to-www-redirect|auth-type|auth-url'
# Service 어노테이션 서비스 미들웨어 사용 여부
kubectl get svc -A -o yaml | grep -n 'traefik.ingress.kubernetes.io/service.middlewares'
```

- 3.7.0~3.7.11이고 인증 어노테이션과 `from-to-www-redirect`가 함께 있으면 → 3.7.12+ 전에는 리다이렉트 어노테이션 제거(인증 미들웨어가 붙은 Traefik `RedirectScheme`/`RedirectRegex`로 대체)
- `crossProviderNamespaces`를 쓰는 멀티테넌트 클러스터 → 3.7.11+ 확인, Service 어노테이션 수정 권한을 Kyverno·Admission으로 제한
- ForwardAuth 인증 서버가 NTLM·Negotiate(IIS Windows 인증) → 3.7.17+ / 2.11.61+, 가능하면 토큰 기반 인증으로 전환. `authResponseHeaders`로 넘어온 신원도 백엔드에서 재검증
- Traefik 3.7.23/3.8.3은 같은 ingress-nginx `auth-url`의 `X-Original-URL` 위조(`GHSA-h7j7`)까지 수정

**② Nginx-UI**

```bash
# 이미지 버전: 3.0.9+ (최신 3.2.0), 2.9.0 미만은 즉시 위험, 2.x는 EOL
docker ps --format '{{.Image}}' | grep -i nginx-ui
# 서비스 토큰: mcp:write / api:write 스코프는 회수
curl -s -H "Authorization: Bearer $TOK" http://127.0.0.1:9000/api/service_tokens
# 자식 노드와 자동 백업 storage_config 확인, 필요 시 자격증명 로테이션
```

- 2.9.0 미만 → CVE-2026-156548. 3.0.2 미만 → 플러그인 라우트 보완. 3.0.9 미만 → GHSA-7r99·8f3g. **3.2.0으로**
- 클러스터를 쓰면 자식 노드까지 함께 올리고, 앞단 프록시에서 `X-Node-ID` 헤더를 통과시키지 않도록 차단(심층 방어)
- `mcp:write`·`api:write` 서비스 토큰은 회수. `api:read` 토큰만 남기고, 노드가 있으면 `storage_config` 자격증명 로테이션

**③ 읽기 전용 점검 스크립트** — 아래 8장 참고

## 8. 읽기 전용 점검 스크립트

`check_proxy_auth_bypass.sh` — 아무것도 실행·전송·수정하지 않고, 매니페스트·Helm values·compose·설정 파일에서 버전과 위험한 문자열만 패턴으로 확인합니다.

```bash
bash check_proxy_auth_bypass.sh --self-test      # 판정 로직 45/45
bash check_proxy_auth_bypass.sh --dir ./k8s --dir ./deploy
bash check_proxy_auth_bypass.sh --dir ./repo --json   # 종료 코드 0 / 1 / 2
```

- **Traefik**: `traefik:vX` 이미지 태그·Helm `repository: traefik` + `tag:` 판정 → 3.7.0~3.7.11(88877) · 3.7.1~3.7.10(85594) · <3.7.16(121966) · <3.7.17(xv5x) · v2 <2.11.60/2.11.61 · 3.0~3.6 EOL · 최신 3.7.23 안내
- **Traefik 설정**: 같은 Ingress의 인증·허용 목록 어노테이션 + `from-to-www-redirect` · `service.middlewares` 어노테이션 · `crossProviderNamespaces` · `forwardAuth`(+`authResponseHeaders`)
- **Nginx-UI**: `uozi/nginx-ui` 등 이미지 태그 판정 → <2.9.0(156548) · 3.0.0~3.0.1(9mj5) · <3.0.9(7r99·8f3g) · 2.x EOL · 최신 3.2.0 안내
- **Nginx-UI 설정**: `mcp:write`·`api:write` 토큰 스코프 · `api:read` · `storage_config` · `X-Node-ID` · `load_module`

## 9. 출처

- Traefik — GHSA `cjr6-pf59-jq29` (CVE-2026-88877) · `hrpp-p4fc-wwf8` (CVE-2026-121966) · `m6wx-622r-48r9` (CVE-2026-85594) · 릴리스 노트 v3.7.12·v3.7.16·v3.7.17·v3.7.23·v3.8.3·v2.11.67 · GHSA `xv5x-242w-7hf7` · `h7j7-gm2j-mq6j` · `7vpc-68c2-vjw4` · `jh7r-pf92-7jp8`
- Nginx-UI — GHSA `wggv-7fr9-wr6h` / `f5wf-w55p-gh7q` (CVE-2026-156548) · `7r99-wr7v-mw9r` · `8f3g-q7q2-4w6r` · `9mj5-fhr8-59xw` · 릴리스 v2.9.0·v3.0.2·v3.0.9·v3.1.0·v3.2.0
- CVE 레코드: CVE-2026-88877 · CVE-2026-121966 · CVE-2026-85594 · CVE-2026-156548 (cve.org, NVD)
- 원문 화면 캡처: `shots/` (2026-12-22 08:12~08:16 KST GitHub Advisory 페이지 직접 열람)

> 이 문서는 2026-12-22 08:16 KST 시점의 공개 자료 기준입니다. 버전·CVSS·패치 상태는 이후 바뀔 수 있습니다.
