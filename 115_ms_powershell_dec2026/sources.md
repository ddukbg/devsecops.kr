# 115편 `PWSH` — 마이크로소프트 PowerShell 취약점: 팩트체크 · 출처 정리

- 조사 시각: 2026-12-27 14:40~15:05 KST (모든 수치는 이 시점에 직접 조회)
- 작업 폴더: `downloads/post_115_ms_powershell_20261227/`
- 원본 증거(JSON·스크린샷): 같은 폴더 `raw/` (kev.json, nvd_*.json, msrc_*.json, ap_*.json, epss.json, *_raw.png)
- 상태: **발행 완료** (2026-12-27 22:50~23:00 KST 지연 발행 — 인스타그램·Threads 3타래·GitHub `115_ms_powershell_dec2026`·DM 키워드 `PWSH` 등록)

---

## 0. 한 줄 결론

> 사용자가 "방금 마이크로소프트 파워쉘 취약점 뜬 것 같다"고 한 것은 **2026-12-08(미국 시간) 공개된 PowerShell 취약점 4건**이 **12-26~27 사이 집계 사이트·NVD 갱신으로 다시 노출된 것**이다. 새 제로데이가 아니고, **CISA KEV 미등재 · MSRC Exploited No · 공개 PoC 없음**이다. 현재 원인은 "Active KEV" 뱃지를 잘못 단 3rd-party 요약 사이트(wasteland.me)와 NVD 9.8 vs Microsoft 8.8 이중 점수다.

---

## 1. 대상 CVE 4건 (핵심)

| CVE | 제품 | 유형 (CWE) | CVSS 3.1 | 점수 출처 | 공개일 (MSRC) | 고정 버전 |
| --- | --- | --- | --- | --- | --- | --- |
| **CVE-2026-142658** | PowerShell 7.6 · 7.7 (`pwsh`) | 입력 검증 실패 (CWE-1287) · RCE | **8.8 High (UI:R)** / **9.8 Critical (UI:N)** | Microsoft CNA 8.8 vs **NVD 9.8** | 2026-12-08 (KST 12-09 01:00) | **7.6.11**, **7.7.1** |
| **CVE-2026-125567** | Windows PowerShell 5.1 (`powershell.exe`) | 힙 기반 버퍼 오버플로우 (CWE-122) · RCE | 8.8 High (UI:R) | Microsoft (NVD 동일) | 2026-12-08 | Windows 12월 누적 업데이트 (KB 표 §5) |
| **CVE-2026-125558** | Windows PowerShell 5.1 | 힙 기반 버퍼 오버플로우 (CWE-122) · RCE | 8.8 High (UI:R) | Microsoft (NVD 동일) | 2026-12-08 | Windows 12월 누적 업데이트 (KB 표 §5) |
| **CVE-2026-83578** | Windows PowerShell 5.1 | 정수 언더플로 (CWE-191/190/122) · RCE | **9.8 Critical (UI:N)** | Microsoft (NVD 동일) | **2026-10-13** | Windows 10월 누적 업데이트 (KB 표 §5) |

- MSRC 등급: 4건 모두 **Important** (Microsoft 자체 등급), Exploited **No**, Publicly disclosed **No**, Exploitability **Exploitation Less Likely**.
- 같은 12월 PowerShell 7 묶음(7.6.11·7.7.1)에는 아래도 함께 패치됨(PowerShell/Announcements 12월 폴더 4건):
  - CVE-2026-142659 — PowerShell 7 EoP (TOCTOU 경쟁 조건) · 8.8 Important
  - CVE-2026-141674 — PowerShell 7 보안 기능 우회 (Improper isolation) · 8.8 Important
  - CVE-2026-142657 — PowerShell.PlatyPS 코드 인젝션 (1.0.0~1.0.3 → 1.0.4) · 8.8 Important
- 슬라이드에는 위 3건을 "같은 날 EoP 142659 · 권한 우회 141674도 패치"로만 한 줄 표기.

---

## 2. "오늘(12/26~27) 뜬 것처럼 보이는" 이유 — 타임라인 검증

| 시각 (KST) | 사건 | 근거 (직접 조회) |
| --- | --- | --- |
| 2026-12-08 (미 서부) / **12-09 01:00 KST** | MSRC 공개(2026-Dec) · PowerShell 7.6.11·7.7.1 GitHub 릴리스 · Windows 12월 누적 업데이트 | MSRC API `releaseDate: 2026-12-08T08:00:00-08:00`; MSRC 웹페이지 표기 "Released: Dec 9, 2026" (KST 변환); GitHub `v7.6.11` 2026-12-08T19:28:16Z, `v7.7.1` 19:29:32Z |
| 2026-12-08 18:23 UTC | NVD 최초 게재 (CVE-2026-142658) | NVD API `published: 2026-12-08T18:23:19.520` |
| 2026-12-22 15:55·16:05 UTC | CVE.org(CNA Microsoft) 기록 갱신 — 142658, 125567, 125558 | cveawg `dateUpdated: 2026-12-22T15:55:08Z`; NVD `lastModified 2026-12-22T15:59/16:05Z` |
| 2026-12-26 | wasteland.me가 "⚡ Active KEV CVE-2026-142658 (2026-12-26)" 글로 재게시 | wasteland.me/intel/CVE-2026-142658 (본문에는 "not in the CISA Known Exploited Vulnerabilities catalog"라고 정반대로 기재) |
| **2026-12-27 03:24 UTC = 12:24 KST** | **NVD `lastModified` 갱신** (상태 Analyzed) | NVD API `lastModified: 2026-12-27T03:24:23.733` |
| 2026-12-27 | cvedato/ndays/dawnsentry·MetaDefender·스페인어 블로그(ryzer.es) 등 집계 페이지가 재노출 | cvedato "NVD last modified December 27, 2026, 03:24 UTC"; MetaDefender CVE-2026-83578 "Modified 27/12/2026"; MetaDefender CVE-2026-125567 published 2026-12-27 |
| (검색) 12-26~27 | **새 PowerShell CVE·제로데이 없음** | `web_search` 2회(12-25 이후 필터) — 새로 나온 PowerShell 관련 항목은 ManageEngine ADManager Plus의 PowerShell 명령 주입(CVE-2026-125682), Vim ps1.vim(CVE-2026-151185)뿐 → Microsoft PowerShell 자체 취약점 아님 |

> 표현 주의: NVD가 "다시 분석"했다기보다 **기록이 12-27 12:24 KST에 갱신**됐다고 씀(변경 내용 자체는 공개 API로 확인 불가). 슬라이드 문구도 "NVD 재분석 · 재노출", "NVD 12:24 KST 갱신"으로 표기.

---

## 3. KEV(활성 악용) 검증 — "Active KEV" 뱃지는 오탐

**직접 내려받아 파싱** (`raw/kev.json`, CISA 공식 JSON 피드):
- `catalogVersion: 2026.12.23`, `count: 1867`, `dateReleased: 2026-12-23T17:48:01Z`
- 4개 CVE(142658, 125567, 125558, 83578) **모두 카탈로그에 없음** (전체 1867건 문자열 검색 0건)
- 참고: 카탈로그의 PowerShell 관련 기존 항목은 CVE-2024-55956(Cleo)·CVE-2018-20753(Kaseya VSA)처럼 PowerShell을 쓰는 다른 제품뿐

**보조 지표 (모두 미악용 쪽)**
- MSRC `exploited: No`, `publiclyDisclosed: No`, `latestSoftwareRelease: Exploitation Less Likely`, Temporal `E:U` (Unproven)
- CISA ADP SSVC (2026-12-08): Exploitation **none** · Automatable **no** · Technical impact **total**
- FIRST EPSS (2026-12-26 기준, `raw/epss.json`): 142658 **1.75%** (pct 79.2) · 125567/125558 0.93% · 83578 1.06% · 142659 1.16% · 141674 0.59%
- cvedato 페이지: "Not in CISA KEV (catalog 2026.12.23, read December 27, 2026, 05:36 UTC)"

**모순 사례**
- wasteland.me/intel/CVE-2026-142658 (2026-12-26): 상단 뱃지 `⚡ ACTIVE KEV CVE-2026-142658 2026-12-26` ↔ 같은 글 본문 "The CVE is **not** in the CISA Known Exploited Vulnerabilities catalog".
- 슬라이드 3번은 이 뱃지 캡처(`shots/wasteland_badge.png`)와 본문 문장을 함께 적어 "공식이 기준"으로 정리.

---

## 4. 9.8 vs 8.8 — 어디서 갈렸나

CVSS 3.1 벡터 비교 (CVE-2026-142658):

| 출처 | 점수 | 벡터 |
| --- | --- | --- |
| **NVD (Primary, nvd@nist.gov)** | **9.8 CRITICAL** | `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` |
| **Microsoft (CNA, secure@microsoft.com)** | **8.8 HIGH** (temporal 7.7) | `CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:U/C:H/I:H/A:H/E:U/RL:O/RC:C` |

- **차이는 `UI:N` vs `UI:R` 한 항목뿐** (나머지 AV:N·AC:L·PR:N·S:U·C:H·I:H·A:H 동일).
- Microsoft는 "사용자 조작 필요(UI:R) → 8.8", NVD는 "사용자 조작 불필요(UI:N) → 9.8"로 계산.
- NVD 페이지에 두 점수를 나란히 표시(붉은색 "does not match with CNA score" 표식). 슬라이드 5번에 NVD 페이지 캡처 크롭(`shots/nvd_scores.png`) 첨부.
- 125567·125558은 양쪽 모두 8.8 (UI:R) — 차이 없음.
- 83578은 양쪽 모두 9.8 (UI:N) — 차이 없음.

---

## 5. 두 개의 파워쉘 · 고정 버전 · KB

### 5-1. PowerShell 7 (`pwsh`) — CVE-2026-142658 (＋142659·141674)
- 영향: **7.6 < 7.6.11**, **7.7 < 7.7.1** — Windows·macOS·Linux 모두 해당 (PowerShell Advisory CVE-2026-142658.md "Windows/macOS/Linux: Yes")
- 고정: **7.6.11** / **7.7.1** (2026-12-08 GitHub 릴리스, Microsoft Update로도 배포)
- 확인: `pwsh -v` (또는 `$PSVersionTable.PSVersion`) — Advisory FAQ 기준 그대로
- 7.4·7.5는 이번 CVE 영향 버전 목록(7.6·7.7)에 없음 → 스크립트는 INFO로만 안내
- GHSA 없음(142658), 125567 GHSA-qg5r-v5w2-75m5, 125558 GHSA(별도), PlatyPS GHSA-283v-gp77-xx2v

### 5-2. Windows PowerShell 5.1 (`powershell.exe`) — 12월분 (CVE-2026-125567·125558)
MSRC `affectedProduct` API(12-27 조회) 기준 KB·고정 빌드:

| 대상 | KB | 고정 빌드 |
| --- | --- | --- |
| Windows 11 24H2 · 25H2 · 26H2 | KB5135566 (hotpatch KB5135659) | 10.0.26100.10248 / 10.0.26200.10248 / 10.0.26300.10248 (hotpatch .10185) |
| Windows 11 26H1 | KB5135564 | 10.0.28000.3779 |
| Windows Server 2025 | KB5134635 (hotpatch KB5134633) | 10.0.26100.34029 (hotpatch 33917) |
| Windows Server 2022 | KB5133464 | 10.0.20348.6016 |
| Windows 10 21H2 · 22H2 | KB5134642 | 10.0.19044.7940 / 10.0.19045.7940 |
| Windows 10 1809 · Server 2019 | KB5134640 | 10.0.17763.9623 |
| Windows 10 1607 · Server 2016 | KB5134786 | 10.0.14393.9782 |

- **Windows 11 23H2(22631)는 12월 목록에 없음** (10월 83578 목록에는 있음) → 슬라이드에는 적지 않고 `sources.md`·스크립트에만 기록.
- hotpatch(KB5135659·KB5134633)는 빌드가 누적 업데이트보다 낮게 표기됨(.10185 / 33917) → 스크립트는 별도 INFO로 처리.

### 5-3. Windows PowerShell 10월분 (CVE-2026-83578)
| 대상 | KB | 고정 빌드 |
| --- | --- | --- |
| Windows 11 24H2 · 25H2 · 26H2 | KB5127648 | 10.0.26100.9711 / 26200.9711 / 26300.9711 |
| Windows 11 26H1 | KB5127646 | 10.0.28000.3231 |
| Windows 11 23H2 | KB5126653 | 10.0.22631.7652 |
| Windows Server 2025 | KB5126646 | 10.0.26100.33650 |
| Windows Server 2022 | KB5126655 | 10.0.20348.5761 |
| Windows 10 21H2 · 22H2 | KB5126657 | 10.0.19044.7807 / 10.0.19045.7807 |
| Windows 10 1809 · Server 2019 | KB5126651 | 10.0.17763.9376 |
| Windows 10 1607 · Server 2016 | KB5126868 | 10.0.14393.9612 |
| Windows Server 2012 R2 / 2012 | KB5126836 / KB5126835 | 6.3.9600.23470 / 6.2.9200.26434 |

---

## 6. 발동 조건 (MSRC FAQ 원문 기준)

- **CVE-2026-125567 / 125558 (Windows PowerShell 5.1)** — MSRC FAQ:
  > "An attacker could provide a specially crafted binary log file and convince a user to import it using Windows PowerShell. Successful exploitation could execute code with the permissions of the user processing the file."
  → **사용자 조작 필요(UI:R)**, 사용자 권한으로 코드 실행. 통상적인 "바이너리 로그 파일 import" = 신뢰할 수 없는 로그/첨부를 PowerShell로 가져오게 유도하는 시나리오.
- **CVE-2026-142658 (PowerShell 7)** — MSRC 요약: "Improper input validation in Microsoft PowerShell allows an unauthorized attacker to execute code over a network." · 벡터 UI:R.
  → **MSRC FAQ(공격 시나리오)가 게시돼 있지 않음** → 슬라이드 6·7번에 "세부 공격 경로는 MSRC FAQ 없음 (미확인)"으로 표기.
- **CVE-2026-83578 (Windows PowerShell, 10월)** — MSRC FAQ:
  > "An unauthenticated attacker could exploit this vulnerability by sending a specially crafted packet to an affected service over the network. ... No authentication or user interaction is required."
  → **UI:N · 9.8**, 10월 13일 패치.

---

## 7. 교차검증 소스 목록 (모두 2026-12-27 KST 직접 조회)

**공식**
1. MSRC SUG CVE-2026-142658 — https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142658 (API: `api.msrc.microsoft.com/sug/v2.0/en-US/vulnerability?$filter=cveNumber eq 'CVE-2026-142658'` → `raw/msrc_CVE-2026-142658.json`)
2. MSRC SUG CVE-2026-125567 — https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125567 (FAQ 포함, `raw/msrc_CVE-2026-125567.json`)
3. MSRC SUG CVE-2026-125558 — https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125558
4. MSRC SUG CVE-2026-83578 — https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-83578
5. MSRC affectedProduct API — `raw/ap_125567.json`, `raw/ap_125558.json`, `raw/ap_142658.json`, `raw/ap_83578.json` (KB·빌드 표의 원본)
6. NVD CVE-2026-142658 — https://nvd.nist.gov/vuln/detail/CVE-2026-142658 (`raw/nvd_CVE-2026-142658.json`)
7. NVD CVE-2026-125567 · 125558 · 83578 — `raw/nvd_CVE-2026-125567.json`, `nvd_CVE-2026-125558.json`, `nvd_CVE-2026-83578.json`
8. CVE.org / cveawg — https://www.cve.org/CVERecord?id=CVE-2026-142658 (`cveawg.mitre.org/api/cve/CVE-2026-142658`)
9. PowerShell/Announcements 12월 — https://github.com/PowerShell/Announcements/tree/main/pwsh/2026/12 (CVE-2026-142658.md, CVE-2026-142659.md, CVE-2026-141674.md, CVE-2026-142657.md)
10. PowerShell/PowerShell Releases — https://github.com/PowerShell/PowerShell/releases/tag/v7.6.11 (2026-12-08T19:28:16Z), https://github.com/PowerShell/PowerShell/releases/tag/v7.7.1 (19:29:32Z)
11. CISA KEV 피드 — https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json (`raw/kev.json`, catalogVersion 2026.12.23, count 1867)
12. FIRST EPSS API — https://api.first.org/data/v1/epss?cve=CVE-2026-142658,... (`raw/epss.json`, date 2026-12-26)

**보조(집계·보도)**
13. wasteland.me — https://wasteland.me/intel/CVE-2026-142658 (2026-12-26, "Active KEV" 뱃지 vs 본문 "not in CISA KEV")
14. cvedato — https://cvedato.com/cve/CVE-2026-142658 (Not in CISA KEV · EPSS 1.75% · NVD last modified 12-27)
15. MetaDefender — https://tri.opswat.com/vulnerabilities/CVE-2026-83578 ("Modified 27/12/2026"), .../CVE-2026-125567 (published 2026-12-27)
16. GHSA — https://github.com/advisories/GHSA-qg5r-v5w2-75m5 (125567), GHSA-283v-gp77-xx2v (PlatyPS 142657)
17. Tenable Nessus 399018 — PowerShell 7.6.x/7.7.x 3건 묶음 패치 요약
18. Cybersecurity Help — CVE-2026-125567 설명 (2026-12-09)
19. ryzer.es — 2026-12-27 글 (NVD 9.8 전면 표기)
20. Dawnsentry — https://dawnsentry.com/cve/microsoft-powershell/ (Updated 27 December 2026, "None known")

**스크린샷 (`raw/`, 1920×945 브라우저 캡처 → `shots/` 크롭)**
- `msrc_142658_raw.png` → 표지 배경(블러) · MSRC 8.8 / UI Required 행
- `nvd_142658_raw.png` → `shots/nvd_scores.png` (9.8 CRITICAL vs 8.8 HIGH 행) · `shots/nvd_quickinfo.png` (Last Modified Dec 27)
- `msrc_125567_top_raw.png` · `msrc_125567_faq_raw.png` (FAQ "specially crafted binary log file")
- `gh_pwsh_771_raw.png` (v7.7.1 릴리스 페이지)
- `wasteland_kev_badge_raw.png` → `shots/wasteland_badge.png` (ACTIVE KEV 뱃지 행)
- `wasteland_notkev_raw.png` ("not in the CISA Known Exploited Vulnerabilities catalog")
- `cvedato_142658_raw.png` → `shots/cvedato_chip.png` ("NOT IN CISA KEV")

> 주의: MSRC 웹페이지가 한국 시간대에서는 "Released: Dec 9, 2026"으로 표시됨(미 서부 12-08 08:00 = KST 12-09 01:00). 슬라이드는 국제 기준 **12월 8일**로 통일하고, 커버에는 "2026.12.08 공개"라고 적음.

---

## 8. 슬라이드 매핑

| 슬라이드 | 파일 | 메시지 | 근거 |
| --- | --- | --- | --- |
| 1 | `slide_01_cover.png/.mp4` | 파워쉘 취약점 떴다고요? 지금 확인할 버전은 따로 있어요 (Microsoft PowerShell) | MSRC 142658 페이지 배경(블러) |
| 2 | `slide_02_timeline.png/.mp4` | 오늘 새로 뜬 취약점이 아니에요 — 12.08 → 12.22 → 12.27 | §2 타임라인 |
| 3 | `slide_03_kev_check.png` | Active KEV 뱃지는 오탐이에요 — CISA KEV 4건 모두 미등재 | §3 |
| 4 | `slide_04_two_powershells.png` | 파워쉘은 두 개, 패치도 따로예요 (PowerShell 7.6·7.7 / Windows PowerShell 5.1 / 10월 83578) | §5 |
| 5 | `slide_05_score_gap.png` | 9.8과 8.8, 다른 건 한 칸뿐 (UI:N vs UI:R) | §4 · NVD 캡처 |
| 6 | `slide_06_exploit_condition.png` | 터지는 조건은 이거예요 | §6 FAQ |
| 7 | `slide_07_confirm_unknown.png` | 지금 어디까지 확인됐나 (확인 / 미확인) | §1~§3 |
| 8 | `slide_08_today_check.png` | 지금 버전과 KB만 확인하면 돼요 | §5 · `check_powershell_cve.sh` |
| 9 | `slide_09_script_dm.png` | 한 줄로 점검하고 DM 받기 (`PWSH`) | 스크립트 self-test 40/40 |

---

## 9. 점검 스크립트 · 후속(승인 시) 할 일

- `check_powershell_cve.sh` v1.0.0 — 읽기 전용(로컬 `pwsh` 바이너리 버전 실행 확인 + Windows 빌드 번호 비교, 네트워크 없음)
  - `bash check_powershell_cve.sh --self-test` → **40/40**, `bash -n` 통과
  - `--root DIR` · `--win-build 10.0.26100.10000` · `--json` · `--quiet` · `--print-kb` · `--no-exec` · `--no-path` · `--no-win`
  - 종료 코드 0(이상 없음)/1(HIGH)/2(옵션 오류)
  - Windows 빌드 자동 감지: WSL에서 `cmd.exe /c ver` (없으면 안내문)
  - 검사한 고정 빌드 표: §5-2(12월, 125567·125558) + §5-3(10월, 83578). 빌드 26100은 클라이언트(10248) vs Server 2025(34029) 이중 기준 처리.
- **발행 완료(2026-12-27 22:50~23:00 KST)**: GitHub `ddukbg/devsecops.kr/115_ms_powershell_dec2026`에 README.md·README_en.md·스크립트 푸시 → 인스타·Threads 발행 → DM 키워드 `PWSH` 등록.
- 뉴스픽 파트너스: PowerShell 취약점 관련 제휴 기사 링크 미확인 → 없으면 패스.
