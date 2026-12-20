# Vite dev 서버 노출(CVE-2026-140097) 악용 백도어 — Claude Code·OpenAI Codex·클라우드 자격증명 탈취 (2026-12-20)

[한국어](README.md) | [English](README_en.md)

Vite 개발 서버가 인터넷에서 닿을 수 있게 열려 있으면, 로그인 없이 GET 요청 한 번으로 그 dev 서버의 Node 프로세스에서 코드가 실행됩니다. 2026년 11월 패치된 **CVE-2026-140097**(GHSA-p4f5-76q4-ffq7, CVSS 4.0 **9.1** Critical, CWE-116)이 실제 악용되고 있고, Lupovis가 12월 13일 공개한 공격킷은 dev 서버 안에 `/_sw_rpc`라는 숨은 경로의 인메모리 임플란트를 심은 뒤 **Claude Code·OpenAI Codex·Google Antigravity/Gemini CLI 로그인, AWS·GCP 자격증명, `.env`, SSH 개인키**를 먼저 수집합니다. CISA는 12월 11일 이 취약점을 KEV에 등재했습니다(연방기관 조치 기한 12-14).

> 핵심 한 줄: **프로덕션 `vite build` 사이트가 아니라, 개발자 PC·클라우드 개발 VM·dev 컨테이너·프리뷰 환경에서 `--host`나 `server.host`로 인터넷에 열린 dev 서버가 표적입니다.** 패치는 11월 9일 npm에 올라왔고(6.4.6 · 7.3.8 · 8.1.7 · **8.2.6** · 8.3.7), 고정 버전으로 올린 뒤에도 한 번이라도 밖에서 닿았으면 자격증명 교체가 먼저입니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 취약점 | **CVE-2026-140097** / GHSA-p4f5-76q4-ffq7 — Vite 가상 모듈 `__vite-browser-external:<suffix>`·`__vite-optional-peer-dep:<suffix>` 소스에 URL의 이름을 이스케이프 없이 붙여 넣는 문제(CWE-116) |
| 점수 | CVSS 4.0 **9.1 Critical**(GitHub CNA, `CVSS:4.0/AV:N/AC:L/AT:P/PR:N/UI:N/VC:H/VI:H/VA:N/SC:N/SI:N/SA:N`) / CVSS v3.1 **9.8**(NVD) |
| 공개 | 패치 npm 배포 **2026-11-09**, 권고 공개 **11-10**(파일 읽기 PoC 포함), CVE 번호 발급 **11-30**, CISA KEV **12-11**(조치 기한 12-14) |
| 발동 조건 | dev 서버가 네트워크에서 닿음 — `vite --host`, `server.host`가 `true`/`0.0.0.0`/`::` 등. Unit 42는 **리버스 프록시·터널 경유** 공격도 보고 |
| 예외 | 기본 `localhost` 바인딩(외부에서 못 닿음) · `vite build` 결과를 정적 서빙하는 프로덕션(dev 서버 없음) |
| 영향 버전 | Vite `4.0.0–6.4.5`, `7.0.0–7.3.7`, `8.0.0–8.1.6`, `8.2.0–8.2.4`, `8.3.0–8.3.6`, vite-plus `≤1.5.0` |
| 고정 버전 | **6.4.6 · 7.3.8 · 8.1.7 · 8.2.6 · 8.3.7**, vite-plus 1.5.1 — 권고 표기의 `8.2.5`는 **npm에 배포되지 않아 8.2.6 이상**을 써야 합니다. Vite 4·5는 고정 릴리스가 없어 6.4.6+로 올려야 합니다 |
| 실제 악용 | Lupovis 센서 첫 포착 **11-15 15:17 UTC**, 첫 백도어 설치 **11-18 04:09 UTC**(CVE 번호 발급 11-30보다 앞섬). VulnCheck 12-01 악용 · 12-02 백도어. Unit 42(12-10) Windows `cellbudget.exe` → Havoc Demon(HTTPS를 Kubernetes API 트래픽처럼 위장) |
| `/_sw_rpc` 공격킷 | **12-12 15:41 UTC** 첫 요청, 7시간 안에 v1→v2→v3, 릴레이 48개(39개 네트워크·20개국). Claude Code(맥 키체인 포함)·Codex·Antigravity·Gemini CLI·클라우드 키·SSH 키 수집 |
| 노출 규모 | Censys **40,176 웹 프로퍼티**(12-15~16, 호스트명+포트 조합) — 443 **54%**, 80 10%, 5173 4%, 3000 3%. 호스트 기준 8,859대(Censys 화면). 버전은 밖에서 안 보여 전부 잠재 취약으로 집계 |
| 점검 스크립트 | 읽기 전용 `check_vite_exposure.sh` (`--self-test` **56/56**, `--json`, 종료 코드 0/1/2) |

## 1. 타임라인

| 시점 (2026) | 사건 | 출처 |
| --- | --- | --- |
| 11-09 | 고정 릴리스 npm 배포 — 8.3.7(10:25 UTC)·8.2.6(11:00)·7.3.8(11:01)·8.1.7(11:02)·6.4.6(11:06) | registry.npmjs.org |
| 11-10 | Vite 권고 GHSA-p4f5-76q4-ffq7 공개(CVSS 9.1, 파일 읽기 PoC) | GitHub Advisory |
| 11-15 15:17 UTC | Lupovis 센서 첫 악용 요청. 첫 번째 계열은 스스로 **LILITH_VITE_V3**로 명명 | Lupovis 12-14 |
| 11-18 04:09 UTC | 첫 백도어 설치 요청(가짜 `X-Amzn-Trace-Context` 헤더로 깨우는 인메모리 훅, `[GHOST_OK v3=True]` 응답) | Lupovis 12-14 |
| 11-30 | CVE-2026-140097 번호 공개(GitHub CNA) | Lupovis·Barrack |
| 12-01 / 12-02 | VulnCheck가 악용(12-01)과 전체 백도어(12-02)를 포착 | Help Net Security·VulnCheck |
| 12-10 | Palo Alto Unit 42가 공개 Vite dev 서버 악용 체인 문서화 — `cellbudget.exe`(Rust 로더) → Havoc Demon 메모리 임플란트 | Censys advisory |
| 12-11 | CISA가 KEV에 추가, 연방기관 조치 기한 12-14 | cisa.gov |
| 12-12 15:41 UTC | 두 번째 계열 `/_sw_rpc` 공격킷 v1 → 19:14 v2 → 22:34 v3 (7시간 내 3버전), 릴레이 48개 | Lupovis 12-13 |
| 12-13 | GitHub에 명령 실행을 주장하는 공개 익스플로잇 코드 등장 | Censys advisory |
| 12-15~16 | Censys가 인터넷에 열린 Vite dev 서버 **40,176** 웹 프로퍼티 측정 | Censys 12-16 |
| 12-20 | Cyber Security News 등이 다시 보도 | cybersecuritynews.com |

## 2. 왜 뚫리나 — 모듈 이름을 그대로 붙여 넣은 한 줄

- Vite의 resolver 플러그인에는 `__vite-browser-external:<suffix>`와 `__vite-optional-peer-dep:<suffix>` 가상 모듈이 있습니다. 두 모듈은 URL에서 온 모듈 ID를 **이스케이프 없이** JavaScript 소스 템플릿에 붙여 넣습니다. `<suffix>`는 아무 값이나 될 수 있어 공격자가 코드를 주입할 수 있습니다.
- Vite는 자기가 만든 모듈 코드를 신뢰하므로 두 가지가 가능해집니다.
  1. 모듈이 참조하는 파일은 `server.fs` 검사를 통과합니다. `import '/path/to/file'`을 주입하면 허용 목록 밖 파일(`/proc/self/environ`, `.env`, `/root/.claude/.credentials.json` 등)을 `/@fs/`로 읽을 수 있습니다.
  2. Vite는 `new Worker`와 `import.meta.glob`의 인자를 평가(`eval`)해 무엇을 불러올지 정합니다. 그 인자에 코드를 숨기면 **개발자 계정 권한의 Node 프로세스에서 실행**됩니다(`globalThis.process.getBuiltinModule` 같은 우회로 `require`에 닿고, `child_process`로 셸 명령까지 실행).
- 로그인·클릭·프로젝트 정보가 필요 없습니다. 조건은 하나, **그 dev 서버에 네트워크로 닿을 수 있어야** 합니다.
- **Unit 42는 취약점 권고보다 넓게 봅니다**: 권고는 `--host`/`server.host`로 직접 노출한 서버를 지목하지만, Unit 42는 리버스 프록시·터널 뒤에 붙은 dev 서버도 표적이 된다고 보고합니다. Vite 기본값은 `localhost` 바인딩이고, `vite build` 결과를 정적으로 서빙하는 사이트는 dev 서버 자체가 없어 해당하지 않습니다.
- 실제로 노출이 생기는 곳(Lupovis·StepSecurity·Censys 정리): 프로덕션처럼 보이지만 실제로는 dev 서버를 응답하는 클라우드 개발 VM, dev container(예: Docker 공식 React 예제가 `0.0.0.0` 바인딩), `server.host: '0.0.0.0'`을 쓰는 개발 도구 설정, 프리뷰 환경, 그리고 `--host`로 띄운 노트북.

## 3. 공격 흐름과 탈취 대상 (Lupovis 분석)

### 3.1 요청 순서 (한 번의 실행 = 약 40개 요청을 두 번)

1. **지문 확인**: `GET /`, `/@vite/client`, `/package.json`, `/.well-known/appspecific/com.chrome.devtools.json` 으로 Vite dev 서버인지, 프로젝트 절대 경로가 어디인지 확인.
2. **주입·실행**: `/@id/__vite-browser-external:`...` 안에 `import.meta.glob(...)` 호출을 숨겨 5~9KB 페이로드를 실행하거나, `__vite-optional-peer-dep` + `new Worker` 변형을 사용. v3는 560자 로더에 페이로드를 base64url 인자로 넘깁니다.
3. **수집**: 아래 3.3 목록의 파일과 환경변수를 읽어 같은 HTTP 응답으로 돌려줍니다.
4. **상주·은닉**: `http.Server.prototype.emit`과 `https.Server.prototype.emit`을 패치해 `POST */_sw_rpc`(raw-deflate 본문)를 Vite 미들웨어보다 먼저 가로채 JavaScript로 실행하고 `RCE_B64:<base64>`로 응답합니다. 코드는 메모리에만 있고, 프로세스는 **SIGINT·SIGTERM·SIGHUP을 무시**하므로 Ctrl+C나 일반 `kill`로는 꺼지지 않습니다(`kill -9`는 동작).

### 3.2 권한 상승과 지속성

- `sudo -n true`가 되면 그대로 sudo. 아니면 `docker` 그룹/소켓 접근이 있는 경우가 많다는 점을 이용해 **이미 로컬에 있는 이미지로** `docker run --rm --privileged -v /etc:/he <이미지> sh -c "echo '<user> ALL=(ALL) NOPASSWD:ALL' > /he/sudoers.d/99-<user>"` 를 실행합니다(레지스트리 pull이 없어 로그에 덜 남음).
- `~/.ssh/authorized_keys`와 `/root/.ssh/authorized_keys`에 공격자 `ssh-ed25519` 키를 추가합니다(주석은 `<user>@<hostname>`). 또 피해자 자신의 공개키를 `authorized_keys`에 넣고 짝이 되는 **개인키를 `NODE_SSH_PRIV_B64:`로 반출**해, 나중에 심은 키를 지워도 그 키로 다른 서버에 들어갈 수 있게 합니다.
- **C2 콜백이 없습니다.** 결과는 요청한 HTTP 응답 안(Vite 오류 메시지, 다음 응답 앞의 `//` 주석, `/_sw_rpc` 응답)으로 돌아가 이그레스 필터·네트워크 탐지에 덜 걸립니다.

### 3.3 수집 목록 (Lupovis 12-13·12-14 원문 기준)

| 분류 | 경로·항목 |
| --- | --- |
| Claude Code | `~/.claude/.credentials.json`, `~/.claude.json`, macOS 키체인 항목 `Claude Code-credentials` |
| OpenAI Codex | `~/.codex/auth.json`, Codex CLI OAuth client ID(`app_EMoamEEZ73f0CkXaXp7hrann`), `refresh_token`·`id_token`·`access_token`·`account_id` |
| Google | Antigravity `state.vscdb`의 refresh token(`1//0…`)·access token(`ya29.…`), Gemini CLI, gcloud application default credentials |
| 다른 AI 도구 | `~/.gemini`, `~/.cursor`, opencode, OpenClaw, Hermes, `mcp*.json`, API 릴레이 설정(`cli-proxy-api`, `9router`, `sub2api`, `antigravity-claude-proxy`) |
| 클라우드·개발 | `.env*`(작업 폴더·상위·형제·`/root`·`/home`·`/opt`·`/var/www`·`/srv`), Docker Compose, `*config*.yaml`·`*config*.ini`, `~/.aws`, `~/.kube/config`, `~/.n8n/config`, `~/.config/gh/hosts.yml` |
| SSH·환경 | `~/.ssh/id_ed25519`·`id_rsa`(개인키 반출), 모든 프로세스의 `/proc/[0-9]*/environ`(환경변수) |
| 스캐너 계정 | FOFA·Shodan·Censys·Hunter·Quake·ZoomEye·SecurityTrails 설정(다음 표적을 찾는 데 재사용) |

- 필터는 `sk-`, `AIza`, `AKIA`, `ghp_`/`github_pat_`, `glpat-`, `1//0`, `ya29.`, `client_secret`, `claudeAiOauth`, `encryptionKey`, `ANTHROPIC`, `OPENAI`, `GEMINI`, `BEDROCK`, `LITELLM`, `OPENROUTER` 같은 패턴만 남기고 결과는 220줄·4.8초로 제한합니다.
- v2(12-12 19:14 UTC)부터는 Codex·Claude 자격증명 파일을 필터 없이 앞 5,000바이트 통째로 덤프합니다. 운영자가 JSON 토큰이 줄 단위 필터를 자주 통과하지 못한다는 걸 3시간 반 만에 배운 결과로 Lupovis는 해석합니다.

### 3.4 두 계열 비교

| 항목 | LILITH_VITE_V3 (11-15~) | `/_sw_rpc` 공격킷 (12-12~) |
| --- | --- | --- |
| 깨우는 방법 | 가짜 `X-Amzn-Trace-Context: Root=1-672e9988-<base64 JS>` 헤더 | `POST */_sw_rpc` + raw-deflate 본문 |
| 후킹 지점 | `http`·`https`·`tls` 서버 | `http.Server.prototype.emit`·`https.Server.prototype.emit` |
| 응답 통로 | `[GHOST_OK v3=True]`, `LB64_…` 등 마커 | Vite 오류 텍스트, 다음 응답 `//` 주석, `RCE_B64:` |
| 권한 상승 | 확인되지 않음 | sudo 또는 Docker 소켓 → sudoers |
| 지속성 | `/tmp` 마커 파일 | 운영자 SSH 키, 피해자 개인키, sudoers 파일 |
| 경쟁자 처리 | 트리거 헤더를 지우고 다른 공격자 요청에 404 응답(감염 서버가 패치된 것처럼 보임) | 확인되지 않음 |
| 출처 | 27개 주소(주로 임대 서버) | 48개 릴레이(20개국). 33개가 자기 웹앱(DigitalOcean·Hostinger·OVH·Contabo·Azure·Tencent Cloud 등, 한국 회선 일부 포함)을 돌리는 침해 서버 추정 |

## 4. 노출 규모 (Censys, 2026-12-15~16)

- Censys는 Vite dev 서버 표식(`type="module" src="/@vite/client"`, `server.allowedHosts` 안내)으로 **40,176 웹 프로퍼티**를 셌습니다. 웹 프로퍼티는 호스트명+포트 조합이라 실제 머신 수는 더 적습니다(Censys 화면의 호스트 기준 **8,859대**).
- 포트 분포: **443 54%**, 80 10%, 5173(Vite 기본) 4%, 3000 3%. 443+80이 약 **25,700개(64%)** 로, 기본 포트가 아닌 표준 웹 포트에서 응답한다는 것은 리버스 프록시·터널·컨테이너 뒤에 붙어 있다는 뜻으로 보입니다.
- dev 서버 응답에는 버전이 보이지 않아 Censys는 노출된 모든 서버를 잠재 취약으로 집계합니다. **이 수치는 노출 측정치이며 실제 침해된 서버 수가 아닙니다(미확인).**

## 5. 영향 버전과 고정 버전

| 라인 | 영향 버전 | 고정 버전 | 비고 |
| --- | --- | --- | --- |
| 8.3 | 8.3.0 ~ 8.3.6 | **8.3.7** | Rolldown 1.2.17 수정에 의존 |
| 8.2 | 8.2.0 ~ 8.2.4 | **8.2.6** | 권고 표기 8.2.5는 npm에 미배포 |
| 8.0 ~ 8.1 | 8.0.0 ~ 8.1.6 | **8.1.7** | Rolldown 1.1.7 수정에 의존 |
| 7.x | 7.0.0 ~ 7.3.7 | **7.3.8** | |
| 4.x ~ 6.x | 4.0.0 ~ 6.4.5 | **6.4.6** | Vite 4·5는 고정 릴리스 없음 → 6.4.6+ |
| vite-plus | 1.5.0 이하 | **1.5.1** | |

- 고정 릴리스는 모두 2026-11-09 npm에 올라왔습니다(registry.npmjs.org 직접 확인: 8.3.7 `10:25Z`, 8.2.6 `11:00Z`, 7.3.8 `11:01Z`, 8.1.7 `11:02Z`, 6.4.6 `11:06Z`). **8.2.5는 npm 버전 목록에 없습니다** — Censys advisory도 "The Vite advisory lists 8.2.5, which was not published to npm"이라고 적고 있고, Cyber Security News는 StepSecurity의 npm 검토를 인용해 같은 사실을 전합니다.
- 락파일을 쓰는 팀은 `package-lock.json`·`pnpm-lock.yaml`·`yarn.lock`·`bun.lock`의 **해석된 버전**까지 확인하고, 컨테이너 이미지·CI 캐시는 다시 빌드해야 합니다.
- Vite 8 계열은 롤다운(Rolldown) 바이너리 안의 취약 코드를 고친 것이므로, `overrides`/`resolutions`로 옛 Rolldown을 고정해 두지 않았는지도 봅니다(8.2/8.3은 1.2.17, 8.1.7은 1.1.7).

## 6. 확인된 것 / 확인되지 않은 것

| 구분 | 내용 |
| --- | --- |
| 확인 | 권고·영향·고정 버전, npm 실제 배포 버전(8.2.5 없음), CISA KEV 12-11(기한 12-14), Lupovis 센서 첫 악용 11-15·LILITH_VITE_V3, VulnCheck 12-01 악용·12-02 백도어, Unit 42 12-10 Havoc 체인, `/_sw_rpc` 공격킷 12-12 15:41 UTC·v1~v3·릴레이 48개·수집 경로·후킹 방식, Censys 40,176(12-15~16)·포트 분포·호스트 8,859, 권고의 파일 읽기 PoC·12-13 공개 익스플로잇 코드 |
| 미확인 | 실제 침해된 서버 수, 노출 서버 중 취약 버전 비율, 탈취된 AI 로그인·키의 판매·재사용 여부, 국내 노출 규모, 릴레이 48개 중 실제 감염 경유 비율(추정), LILITH_VITE_V3와 `/_sw_rpc` 공격킷이 같은 주체인지(Lupovis는 "거의 모든 것이 다르다"고 기술) |
| 주의 | Lupovis 센서는 Vite를 실행하지 않아 페이로드가 요청 안에 실려 온 것만으로 분석했습니다(자사 센서 감염 사례 없음). "침해됐다"는 판단은 요청·흔적 기준입니다. |

## 7. 3분 점검과 조치

```bash
# 1) 프로젝트 Vite 버전과 host 설정
npx vite --version
grep -RnE -- "--host|host: *(true|'0.0.0.0')" package.json vite.config.* 2>/dev/null

# 2) 이 호스트에서 리스닝 중인지 (dev 서버·프록시 포트)
ss -lntp | grep -E ':(5173|443|80)\b'

# 3) 고정 버전으로 올리기 (예: 8.3 라인) 후 락파일·컨테이너·CI 캐시 재빌드
npm i -D vite@8.3.7
npm ci && docker build --no-cache .
```

- dev 서버는 `127.0.0.1`에만 바인딩하거나(`vite --host 127.0.0.1`, `server.host: '127.0.0.1'`) VPN·인증 프록시 뒤에 둡니다. 클라우드 개발 VM은 보안그룹·방화벽에서 5173·443 공개 여부를 확인합니다.
- **한 번이라도 밖에서 닿았으면 감염으로 가정합니다.** 업그레이드는 입구만 막고 이미 훔쳐 간 토큰을 되돌리지 못합니다.

### 이미 노출된 적이 있다면

```bash
# 흔적 — 프록시·접근 로그 (코드 주입, 임플란트 호출, 2025년 파일 읽기 우회)
grep -F -e '__vite-browser-external:`' -e '__vite-browser-external:%60' \
       -e '__vite-optional-peer-dep:`' -e '__vite-optional-peer-dep:%60' access.log
grep -E 'POST [^ ]*/_sw_rpc' access.log
grep -F -e '.env?raw??' -e '.env?.svg?.wasm?init' -e '?inline=1.wasm?init' -e '.env::$DATA' access.log

# 호스트 — 운영자 키, sudoers, 특권 컨테이너
grep -rF "IlzpWhlT3hHat" /root/.ssh /home/*/.ssh ~/.ssh
ls -la /etc/sudoers.d/ && grep -l "NOPASSWD:ALL" /etc/sudoers.d/99-*
docker events --since 2026-12-12 --until now --filter event=start
journalctl -u docker --since 2026-12-12 | grep -i privileged

# 먼저 dev 서버를 강제 종료 (SIGTERM은 무시됨)
kill -9 <pid>
```

1. dev 서버를 `kill -9`로 끄고, 패치본으로만 다시 띄웁니다. 다시 인터넷에 열지 않습니다.
2. `authorized_keys`의 낯선 키(운영자 키)와 `/etc/sudoers.d/99-*` 중 만들지 않은 파일을 지우고, 필요 없는 사용자를 `docker` 그룹에서 뺍니다.
3. **그 머신의 모든 SSH 개인키를 도난으로 간주**하고 새 키를 만들어 신뢰하던 모든 서버·Git 호스트의 공개키를 교체한 뒤, 옛 키로 접속한 로그가 있는지 확인합니다.
4. AI 도구 로그인 재발급: Claude Code는 로그아웃 후 다시 로그인하고 Anthropic Console에서 API 키를 폐기. Codex는 `codex logout` 후 OpenAI 계정에서 세션·API 키 폐기. Google(Antigravity·Gemini CLI·gcloud)은 `myaccount.google.com/permissions`에서 앱 액세스를 제거(리프레시 토큰 무효화)하고 서비스 계정 키를 교체합니다.
5. `.env`·Compose·설정 파일·프로세스 환경변수에 있던 모든 키(클라우드, DB 비밀번호, Supabase·Firebase·Stripe·GitHub·GitLab 토큰, Vault 토큰, API 릴레이 키)와 **FOFA·Shodan·Censys 같은 스캐너 키**도 교체합니다.

### 무해 프로브 (로컬에서만)

```bash
# raw-deflate("return \"alive\"") 를 로컬 dev 서버의 /_sw_rpc 로 보내는 확인
python3 -c 'import zlib,sys
c=zlib.compressobj(9,8,-15)
d=c.compress(b"return \"alive\"")
sys.stdout.buffer.write(d+c.flush())' \
 | curl -s -X POST -H "Content-Type: application/octet-stream" --data-binary @- \
   http://127.0.0.1:5173/_sw_rpc
# 감염됐으면 RCE_B64:YWxpdmU=, 아니면 Vite 기본 페이지나 404. Ctrl+C로 꺼지지 않으면 두 번째 신호.
```

### 읽기 전용 점검 스크립트

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/88_vite_dev_server_ai_key_backdoor_dec2026/check_vite_exposure.sh
bash check_vite_exposure.sh --self-test                          # 자체 점검 56건
bash check_vite_exposure.sh --dir . --log access.log             # 프로젝트 + 로그 (+ --json)
bash check_vite_exposure.sh --dir ./web --home /home/dev --log /var/log/proxy.log --json
```

- 보는 것: `package.json`·락파일의 해석된 Vite 버전(8.2.5 미배포 → 8.2.6+)과 Rolldown 버전 · `scripts`의 `--host` · `vite.config.*`의 `host: true/0.0.0.0/::` · `Dockerfile EXPOSE 5173`·compose 포트·devcontainer forwardPorts · 백도어가 노리는 자격증명 파일의 **존재 여부**(내용·키 값은 읽지 않음) · `/etc/sudoers.d/99-*` · 최근 변경된 `authorized_keys` · `docker` 그룹 · `/tmp/.ls1a` · `--log`의 `__vite-browser-external`·`__vite-optional-peer-dep`·`POST /_sw_rpc`·`.env?raw??` 흔적.
- 아무것도 수정하지 않고, 파일 내용을 출력하지 않습니다. 종료 코드 0(위험 없음)·1(WARN/FAIL)·2(사용법 오류).
- 스크립트가 하지 않는 것: 자격증명 폐기·회수, 방화벽·보안그룹 변경, 실행 중인 서버 차단. 위 “이미 노출된 적이 있다면”과 함께 쓰세요.

### 이어서 사람이 확인할 것

1. 클라우드 보안그룹·방화벽·리버스 프록시·터널 설정에서 5173·443 등 dev 서버로 가는 경로가 실제로 필요한지
2. 컨테이너·프리뷰 환경의 포트 공개 정책과 `host: 0.0.0.0` 기본값을 쓰는 템플릿
3. 락파일·이미지·CI 캐시가 모두 고정 버전으로 재빌드됐는지(Rolldown 포함)
4. 한 번이라도 열려 있었다면 위 자격증명 교체와 접근 로그 보존

## 8. 관련 기사 (뉴스픽 파트너스)

- 위키트리 2026-12-15, 「Vite 취약점 노린 백도어 변종 3종이 7시간 만에 등장…클로드 코드·코덱스 토큰 털었다」 — https://im.newspic.kr/tWUBeCl

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

## 9. 출처

- Vite GHSA-p4f5-76q4-ffq7 (2026-11-10) — https://github.com/vitejs/vite/security/advisories/GHSA-p4f5-76q4-ffq7
- CVE 레코드 — https://www.cve.org/CVERecord?id=CVE-2026-140097
- npm vite 버전·배포 시각 — https://registry.npmjs.org/vite
- CISA KEV alert (2026-12-11) — https://www.cisa.gov/news-events/alerts/2026/12/11/cisa-adds-one-known-exploited-vulnerability-catalog
- Lupovis 「A second Vite backdoor: `_sw_rpc` …」 (2026-12-13) — https://www.lupovis.io/blog/vite-sw-rpc-backdoor-claude-codex-antigravity
- Lupovis 「Vite CVE-2026-140097: a dev-server backdoor in the wild two weeks before the CVE」 (2026-12-14) — https://www.lupovis.io/blog/vite-cve-2026-140097-backdoor-two-weeks-before-cve
- Censys advisory (2026-12-16) — https://censys.com/advisory/cve-2026-140097/
- Cyber Security News (2026-12-20) — https://cybersecuritynews.com/critical-vite-flaw-exploited/
- The Hacker News (2026-12-14) — https://thehackernews.com/2026/12/attackers-exploit-critical-vite-bug-to.html
- Help Net Security (2026-12-15) — https://www.helpnetsecurity.com/2026/12/15/cve-2026-140097-vite-dev-server-vulnerability-exploited/
- SecurityWeek (2026-12-14) — https://www.securityweek.com/critical-vite-vulnerability-exploited-before-cve-publication/
- Barrack AI 분석 (2026-12-17) — https://blog.barrack.ai/vite-cve-2026-140097-dev-server-ai-credential-theft/
- 위키트리 (2026-12-15, 뉴스픽 파트너스) — https://im.newspic.kr/tWUBeCl
