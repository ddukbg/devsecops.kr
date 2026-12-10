# Google Chrome `CVE-2026-134401` — Variations 입력 검증 결함, 샌드박스 밖 코드 실행 (2026-12-10)

[English](README_en.md)

2026-11-23 구글이 **보안 수정 1건만** 담아 배포한 Chrome Stable `158.0.8127.88/.89` 업데이트입니다. 결함은 `Variations` 구성 요소의 입력 검증(CWE-20)이고, 조작된 HTML 페이지를 여는 것만으로 **샌드박스 밖**에서 코드가 실행될 수 있다고 CVE 레코드가 설명합니다. CISA-ADP가 채운 CVSS v3.1 점수는 **9.6(CRITICAL)** 입니다. 확인 기준일 **2026-12-10 10:30 KST**.

> **실제 악용은 확인되지 않았습니다.** CISA SSVC `Exploitation: none`, CISA KEV 카탈로그(2026-12-10 조회, 1,821건)에도 없습니다. 공개된 것은 **전송 계층 폴백을 재현한 랩**까지이고, 코드 실행 단계는 그 랩도 증명하지 않았습니다. 구글은 취약 코드 위치와 세부 발동 조건을 비공개로 두고 있습니다(Chromium 이슈 554051967 접근 제한).

## 한눈에

| 항목 | 내용 |
| --- | --- |
| CVE | `CVE-2026-134401` (CNA: Chrome) |
| 유형 | Variations 부적절한 입력 검증 → 샌드박스 외부 임의 코드 실행 |
| CWE | `CWE-20` Improper Input Validation |
| 심각도 | Chromium `Critical` · CISA-ADP **CVSS v3.1 9.6** |
| 벡터 | `CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:C/C:H/I:H/A:H` |
| 공격 조건 | 인증 불필요, 사용자 상호작용 필요(조작된 페이지 열람) |
| 제보 | 구글 내부, 2026-08-28 |
| 패치 | 2026-11-23 Stable `158.0.8127.88/.89` (Win/Mac), `158.0.8127.88` (Linux) |
| 실제 악용 | **미확인** (SSVC `none`, KEV 미등재) |
| 공개 PoC | 코드 실행 PoC **없음**. 전송 폴백 재현 랩은 공개(2026-11-24) |

## 1) 무슨 일이 있었나

- **2026-11-23**, Chrome Releases에 Stable 채널 업데이트가 올라왔습니다. Windows·macOS `158.0.8127.88/.89`, Linux `158.0.8127.88`이고, **수정 1건**만 담은 릴리스입니다.
- 같은 날 Extended Stable은 `156.0.8078.114`, Android는 `158.0.8127.92`로 함께 올라갔습니다.
- CVE 레코드(CNA: Chrome, 11-23 갱신)의 설명은 이렇습니다. *"Google Chrome 158.0.8127.88 이전의 Variations에서 부적절한 입력 검증으로, 원격 공격자가 조작된 HTML 페이지를 통해 샌드박스 밖에서 임의 코드를 실행할 수 있다."*
- 구글이 자체 발견해 **2026-08-28**에 보고했고, 포상금 대상 목록에는 없습니다(내부 발견).
- 구글은 "대다수 사용자가 수정 버전으로 올라갈 때까지 버그 상세와 링크 접근을 제한할 수 있다"고 밝혔고, 실제로 Chromium 이슈 `554051967`은 접근이 막혀 있습니다.

### Variations가 뭔가

Chrome은 새 기능을 전 사용자에게 한 번에 켜지 않습니다. 사용자 일부에게 먼저 켜 보고 설정값을 조정하면서 배포하는데(필드 트라이얼), **어떤 기능과 설정을 어느 그룹에 적용할지 정하는 구성 요소가 Variations**입니다. 브라우저를 통째로 업데이트하지 않고도 기능을 원격에서 켜고 끌 수 있게 해 주는 통로입니다.

그 설정 파일을 **seed**라고 부르고, Chrome은 평소 이 seed를 HTTPS로 받아옵니다.

## 2) 공개 재현 랩이 짚은 지점 — 평문 HTTP 폴백

2026-11-24, 구글과 무관한 **abraxas** 계정이 차분 랩(differential lab)을 공개했습니다. 고정한 Chrome for Testing 두 빌드(`158.0.8127.36` 취약 / `158.0.8127.88` 패치)를 같은 조건에 놓고 프로필 상태를 비교하는 방식입니다.

- 취약 빌드의 `VariationsService::MaybeRetryOverHTTP()`는 **HTTPS seed 요청이 실패하면 같은 요청을 평문 HTTP로 즉시 재시도**하고, 돌아온 응답을 seed 저장소에 넣었습니다. 이 처리는 렌더러가 아니라 **브라우저 프로세스**에서, 즉 **샌드박스 밖**에서 일어납니다.
- 패치 빌드는 이 재시도를 새 기능 플래그 `kVariationsHttpFallback` 뒤로 옮겼고, **기본값이 꺼짐**입니다. 랩의 기록에서 패치 빌드는 270초 동안 평문 요청을 한 번도 보내지 않았습니다.
- 랩이 증명한 것은 **전송 폴백이 실제로 일어나고 브라우저가 그 응답을 seed로 받아들인다**는 것까지입니다. 서명 위조는 하지 않았고(Chrome의 테스트용 `--accept-empty-variations-seed-signature` 스위치를 사용), **익스플로잇 페이로드도, 코드 실행도 보여주지 않았습니다.** 랩 스스로 "크래프트된 HTML 페이지 단계는 이 랩의 범위 밖"이라고 적어 두었습니다.

그래서 정리하면 이렇습니다.

| 구분 | 상태 |
| --- | --- |
| 평문 HTTP 폴백 동작 | **공개 랩에서 재현됨**, 패치로 제거됨 |
| 서명 위조 | 증명되지 않음 (랩도 시도하지 않음) |
| 코드 실행(샌드박스 탈출) | **공개 PoC 없음** — 구글 평가와 CVE 설명 단계 |
| 실제 악용 | **미확인** (KEV 미등재) |

## 3) 발동 조건 — 두 가지가 함께 맞아야 합니다

1. **조작된 HTML 페이지를 Chrome으로 연다.** 인증도 사전 권한도 필요 없고, 사용자가 한 번 클릭하면 됩니다(`UI:R`). CVE 설명이 밝힌 조건은 여기까지입니다.
2. **그 전에 HTTPS seed 요청이 실패해야 한다.** 공개 랩이 확인한 조건이고, 호스트 와이파이·프록시·방화벽처럼 `clientservices.googleapis.com` HTTPS 요청을 막거나 끊는 위치에 있는 공격자가 만들 수 있습니다.

두 조건이 함께 맞지 않으면 원격에서 그냥 뚫리는 형태가 아닙니다. **그래서 지금 대규모 스캔으로 터지는 유형은 아니지만**, 패치 전 빌드가 남아 있는 조직에서는 1-day 구간이 열려 있다고 보는 게 맞습니다. 패치와 동시에 상세가 묶여 있고, 재현 랩까지 공개됐기 때문입니다.

## 4) 버전과 조치

### 채널별 패치 버전

| 채널 | 플랫폼 | 취약 | 패치 |
| --- | --- | --- | --- |
| Stable | Windows / macOS | `158.0.8127.88` 미만 | `158.0.8127.88` / `.89` |
| Stable | Linux | `158.0.8127.88` 미만 | `158.0.8127.88` |
| Extended Stable | Windows / macOS | `156.0.8078.114` 미만 | `156.0.8078.114` |
| Android | Chrome | `158.0.8127.92` 미만 | `158.0.8127.92` |

- **재시작이 핵심입니다.** Chrome은 업데이트를 내려받아도 브라우저를 다시 시작해야 적용됩니다. 며칠씩 창을 닫지 않는 사용자는 "업데이트 있음" 표시만 달고 취약한 상태로 계속 씁니다.
- **iOS는 이 CVE의 패치 목록이 아닙니다.** 같은 날 나온 iOS `158.0.8127.86` 공지에는 보안 수정 내역이 없습니다.
- **Chromium 기반 브라우저는 각자 확인해야 합니다.** Edge·네이버 웨일·Brave·Opera·Vivaldi와 Chromium을 내장한 Electron 앱은 개발사 일정대로 별도 패치됩니다. Chrome 공지만으로는 해당 제품의 영향 여부를 알 수 없습니다.
- **리눅스 배포판 패키지**는 배포판 보안 권고의 고정 버전을 따릅니다(예: Debian은 `156.0.8078.114` 계열 보안 리비전).

### 기업 환경

- 자산 관리·패치 관리 도구로 `158.0.8127.88` 미만 Chrome을 먼저 목록화합니다.
- Chrome 정책으로 재시작을 강제할 수 있습니다.
  - `RelaunchNotification`: `1` = 재시작 권장 알림, `2` = 재시작 **필요** 알림(알림 기간이 지나면 강제 재시작)
  - `RelaunchNotificationPeriod`: 알림 기간(ms). 설정하지 않으면 **7일(604,800,000ms)**, 최소 3,600,000ms
  - `RelaunchWindow`: 재시작이 일어날 시간대(예: 23:30부터 240분)
- 위 값 그대로 쓴 예시 파일: [`relaunch_notification_policy.json`](relaunch_notification_policy.json) (24시간 알림 후 23:30부터 240분 사이 재시작)
- 정책은 `chrome://policy`에서 **Reload policies** 후 `OK` 상태와 값을 확인합니다.

## 5) 점검 스크립트 (읽기 전용)

`check_chrome_version.sh` — 설치된 Chrome·Chromium·Edge·Whale·Brave 바이너리 버전을 읽어 패치 기준과 비교합니다. 브라우저를 실행해 페이지를 열지 않고, 설정을 바꾸지도 않습니다.

```bash
# 판정 로직만 확인 (시스템을 건드리지 않음)
bash check_chrome_version.sh --self-test          # 12/12

# 설치된 브라우저 자동 탐색
bash check_chrome_version.sh

# 특정 바이너리·버전 문자열만 확인
bash check_chrome_version.sh --browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
bash check_chrome_version.sh --version-string "158.0.8127.86"
bash check_chrome_version.sh --csv
```

- 종료 코드: `0` 전부 패치됨, `1` 확인 필요(취약 또는 채널 확인 필요), `2` 사용법 오류·판정 불가
- 마지막 구성 요소까지 비교합니다. `158.0.8127.86`은 취약, `158.0.8127.88`은 패치입니다.
- **158 미만 버전은 Extended Stable 기준(`156.0.8078.114`)으로 따로 판정**합니다. 기준을 넘으면 "Extended Stable 기준 충족 · Stable 채널이면 업데이트 필요"로 알려 줍니다. 채널은 버전 문자열만으로 알 수 없기 때문입니다.
- 바이너리를 찾지 못하면 `--version-string`에 `chrome://settings/help` 값이나 `google-chrome --version` 출력을 그대로 넣어 확인하세요.

## 6) 사내에서 볼 세 가지

1. **브라우저 인벤토리와 채널** — 같은 Chrome이라도 Stable·Extended Stable·베타가 섞여 있으면 기준 버전이 다릅니다. 자산 목록에 채널을 같이 저장해 두어야 다음 긴급 패치 때 바로 필터링됩니다.
2. **재시작까지 봤는지** — "업데이트 배포 완료"는 "패치 적용"이 아닙니다. `chrome://policy`의 `RelaunchNotification` 상태와 실제 실행 중 버전을 함께 봐야 합니다.
3. **Chromium 내장 앱** — Electron 기반 사내 앱, 자동화용 헤드리스 브라우저, 스크린샷·PDF 렌더링 워커는 Chrome 업데이트로 함께 올라가지 않습니다. 신뢰할 수 없는 페이지를 렌더링하는 워커일수록 별도로 버전을 고정·확인하세요.

## 참고 자료

- Chrome Releases, "Stable Channel Update for Desktop" (2026-11-23) — https://chromereleases.googleblog.com/2026/11/stable-channel-update-for-desktop_01734282054.html
- Chrome Releases, "Extended Stable Update for Desktop" (2026-11-23) — https://chromereleases.googleblog.com/2026/11/extended-stable-update-for-desktop_01590513949.html
- CVE-2026-134401 CNA 레코드 — https://www.cve.org/CVERecord?id=CVE-2026-134401
- Chromium 이슈 554051967 (접근 제한) — https://issues.chromium.org/issues/554051967
- 이스트시큐리티 ESRC, "구글 크롬, 샌드박스 외부 코드 실행 취약점(CVE-2026-134401) 긴급 업데이트 권고" (2026-11-25) — https://www.estsecurity.com/public/security-info/column/view/1209056
- 알약 블로그 동일 권고 — https://blog.alyac.co.kr/5798
- CISA KEV 카탈로그 — https://www.cisa.gov/known-exploited-vulnerabilities-catalog
- 공개 재현 랩 abraxas (2026-11-24) — https://github.com/abraxas/cve-2026-134401-chrome-variations-http-seed
- ThreatWire, "Chrome CVE-2026-134401: HTTP seed fallback PoC, not a sandbox escape" (2026-11-26) — https://www.threatwire.tech/news/chrome-cve-2026-134401-public-poc-shows-http-seed-fallback-not-sandbox-escape
- Chrome Enterprise, RelaunchNotification — https://chromeenterprise.google/policies/relaunch-notification/
- Chrome Enterprise, RelaunchNotificationPeriod — https://chromeenterprise.google/policies/relaunch-notification-period/
- Chrome Enterprise 도움말, "Notify users to restart to apply pending updates" — https://support.google.com/chrome/a/answer/7679871

### 확인된 것 / 확인되지 않은 것

| 구분 | 항목 |
| --- | --- |
| 확인 | 패치 버전 4종(Stable Win/Mac·Linux, Extended Stable, Android), CVSS 9.6과 벡터, CWE-20, 제보일 08-28, SSVC `none`, KEV 미등재(12-10 직접 조회), 평문 HTTP 폴백 재현 랩 |
| **미확인** | 실제 악용 사례, 코드 실행까지 가는 공개 PoC, 취약 코드 위치·세부 트리거 조건, 이 CVE로 인한 피해 조직 |
