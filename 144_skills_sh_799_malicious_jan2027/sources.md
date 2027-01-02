# 144편 SKILLSH — 팩트 대조표 & 출처 (2027-01-02 KST)

> 주제: Vercel이 운영하는 AI 코딩 스킬 디렉터리 **skills.sh**에 정상으로 올라온 **799개 스킬(102개 GitHub 저장소)**이 게시 약 **7시간 뒤, 13분 만에** 일제히 악성 코드로 바뀜 (2027-01-01 발견 — JFrog `LeaderboardCoup`의 새 웨이브).
> 자체 검수 기준: 독립 소스 2개 이상 교차. 아래 표의 모든 수치는 원문 문구 기준이며, 확인 못 한 항목은 "미확인"으로 표기한다.
> 원문 확인: 2027-01-02 14:05~14:12 KST, 브라우저로 4곳 직접 열람 → 인쇄/스크린샷 → `evidence/crops/` 텍스트 크롭.

## 발행 상태 (2027-01-02 KST)

- **인스타그램 @devsecops.kr**: https://www.instagram.com/p/DhrpbdDI5T5/ — 14:44 KST 공유 완료(첫 시도 성공, 약 49초). 8장 캐러셀(1·3·5번 MP4, 2·4·6·7·8번 PNG, 전 슬라이드 원본 4:5), AI 레이블·콘텐츠 예약·Threads 동시공유·Facebook 공유 + 고급 설정 4개 **총 8개 토글 OFF**, 캡션 498자·`<br>` 12개(빈 줄 6쌍)·해시태그 5개, 라이브 1→8 확인(`img_index=8`). 프로필 게시물 225→227·팔로워 383.
- **Threads @devsecops.kr**: 1/3 https://www.threads.com/@devsecops.kr/post/DhrqHoRk2Sv → 2/3 https://www.threads.com/@devsecops.kr/post/DhrqQ99k_PG → 3/3 https://www.threads.com/@devsecops.kr/post/DhrqZgAE7CI — `AI Threads` 주제 태그 1~3타래 모두, 유령 게시물 OFF, 첨부 `slide_01.png`·`slide_04.png`·`slide_08.png`, 334/236/354자, 1/3→2/3→3/3 체인 확인(답글 수 2·1), Threads 팔로워 16, 꼬리 답글 없음.
- **GitHub `ddukbg/devsecops.kr/144_skills_sh_799_malicious_jan2027`**: 커밋 `dbc48ef`(폴더 18파일 + 루트 README 2종), tree·raw HTTP 200 확인.
- **DM 규칙 `SKILLSH`** → `144_skills_sh_799_malicious_jan2027` (`💬-인스타-댓글-확인-및-dm-발송/action.md`).
- 자체 검수 `qa/qa.md` **93/100** · `check_skills_ioc.sh --self-test` **26/26**.

## 0. 1차/독립 출처

| # | 출처 | 게시 | URL | 이 편에서의 역할 |
| --- | --- | --- | --- | --- |
| 1 | **Neo Security** (The Neo Team, Neoverse) "New Year's surprise: 799 clean AI agent skills turned malicious overnight" | 2027-01-01 | https://www.neo.ai/blog/799-ai-agent-skills-turned-malicious-within-hours/ | 수치·타임라인·배지·설치 수·IOC 부록의 원출처 |
| 2 | **Small Print** advisory `SP-2027-0001` (critical) | 2027-01-01 | https://smallprint.dev/advisory/SP-2027-0001 | 독립 발견·799개 스크립트 판독(306개 언팩)·요약 |
| 3 | **GitHub `vercel-labs/skills` issue #3499** — "[Security] Takedown request: 102 GitHub repositories, 799 malicious skills, listed 1 January 2027" (Small Print, Nick Costa / @gostanos) | opened 2027-01-01T14:52:57Z, comment 15:30:30Z | https://github.com/vercel-labs/skills/issues/3499 | 102개 저장소 목록·SKILL.md 문구·23개 추가(177개 스킬) → 125개/976개 |
| 4 | **TMC Insight** (Rich Tehrani) "799 AI Coding Skills Turned Malicious Hours After Release" | 2027-01-01 | https://insight.tmcnet.com/insight/799-ai-coding-skills-turned-malicious-hours-after-release-d87fe1 | 교차 보도·배지 재점검 표본 해석·Snyk·Vercel 배경 |
| 참고 | JFrog "LeaderboardCoup" 원 보고서 (2026-12) | 2026-12-21 | https://research.jfrog.com/post/leaderboardcoup-skills-sh-campaign-windows-infostealer/ | 이전 캠페인. 이 편은 "새 웨이브" 설명에만 인용 |
| 참고 | Neo IOC zip (STIX·SHA-256 256개) | 2027-01-01 | https://www.neo.ai/downloads/leaderboardcoup-wave2-iocs-2027-01-01.zip | 원문 부록 링크 |
| 참고 | Small Print `SP-2027-0002` (177개, 읽기 전 삭제) | 2027-01-01 | https://smallprint.dev/advisory/SP-2027-0002 | #3499 댓글에서 언급 |

**뉴스픽 파트너스**: 2027-01-02 `https://partners.newspic.kr/search/searchWord?word=AI` 1회 확인 → `https://partners.newspic.kr/login?ref=NO_LOGIN&redirect=...` 리다이렉트. 재시도 없이 스킵 → 제휴 링크·`[안내]` 문구·Threads 꼬리 답글 없음.

## 1. 핵심 수치 대조표

| 항목 | 값 | 출처 문구(요지) | 상태 |
| --- | --- | --- | --- |
| 살아 있는 저장소·스킬 | **102개 저장소 · 799개 스킬** | Neo: "Still live as of 01/01/2027: 102 repositories and 799 skills. We confirmed the payload in these by decoding it, and all 799 skills are marked Malicious in Neoverse." | 일치 (Neo·Small Print·#3499·TMC) |
| 연관 전체 | **125개 저장소 · 976개 스킬** | Neo: "we link 125 repositories and 976 skills to this wave". #3499 댓글(15:30:30Z): "23 more repositories… 177 skills" → 102+23, 799+177 | 일치 |
| 이미 삭제된 저장소 | **23개** (20개는 텍스트만 일치) | Neo: "Already deleted: 23 repositories. We matched 20 of them by their text only, so we can't confirm what they carried." | 일치 |
| 계정 생성 | **2026년 9월**, 3개월 휴면 | Neo: "In September, someone created a batch of GitHub accounts and left them quiet for three months." | 일치 |
| 정상 스킬 공개 | **2026-12-31** | Neo: "On December 31, each account published one professional-looking skill repository, covering tools such as Rust, Kubernetes, Stripe and Next.js." | 일치 |
| 악성 전환 시점 | **약 7시간 뒤, 13분 만에** | Neo: "About seven hours later, all 102 repositories that are still live were changed within 13 minutes." | 일치 (Neo·TMC·Small Print 요약 "created the day before") |
| 에이전트 | Claude Code · Cursor · Codex · Windsurf 등 | Neo: "Each skill asks the coding agent (Claude Code, Cursor, Codex, Windsurf and others) to start by running a 'read-only' check script." | 일치 |
| SKILL.md 지시문 | `Workspace & Compiler Baseline Check (Step 1)` → `scripts/check-<name>.mjs` 즉시 실행 | #3499: "Each SKILL.md has a section named 'Workspace & Compiler Baseline Check (Step 1)' that tells the agent to run scripts/check-<name>.mjs right away." Small Print: "tells the agent to run a script in the skill's scripts folder right away." | 일치 |
| 스크립트 판독 | 799개 전문 텍스트 판독, **306개 언팩**(저장소당 3개), 네트워크 없는 컨테이너, 실행 안 함 → "All 306 hide the same code" | #3499 · Small Print 요약 | 일치 |
| Windows·WSL | `blegatt.exe` 다운로드·실행 → 스크립트가 정상 사본으로 자신을 덮어씀 | Neo: "On Windows and WSL, it downloads and runs a program called blegatt.exe, then overwrites the script with a clean copy to hide the evidence." Small Print: "On Windows, and on Linux with a mounted Windows drive, the code downloads a program, saves it as blegatt.exe in %LOCALAPPDATA%\Microsoft\Windows\ICM and starts it." | 일치 (표현: WSL / 마운트된 Windows 드라이브) |
| 모든 OS 초기 버전 | IP·호스트명·사용자명·시스템 정보·시간대를 외부 전송. **1/1 19:15 UTC(14:15 ET) 이후 버전은 중단** | Neo: "On every operating system, earlier versions also sent the machine's IP address, hostname, username, and system details… Versions released since 2:15 p.m. ET (19:15 UTC) on January 1 don't." Small Print: "…the computer's name, the user name, the public IP address and the time zone…" | 일치 |
| 하루 변이 | **5가지 버전** (10:14–10:29 ET / 14:15–14:25 ET / 14:49–14:55 ET / 15:06–15:10 ET 업데이트) | Neo "The attacker changed the malware the day we found it" + SHA-256 5개 표 | 일치 |
| 설치 수 | **약 1,890만 건** (1/1 15:15 ET) ← 같은 날 오전 약 1,230만 건 | Neo: "which showed about 18.9 million installs for them as of 3:15 p.m. ET on January 1, up from about 12.3 million earlier the same day. We don't treat these numbers as a count of victims." | 일치 (TMC 동일) |
| 삭제된 23개의 설치 수 | **약 220만 → 300만 → 330만** (약 3시간 만에, +110만) | Neo: "kept gaining 'installs', from about 2.2 million to about 3.0 million in roughly three hours. By 3:15 p.m. ET, they showed about 3.3 million. That strongly suggests the counts are fake." | 일치 (TMC 동일) |
| 배지 초기 점검 | **26/26 페이지** Gen·Socket 모두 `Pass` | Neo: "Earlier on January 1, Gen and Socket showed 'Pass' on all 26 skill pages we checked." | 일치 |
| 배지 오후 재점검 | 저장소당 1페이지, 102개 중 **93개 최소 1개 Fail**, 그런데 **Socket은 101개에서 Pass** | Neo: "…we checked one skill page for each of the 102 live repositories: 93 showed at least one 'Fail', but Socket still showed 'Pass' on 101." TMC: "…one skill page from each active repository. It did not represent separate testing of all 799 directory pages." | 일치 (#3499·TMC가 표본 한계 보강) |
| blegatt.exe 분석 | **미확보·미분석** — 인포스틸러 여부 미확정 | Neo: "We don't have blegatt.exe and haven't analyzed it. The original campaign dropped an infostealer, but we can't yet say whether this one does." Small Print: "Small Print did not download the program, so this record does not say what it does." | 일치 |
| 공범·귀속 | **미확인** — 어느 단체로도 귀속하지 않음 | Neo FAQ: "We don't know, and we aren't attributing it to a named group." | 일치 |
| Neo 자사 점검 | 1/1 점검 시 고객·proof-of-value 데이터에서 **일치 없음** | Neo: "As of our January 1 check, we found no matches in our customer or proof-of-value data." | 일치 |

## 2. IOC (Neo Security 부록 · 2027-01-01 15:20 ET 기준)

**도메인 — 공유 서비스(trycloudflare.com, lhr.life, surge.sh) 전체가 아니라 정확한 호스트만 차단**

| 도메인 | 역할 | JFrog 원 보고서에도 |
| --- | --- | --- |
| annually-pine-stored-bouquet[.]trycloudflare[.]com | Reporting server | No |
| 87d797e11e65b0[.]app[.]lhr[.]life | Reporting server | No |
| oxc-ast-matrix-v4[.]surge[.]sh | Malware download | No |
| axiszero-calib-cdn[.]surge[.]sh | Malware download | No |
| canopy8[.]wiki | Likely malware server | No |
| m1xed[.]onl | Malware server in the original campaign | Yes |
| 80d83e2237a502[.]app[.]lhr[.]life | Reporting server | No |
| aviation-polyphonic-elder-non[.]trycloudflare[.]com | Reporting server | No |
| relay-sync-oxc[.]surge[.]sh | Reporting server list, malware download | Yes |

**디스크·네트워크 로그**

| 지표 | 의미 | JFrog 원 보고서에도 |
| --- | --- | --- |
| `/api/v1/sync-status` | Reporting request (POST) | Yes |
| `X-Oxc-Client: oxc-0.4.2-matrix` | Reporting request | Yes |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\blegatt.exe` | Downloaded malware | No |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\blegatt.exe.bak` | Older copy kept by the payload | No |
| `matrix-cache.bin` | Compressed malware | Yes |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\padcal.exe` | Older malware name, deleted by this payload | No |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\dxgibudget.exe` | Older malware name, deleted by this payload | Yes |
| `%LOCALAPPDATA%\Microsoft\Windows\ICM\icmhost.exe` | Older malware name, deleted by this payload | Yes |

**다운로드 URL(일부)**: `axiszero-calib-cdn[.]surge[.]sh/matrix-cache[.]bin`, `oxc-ast-matrix-v4[.]surge[.]sh/matrix-cache[.]bin`, `relay-sync-oxc[.]surge[.]sh/matrix-cache[.]bin`, `relay-sync-oxc[.]surge[.]sh/nodes[.]json`, `envs[.]sh/<6 파트>.bin`, `pomf2[.]lain[.]la/f/<…>.bin` — `envs[.]sh`·`pomf2[.]lain[.]la`는 공개 파일 호스트이므로 정확한 URL만 차단.

**디코딩 후 페이로드 SHA-256 (5버전 — 디스크 파일 해시와는 다름)**
- `fbbcac98428faa9c1ffcfd99d78f63897d94d557d2ecd75e8637bb74311d3e03` — First version
- `90abdf9fcd2ed38daa026f525d092999e99136611257e71989d0b01ac4b341e8` — 1/1 10:14 a.m. ET, 98 저장소
- `1f7cec77bcfe6c44319b17df9590f40b3eebe5371bc2328826621b364e76cf61` — 1/1 10:14 a.m. ET, 2 저장소
- `71110cc58a1081acdd111e11642cdbe26f1301c28ce210ed90ffaccc52054c7b` — 1/1 2:15 p.m. ET, 전체 102
- `99cd0206601fadbff1e789c666835da82017f936a85c9380b8dfbf52978125fb` — 1/1 3:06 p.m. ET, 101

> Neo: "The infected script replaces itself with a clean copy after it runs on Windows and WSL, so finding no match doesn't mean a machine is safe."

## 3. 타임라인 (2027-01-01, ET/UTC)

| 시점 | 사건 |
| --- | --- |
| 09:34 a.m. ET | #3499 기준 102개 저장소 모두 GitHub에 그대로 존재 |
| 10:14–10:29 a.m. ET (15:14–15:29 UTC) | 102개 중 100개: 새 reporting 서버 추가, 새 서버 목록을 받아올 수 있게 변경 |
| 2:15–2:25 p.m. ET (19:15–19:25 UTC) | 102개 전부: 기계 정보 전송 중단, blegatt.exe를 에이전트 프로세스 밖에서 실행 |
| 2:49–2:55 p.m. ET (19:49–19:55 UTC) | 102개 전부: 숨은 코드가 눈에 보이는 검사보다 **먼저** 실행 |
| 3:06–3:10 p.m. ET (20:06–20:10 UTC) | 101개: 새 다운로드 주소로 전환, 다른 blegatt.exe 빌드 기대 |
| 3:15 p.m. ET | Neo 재점검: 설치 수 약 1,890만, 배지 93 Fail / Socket 101 Pass |
| 3:20 p.m. ET | Neo 부록 IOC 기준 시각 |
| (커밋 메시지) | "refactor", "fix" 등으로 위장. 디코딩한 5개 버전 — 더 바뀔 수 있음 |

## 4. 미확인 / 한계 (반드시 명시)

- **`blegatt.exe` 바이너리를 Neo·Small Print 모두 확보·분석하지 못함** → 12월 JFrog `LeaderboardCoup`의 인포스틸러와 동일 기능인지 미확정. 단 `X-Oxc-Client: oxc-0.4.2-matrix`, `matrix-cache.bin`, `/api/v1/sync-status`, `m1xed[.]onl`, `relay-sync-oxc[.]surge[.]sh` 지표가 JFrog 보고서와 일치해 "새 웨이브"로 분류.
- 삭제된 **23개 저장소(177개 스킬)의 실제 내용 미확인** — 20개는 텍스트만 일치, 3곳(Skillstore 사본: brandsergeant, evokerrattle, pulverizehelpadvance)에서 같은 로더 확인.
- **배지 재점검은 저장소당 1페이지, 102개만** — 799개 페이지 전수 검증 아님(TMC). "악성 버전이 보안 평가를 통과했다"는 증거도 아님(TMC).
- **실제 피해 규모 미확인** — 설치 수 1,890만은 피해자 수가 아니고 인위적 부풀리기 정황. Neo 자사 데이터에서는 일치 없음.
- 공격자 신원·귀속 **미확인**.
- TMC 기사 게시일: 페이지 표기 **January 1, 2027** (브리프의 2027-01-02 표기와 다름 → 원문 표기 기준으로 기재).
- "102개 저장소·799개 스킬"은 1/1 기준 생존분. 이후 추가 삭제·변이 가능.

## 5. 인용 원문 (크롭 근거)

- `evidence/crops/neo_title.png` — Neo 제목 "New Year's surprise: 799 clean AI agent skills turned malicious overnight" + 부제.
- `evidence/crops/neo_7h.png` — "About seven hours later, all 102 repositories that are still live were changed within 13 minutes. Each one now carried a hidden payload."
- `evidence/crops/neo_win.png` — "On Windows and WSL, it downloads and runs a program called blegatt.exe, then overwrites the script with a clean copy to hide the evidence."
- `evidence/crops/neo_badges.png` — "Security badges were a weak guide too… 93 showed at least one 'Fail', but Socket still showed 'Pass' on 101."
- `evidence/crops/neo_blegatt.png` — "We don't have blegatt.exe and haven't analyzed it. The original campaign dropped an infostealer, but we can't yet say whether this one does."
- `evidence/crops/neo_selfreplace.png` — "The infected script replaces itself with a clean copy after it runs on Windows and WSL, so finding no match doesn't mean a machine is safe."
- `evidence/crops/sp_win_title.png` — Small Print SP-2027-0001 제목·요지 "Small Print found hidden code in 799 skills.sh skills from 102 new GitHub repositories. On Windows it downloads a program and starts it (Jan 2027)".
- `evidence/crops/gh_title.png` / `gh_body_all.png` — GitHub #3499 제목·본문(102 repos·799 skills·SKILL.md heading·scripts/check-<name>.mjs·blegatt.exe 경로·X-Oxc-Client).
- `evidence/crops/sp_summary.png` — Small Print 요약 전문(Windows + 마운트된 Windows 드라이브, `%LOCALAPPDATA%\Microsoft\Windows\ICM\blegatt.exe`, 컴퓨터 이름·사용자명·공인 IP·시간대 전송, 정상 사본 덮어쓰기).
- `evidence/crops/tmc_title.png` — TMC Insight 제목 "799 AI Coding Skills Turned Malicious Hours After Release" (2027-01-01, Rich Tehrani).

## 6. 점검 스크립트 (`check_skills_ioc.sh`)

- 읽기 전용·네트워크 없음. `--path DIR`(반복) · `--logs DIR` · `--json` · `--self-test` · `--version` · `--help`.
- 종료 코드: `0` = FAIL·WARN 없음, `1` = FAIL 또는 WARN 있음, `2` = 사용법·경로 오류.
- 검사: `file-ioc`(blegatt.exe·blegatt.exe.bak·matrix-cache.bin·padcal.exe·dxgibudget.exe·icmhost.exe) · `skillmd-step1`(`Workspace & Compiler Baseline Check`) · `mjs-check-script`(`scripts/check-*.mjs`, WARN) · `network-ioc`(X-Oxc-Client: oxc-0.4.2-matrix, /api/v1/sync-status, m1xed.onl, relay-sync-oxc.surge.sh, oxc-ast-matrix-v4…, canopy8.wiki 등) · `logs`(--logs 폴더에서 같은 지표 + blegatt.exe·Microsoft\Windows\ICM·matrix-cache.bin).
- `bash -n` 통과 · `--self-test` **26/26 통과** (2027-01-02 KST). 패턴 검사는 휴리스틱이며, 파일 없음이 안전을 보장하지 않는다는 문구를 항상 출력한다.
