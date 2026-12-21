# Keycloak 외부 IdP(identity brokering) 인증 우회 CVE-2026-127227 — realm 관리자까지 계정 탈취 (CVSS 9.6, 2026-12-15 공개)

[한국어](README.md) | [English](README_en.md)

Keycloak에서 외부 IdP(구글·GitHub·Microsoft Entra ID 등) 로그인을 붙여 쓰는 **identity brokering** 환경에서, 공격자가 **자기 외부 계정으로 로그인한 뒤 같은 세션의 선택 사용자(active user)를 바꿔 다른 로컬 사용자, 나아가 realm 관리자로도 로그인할 수 있는** 취약점이 공개됐습니다(**CVE-2026-127227**, CVSS 3.1 **9.6 Critical**, CWE-841). 피해자의 비밀번호나 MFA, 상호작용은 필요 없고 **피해자의 사용자명(아이디)만** 있으면 됩니다.

2026-12-15 **Keycloak 26.8.3**과 Red Hat build of Keycloak **26.4.19 / 26.6.10**, Red Hat Single Sign-On(RHSSO) **7.6.15**가 공개·패치됐습니다. 공개 PoC가 나왔고, 12-21(KST) BleepingComputer는 **침해대응팀이 이 취약점의 초기 침투를 의심하는 사건을 조사 중**이라고 보도했습니다. 다만 **벤더·정부 차원에서 확인된 야생 악용은 아직 없습니다**(CCB 12-20 · CISA KEV 미등재).

> 핵심 한 줄: **외부 로그인에 '인증 성공' 도장만 찍고 '누구인지' 확인표는 맞춰 두지 않은 셈입니다.** 완료 플래그가 완료한 사용자와 묶여 있지 않아, 내 구글 계정으로 들어온 세션을 남의 관리자 계정에 갖다 붙일 수 있었습니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 취약점 | **CVE-2026-127227** · CVSS 3.1 **9.6 Critical** (`AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:N`) · **CWE-841** Improper Enforcement of Behavioral Workflow · GHSA-rhfc-r2wr-85hh |
| 신고·공개 | **2026-11-12** Red Hat 보고(Bugzilla 2572646) → **2026-12-15** 공개·패치(Keycloak 26.8.3 등) |
| 원인 | identity brokering의 post-broker login flow를 마치면 **"흐름이 끝났다"는 플래그만 authentication session에 기록**하고 **완료한 사용자를 묶지 않음**. 같은 세션에서 선택 사용자를 바꾼 뒤 `/realms/{realm}/broker/after-post-broker-login`을 부르면 플래그만 확인하고 **현재 선택된 사용자로** 로그인을 마침. `first-broker-login` 경로도 같은 패턴 |
| 발동 조건 | ① 외부 IdP **identity brokering 설정** ② 공격자가 그 IdP의 **유효한 계정 보유**(공개 IdP·셀프 가입 허용 시 확보 쉬움) ③ **피해자 로컬 사용자명**. 피해자 비밀번호·MFA·상호작용 불필요 |
| PoC 경로 제약 | 재현에 `reset credentials`(비밀번호 찾기) 활성 + 브라우저 플로우의 **Username Form** 단계가 필요(dinosn PoC README, 랩 측정). Bugzilla 댓글(12-19)은 `Username Form`+`Password Form` 구성에서만 재현됐고 **2FA 설정 시 우회 안 됨**이라는 커뮤니티 의견 — **벤더 미확인** |
| 영향 | 계정 탈취(관리자 포함). **중앙 SSO**라 연결된 여러 앱·서비스에 피해자 권한으로 접근. realm 관리자 탈취 시 인증 설정 변경·사용자 관리·권한 변경 가능. 기밀성·무결성 High, 가용성 None |
| 악용 현황(12-21) | **확인된 야생 악용 없음** — CCB "No exploitation in the wild has been confirmed"(12-20) · CISA KEV 미등재(카탈로그 2026.12.18) · CISA ADP SSVC `exploitation: none`(12-18) · EPSS ~1%. 12-17 Hacker News 활성 악용 주장은 근거 없이 제목 수정. 단, BleepingComputer(12-20 22:53 ET / 12-21 KST)는 **침해대응팀이 이 취약점을 초기 침투로 의심하는 사건을 조사 중**이며 **Keycloak 로깅 한계로 확정이 어렵다**고 전함 |
| 영향 버전 | upstream **Keycloak 26.8.2**(전체 영향 범위는 릴리스 노트에 미확정) · **Red Hat build of Keycloak 26.4 · 26.6** · **RHSSO 7.6** |
| 고정 버전 | **Keycloak 26.8.3**(2026-12-15) · **RH build 26.4.19 / 26.6.10** · **RHSSO 7.6.15** (수정 커밋 `af9472e`, PR #56300 · CVE-2026-114461도 함께 수정) |
| 점검 스크립트 | 읽기 전용 `check_keycloak_idp_bypass.sh` (`--self-test` **23/23**, `--json`, 종료 코드 0/1/2) |
| 미확인 | 야생 악용 실태, 상위 Keycloak 전체 영향 버전 범위, PoC 재현 조건의 보편성, **26.6.10 아티팩트 게시 시점**(GitHub 댓글 12-21 문의), 공격자 정체 |

## 1. 무슨 일이 있었나

- **CVE-2026-127227**은 Keycloak의 **identity brokering(외부 IdP 로그인 연동)** 경로에서 인증을 우회할 수 있는 취약점입니다. Red Hat CVE 페이지·CERT-EU·CCB Belgium·GitHub Advisory 모두 같은 설명을 싣습니다: *"When completing an identity provider broker login flow, Keycloak records that the flow was finished in the authentication session without tracking which user completed it. A remote attacker with a valid brokered account can manipulate the active user in the session to bypass authentication, allowing them to log in as any local user—including realm administrators—without requiring the victim's password or multi-factor authentication (MFA)."*
- Red Hat은 **Keycloak·RHSSO에 Critical**로 분류했습니다: *"a remote attacker can completely compromise arbitrary realm accounts, including administrative users, without requiring victim credentials or interaction"*(Red Hat CVE 페이지 Statement).
- **공개 일정**: 2026-11-12 Red Hat에 보고 → 2026-12-15 Keycloak 26.8.3 공개와 함께 CVE 공개, 같은 날 Red Hat build of Keycloak(26.4.19·26.6.10)과 RHSSO 7.6.15 Errata(RHSA-2026:115616 등)도 발표.

### 타임라인

| 시점 | 사건 | 출처 |
| --- | --- | --- |
| 2026-11-12 | Red Hat에 보고 (Bugzilla 2572646) | Bugzilla · BleepingComputer |
| 2026-12-15 | **Keycloak 26.8.3** 공개 — Security fixes **#56244 [CVE-2026-127227]** / RH build **26.4.19 · 26.6.10** / RHSSO **7.6.15** 패치 공개 | keycloak.org · access.redhat.com |
| 2026-12-17 | **CERT-EU Security Advisory 2026-029** 발행 · Hacker News 활성 악용 주장(근거 없음, 제목에서 'active exploitation' 문구 삭제) | CERT-EU · BleepingComputer |
| 2026-12-18 | NCSC-NL **NCSC-2026-0593** 발행 · GitHub Advisory GHSA-rhfc-r2wr-85hh 공개 · CISA ADP SSVC `exploitation: none` | NCSC-NL · GHSA · Rescana |
| 2026-12-19 | Bugzilla 댓글: `Username Form`+`Password Form` 구성에서만 재현, **2FA 설정 시 우회 안 된다**는 커뮤니티 의견 | Bugzilla 2572646 |
| 2026-12-20 | **CCB Belgium** 경보 「Warning: Critical Keycloak Authentication Bypass … Patch Immediately!」 — "No exploitation in the wild has been confirmed." | CCB Belgium |
| 2026-12-21 (KST) | **BleepingComputer**: 침해대응팀이 이 취약점의 **초기 침투를 의심**하는 사이버 공격을 조사 중이나 **Keycloak 로깅 한계로 확정이 어려움** | BleepingComputer |
| 2026-12-21 | GitHub 이슈 댓글: 26.6.10 아티팩트(Docker image·Maven Central) 게시 시점 문의 | keycloak/keycloak #56244 |

## 2. 왜 생겼나 — 루트 코즈

- **비유**: 외부 로그인에 '인증 성공' 도장만 찍고 '누구인지' 확인표는 맞춰 두지 않은 셈입니다. 내 구글 계정으로 로그인해 들어온 세션을 남의 사내 관리자 계정에 갖다 붙일 수 있었습니다.
- **Bugzilla 2572646 설명(원문)**: *"When a user completes the post-broker login flow of an identity provider, Keycloak records in the authentication session that the flow was finished, but does not record which user completed it. The user selected in that session can change afterwards (for example through the reset credentials flow followed by a username-first login page), and the completion record remains. The /realms/{realm}/broker/after-post-broker-login endpoint checks only that the flag is set and then completes the login for whichever user is currently selected in the session. An attacker who can complete the post-broker flow with their own brokered account can therefore finish the login as any other local user, including a realm administrator, without the victim's password or second factor and without any victim interaction. The attacker only needs the victim's username. The first-broker-login path has the same pattern."*
- **수정 방식**(Beazley Labs 분석 · PR #56300 "Immutable user identity through the authentication flow"): Keycloak 26.8.3은 완료 플래그를 완료한 사용자와 묶고, **인증 세션이 리셋되지 않은 채 선택 사용자가 바뀌면 거부**합니다. 세션 리셋은 완료 플래그를 포함한 인증 진행 상태를 모두 지웁니다.
- 같은 수정 커밋(`af9472e700d3d63fef7aa6cbebf183c7a19e2890`)이 **CVE-2026-114461**(Keycloak WebAuthn Passwordless Authenticator 계정 탈취)도 함께 고칩니다.

## 3. 공개 PoC의 공격 체인 (dinosn/CVE-2026-127227 README 기준 · 개념도)

설명은 공개 PoC README와 Bugzilla 설명을 따랐습니다. 배포별 인증 플로우·IdP·계정 연결·커스텀 설정에 따라 실제 조건이 달라집니다.

1. **공격자 → 외부 IdP 로그인**: 공격자가 외부 IdP의 **자기 계정**으로 로그인하면 Keycloak이 연결된 로컬 계정을 선택하고 post-broker 로그인 플로우를 수행한 뒤, 인증 세션에 완료 플래그(`PBL_AUTH_STATE.<idp> = true`)를 기록하고 `/realms/{realm}/broker/after-post-broker-login`으로 리다이렉트합니다. PoC는 이 리다이렉트를 따라가지 않고 캡처합니다.
2. **같은 인증 세션에서 active user 바꾸기**: 같은 세션에서 `reset credentials`(비밀번호 재설정) 흐름을 열고 알 수 없는 사용자명을 제출하면, 영향 받는 빌드에서는 선택 사용자가 비워지면서(**`context.clearUser()` → `setAuthenticatedUser(null)`**) 완료 플래그와 진행 상태는 남습니다. 이어 브라우저 플로우의 **아이디만 먼저 입력하는 단계(`Username Form`)에 피해자 사용자명을 제출**합니다(비밀번호 없음). 선택 사용자가 피해자로 바뀝니다.
3. **캡처한 완료 URL 재생 → 피해자 세션·토큰 발급**: 미리 캡처한 `after-post-broker-login` URL을 새 세션 코드로 다시 호출하면, 엔드포인트는 **완료 플래그만 확인**하고 현재 선택된 사용자(피해자)로 로그인을 마쳐 **authorization code를 발급**합니다. PoC는 이를 토큰으로 교환합니다.

- **dinosn PoC 랩 측정**(동일 구성 Keycloak 두 컨테이너, TLS, OIDC 브로커링): **26.8.2에서 탈취 성공**(토큰 subject = 피해자) · **26.8.3에서는 거부**(subject가 공격자에 머무름). 최초 공개 레시피는 스크립트 없는 수동 가이드 `Snizi/CVE-2026-127227-Exploitation-Guide`이고, dinosn PoC는 독립 구현이라고 밝힙니다.
- **PoC가 다루지 않은 것**(dinosn README 명시): 연결되지 않은 공격자 identity 대상의 `first-broker-login` 경로(벤더는 같은 패턴이라 설명, 같은 수정 커밋이 포함) · WebAuthn passwordless 변종(CVE-2026-114461으로 별도 추적).
- **자동화 난도**: BleepingComputer는 별도 exploitation guide가 *인증 워크플로·IdP·계정 연결·커스텀 인증 설정 차이 때문에 배포별 자동화가 더 어렵다*고 적었다고 전합니다.

## 4. 발동 조건 · 영향 · 로그 한계

### 발동 조건

| # | 조건 | 비고 |
| --- | --- | --- |
| 01 | 외부 IdP **identity brokering**이 켜진 realm | 구글·GitHub·Microsoft Entra ID 등 외부 IdP를 Keycloak에 연결한 배포 |
| 02 | 공격자 본인 계정 1개 + **피해자 아이디(사용자명)** | 공개 IdP·셀프 가입을 허용한 환경이면 공격자 계정 확보가 쉬움(BleepingComputer) |
| 03 | 피해자 비밀번호·MFA·상호작용 **불필요** | 대상 사용자명만 알면 realm 관리자를 포함한 어떤 로컬 사용자로도 로그인 |

### 예외 · 제약

- **PoC 경로**: `reset credentials`(비밀번호 찾기) 활성 + 브라우저 플로우의 `Username Form` 단계가 있는 구성에서 재현(dinosn PoC README, 랩 측정).
- **커뮤니티 재현 의견**(Bugzilla 2572646 댓글 3, 2026-12-19): `Username Form`+`Password Form`으로 구성했을 때만 재현됐고, **2FA가 설정되어 있으면 우회되지 않는다**고 주장합니다. **벤더가 확인한 내용이 아닙니다(미확인).**
- **배포별 차이**: 인증 워크플로·IdP·계정 연결·커스텀 설정에 따라 자동화 가능성이 달라집니다(BleepingComputer).

### 영향

- **중앙 SSO 연쇄 피해**: Keycloak 계정 하나가 뚫리면 연결된 여러 앱·서비스에 피해자 권한으로 접근할 수 있습니다.
- **realm 관리자 탈취**: 인증 설정 변경, 사용자 관리, 권한 변경이 가능해 realm의 기밀성·무결성 전체가 침해될 수 있습니다(Red Hat: "complete compromise of realm confidentiality and integrity").
- CVSS 영향도: 기밀성 High · 무결성 High · 가용성 None (`S:C` Scope Changed).

### 악용 · 로그 한계

- **확인된 야생 악용 없음**: CCB Belgium "No exploitation in the wild has been confirmed."(2026-12-20) · CISA KEV 목록 미등재(카탈로그 버전 2026.12.18 기준) · CISA ADP SSVC `exploitation: none`(2026-12-18 기록) · EPSS 약 1%(0.01479, 75번째 백분위).
- **조사 중인 의심 사건**: BleepingComputer(2026-12-20 22:53 ET, 2026-12-21 KST)는 *"incident responders are investigating cyberattacks where the Keycloak vulnerability is suspected to have provided initial access"*라고 전하며, **Keycloak 로깅의 한계로 조사자들이 취약점이 침해에 쓰였는지 결론짓기 어렵다**고 덧붙였습니다. 확인된 악용과 구분해 표기해야 합니다.
- 2026-12-17 Hacker News 게시물은 활성 악용을 주장했지만 **근거가 없었고 제목이 수정**됐습니다(BleepingComputer).
- CCB는 패치가 **과거 침해를 되돌리지는 못한다**며 모니터링·탐지 역량 강화를 권고했습니다.

## 5. 영향 버전과 고정 버전

| 구분 | 내용 |
| --- | --- |
| 영향(upstream) | **Keycloak 26.8.2** — 전체 영향 버전 범위는 릴리스 노트에 확정되지 않음(CERT-EU · CCB) |
| 영향(Red Hat) | **Red Hat build of Keycloak 26.4 · 26.6** · **Red Hat Single Sign-On (RHSSO) 7.6** |
| 고정(upstream) | **Keycloak 26.8.3** (2026-12-15) |
| 고정(Red Hat) | **RH build 26.4.19** · **RH build 26.6.10** · **RHSSO 7.6.15** (Errata: RHSA-2026:115616·115617·115627·115628·115635~115641 등) |
| 수정 커밋 | `af9472e700d3d63fef7aa6cbebf183c7a19e2890` (PR #56300) — CVE-2026-114461도 함께 수정 |
| 이슈 | keycloak/keycloak **#56244** — 라벨 `severity/critical`, `release/26.8.3`, `release/26.4.19`, `release/26.6.10` |
| 주의 | 2026-12-21 GitHub 이슈 댓글에서 **26.6.10 아티팩트(Docker image·Maven Central) 게시 시점**을 묻는 글이 있습니다. 적용 전 배포 저장소에서 실제 게시 여부를 확인하세요. |
| 참고 | PoC README는 affected를 "26.8.2 이하 · Red Hat build 26.4.18 이하 · RHSSO 7.6.14 이하"로 적고 있으나, 공식 권고는 상위 전체 범위를 확정하지 않았습니다. |

## 6. 실무 3분 점검 · 조치

1. **버전 확인 → 12/15 패치 즉시 적용**
   - `Keycloak 26.8.3` · `RH build of Keycloak 26.4.19 / 26.6.10` · `RHSSO 7.6.15` 이상인지 확인합니다.
   - `docker ps --format '{{.Image}}' | grep -iE 'keycloak|sso'` · Helm/Operator라면 이미지 태그·차트 버전을 확인합니다.
2. **외부 IdP 브로커링 · 비밀번호 찾기 설정 확인** (Admin console → Realm settings → Login / Identity providers, 또는 `SELECT name, enabled FROM identity_provider;`)
   - 패치 전 임시 완화로 **취약 realm의 외부 IdP·identity brokering 비활성화 + 기존 인증 세션 무효화**가 Bugzilla 댓글(12-16)에서 제안됐습니다. **커뮤니티 제안이며 Red Hat 공식 완화책이 아닙니다.** Red Hat은 "완화책이 없거나 기준(사용 편의·적용 범위·안정성)을 충족하지 못한다"고 밝혔습니다.
   - 같은 이유로 **'비밀번호 찾기(Forgot password / reset credentials)' 비활성화**를 제안하는 댓글도 있습니다(GitHub #56244, 12-21). 역시 커뮤니티 제안입니다.
3. **패치 후 과거 침해 흔적 점검**
   - 접근 로그: `/realms/{realm}/broker/after-post-broker-login` 재생, `/login-actions/reset-credentials` 호출.
   - 이벤트 로그: `RESET_PASSWORD` 이벤트(특히 존재하지 않는/무작위 사용자명), broker 로그인 이벤트.
   - **로깅 한계**: BleepingComputer가 전한 것처럼 Keycloak 로그만으로 침해 여부를 확정하기 어렵습니다. CCB 권고대로 **아웃오브밴드 모니터링을 강화**하고, 패치는 과거 침해를 되돌리지 못한다는 점을 전제로 조사하세요.

## 7. 읽기 전용 점검 스크립트 — `check_keycloak_idp_bypass.sh`

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/92_keycloak_idp_bypass_cve_2026_127227/check_keycloak_idp_bypass.sh
bash check_keycloak_idp_bypass.sh --self-test                 # 자체 점검 23건
bash check_keycloak_idp_bypass.sh --dir ./deploy --dir ./keycloak-config
bash check_keycloak_idp_bypass.sh --dir . --log ./logs/access.log --json
```

- **읽기 전용**: 파일을 수정하지 않고, 어디에도 전송하지 않습니다. 512KB 이하 텍스트 파일만 읽고 일치 줄은 120자까지만 출력합니다.
- **검사 항목**
  - `kc.version_vulnerable` — Keycloak/RHBK/RHSSO 이미지·차트 버전이 고정 버전(26.8.3 · RH 26.4.19/26.6.10 · RHSSO 7.6.15)보다 낮음
  - `kc.version_unpinned` — `:latest` 등 고정되지 않은 태그
  - `kc.version_fixed` / `kc.version_unrecognized` — 고정 버전 이상(INFO) / 판별 불가(INFO)
  - `kc.idp_provider_configured` · `kc.idp_brokering_list` — 외부 IdP(`providerId`, `identityProviders`) 브로커링 설정 = 발동 조건
  - `kc.reset_password_enabled` — `resetPasswordAllowed: true` = PoC 재현 경로 단서
  - `kc.events_disabled` — `eventsEnabled: false` = 사후 추적이 어려운 설정
  - `kc.log_post_broker_endpoint` · `kc.log_reset_password_event` · `kc.log_reset_credentials` — `--log` 로 준 로그에서 완료 URL 재생·비밀번호 재설정 흔적
- **종료 코드**: 0 = WARN/FAIL 없음, 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류.
- **한계**: 정적 패턴 검사입니다. 실제 취약점 재현·동적 요청 테스트·침투 검증은 하지 않으며, `eventsEnabled: false`여도 이벤트 저장소(DB 등)를 직접 조회하지는 않습니다.

## 8. 출처

| 날짜 | 매체 | 제목 / 링크 |
| --- | --- | --- |
| 2026-12-15 | Red Hat Customer Portal | CVE-2026-127227 — https://access.redhat.com/security/cve/cve-2026-127227 |
| 2026-11-12(보고) | Red Hat Bugzilla | 2572646 — keycloak: Account takeover via reusable post-broker login completion state in identity brokering — https://bugzilla.redhat.com/show_bug.cgi?id=2572646 |
| 2026-12-15 | Keycloak | Keycloak 26.8.3 released — https://www.keycloak.org/2026/12/keycloak-2683-released · 릴리스 https://github.com/keycloak/keycloak/releases/tag/26.8.3 |
| 2026-12-15 | keycloak/keycloak GitHub | Issue #56244 [CVE-2026-127227] Account takeover in 26.8.2: post-broker login flag is not bound to the user who completed it — https://github.com/keycloak/keycloak/issues/56244 · PR #56300 · 커밋 https://github.com/keycloak/keycloak/commit/af9472e700d3d63fef7aa6cbebf183c7a19e2890 |
| 2026-12-15 | GitHub Advisory | GHSA-rhfc-r2wr-85hh — https://github.com/advisories/GHSA-rhfc-r2wr-85hh · CVE 레코드 https://www.cve.org/CVERecord?id=CVE-2026-127227 · NVD https://nvd.nist.gov/vuln/detail/CVE-2026-127227 |
| 2026-12-17 | CERT-EU | Security Advisory 2026-029 — Critical Vulnerability in Keycloak — https://www.cert.europa.eu/publications/security-advisories/2026-029/ |
| 2026-12-18 | NCSC-NL | NCSC-2026-0593 — https://advisories.ncsc.nl/2026/ncsc-2026-0593.html |
| 2026-12-18 | Beazley Labs | BSL-A1272 — Critical Authentication Bypass Vulnerability in Keycloak (CVE-2026-127227) — https://labs.beazley.security/advisories/BSL-A1272 |
| 2026-12-20 | CCB Belgium | Warning: Critical Keycloak Authentication Bypass Leading to Account Takeover (CVE-2026-127227, CVSS 9.6), Patch Immediately! — https://ccb.belgium.be/advisories/warning-critical-keycloak-authentication-bypass-leading-account-takeover-cve-2026-127227 |
| 2026-12-20 22:53 ET (12-21 KST) | BleepingComputer | Critical Keycloak flaw reportedly exploited to hijack accounts — https://www.bleepingcomputer.com/news/security/critical-keycloak-flaw-reportedly-exploited-to-hijack-accounts/ |
| — | dinosn/CVE-2026-127227 | PoC·랩 검증 README — https://github.com/dinosn/CVE-2026-127227 · 첫 수동 가이드 https://github.com/Snizi/CVE-2026-127227-Exploitation-Guide |
| 2026-12-21 | Rescana | Keycloak CVE-2026-127227 업데이트 정리(CISA KEV·ADP SSVC·EPSS 확인) — https://www.rescana.com/post/keycloak-cve-2026-127227-identity-brokering-account-takeover-upgrade-now |
| 2026-12-15 | Rapid7 DB | CVE-2026-127227 — https://www.rapid7.com/db/vulnerabilities/cve-2026-127227/ |

- 공식·보도 화면 캡처는 2026-12-21 KST에 수집해 `shots/`에 두었습니다(외부 스크린샷 서비스로 캡처한 화면, 브라우저 미사용).
- **뉴스픽 파트너스**: 이번 편은 브라우저 미사용 제약으로 뉴스픽 파트너스 연동을 확인하지 않았습니다(해외 오픈소스 단독 건이라 국내 뉴스픽 기사가 없을 가능성이 높음). 공식 단축 링크가 없어 뉴스픽 안내 문구를 넣지 않았습니다.

## 9. 확인 · 미확인 요약

- **확인**: CVE-2026-127227 · CVSS 3.1 9.6 Critical · CWE-841 · 11-12 Red Hat 보고 · 12-15 공개·패치(26.8.3 · RH build 26.4.19/26.6.10 · RHSSO 7.6.15) · 공개 PoC 및 수동 exploitation guide 존재(dinosn·Snizi) · 공격자 본인 계정 + 피해자 사용자명으로 realm 관리자까지 로그인 가능 · 피해자 비밀번호·MFA·상호작용 불필요 · 완료 플래그가 사용자와 바인딩되지 않은 결함(CWE-841) · 연결된 여러 앱·서비스로 확산 · CCB "확인된 야생 악용 없음" · CISA KEV 미등재 · CISA ADP SSVC `exploitation: none` · 침해대응팀이 초기 침투 의심 사건 조사 중이나 로깅 한계로 확정 어려움.
- **미확인**: 실제 야생 악용 여부·규모·공격자 정체, 상위 Keycloak의 전체 영향 버전 범위(26.8.2만 명시), PoC 재현 조건(`Username Form` 단계·`reset credentials`·2FA 우회 불가)의 보편성(커뮤니티 의견), 26.6.10 아티팩트 게시 시점, `first-broker-login` 경로의 PoC 실증.

## 10. 이 폴더의 파일

| 파일 | 설명 |
| --- | --- |
| `README.md` / `README_en.md` | 국문·영문 정리본 |
| `check_keycloak_idp_bypass.sh` | 읽기 전용 점검 스크립트 (`--self-test` 23/23 · `--json`) |
| `slides/` | 카드뉴스 7장(1080×1350, 1·3번 MP4) + `threads_cover.png` |
| `caption.txt` | 인스타그램 캡션 (498자, 해시태그 5개) |
| `threads.txt` | Threads 3타래 원고 |
