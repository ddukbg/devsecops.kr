# Fortinet FortiManager·FortiAnalyzer + Palo Alto PAN-OS 동시 CISA KEV — `CVE-2026-147577` · `CVE-2026-0342` (2026-12-11)

[English](README_en.md)

2026-12-09에 두 방화벽·관리 장비 벤더가 각각 권고를 냈고, 다음 날인 **12-10 CISA KEV 카탈로그(2026.12.10, 1,825건)에 두 건이 함께 올랐습니다**. 같은 날 KEV에는 JetBrains TeamCity(`CVE-2026-136858`)와 Microsoft Windows IIS(`CVE-2026-105519`)도 등재됐습니다. 확인 기준 **2026-12-11 08:30 KST**.

> **요약**: Fortinet은 **7.6.8 / 8.0.1~8.0.2**를 **7.6.9 / 8.0.3**으로 올려야 하고 **가상 패치가 없습니다**. PAN-OS는 **SAML 인증 프로필을 쓰는 장비만** 해당하며, 일부 브랜치의 고정 버전이 **12-16 예정**이라 그전에는 Threat Prevention 시그니처나 SAML 프로필 교체로 막아야 합니다.

## 한눈에

| 항목 | Fortinet `CVE-2026-147577` | Palo Alto `CVE-2026-0342` |
| --- | --- | --- |
| 권고 | FG-IR-26-290 (2026-12-09) | PAN-OS 보안 권고 (2026-12-09 발행, 12-10 갱신) |
| CVSS | **9.6** Critical (v3.1, `E:F`) | **8.3** High (CVSS-B / CVSS-BT) |
| CWE | `CWE-287` Improper Authentication | `CWE-347` Improper Verification of Cryptographic Signature |
| 대상 | FortiManager·FortiAnalyzer (+ Cloud) **7.6.8 · 8.0.1~8.0.2** (7.2·7.4 비영향) | **SAML 인증 프로필이 활성 서비스에 연결된** PA-Series·VM-Series·Panorama. Cloud NGFW 비영향 |
| 인증 | 불필요 | 불필요 |
| 결과 | 관리자 명령 실행 | DoS(재부팅·유지보수 모드), 방화벽에서 내부 서비스로 비인가 요청 |
| 야생 악용 | **FortiManager에서 관측**(벤더 확인) | **공격 시도 확인**(벤더 "exploit attempts on unpatched devices") |
| KEV | 2026-12-10 등재 · 마감 **12-13** | 2026-12-10 등재 · 마감 **12-24** |
| 고정 | 7.6.9+ / 8.0.3+ · **가상 패치 없음** | 브랜치별(아래 표) · 일부 **12-16 예정** |

일부 매체는 Fortinet 점수를 9.8로 적기도 하지만, Fortinet 권고와 ENISA EUVD 기준은 **9.6**입니다.

## 1) 무슨 일이 있었나

- **12-09**: Fortinet이 FG-IR-26-290 공개. 관리 인터페이스 인증 우회(`CWE-287`)이며 **이미 야생에서 악용 중**이라고 밝혔습니다. 같은 날 Palo Alto Networks도 PAN-OS SAML 서명 검증 결함 권고를 냈습니다.
- **12-10**: CISA가 두 건을 KEV에 등재. Fortinet 마감 **12-13**, PAN-OS 마감 **12-24**입니다.
- **12-10**: Palo Alto Networks가 권고를 갱신하며 11.1.6-h43의 ETA를 제거(출시 완료)하고, Threat ID의 SSL 복호화 요구 범위를 명확히 했습니다.
- **악용 규모·공격자 귀속은 두 벤더 모두 공개하지 않았습니다.**

## 2) Fortinet — 관리 인터페이스 인증 우회

관리자 로그인 검사를 통과하지 않은 HTTP/HTTPS 요청이 관리자 명령으로 처리됩니다. Fortinet은 **FortiManager에서의 야생 악용**을 확인했고, 다음 IoC를 공개했습니다.

| 항목 | 값 |
| --- | --- |
| 흔적 파일 | `/tmp/a_auth_keys.bak` |
| 확인 명령 | `diagnose system filesystem list tmp` |
| 공격자 IP | `166.88.100.226` · `13.193.195.208` · `96.126.191.254` · `107.149.105.246` |

**영향 버전**

| 제품 | 영향 | 조치 |
| --- | --- | --- |
| FortiManager / FortiManager Cloud 8.0 | 8.0.1 ~ 8.0.2 | 8.0.3 이상 |
| FortiManager / FortiManager Cloud 7.6 | 7.6.8 | 7.6.9 이상 |
| FortiAnalyzer / FortiAnalyzer Cloud 8.0 | 8.0.1 ~ 8.0.2 | 8.0.3 이상 |
| FortiAnalyzer / FortiAnalyzer Cloud 7.6 | 7.6.8 | 7.6.9 이상 |
| 7.4 · 7.2 브랜치 | 해당 없음 | — |

**임시 완화** (업그레이드 전)

1. FortiManager에 `local-in-policy`로 관리자 접속 허용 IP만 남깁니다.
2. **모든** 관리자 계정에 `trusted hosts`를 설정합니다. Fortinet은 "관리자 한 명이라도 제한을 풀어 두면 관리 인터페이스가 열린 모든 인터페이스에서 접속 시도를 받는다"고 경고합니다.
3. HTTP·HTTPS 관리 인터페이스를 끕니다.

**실무 함정**

- 흔적 파일이 없다고 침해가 아닌 것은 아닙니다. Fortinet은 파일 존재만 IoC로 제시했고, 부재를 무결의 근거로 들지 않았습니다.
- 업그레이드는 취약점만 막습니다. **이미 실행된 명령과 바뀐 설정은 남습니다.** 관리 콘솔이 뚫리면 관리 중인 FortiGate 정책까지 바뀔 수 있으니 최근 정책 푸시 이력과 관리자 계정을 함께 봐야 합니다.
- Censys는 12-08 스캔에서 공개 인터넷에 닿는 FortiManager·FortiAnalyzer 호스트를 **3,065대**로 셌습니다. 노출 포트 기준이며 취약 여부나 침해와는 다릅니다.

## 3) Palo Alto — SAML 서명 검증 결함

조작된 SAML 응답을 서명 검증 없이 받아들여, 인증 없이 **DoS**를 일으키거나 **방화벽이 내부 서비스로 요청을 보내게** 만들 수 있습니다. 반복 시도가 쌓이면 방화벽이 **재부팅 후 유지보수 모드**로 들어갑니다.

**노출 조건** — 아래를 모두 만족해야 합니다.

1. SAML 인증 프로필이 설정돼 있음 (`Device > Authentication Profile`, TYPE=SAML)
2. 그 프로필이 활성 서비스나 인터페이스에 연결돼 있음
   - GlobalProtect Portal(Clientless VPN 포함) / Gateway
   - 방화벽 관리 인터페이스 인증 설정
   - Captive Portal(User-ID Authentication Portal)
   - 인증 정책 규칙
   - Panorama 관리 접속

**해당 없음**: Cloud NGFW, SAML 프로필을 쓰지 않는 환경.

**고정 버전** (2026-12-11 기준)

| 브랜치 | 고정 버전 |
| --- | --- |
| 12.2 | 12.2.4-h5 이상 |
| 12.1 | 12.1.10-h7 · 12.1.11-h1 이상 (12.1.4-h16 · 12.1.7-h16은 12-16 예정) |
| 11.2 | 11.2.7-h26 · 11.2.16-h4 이상 (11.2.4-h26 · 11.2.10-h20 · 11.2.13-h7은 12-16 예정) |
| 11.1 | 11.1.6-h43 · 11.1.16-h8 이상 (11.1.4-h41 · 11.1.7-h15 · 11.1.10-h39 · 11.1.13-h19는 12-16 예정) |
| 10.2 | 10.2.10-h46 · 10.2.18-h16 이상 (10.2.7-h42 · 10.2.13-h30 · 10.2.16-h15는 12-16 예정) |
| Prisma Access | 12.1.10-h7 / 11.2.7-h26 / 10.2.10-h46 — 기본 취약점 프로파일로 완화, 필요 시 지원팀에 업그레이드 요청 |

**패치 전 완화**

- Threat Prevention 구독이 있으면 **Threat ID 510056 · 510059 · 510060**을 켭니다(Applications and Threats content **9183-10399** 이상). GlobalProtect Portal·Gateway·Clientless VPN은 SSL 복호화 없이 적용되지만, **Captive Portal은 이 시그니처로 보호되지 않습니다.**
- SAML 프로필을 다른 인증 방식으로 교체합니다. GlobalProtect Portal·Gateway, 관리 인터페이스, Captive Portal, 인증 정책 규칙을 모두 바꿔야 합니다.
- 관리 인터페이스와 Captive Portal 접근을 신뢰 IP로 제한하면 위험이 줄지만, **부분 완화**입니다.
- ATP Plus + PAN-OS 12.2.4 이상은 Frontier Virtual Patching으로 12-05부터 사전 커버리지를 받았습니다.

## 4) 점검

**FortiManager CLI**

```
get system status
diagnose system filesystem list tmp
show system admin
show system interface
```

버전, 흔적 파일, 관리자별 `trusted hosts`, 인터페이스별 `allowaccess`의 `http`/`https` 허용 여부를 봅니다.

**PAN-OS**

```
show system info
```

`sw-version`과 `app-version`을 확인하고, GUI에서 `Device > Authentication Profile`(TYPE=SAML), `Device > Setup > Management`(관리 인증 설정), `Network > GlobalProtect > Portals/Gateways`(인증 프로필), `Device > Content Updates`(9183-10399 이상)를 봅니다. 재부팅·유지보수 모드 이력은 System 로그와 관리자 접속 기록을 함께 확인합니다.

**읽기 전용 점검 스크립트**

```
./check_fw_kev_2026_12.sh --self-test                       # 26/26
./check_fw_kev_2026_12.sh --versions versions.txt           # 버전 판정
./check_fw_kev_2026_12.sh --targets targets.txt --timeout 3 # 관리 포트 도달 확인
./check_fw_kev_2026_12.sh --logs ./logs                     # IoC 문자열 검색
```

`versions.txt`는 `panos 11.2.7-h21`처럼 한 줄에 하나, `targets.txt`는 `host` 또는 `host:port`(기본 443)입니다. 스크립트는 설정을 바꾸지 않고 장비에 명령을 보내지도 않습니다. 로그에서 IoC가 발견되면 종료 코드 1로 끝납니다.

## 5) 미확인

- 두 건의 악용 규모, 공격자 귀속, 악용 시작 시점.
- FortiAnalyzer에서의 실제 악용 여부(Fortinet은 FortiManager만 언급).
- PAN-OS 공격이 실제 침해로 이어졌는지, 어떤 내부 서비스가 도달 가능한지.

## 6) 출처

- CISA KEV 카탈로그 2026.12.10 — <https://www.cisa.gov/known-exploited-vulnerabilities-catalog> (JSON: <https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json>)
- Fortinet PSIRT FG-IR-26-290 — <https://www.fortiguard.com/psirt/FG-IR-26-290>
- Palo Alto Networks 보안 권고 — <https://security.paloaltonetworks.com/CVE-2026-0342>
- BleepingComputer 2026-12-10 (Fortinet · PAN-OS) · The Hacker News 2026-12-10 · CSO Online 2026-12-11 · Cyber Security News 2026-12-09 (Censys 3,065대)
- ENISA EUVD `EUVD-2026-152089`(Fortinet CVSS 9.6)
