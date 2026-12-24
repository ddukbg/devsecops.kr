# PaperCut NG/MF AI 생성 다단계 제로데이 — 인터넷 노출 서버 표적 악용 (2026-12-25 기준)

[한국어](README.md) | [English](README_en.md)

**PaperCut NG/MF**가 2026-12-24 사전 공지를 내고, **인터넷에서 닿는 NG/MF 서버를 겨냥한 복잡한 AI 생성 다단계(multi-step) 공격**이 개발·사용되고 있으며 **표적 악용을 인지하고 있다**고 알렸습니다. 보안 인텔리전스 그룹과 **Anthropic 보안 연구팀**의 비공개 브리핑을 받은 내용이고, Anthropic 연구팀은 자체 탐지로 의심 활동을 포착해 **Claude로 잠재 익스플로잇을 식별하고 자체 연구실에서 재현**한 뒤 CVD(조정 취약점 공개) 정책으로 PaperCut에 제보했습니다. 패치 **26.0.8 · 25.0.15**는 **2026-12-29 08:00 KST(2026-12-28 23:00 UTC, 10:00 AM AEDT)** 에 동시 배포 예정입니다.

> 한 줄 요약: **인터넷에 열린 PaperCut NG/MF 서버는 지금 공격 표적입니다. 프린터 기능을 안 써도 위험하고, 리버스프록시도 보호가 아닙니다. 패치 전까지 외부 접근을 차단하고, IoC 8가지로 흔적을 확인하고, 12-29 08:00 KST 유지보수 창을 잡으세요.** 최신 26.0.7·25.0.14도 이번 패치에 포함되지 않습니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| **제품** | PaperCut NG / MF (Application Server, 셀프호스팅) |
| **공식 공지** | PaperCut 「Advance notice: PaperCut NG/MF security update scheduled for Tuesday, 29 December 2026」 — 2026-12-24 16:00 AEDT 게시, 2026-12-24 갱신 |
| **공격** | 인터넷에서 닿는 NG/MF 서버에 대한 **복잡한 AI 생성 다단계(multi-step) 공격** — 개발·사용 중이며 표적 악용(targeted exploitation) 인지 |
| **제보 경로** | Anthropic 보안 연구팀 자체 탐지 → Claude로 잠재 익스플로잇 식별 → 자체 연구실 재현 → CVD 정책으로 PaperCut에 제보 · 외부 보안 전문가·보안 인텔리전스 그룹 비공개 브리핑 |
| **패치** | **26.0.8 · 25.0.15** — **2026-12-29 08:00 KST**(2026-12-28 23:00 UTC) · in-product 「check for upgrades」로 배포 |
| **영향 범위** | 26.0.7 · 25.0.14 포함(최신이어도 다시 업그레이드) · 24 이하 백포트 불가 → 26.x 먼저 업그레이드 후 패치 |
| **무영향** | PaperCut **Hive · Pocket · Mobility Print · Print Deploy** (공지 FAQ: No) |
| **즉시 조치** | 인터넷 인바운드 전부 차단(리버스프록시 경유 포함) · IoC 확인 · 유지보수 창 준비 · 원격 관리는 VPN |
| **패치 후 경고** | 자동화 봇이 **24~48시간 안에** 패치를 리버스 엔지니어링·무기화할 수 있음 → 패치 당일 적용 |
| **미확인** | CVE 번호·기술 상세(패치와 함께 보안 권고에 공개) · 공격자 신원 · 실제 피해 서버 수 · 8월 공격과의 연관성 |
| **점검 스크립트** | 읽기 전용 `check_papercut_exposure.sh` (`--self-test` **31/31**, `--json`, 종료 코드 0/1/2, 네트워크 호출 없음) |
| **DM 키워드** | `PAPERCUT` |

## 1. 무슨 일 — PaperCut 공지 12-24

PaperCut 공식 사전 공지(2026-12-24) 기준입니다.

- **비공개 브리핑**: "We have received confidential briefings from security intelligence groups and Anthropic's security research lab, that complex AI generated multi-step attacks are currently being developed and used against PaperCut NG/MF. We are aware of targeted exploitation of servers that can be reached from the internet."
- **패치 일정**: 2026년 12월 29일 화요일 10:00 AM AEDT(**23:00 UTC 12월 28일** = **08:00 KST 12월 29일**)에 **26.0.8 · 25.0.15** 배포. in-product 「check for upgrades」 기능과 이 페이지에 연결되는 보안 권고로 제공. 일정이 바뀌면 공지 페이지에 게시.
- **지금 당장 할 세 가지 (공지)**:
  1. **인터넷에 노출된 서버를 지금 인터넷에서 분리** (수정이 나올 때까지).
  2. 이 페이지의 목록으로 **침해 흔적 확인**.
  3. 12월 29일 **업그레이드 준비** (유지보수 창 예약 등).
- **Anthropic Claude**: "Anthropic's security researchers, via their own detection mechanisms, became aware of problematic activity and investigated. With the assistance of Claude, they were able to identify potential exploits and reproduce them in their own lab environment. They provided this information to us under their Coordinated Vulnerability Disclosure (CVD) Policy." PaperCut은 외부 보안 전문가들과 함께 수정을 개발했고, AI 지원 탐색으로 공격 경로·인접 경계를 점검하고 있다고 밝혔습니다.
- **패치 후 24~48시간 경고**: "The industry is finding that within 24 to 48 hours automated bots are reverse engineering and weaponizing fixes."
- **두 번째 AI 지원 공격**: "We know this is the second significant AI-assisted attack targeting PaperCut in the past few months." 8월 공격과 동일 주체인지는 "PaperCut does not have any knowledge of, and has not been briefed on, the identity of the attackers."라고 밝혔습니다(미확인).
- **시점**: "It is likely that this attack is deliberately timed at this time of year to take advantage of low staffing."
- **CVE**: "We'll publish the details in the security bulletin with the release. The attack chain is sophisticated and complex, chaining multiple CVEs. We will also be disclosing additional CVEs that have been identified during the internal security uplift and perimeter and adjacency review." → 패치와 함께 공개 예정, 현재 **미공개**.

> **별건 구분**: 2026-12-10 PaperCut 보안 권고(CVE-2026-94182 등, 26.0.7·25.0.14에서 수정)와 2026-08 공격(CVE-2026-81578·CVE-2026-82078)은 **이번 사전 공지와 별개**입니다. 다만 이번 패치는 26.0.7·25.0.14를 포함하므로 "12-10 권고분으로 이미 올렸다"고 안전한 것이 아닙니다.

## 2. 타임라인 (2026-08 ~ 2026-12-29)

| 시각 (KST) | 무슨 일 |
| --- | --- |
| 2026-08-27 | PaperCut, 8월 보안 권고 게시 (CVE-2026-81578 인증 우회 · CVE-2026-82078 RCE) — **별건** |
| 2026-08-31 | GreyNoise 추적: 추정 러시아어권 공격자가 AI 에이전트(Codex + DeepSeek 모델)로 440개 이상 NG/MF 인스턴스 침해, 48개국 (GreyNoise 2026-09-09 · The Hacker News 2026-09-10) |
| 2026-12-10 | PaperCut 12월 보안 권고 — 26.0.7 · 25.0.14 등 (CVE-2026-94182 XML-RPC 부적절한 인가 9.3 등) — **별건** |
| 2026-12-24 16:00 AEDT (KST 14:00경) | PaperCut **사전 공지 게시** — AI 생성 다단계 공격·표적 악용 인지, 26.0.8·25.0.15 예고 |
| 2026-12-24 | BleepingComputer(08:02 ET) · The Hacker News 보도 |
| **2026-12-29 08:00** | **패치 26.0.8 · 25.0.15 배포 예정** (2026-12-28 23:00 UTC · 10:00 AM AEDT) |
| 패치 후 24~48시간 | 자동화 봇의 패치 리버스 엔지니어링·무기화 가능성 (공지 경고) |

## 3. Root cause — 왜 프린터 서버가 위험하고, 왜 지금 AI 다단계인가

- **PaperCut NG/MF는 사내 인쇄·복사·스캔을 관리하는 자바 웹 애플리케이션**입니다. 보통 도메인에 가입돼 사내 계정·파일·디렉터리와 연결되고, Windows에서는 SYSTEM 수준 권한으로 동작하는 경우가 많습니다(GreyNoise 2026-09). 그래서 인쇄 기능 하나가 뚫리면 회사 내부망으로 통하는 발판이 될 수 있습니다.
- **경계에 있는 제품이 표적**: 공지 FAQ는 "경계 게이트웨이, 네트워크 보안 제품, PaperCut NG/MF 같은 셀프호스팅 제품처럼 내외부 경계에 있는 제품이 활발히 표적이 된다"고 설명합니다.
- **왜 AI 다단계가 다른가**:
  - 공격 체인이 **여러 CVE를 연쇄**하는 정교한 구조입니다. 단일 취약점 패치 하나로 끝나지 않을 수 있습니다.
  - Anthropic은 **모델(Claude)로 잠재 익스플로잇을 식별하고 자기 연구실에서 재현**했다고 밝혔습니다. 8월 캠페인에서도 AI 에이전트가 취약 버전과 패치 버전을 비교(diff)해 익스플로잇을 만들고 자동화 파이프라인으로 대상을 넓힌 사례가 보고됐습니다(GreyNoise).
  - 패치가 나온 뒤 **24~48시간 안에 자동화 봇이 패치를 리버스 엔지니어링해 무기화**하는 속도전입니다. 그래서 PaperCut이 사전 공지로 유지보수 창을 미리 잡으라고 요청합니다.
- **리버스프록시·포트 변경은 보호가 아님**: 공지 FAQ — "We use a reverse proxy. Does that protect us? **Not on its own. If people can reach PaperCut through it from the internet, treat your server as public and block that access.**" / "Use a VPN, so that the server itself isn't open to the internet. **Hiding the address or changing the port doesn't protect it.**"

## 4. 영향 범위 (Who is exposed)

| 버전 · 환경 | 상태 | 할 일 |
| --- | --- | --- |
| **26.0.8 · 25.0.15** | 2026-12-29 08:00 KST 배포 예정 패치 | 패치 당일 적용 |
| **26.0.7 · 25.0.14** | **포함** — 최신이어도 다시 업그레이드 필요 ("Those versions don't include everything in the upcoming release.") | 26.0.8 / 25.0.15로 업그레이드 · 그 전까지 인터넷 차단 |
| **24 이하** | **백포트 불가** ("not technically feasible to backport the fixes to version 24 or earlier.") | 26.x로 먼저 업그레이드한 뒤 26.0.8 적용 (24.x는 2027 EOL) |
| **Hive · Pocket · Mobility Print · Print Deploy** | **무영향** (FAQ: "No.") | — |
| **인터넷에서 닿는 서버** | 표적 — 방화벽·포트포워딩·리버스프록시·로드밸런서·공개 서비스 포함 | 인터넷 인바운드 전부 차단 · 원격 관리는 VPN |
| **기능을 안 쓰는 서버** | "Not using a feature doesn't protect your server." | 동일하게 영향 |
| **내부망만 있는 서버** | 위험 낮지만 0 아님 — 8월에도 포트가 실수로 열린 고객 다수 · 내부자·학생·게스트·관리 안 된 기기와 같은 망이면 우선순위 | 네트워크·IT팀과 의도치 않은 노출부터 확인 |

## 5. IoC 8가지 — 이미 뚫렸는지 확인

PaperCut 공지 2026-12-24 「Indicators of compromise (IoC)」 원문 목록입니다.

| # | IoC | 원문 |
| --- | --- | --- |
| 01 | 모르는 PaperCut 관리자·사용자 계정 | PaperCut administrators or user accounts you don't recognize |
| 02 | 관리자 권한의 예상치 못한 변경 · 계정 생성 후 삭제된 앱 로그 | App log entries indicating accounts were created and later deleted, or unexpected changes to administrator rights |
| 03 | 팀이 하지 않은 스캔 액션·Site Server·설정 변경 | Scan actions, Site Servers or configuration changes that your team didn't make |
| 04 | 설치하지 않은 플러그인 (`[install dir]/server/lib-ext/`) | Plugin files you didn't install in `[install dir]/server/lib-ext/` |
| 05 | `server.log` 누락·잘림·수정 | A server.log file that is missing, cut short or edited |
| 06 | 원인 모를 서비스 재시작 | Unexplained service restarts |
| 07 | Application Server → 낯선 주소로의 아웃바운드 연결 | Network logs showing outbound connections from the Application Server to unfamiliar addresses |
| 08 | EDR·WAF·SIEM·IDS/IPS 알림 (PaperCut Application Server 관련) | Alerts from your endpoint protection or network monitoring tools (for example WAF, SIEM, IDS/IPS) that involve the PaperCut Application Server |

**침해가 의심되면 (공지 FAQ)**:
1. 현재 서버 백업을 보관합니다.
2. Application Server를 **완전히 초기화(wipe)하고 재설치**합니다.
3. **의심 활동이 탐지되기 이전의 깨끗한 백업**으로 복원합니다.
4. 조직의 보안 대응 절차를 가동합니다. PaperCut은 "개별 환경에 대한 가시성이 제한적이라 침해 서버의 전체 영향 범위를 확인·평가할 수 없다"고 밝혔습니다.

## 6. 패치 전후 체크리스트

| 시점 | 할 일 | 확인 방법 |
| --- | --- | --- |
| **지금 (패치 전)** | 인터넷 노출 확인 — 방화벽 규칙·포트포워딩·리버스프록시·로드밸런서·공개 서비스 | 네트워크·IT팀과 확인 |
| **지금** | 닿으면 **인바운드 전부 차단** (리버스프록시 통해서도 닿으면 차단) · 원격 관리는 VPN | 방화벽·리버스프록시 정책 |
| **지금** | IoC 8가지 확인 · EDR·SIEM·IDS/IPS 모니터링 활성화·최신 상태 확인 | 이 문서 5장 · `check_papercut_exposure.sh` |
| **지금** | `[install dir]/server/lib-ext/` 파일 목록 확인, `server/logs/server.log` 연속성 확인 | 담당자 확인 · 스크립트 |
| **지금** | 24 이하라면 26.x 업그레이드 계획 수립 (백포트 불가) | 관리 화면 About > Version info |
| **12-29 08:00 KST** | **26.0.8 · 25.0.15** 적용 (in-product check for upgrades) · 26.0.7·25.0.14도 포함 | About > Version info |
| **패치 후 24~48시간** | 패치를 리버스 엔지니어링한 봇 공격 가능 — 패치 당일 적용·차단 해제 시점 재점검 | 공지·보안 권고의 CVE·기술 상세 확인 |
| **패치 후** | 신규 CVE·보안 권고 원문 확인, 추가 IoC·완화책 반영 | PaperCut 공지 페이지 · 보안 권고 |

```bash
# 패치 전 서버에서 읽기 전용으로 현재 상태 점검
bash check_papercut_exposure.sh --path "/opt/PaperCut NG"
bash check_papercut_exposure.sh --path "/opt/PaperCut NG" --json
```

## 7. 점검 스크립트 — `check_papercut_exposure.sh`

로컬 PaperCut 설치 파일과 로컬 LISTEN 소켓 표(`/proc/net/tcp`, `/proc/net/tcp6`, 없으면 `lsof`)만 읽어 **아무것도 바꾸지 않고 네트워크 호출도 하지 않는** 읽기 전용 스크립트입니다. PaperCut을 공격하거나 설정을 변경하지 않습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/103_papercut_ai_zeroday_dec2026/check_papercut_exposure.sh
bash check_papercut_exposure.sh --self-test                  # 자체 점검 31건
bash check_papercut_exposure.sh --path "/opt/PaperCut NG"   # 기본 경로 자동 탐색도 지원
bash check_papercut_exposure.sh --path "/opt/PaperCut NG" --json
```

| 검사 | 내용 | 판정 |
| --- | --- | --- |
| 경로 | 기본 경로(`/opt/PaperCut NG`, `/opt/PaperCut MF`, `/Applications/...`, `C:\Program Files\...` 등) 또는 `--path` (`server/` 하위 구조 확인) | 없으면 exit 2 |
| 버전 | `server/version.txt` (`version-major/minor/patch`) 파싱 — 26.x는 26.0.8 미만, 25.x는 25.0.15 미만, 24 이하 별도 판정 | `PC-VERSION-UNPATCHED-26` · `PC-VERSION-UNPATCHED-25` · `PC-VERSION-LEGACY-24` (HIGH) / `PC-VERSION-PATCHED` |
| `server/lib-ext/` | 기본 DB 드라이버(`mssql-jdbc-*.jar`, `postgresql-*.jar`, `mysql-connector*.jar`, `mariadb-java-client*.jar`, `ojdbc*.jar`, `sqlite-jdbc*.jar`)·`ext-payment-gateway-version.txt` 외 파일 목록 | `PC-LIBEXT-REVIEW` (WARN, 직접 설치한 것인지 수동 확인) |
| `server.log` | `server/logs/server.log`(또는 `server/server.log`) 존재·크기·마지막 개행·첫/마지막 타임스탬프 역행 | `PC-LOG-MISSING` · `PC-LOG-EMPTY` · `PC-LOG-SHORT` · `PC-LOG-TRUNCATED` · `PC-LOG-EDITED` (WARN) / `PC-LOG-OK` |
| 포트 | 9191(HTTP) · 9192(HTTPS) · 9193(device RPC) · 9195(HTTPS, 항상 수신) 로컬 LISTEN 주소 | `0.0.0.0`/`::`는 `PC-PORT-EXPOSED` (HIGH — 방화벽 확인 필요), 특정 주소는 `PC-PORT-LISTEN` (WARN), 루프백은 INFO |

- 출력: `[HIGH]`/`[WARN]`/`[OK]`/`[INFO]` 텍스트 또는 `--json`, `--quiet`는 텍스트 출력 생략 · 종료 코드 **0**(조치 불필요) / **1**(조치 필요) / **2**(판정 불가 — 경로·버전·포트 확인 실패).
- 한계: 로컬 파일과 로컬 소켓만 봅니다. **방화벽·리버스프록시·클라우드 보안그룹의 실제 인터넷 노출은 확인하지 못합니다.** 관리 화면의 관리자 계정·로그·스캔 액션·Site Server 이력은 직접 확인해야 합니다. 버전 파일이 없거나 별도 경로에 있으면 `--path`와 관리 화면 About > Version info를 대조하세요.

## 8. 확인 / 미확인

- **확인 (2026-12-25 06:10~06:15 KST 직접 조회, 원문 캡처는 `slides/`·저장소 외부 참고)**: PaperCut 공지 2026-12-24 원문(Summary, Okay so what's happening, What to do now, IoC, FAQ, Updates) · BleepingComputer 2026-12-24 · The Hacker News 2026-12-24 · PaperCut 12-10 보안 권고 · GreyNoise 2026-09-09 · PaperCut 「Firewall Ports used by NG & MF」(2026-12-09) · 「How to check PaperCut NG/MF component version numbers」.
- **확인 사실**: 26.0.8·25.0.15 예고(2026-12-29 08:00 KST) · 26.0.7·25.0.14 포함 · 24 이하 백포트 불가 · Hive·Pocket·Mobility Print·Print Deploy 무영향 · 리버스프록시 단독 보호 아님 · VPN 권장 · IoC 8항목 · 침해 의심 시 초기화·재설치·깨끗한 백업 복원 · 패치 후 24~48시간 봇 무기화 경고 · Anthropic Claude 식별·연구실 재현·CVD 제보.
- **미확인**: CVE 번호·기술 상세(패치와 함께 공개) · 공격자 신원(8월 공격과 동일 여부 포함 PaperCut도 모른다고 밝힘) · 실제 피해 서버 수 · 공격 성공률 · 특정 국가·조직 표적 여부 · PoC·익스플로잇 공개 여부 · 국내 노출 규모.
- **근거 등급**: 공지 원문을 1차 출처로, 언론 보도는 교차 확인용으로만 표기했습니다. 패치·운영 판단은 소속 조직의 보안 정책을 따르세요.

## 9. 출처

- PaperCut, 「Advance notice: PaperCut NG/MF security update scheduled for Tuesday, 29 December 2026」 (2026-12-24 게시, Last updated December 24, 2026) — https://www.papercut.com/kb/Main/advance-notice-papercut-ng-mf-security-update-scheduled-for-tuesday-29-december-2026/
- BleepingComputer, 「PaperCut NG, MF servers targeted in AI-assisted zero-day attacks」 (Bill Toulas, 2026-12-24) — https://www.bleepingcomputer.com/news/security/papercut-ng-mf-servers-targeted-in-ai-assisted-zero-day-attacks/
- The Hacker News, 「PaperCut Warns of Active Exploitation of Multiple Unpatched Flaws in Internet-Facing NG/MF Servers」 (Ravie Lakshmanan, 2026-12-24) — https://thehackernews.com/2026/12/papercut-warns-of-ai-generated-attacks.html
- PaperCut, 「PaperCut NG/MF Security Bulletin (10 Dec 2026)」 — https://www.papercut.com/kb/Main/security-bulletin-dec-2026/
- GreyNoise, 「Agents Gone Wild: An AI-Orchestrated Global Campaign Against PaperCut NG/MF」 (2026-09-09) — https://www.greynoise.io/blog/ai-orchestrated-campaign-against-papercut-ng-mf
- PaperCut, 「Firewall Ports used by NG & MF」 (Last updated 2026-12-09) — https://www.papercut.com/kb/Main/FirewallPorts/
- PaperCut, 「How to check PaperCut NG/MF component version numbers」 (Last updated 2026-12-09) — https://www.papercut.com/kb/Main/how-to-check-version-numbers/
- PaperCut, 「Important Log Files to Check」 (Last updated 2026-12-09) — https://www.papercut.com/kb/Main/ImportantLogsToCheck/
