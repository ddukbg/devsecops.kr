# 파워쉘 취약점 떴다고요? 지금 확인할 버전은 따로 — Microsoft PowerShell 취약점 4건 팩트체크 (2026-12-27)

[한국어](README.md) | [English](README_en.md)

2026-12-26~27 사이에 "마이크로소프트 파워쉘 취약점이 떴다"는 요약 페이지가 돌면서 다시 화제가 됐습니다. 확인해 보면 **새 제로데이가 아닙니다**. 2026-12-08(미국 시간)에 공개·패치된 PowerShell 취약점 4건이 **CVE.org 기록 갱신(12-22)과 NVD 기록 갱신(12-27)** 으로 집계 사이트에 다시 노출된 것이고, **CISA KEV 미등재 · MSRC Exploited No · 공개 PoC 없음**입니다. 지금 보이는 혼선은 "Active KEV" 뱃지를 잘못 단 제3자 사이트(wasteland.me)와, 같은 취약점에 **NVD 9.8 vs Microsoft 8.8** 로 갈린 점수 때문입니다.

> 한 줄 요약: **12월 8일에 이미 고친 PowerShell 취약점 4건이 12월 27일 NVD 기록 갱신으로 다시 목록에 올라온 것입니다. 악용 정황·KEV 등재·공개 PoC는 없고, 확인할 것은 두 가지 파워쉘의 버전과 Windows 누적 업데이트(KB)뿐입니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 무엇 | Microsoft PowerShell 취약점 4건 — PowerShell 7.6·7.7 (`pwsh`) · Windows PowerShell 5.1 (`powershell.exe`) |
| 언제 공개됐나 | **2026-12-08**(MSRC, 미 서부 기준 / KST 12-09 01:00) · 10월분 1건(CVE-2026-83578)은 2026-10-13 |
| 왜 다시 보이나 | 12-22 CVE.org 기록 갱신 → 12-27 03:24 UTC(12:24 KST) NVD 기록 갱신 → 집계 사이트·요약 페이지 재노출 |
| 악용 여부 | MSRC Exploited **No** · Publicly disclosed **No** · Exploitation Less Likely · **CISA KEV 4건 모두 미등재** · 공개 PoC 없음 |
| 점수 (CVE-2026-142658) | Microsoft CNA **8.8 High (UI:R)** vs **NVD 9.8 Critical (UI:N)** — 차이는 `UI:N` vs `UI:R` 한 항목 |
| PowerShell 7 고정 | **7.6.11** (7.6대) · **7.7.1** (7.7대) — 2026-12-08 GitHub 릴리스 · Windows·macOS·Linux 모두 해당 |
| Windows PowerShell 고정 | Windows 12월 누적 업데이트 — 예: Windows 11 24H2·25H2·26H2 **KB5135566**(빌드 10.0.26100.10248 등) |
| 확인 방법 | `pwsh --version`(7.6.11 / 7.7.1 이상) · Windows 업데이트 KB 목록 |
| 점검 스크립트 | [check_powershell_cve.sh](check_powershell_cve.sh) — 읽기 전용·네트워크 없음, `--self-test` 40/40 |
| 팩트체크·출처 | [sources.md](sources.md) (2026-12-27 교차검증) |
| DM 키워드 | `PWSH` |

## 취약점 4건

| CVE | 제품 | 유형 (CWE) | CVSS 3.1 | 공개일 (MSRC) | 고정 |
| --- | --- | --- | --- | --- | --- |
| **CVE-2026-142658** | PowerShell 7.6 · 7.7 (`pwsh`) | 입력 검증 실패 (CWE-1287) · RCE | **8.8 High (UI:R)** / **NVD 9.8 Critical (UI:N)** | 2026-12-08 | **7.6.11** · **7.7.1** |
| **CVE-2026-125567** | Windows PowerShell 5.1 (`powershell.exe`) | 힙 기반 버퍼 오버플로우 (CWE-122) · RCE | 8.8 High (UI:R) | 2026-12-08 | Windows 12월 누적 업데이트 |
| **CVE-2026-125558** | Windows PowerShell 5.1 | 힙 기반 버퍼 오버플로우 (CWE-122) · RCE | 8.8 High (UI:R) | 2026-12-08 | Windows 12월 누적 업데이트 |
| **CVE-2026-83578** | Windows PowerShell 5.1 | 정수 언더플로 (CWE-191/190/122) · RCE | **9.8 Critical (UI:N)** | **2026-10-13** | Windows 10월 누적 업데이트 |

- MSRC 등급은 4건 모두 **Important**, Exploited **No**, Publicly disclosed **No**, Exploitability **Exploitation Less Likely**.
- 같은 12월 PowerShell 7 묶음(7.6.11·7.7.1)에는 **CVE-2026-142659**(EoP, TOCTOU 경쟁 조건, 8.8) · **CVE-2026-141674**(보안 기능 우회, 8.8) · **CVE-2026-142657**(PowerShell.PlatyPS 코드 인젝션, 1.0.0~1.0.3 → 1.0.4)도 함께 패치됐습니다.

### 타임라인 (KST)

| 시점 | 사건 |
| --- | --- |
| 2026-12-08 (미 서부) / 12-09 01:00 KST | MSRC 공개(2026-Dec) · PowerShell `v7.6.11`·`v7.7.1` GitHub 릴리스 · Windows 12월 누적 업데이트 |
| 2026-12-08 18:23 UTC | NVD 최초 게재 (CVE-2026-142658) |
| 2026-12-22 15:55~16:05 UTC | CVE.org(CNA Microsoft) 기록 갱신 — 142658 · 125567 · 125558 |
| 2026-12-26 | wasteland.me가 "⚡ Active KEV" 뱃지로 재게시 — 같은 글 본문에는 "not in the CISA Known Exploited Vulnerabilities catalog" |
| **2026-12-27 03:24 UTC = 12:24 KST** | **NVD `lastModified` 갱신** (상태 Analyzed) |
| 2026-12-27 | cvedato · MetaDefender · dawnsentry 등 집계 페이지 재노출 |
| (검색) 12-26~27 | **새 PowerShell CVE·제로데이 없음** — 검색 결과는 ManageEngine ADManager Plus의 PowerShell 명령 주입, Vim `ps1.vim` 등 Microsoft PowerShell 자체 취약점이 아님 |

## "Active KEV" 뱃지는 오탐 — 공식 피드로 확인

CISA 공식 KEV JSON 피드(`catalogVersion 2026.12.23`, `count 1867`)를 직접 내려받아 파싱한 결과, **4개 CVE 모두 카탈로그에 없습니다**.

- wasteland.me/intel/CVE-2026-142658 (12-26): 상단 뱃지 `ACTIVE KEV` ↔ 같은 글 본문 "The CVE is **not** in the CISA Known Exploited Vulnerabilities catalog".
- MSRC: `exploited: No` · `publiclyDisclosed: No` · Exploitation Less Likely · Temporal `E:U`.
- CISA ADP SSVC (12-08): Exploitation **none** · Automatable **no** · Technical impact **total**.
- FIRST EPSS (12-26 기준): 142658 **1.75%** · 125567·125558 0.93% · 83578 1.06%.
- 공식 카탈로그와 집계 사이트 뱃지가 다르면 **공식이 기준**입니다.

## 9.8 vs 8.8 — 다른 건 한 칸뿐

| 출처 | 점수 | 벡터 |
| --- | --- | --- |
| **NVD (Primary)** | **9.8 CRITICAL** | `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` |
| **Microsoft (CNA)** | **8.8 HIGH** (temporal 7.7) | `CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:U/C:H/I:H/A:H/E:U/RL:O/RC:C` |

- 차이는 **`UI:N`(사용자 조작 불필요) vs `UI:R`(사용자 조작 필요)** 한 항목뿐입니다. 나머지 `AV:N·AC:L·PR:N·S:U·C:H·I:H·A:H` 는 같습니다.
- 125567·125558은 양쪽 모두 8.8, 83578은 양쪽 모두 9.8로 차이가 없습니다.

## 두 개의 파워쉘 · 고정 버전 · KB

### PowerShell 7 (`pwsh`) — CVE-2026-142658 (+ 142659 · 141674)

- 영향: **7.6 < 7.6.11**, **7.7 < 7.7.1** — Windows·macOS·Linux 모두 해당
- 고정: **7.6.11** / **7.7.1** (2026-12-08 GitHub 릴리스, Microsoft Update로도 배포)
- 확인: `pwsh --version` (또는 `$PSVersionTable.PSVersion`)
- 7.4·7.5는 이번 CVE 영향 버전 목록에 없습니다(스크립트는 INFO로만 안내).

### Windows PowerShell 5.1 (`powershell.exe`) — 12월분 (CVE-2026-125567 · 125558)

| 대상 | KB | 고정 빌드 |
| --- | --- | --- |
| Windows 11 24H2 · 25H2 · 26H2 | KB5135566 (hotpatch KB5135659) | 10.0.26100.10248 / 26200.10248 / 26300.10248 (hotpatch .10185) |
| Windows 11 26H1 | KB5135564 | 10.0.28000.3779 |
| Windows Server 2025 | KB5134635 (hotpatch KB5134633) | 10.0.26100.34029 (hotpatch 33917) |
| Windows Server 2022 | KB5133464 | 10.0.20348.6016 |
| Windows 10 21H2 · 22H2 | KB5134642 | 10.0.19044.7940 / 19045.7940 |
| Windows 10 1809 · Server 2019 | KB5134640 | 10.0.17763.9623 |
| Windows 10 1607 · Server 2016 | KB5134786 | 10.0.14393.9782 |

- Windows 11 23H2(22631)는 12월 목록에 없습니다(10월 83578 목록에는 있음).
- hotpatch(KB5135659·KB5134633)는 빌드가 누적 업데이트보다 낮게 표시되므로 스크립트가 별도 INFO로 처리합니다.

### Windows PowerShell 10월분 (CVE-2026-83578)

| 대상 | KB | 고정 빌드 |
| --- | --- | --- |
| Windows 11 24H2 · 25H2 · 26H2 | KB5127648 | 10.0.26100.9711 / 26200.9711 / 26300.9711 |
| Windows 11 26H1 | KB5127646 | 10.0.28000.3231 |
| Windows 11 23H2 | KB5126653 | 10.0.22631.7652 |
| Windows Server 2025 | KB5126646 | 10.0.26100.33650 |
| Windows Server 2022 | KB5126655 | 10.0.20348.5761 |
| Windows 10 21H2 · 22H2 | KB5126657 | 10.0.19044.7807 / 19045.7807 |
| Windows 10 1809 · Server 2019 | KB5126651 | 10.0.17763.9376 |
| Windows 10 1607 · Server 2016 | KB5126868 | 10.0.14393.9612 |
| Windows Server 2012 R2 / 2012 | KB5126836 / KB5126835 | 6.3.9600.23470 / 6.2.9200.26434 |

## 발동 조건 (MSRC FAQ 원문 기준)

- **CVE-2026-125567 / 125558 (Windows PowerShell 5.1)** — MSRC FAQ: *"An attacker could provide a specially crafted binary log file and convince a user to import it using Windows PowerShell. Successful exploitation could execute code with the permissions of the user processing the file."* → 사용자 조작 필요(UI:R), 사용자 권한으로 코드 실행. 신뢰할 수 없는 로그·첨부를 PowerShell로 가져오게 유도하는 시나리오입니다.
- **CVE-2026-142658 (PowerShell 7)** — MSRC 요약: *"Improper input validation in Microsoft PowerShell allows an unauthorized attacker to execute code over a network."* · 벡터 UI:R. **MSRC FAQ(구체적 공격 시나리오)가 게시돼 있지 않아 미확인으로 표기합니다.**
- **CVE-2026-83578 (Windows PowerShell, 10월)** — MSRC FAQ: *"An unauthenticated attacker could exploit this vulnerability by sending a specially crafted packet to an affected service over the network. ... No authentication or user interaction is required."* → UI:N · 9.8, 10월 13일 패치.

## 확인 · 미확인 (2026-12-27 기준)

**확인**
- 12-08 공개 · PowerShell 7.6.11·7.7.1 및 Windows 12월 누적 업데이트로 수정 완료.
- MSRC Exploited No · 공개 PoC 없음 · CISA KEV(2026.12.23, 1,867건) 4건 모두 미등재.
- 영향 범위: PowerShell 7.6·7.7, Windows PowerShell 내장(5.1), 10월분 83578.
- NVD 기록 갱신: 2026-12-27 03:24 UTC (상태 Analyzed) — 변경 내용 자체는 공개 API로 확인 불가.

**미확인**
- CVE-2026-142658의 구체적 공격 경로(MSRC FAQ 없음), binary log file의 세부 형식·트리거.
- CVE-2026-83578의 "affected service" 세부(MS 공개 자료 없음).
- 실제 악용·제로데이 정황.

## 오늘 점검

1. **PowerShell 7** — `pwsh --version` → 7.6대면 **7.6.11 이상**, 7.7대면 **7.7.1 이상**인지 확인.
2. **Windows PowerShell** — Windows 업데이트 기록에서 12월 누적 업데이트(KB5135566 등) 설치 여부 확인.
3. **조작된 바이너리 로그 파일을 가져오지 않기** — Windows PowerShell로 import하는 파일은 출처가 분명한 것만.

```bash
# 읽기 전용·네트워크 없음 — 로컬 pwsh 버전과 Windows 빌드 번호만 확인
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/115_ms_powershell_dec2026/check_powershell_cve.sh
bash check_powershell_cve.sh --self-test      # 자체 점검 40건
bash check_powershell_cve.sh                  # 종료 코드 0(이상 없음) / 1(HIGH) / 2(옵션 오류)
bash check_powershell_cve.sh --print-kb       # KB 표 출력
bash check_powershell_cve.sh --win-build 10.0.26100.10000   # Windows 빌드 직접 지정
```

- 옵션: `--root DIR` · `--win-build 10.0.26100.10000` · `--json` · `--quiet` · `--print-kb` · `--no-exec` · `--no-path` · `--no-win`
- Windows 빌드 자동 감지: WSL에서 `cmd.exe /c ver` (없으면 안내문)
- 검사 ID: `PWSH-VULN-142658` · `PWSH-OK` · `PWSH-OTHER-BRANCH` · `WINPS-VULN-83578` · `WINPS-VULN-125567` · `WINPS-HOTPATCH-RANGE` · `WINPS-SERVER-RANGE` · `WINPS-OK` · `WINPS-UNKNOWN`

## 출처

- 교차검증 표·주장별 판정: [sources.md](sources.md)
- MSRC: https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142658 · https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125567 · https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125558 · https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-83578
- NVD: https://nvd.nist.gov/vuln/detail/CVE-2026-142658 (NVD 9.8 · CNA 8.8)
- CVE.org: https://www.cve.org/CVERecord?id=CVE-2026-142658
- PowerShell Advisory: https://github.com/PowerShell/Announcements/tree/main/pwsh/2026/12 (CVE-2026-142658.md · 142659 · 141674 · 142657)
- PowerShell 릴리스: https://github.com/PowerShell/PowerShell/releases/tag/v7.6.11 · https://github.com/PowerShell/PowerShell/releases/tag/v7.7.1
- CISA KEV 피드: https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json (catalogVersion 2026.12.23, count 1867)
- FIRST EPSS: https://api.first.org/data/v1/epss?cve=CVE-2026-142658 (2026-12-26)
- 보조(모순 사례·집계): https://wasteland.me/intel/CVE-2026-142658 · https://cvedato.com/cve/CVE-2026-142658 · https://tri.opswat.com/vulnerabilities/CVE-2026-83578 · https://dawnsentry.com/cve/microsoft-powershell/
- GHSA: https://github.com/advisories/GHSA-qg5r-v5w2-75m5 (125567) · https://github.com/advisories/GHSA-283v-gp77-xx2v (PlatyPS 142657)

## 슬라이드 구성 (9장 · 1080×1350 · 1·2번 MP4)

| 장 | 번호 | 제목 | 내용 |
| --- | --- | --- | --- |
| [1](slides/slide_01_cover.mp4) ([PNG](slides/slide_01_cover.png)) | 표지 | 파워쉘 취약점 떴다고요? / 지금 확인할 버전은 따로 있어요 | MSRC 142658 페이지 블러 배경 · `Microsoft PowerShell` · 3칼럼(7.6.11·7.7.1 / 12월 KB / 악용 정황 없음) |
| [2](slides/slide_02_timeline.mp4) ([PNG](slides/slide_02_timeline.png)) | 01 / TIMELINE | 오늘 새로 뜬 취약점이 아니에요 | 12.08 MSRC 공개·패치 배포 → 12.22 CVE.org 기록 갱신 → 12.27 NVD 재분석·재노출 |
| [3](slides/slide_03_kev_check.png) | 02 / KEV CHECK | Active KEV 뱃지는 오탐이에요 | wasteland.me 뱃지 캡처 ↔ 본문 "not in CISA KEV" · CISA KEV 4건 모두 미등재 · SSVC none · EPSS 1.75% |
| [4](slides/slide_04_two_powershells.png) | 03 / 두 개의 파워쉘 | 파워쉘은 두 개, 패치도 따로예요 | PowerShell 7.6·7.7 / Windows PowerShell 5.1 / 10월 83578 |
| [5](slides/slide_05_score_gap.png) | 04 / 점수 차이 | 9.8과 8.8, 다른 건 한 칸뿐 | NVD 9.8(UI:N) vs Microsoft 8.8(UI:R) + NVD 페이지 점수 행 캡처 |
| [6](slides/slide_06_exploit_condition.png) | 05 / 발동 조건 | 터지는 조건은 이거예요 | Windows PowerShell 12월 · PowerShell 7 12월 · Windows PowerShell 10월 — MSRC FAQ 기준 |
| [7](slides/slide_07_confirm_unknown.png) | 06 / 확인 · 미확인 | 지금 어디까지 확인됐나 | 확인 3줄 / 미확인 3줄 |
| [8](slides/slide_08_today_check.png) | 07 / 오늘 점검 | 지금 버전과 KB만 확인하면 돼요 | `pwsh --version` · Windows 업데이트 KB · 조작된 바이너리 로그 파일 import 금지 |
| [9](slides/slide_09_script_dm.png) | 08 / 점검 스크립트 · DM | 한 줄로 점검하고 DM 받기 | `check_powershell_cve.sh` 40/40 · `PWSH` · GitHub 경로 |

## DM

인스타그램 게시물 댓글에 **`PWSH`** 를 남기면 이 정리본과 점검 스크립트를 DM으로 보내드려요.
