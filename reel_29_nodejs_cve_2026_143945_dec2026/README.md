# Node.js 26.15.1 — `JSON.parse()` 메모리 손상에서 원격 코드 실행 (CVE-2026-143945)

[한국어](README.md) | [English](README_en.md)

2026-12-17, Node.js 프로젝트가 **CRITICAL** 보안 공지를 올렸습니다. Node.js 26에 번들된 V8 14.6의 `JSON.parse()`가 잘못된 JSON을 거부하는 과정에서 프로세스 메모리를 손상시키고, 그 손상이 **원격 코드 실행**까지 이어질 수 있다는 내용입니다. 수정은 **Node.js 26.15.1** 에 들어 있습니다.

공지의 요지부터 그대로 옮기면 이렇습니다.

> A remote, unauthenticated attacker who can send JSON to a Node.js 26 application can crash the process and, as demonstrated to the project, run arbitrary code on the server.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 취약점 | **CVE-2026-143945** — V8 JSON 파서 Use-After-Free (**CWE-416**) |
| 등급 | **CVSS v3.0 9.8 CRITICAL** · `AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` |
| 영향 | **Node.js 26.0.0 ~ 26.15.0**, **27.0.0-alpha.0.3.0 이하** |
| 패치 | **26.15.1 이상**, **27.0.0-alpha.0.4.0 이상** |
| 비영향 | **24.x · 22.x** (구버전 V8, 해당 코드 없음 · 조치 불필요) |
| 결과 | DoS(프로세스 크래시) · 인증 없는 원격 코드 실행 |
| 수정 커밋 | V8 `c00d450dc609` 백포트 → nodejs/node **#68338** |
| 공지일 | 2026-12-17 (수정 릴리스 26.15.1 자체는 2026-12-12 정기 릴리스) |
| 직전 릴리스 | 2026-12-09 26.15.0 — 보안 릴리스(CVE 17건)였지만 **이 취약점은 미포함** |
| 신고 | Tyler Nighswander (Claude · Anthropic Research 협업) |
| 야생 악용 | 2026-12-18 기준 공개 자료에서 확인되지 않음 |
| CISA KEV | 등재 확인되지 않음 |
| 국내 노출 규모 | 미공개 |

## 왜 `try`/`catch`로 막히지 않는가

V8 14.6의 JSON 파서(`JsonParser::ParseJsonValue()`)는 깊게 중첩된 잘못된 문서를 거부할 때, 여러 syntax error 경로에서 **continuation stack을 되감지 않고 조기 반환**합니다. 그 결과 레벨별 `HandleScope`가 순서와 어긋나게 닫히고, 아직 쓰고 있는 핸들 블록이 해제됩니다(Use-After-Free).

중요한 점은 **`SyntaxError`는 정상적으로 던져진다**는 것입니다. 예외를 잡아도 소용이 없습니다.

> The call throws a `SyntaxError` as expected, but the process continues to run with corrupted memory.
>
> Catching the error does not help. An application that wraps `JSON.parse()` in `try`/`catch`, or that relies on a framework's JSON body parser, is still affected.

즉 `try { JSON.parse(body) } catch (e) { return 400 }` 같은 코드도, Express·Fastify 같은 프레임워크의 JSON body parser도 같은 경로를 지납니다. 요청 본문을 JSON으로 파싱하는 서버는 모두 대상입니다.

## 실제로 무슨 일이 나는가

**1) DoS — 프로세스 크래시**

잘못된 JSON 하나로 워커가 죽습니다. nginx 같은 리버스 프록시 뒤에 있어도 크래시 자체는 그대로 발생합니다.

**2) RCE — 인증 없는 코드 실행**

공지에 따르면, 공식 **Node.js 26.15.0** 바이너리 위에서 **최소 HTTP 애플리케이션**을 대상으로 한 동작하는 익스플로잇이 프로젝트에 보고됐고, **Node.js 보안팀이 직접 재현**했습니다.

보고된 PoC가 필요로 한 조건은 세 가지입니다.

1. 파싱한 JSON을 응답으로 되돌려주는 엔드포인트 (응답 크기를 공격자가 조절할 수 있어야 함) — 그대로든 다른 객체로 감싸든
2. 그 PoC가 겨냥한 정확한 Node.js 빌드 (다른 빌드는 다시 맞춰야 함)
3. 리버스 프록시 없이 Node.js에 바로 닿는 연결 — **nginx를 앞에 둔 구성에서는 이 PoC가 동작하지 않았음**

공지는 이 조건들이 **받은 익스플로잇 하나를 설명하는 것**이고 안전 보장이 아니라고 못 박습니다. nginx 뒤에 있으면 크래시는 되고, 같은 메모리 손상을 쓰는 다른 익스플로잇이 없으리라는 보장도 없습니다. **해결책은 업그레이드 하나뿐**입니다.

## 왜 릴리스 뒤에 공지됐나

26.15.1은 **12월 12일 정기 릴리스**로 먼저 배포됐고, 그때는 보안 릴리스로 표시되지 않았습니다. 프로젝트가 보고받은 PoC를 재현해 전체 영향(RCE)을 확정한 시점이 그 뒤였습니다. 공지는 "26.15.1을 보안 업데이트로 취급하고 미루지 말라"는 목적으로 나왔습니다.

평소 이 프로젝트는 목요일·금요일과 연휴 직전에 보안 패치를 내지 않습니다. 이번에는 등급이 CRITICAL이라 예외를 두고 바로 공지했습니다.

**12월 9일 26.15.0도 보안 릴리스였습니다.** http2·tls·crypto 등 CVE 17건을 고친 릴리스였고, 그때 26.15.0으로 올려 둔 팀도 이 건에는 그대로 해당됩니다. CVE-2026-143945는 그 17건 목록에 없었습니다. V8 수정은 26.15.1에만 들어갔습니다.

## 지금 할 일

1. **버전 확인**
   ```bash
   node --version
   ```
   `v26.x.x`가 `v26.15.1` 미만이면 취약합니다. 27 알파는 `27.0.0-alpha.0.4.0` 이상이어야 합니다. 24·22는 해당 없음.

2. **올리기** — 런타임(nvm·asdf·volta), 컨테이너 베이스 이미지(`node:26`, `node:26-slim`, `node:26-alpine`), CI 이미지, Lambda/Cloud Run 같은 런타임 레이어까지 같은 버전으로 맞춥니다. 태그가 `26`이나 `latest`처럼 움직이는 값이면 고정 버전으로 바꿔 두는 편이 안전합니다.

3. **재시작** — 업그레이드만 하고 기존 프로세스가 살아 있으면 여전히 취약한 바이너리입니다.
   ```bash
   # 예: 도커 컴포즈 기준
   docker compose up -d --force-recreate
   ```
   장기 실행 서비스, 워커, 컨테이너를 모두 재시작합니다.

4. **점검 스크립트** — 이 폴더의 `check_nodejs_cve_2026_143945.sh`는 아무것도 바꾸지 않고 현재 `node --version`, Dockerfile·compose·CI의 `node:` 이미지 태그, `package.json`의 `engines.node`만 읽어 판정합니다.
   ```bash
   chmod +x check_nodejs_cve_2026_143945.sh
   ./check_nodejs_cve_2026_143945.sh            # 현재 디렉터리
   ./check_nodejs_cve_2026_143945.sh /srv /opt/app
   ./check_nodejs_cve_2026_143945.sh --self-test   # 판정 로직 자체 점검 (35/35)
   ```
   종료 코드: `0` 문제 없음 · `1` 취약 발견 · `2` 판정 불가 항목 있음.

## 확인된 것과 확인되지 않은 것

**확인됨** — 취약·패치 버전 범위, CWE-416 Use-After-Free, CVSS 9.8, `try`/`catch` 무효, 최소 HTTP 앱에서의 RCE 재현, PoC 조건 3가지, 26.15.1의 V8 백포트(#68338).

**미확인** — 실제 야생 악용 사례, CISA KEV 등재, 국내 서비스 노출 규모, nginx 뒤 구성에서의 RCE 가능성(크래시는 확인됨). 2026-12-18 기준 공개 자료에 없습니다.

## 참고 링크

- Node.js 보안 공지 (2026-12-17): <https://nodejs.org/en/blog/vulnerability/december-2026-json-parse-vulnerability>
- CVE 레코드 (CNA: OpenJS Foundation): <https://www.cve.org/CVERecord?id=CVE-2026-143945>
- 릴리스 노트 v26.15.1: <https://nodejs.org/en/blog/release/v26.15.1>
- 수정 PR: <https://github.com/nodejs/node/pull/68338>
- V8 변경: <https://chromium.googlesource.com/v8/v8/+/c00d450dc6098c50b94569ec8ae8a5c0ca77cb7f>
