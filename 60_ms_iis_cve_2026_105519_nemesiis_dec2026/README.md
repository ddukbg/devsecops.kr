# Microsoft IIS 연쇄 제로데이 — `CVE-2026-105519` + NemesIIS `CVE-2026-142748` (2026-12-11)

[English](README_en.md)

2026-12-10, 마이크로소프트가 IIS 비정기(OOB) 보안 업데이트를 냈습니다. 이틀 전 정기 패치(12-08)에서 고친 **NemesIIS**(`CVE-2026-142748`)와는 **다른 취약점**이고, 둘 다 실제 악용이 확인돼 CISA KEV에 올랐습니다. 확인 기준 **2026-12-11 06:00 KST**.

> **요약하면 두 개를 모두 설치하고 재부팅을 끝내야 하며, 클래식 ASP.NET 서버라면 machineKey 로테이션과 웹셸 점검까지 해야 합니다.** Microsoft는 "재부팅이 끝나기 전에는 보호되지 않는다"고 안내합니다.

## 한눈에

| 항목 | `CVE-2026-105519` | NemesIIS `CVE-2026-142748` |
| --- | --- | --- |
| 패치 | **2026-12-10 비정기(OOB)** Windows 누적 업데이트 | **2026-12-08** .NET Framework 보안 업데이트 |
| CVSS 3.1 | 8.1 (`AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:H`) | 9.8 (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`) |
| CWE | `CWE-41` Improper Resolution of Path Equivalence | `CWE-94` Improper Control of Generation of Code |
| 원인 | IIS가 요청 경로를 같은 파일로 판정하는 규칙 불일치 | ASP.NET 동적 컴파일 소스에 요청 경로가 그대로 들어감 |
| 발동 조건 | **ASP.NET Forms 인증 + 구성 기반 접근 제한**을 쓰는 엔드포인트 | **클래식 ASP.NET(.NET Framework)** — 기본 `web.config`도 조건 충족, WinSxS 캐리어 aspx 필요 |
| 인증 | 불필요 | 불필요 |
| 임팩트 | 접근 제한 우회 → 민감정보 노출·보호 기능 접근·DoS·RCE | 요청 한 번으로 임의 코드 실행(앱 풀 계정 권한) |
| KEV | 2026-12-10 등재, 조치 마감 **12-13** | 2026-12-09 등재, 조치 마감 **12-12** |
| 공개 PoC | 공개 후 악용(MSRC `E:F` 기능 수준 익스플로잇 코드) | VulnCheck 루트코즈 분석 + 기본 PoC(12-08), Searchlight 전체 분석(12-09) |

## 1) 무슨 일이 있었나

- **12-08**: 정기 패치에서 `CVE-2026-142748`(NemesIIS) 수정. Searchlight Cyber의 Adam Kues가 12-02 보고. 클래식 ASP.NET의 동적 컴파일 파이프라인 코드 주입(CWE-94), CVSS 9.8.
- **12-09**: Huntress가 실제 악용 관측(최초 요청이 공개 PoC와 마커 값만 달랐음). CISA가 KEV에 등재(마감 12-12).
- **12-10**: 마이크로소프트가 `CVE-2026-105519` 비정기 업데이트 발표. "공개됐고 실제 악용 중"이라 정기 일정을 앞당겼다고 설명. CISA 경보와 KEV 등재(마감 12-13).
- **12-10 17:00 UTC**: Huntress 집계 **3,157대 / 약 2,863개 조직 / 1,641개 파트너**. 12-09 16:37 532대 → 21:00 1,579대 → 12-10 14:34 3,004대 → 17:00 3,157대. 15:40~15:50 UTC 10분 사이에 100대가 추가로 침해됐습니다.

## 2) 왜 뚫리는가

### NemesIIS — 파일명이 소스 주석으로 들어간다

ASP.NET은 페이지를 처음 요청받을 때 VB 소스로 생성하고, 그 소스에 **요청 경로에서 가져온 파일명을 주석으로** 넣습니다. 이 값이 이스케이프되지 않아 굽은 따옴표(U+201D 등)로 주석을 닫고 U+2028(줄 구분자)로 새 줄을 열면 공격자 코드가 생성 소스에 섞입니다.

통과를 돕는 세부 조건이 셋 있습니다.

1. **259자를 넘는 경로**는 프레임워크의 의심 경로 검사를 건너뜁니다.
2. **WinSxS의 압축 aspx**(`aspnet_webadmin…/default.aspx`)는 언어 선언이 없어 VB.NET으로 컴파일됩니다.
3. 삽입 코드는 **타입 초기화자**에서 실행돼, 요청이 500으로 끝나기 전에 이미 돌아갑니다.

요청 경로의 시작은 Huntress가 본 모든 사례에서 `/:",1)` 형태였습니다. IIS 로그에는 굽은 따옴표가 그대로 찍히고, URL 인코딩 형태(`%E2%80%9C…%E2%80%A8`)나 `aspnet_webadmin` 경로 접근도 같은 사슬의 일부입니다. 컴파일이 일어나면 `w3wp.exe`가 **`vbc.exe`를 두 번** 띄웁니다(Huntress 표본 91회 컴파일 → 182개 프로세스).

### `CVE-2026-105519` — 경로를 같은 파일로 보는 기준이 어긋난다

IIS가 요청 경로를 정규화해 접근 제한 규칙과 비교하는 과정에서 **경로 동등성 해석**(`CWE-41`)이 어긋나, 보호 대상이 아닌 요청으로 판정됩니다. 그래서 Forms 인증과 구성 기반 접근 제한으로 막아 둔 엔드포인트가 인증 없이 열립니다. 애플리케이션 구성에 따라 민감정보 노출, 보호 기능 접근, DoS, RCE까지 이어질 수 있습니다.

## 3) 발동 조건과 예외

| 구분 | 내용 |
| --- | --- |
| `CVE-2026-105519` 대상 | Windows의 IIS + **ASP.NET Forms 인증** + **구성 기반 접근 제한**(`authorization`/`location` 등) |
| `CVE-2026-105519` 예외 | Forms 인증이나 구성 기반 접근 제한을 쓰지 않는 사이트는 해당 조건이 성립하지 않음. 단 패치 대상에서 빠지는 것은 아님 |
| NemesIIS 대상 | 클래식 ASP.NET(.NET Framework 3.5 / 4.6.2 / 4.7~4.7.2 / 4.8 / 4.8.1), Windows Server 2012~2025 |
| NemesIIS 예외 | **ASP.NET Core는 해당 없음.** 레거시 경로 처리를 끈 구성(4.6.2 이상 타깃 등)은 조건이 달라짐 |
| 노출 확대 | Exchange(OWA), RD Web Access, WSUS, Citrix 포털, SharePoint처럼 IIS 위에서 도는 기본 애플리케이션도 범위. HTTPS·HTTP **둘 다** 공격 경로 |
| 권한 | 애플리케이션 풀 계정. 풀 설정에 따라 SYSTEM/NETWORK SERVICE |
| 야생 악용 | 두 건 모두 확인. 2026-12-11 기준 명명된 공격자 귀속은 없음 |

## 4) 실무 함정 세 가지

1. **패치가 두 개입니다.** Microsoft KB5143579는 "이 업데이트는 12-08 .NET Framework 누적 업데이트와 **별개**"라며 구성에 맞는 Windows·.NET Framework 업데이트를 **모두** 설치하라고 적습니다. 재부팅이 끝나야 적용됩니다.
2. **machineKey가 이미 새어 나갔다면 패치로 끝나지 않습니다.** 공격자는 `web.config`·`machine.config`의 명시 키와 `HKLM\SOFTWARE\Microsoft\ASP.NET\4.0.30319.0\AutoGenKeys`의 자동 생성 키를 찾습니다. 키가 있으면 ViewState·인증 쿠키를 위조해 패치 후에도 코드 실행·로그인 유지가 가능합니다. **.NET Framework 업데이트는 기존 키를 바꾸지 않습니다**(Field Effect). 로테이션 + 기존 세션 무효화 + IIS 재시작이 필요합니다.
3. **웹셸은 재시작으로 사라지지 않습니다.** Huntress는 `aspnet_client`·`system_web`·`Config`·`App_Start` 하위에 `_vti_<6hex>.aspx` 형태의 키드 웹셸이 떨어진 사례를 보고했습니다. 파일이므로 IIS를 재시작해도 남습니다. 같은 달 `http.sys` 키 유출(iis2bleed, `CVE-2026-145705`)도 12월 누적 업데이트에 포함되므로 함께 설치해야 합니다.

## 5) 지금 할 일

1. **패치**: 12-10 Windows OOB(KB5143579·KB5143583·KB5143584·KB5143580·KB5143581·KB5143582·KB5143578, 핫패치 KB5143587/5143588)와 12월 .NET Framework 누적 업데이트(KB5137287·5137295·5137290·5137289 등, OS·버전별로 다름)를 모두 설치합니다.
2. **재부팅 완료**를 확인합니다. RMM·패치 도구가 "설치됨"으로 표시해도 재부팅 대기면 보호되지 않습니다.
3. **우선순위**: 인터넷에 노출된 IIS(443·80 **모두**) → Exchange·SharePoint·RD Web Access·Citrix·WSUS → 내부 서버.
4. **점검**: 아래 스크립트로 버전·KB·재부팅 대기·machineKey 흔적·웹셸·로그 패턴을 확인합니다.
5. **침해 흔적이 있으면**: 네트워크에서 먼저 격리하고 IIS 로그와 `C:\Windows\TEMP\o_XXXXXX.txt`를 보존한 뒤 조사합니다. 패치·로테이션만으로는 이미 실행된 공격자를 내보내지 못합니다.
6. **임시 완화**(패치 대체 불가): Azure Front Door·Azure WAF 커스텀 규칙, Akamai·Cloudflare 룰, 노출된 관리 포털 VPN/allowlist 뒤로 이동, 호환되면 레거시 경로 처리 비활성화.

## 6) 읽기 전용 점검 스크립트

`check_iis_zeroday_2026_12.ps1` — 관리자 권한 없이도 대부분 항목을 읽습니다. 아무것도 변경하지 않습니다.

```powershell
# 판정 로직 자체 점검 (서버는 건드리지 않음)
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -SelfTest

# 실제 점검 (JSON 출력)
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -Json

# 웹 루트·로그 위치가 다를 때
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -WebRoot D:\sites -LogRoot D:\logs\LogFiles -LogDays 30
```

확인 항목: IIS 역할/서비스 → .NET Framework `Release`·`System.Web.dll` 버전 → OOB·.NET KB 설치 여부 → 재부팅 대기 플래그(CBS, WindowsUpdate, PendingFileRenameOperations) → AutoGenKeys·명시적 `validationKey` → `_vti_*.aspx` 웹셸 → IIS 로그의 `/:”,1)`·`%E2%80%A8`·`aspnet_webadmin`·`NEMESIIS-RCE` 패턴.

종료 코드: `0` 조치 완료/문제 없음, `1` 확인 필요(FAIL), `2` 점검 불가 항목(UNKNOWN).

> **검증 한계**: 이 저장소를 만든 Linux 환경에는 PowerShell 런타임이 없어 **스크립트를 실제로 실행하지 못했습니다.** 괄호·따옴표 정적 검사와 `-SelfTest` 케이스 구성을 마쳤으니, 운영 서버에 적용하기 전에 테스트 서버에서 `-SelfTest`와 일반 실행을 한 번 돌려 결과를 확인하십시오.

## 7) 확인하지 못한 것

- `CVE-2026-105519`의 정확한 경로 정규화 실패 지점(MSRC는 CWE-41만 명시, 기술 상세 비공개).
- 두 취약점의 동일 공격자 연관성. Microsoft는 초기 안내의 Defender 탐지명에 NemesIIS 흔적이 있었지만 이후 `Exploit:Win32/IISMemLeak.BT`로 교체했습니다. BleepingComputer 질의에 대한 답은 확인 시점까지 없습니다.
- 관리형 클라우드(IIS 기반 PaaS) 사업자별 영향 범위. 각 사업자 공지로 확인해야 합니다.
- Huntress 수치는 자사 고객 환경 텔레메트리이며 전 세계 피해 규모가 아닙니다.

## 8) 출처

- MSRC 블로그, "Customer guidance for the out-of-band IIS security update CVE-2026-105519" (2026-12-10)
- MSRC Security Update Guide: `CVE-2026-105519`, `CVE-2026-142748`
- Microsoft KB5143579 (2026-12-10 OOB) 및 KB5143580/5143583/5143584
- CISA 경보 "Critical Vulnerability Impacting ASP.NET and .NET Framework Requires Immediate Patching" (2026-12-10), CISA KEV 카탈로그(12-09·12-10 등재)
- Huntress, "Exploitation of NemesIIS (CVE-2026-142748) Targets IIS Servers Running ASP.NET" (Update #5, 2026-12-10 17:00 UTC)
- Field Effect (2026-12-09), Canadian Centre for Cyber Security AL26-030 (2026-12-09), Tenable FAQ (2026-12-09)
- BleepingComputer (2026-12-10)
