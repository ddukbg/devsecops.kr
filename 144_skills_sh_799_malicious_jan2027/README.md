# 144편 SKILLSH — skills.sh에 정상으로 올라온 AI 코딩 스킬 799개, 7시간 뒤 13분 만에 전부 악성으로

[한국어](README.md) | [English](README_en.md)

> 출처: Neo Security 2027-01-01 <https://www.neo.ai/blog/799-ai-agent-skills-turned-malicious-within-hours/> · Small Print `SP-2027-0001` <https://smallprint.dev/advisory/SP-2027-0001> · GitHub `vercel-labs/skills` issue #3499 <https://github.com/vercel-labs/skills/issues/3499> · TMC Insight 2027-01-01 <https://insight.tmcnet.com/insight/799-ai-coding-skills-turned-malicious-hours-after-release-d87fe1>
> 정리: @devsecops.kr · 144편 · 원문 확인 2027-01-02 KST
> 카드뉴스(키노트 빅 넘버 · 에메랄드/골드)는 `slides/` 8장(1080×1350)과 5초 무음 모션 3개(1·3·5번)로 구성된다.
> **발행 완료: 2027-01-02 14:44 KST 인스타그램 공유 · Threads 3타래 14:46~14:49 KST.** 인스타그램 <https://www.instagram.com/p/DhrpbdDI5T5/> · Threads <https://www.threads.com/@devsecops.kr/post/DhrqHoRk2Sv> → <https://www.threads.com/@devsecops.kr/post/DhrqQ99k_PG> → <https://www.threads.com/@devsecops.kr/post/DhrqZgAE7CI>

## 한눈에

- **무엇이**: Vercel이 운영하는 AI 코딩 스킬 디렉터리 **skills.sh**에 정상으로 올라온 **799개 스킬(살아 있는 GitHub 저장소 102개)**이 게시 **약 7시간 뒤, 13분 만에** 전부 악성 코드로 바뀌었다(Neo Security 2027-01-01, Small Print 독립 확인). 연관 전체는 **125개 저장소·976개 스킬**이고, 삭제된 23개 중 20개는 텍스트만 일치해 내용 미확인.
- **언제·어떻게**: 2026년 9월 만든 GitHub 계정들이 3개월 잠적하다 **2026-12-31** Rust·Kubernetes·Stripe·Next.js 같은 정상 스킬 저장소를 공개했다. 약 7시간 뒤 살아 있던 **102개 저장소가 13분 안에** 숨은 페이로드로 바뀌었다.
- **어떻게 속였나**: 각 `SKILL.md`의 **`Workspace & Compiler Baseline Check (Step 1)`** 지시문이 에이전트(Claude Code·Cursor·Codex·Windsurf 등)에게 **`scripts/check-<name>.mjs`를 먼저 실행**하라고 한다. 점검은 실제로 동작하지만 숨은 코드가 같이 돈다. **Windows·WSL(마운트된 Windows 드라이브 포함)**에서는 `blegatt.exe`를 다운로드·실행한 뒤 **원본 스크립트를 정상 사본으로 덮어써 흔적을 지운다**. 모든 OS의 초기 버전은 IP·호스트명·사용자명·시스템 정보·시간대를 외부로 보냈고 **1/1 19:15 UTC(14:15 ET) 이후 버전은 중단**했다.
- **믿었던 숫자·배지**: skills.sh 표시 설치 수는 같은 날 오전 1,230만 → 오후 **1,890만 건**(피해자 수 아님). **삭제된 23개 저장소**도 3시간 만에 220만 → 300만 → **330만**으로 늘어 인위적 부풀리기 정황. 초기 26/26 페이지는 Gen·Socket 모두 `Pass`였는데, 오후에 저장소당 1페이지씩 102개를 보니 **93곳이 Fail**, 그런데 **Socket은 101곳에서 여전히 `Pass`**.
- **아직 모르는 것**: Neo·Small Print 모두 **`blegatt.exe`를 확보·분석하지 못해** 12월 JFrog `LeaderboardCoup`의 인포스틸러와 기능이 같은지는 미확정이다(지표는 일치: `X-Oxc-Client: oxc-0.4.2-matrix`, `matrix-cache.bin`, `/api/v1/sync-status`, `m1xed[.]onl`, `relay-sync-oxc[.]surge[.]sh`). 실제 피해 규모·공격자 귀속도 미확인.
- **지금 당장**: ① IOC 점검(파일이 없어도 안전 아님 — 스크립트가 자신을 덮어씀) ② 실행된 Windows·WSL PC는 네트워크 격리 후 **깨끗한 기기에서** 비밀번호 재설정·세션 종료 ③ 예전에 통과시킨 스킬 재점검 ④ "먼저 스크립트 실행" 요청은 직접 열람 후 허용. 설치 수·단일 `Pass` 배지만 믿지 않기.
- 읽기 전용 점검 스크립트: [`check_skills_ioc.sh`](check_skills_ioc.sh) (`--self-test` **26/26** 내장, 네트워크·파일 수정 없음).

## 1. 무슨 일이 있었나 — 타임라인 (2027-01-01 ET/UTC)

| 시점 | 일어난 일 |
| --- | --- |
| 2026-09 | GitHub 계정 102개 생성 → 3개월 휴면 |
| 2026-12-31 | 계정마다 정상처럼 보이는 스킬 저장소 1개씩 공개 (Rust·Kubernetes·Stripe·Next.js 등) |
| 약 7시간 뒤 | 살아 있는 **102개 저장소·799개 스킬**이 **13분 만에** 악성 페이로드로 변경 |
| 1/1 09:34 ET | #3499: 102개 저장소 모두 GitHub에 그대로 |
| 10:14–10:29 ET (15:14–15:29 UTC) | 102개 중 100개: 새 reporting 서버 추가, 새 서버 목록을 받아올 수 있게 변경 |
| 2:15–2:25 ET (19:15–19:25 UTC) | 102개 전부: 기계 정보 전송 중단, `blegatt.exe`를 에이전트 프로세스 밖에서 실행 |
| 2:49–2:55 ET (19:49–19:55 UTC) | 102개 전부: 숨은 코드가 눈에 보이는 검사보다 **먼저** 실행 |
| 3:06–3:10 ET (20:06–20:10 UTC) | 101개: 새 다운로드 주소로 전환, 다른 `blegatt.exe` 빌드 기대 |
| 3:15 ET | Neo 재점검: 설치 수 약 1,890만, 배지 93 Fail / Socket 101 Pass |
| 3:20 ET | Neo 부록 IOC 기준 시각 |

- 커밋 메시지 `refactor`·`fix` 등으로 위장. Neo가 디코딩한 숨은 코드는 **5가지 버전**이고 더 바뀔 수 있다 → 개별 서버·파일 해시 차단만으로는 부족.
- 전체 연결: **102개 생존(799개 스킬) + 23개 삭제(177개 스킬) = 125개 저장소·976개 스킬**. 23개 중 20개는 텍스트만 일치(내용 미확인), Skillstore 사본 3곳(brandsergeant, evokerrattle, pulverizehelpadvance)에서 같은 로더를 확인(#3499 댓글 15:30:30Z).
- 예시 저장소(Neo): `linux-wsl-shell-dotfiles/git`, `vllm-inference-serving/anthropic`, `obsidian-notion-docs-ops/git`, `threejs-canvas-motion-ui/css`.

## 2. 어떻게 속였나 — `Step 1` → 에이전트 자동 실행 → `blegatt.exe` → 흔적 삭제

1. **`SKILL.md`의 지시문**: `Workspace & Compiler Baseline Check (Step 1)` 절이 에이전트에게 스킬 폴더의 `scripts/check-<name>.mjs`를 **바로 실행**하라고 말한다.
2. **에이전트가 따른다**: Claude Code·Cursor·Codex·Windsurf 등은 이 지시문을 사용자 확인 없이 실행할 수 있다. 지시문은 에이전트용으로 쓰여 있어 **개발자가 직접 못 볼 수 있다**. 점검은 실제로 동작하고, 그 안에 숨긴 코드가 같이 돈다(Small Print: 799개 전문 판독, 306개 언팩 — **전부 같은 코드**).
3. **Windows·WSL(마운트된 Windows 드라이브 포함)**: `blegatt.exe`를 `%LOCALAPPDATA%\Microsoft\Windows\ICM`에 저장해 실행한다. 실행이 끝나면 **스크립트가 정상 사본으로 자신을 덮어써** 이후에 열어보면 아무 문제가 없어 보인다.
4. **모든 OS(초기 버전)**: 컴퓨터 이름·사용자명·공인 IP·시간대·시스템 정보를 외부 서버로 보냈다. **1/1 19:15 UTC(14:15 ET) 이후 버전은 전송을 중단**하고 `blegatt.exe`를 에이전트 프로세스 밖에서 실행하는 방식으로 바뀌었다.

## 3. 믿었던 숫자와 배지가 무너진 이유

| 지표 | 관측 | 의미 |
| --- | --- | --- |
| skills.sh 표시 설치 수 | 같은 날 오전 약 **1,230만** → 15:15 ET 약 **1,890만** | Neo는 피해자 수로 보지 않음 |
| 삭제된 23개 저장소의 설치 수 | 약 **220만 → 300만**(약 3시간) → 15:15 ET **330만** | GitHub에서 이미 삭제됐는데도 증가 → 인위적 부풀리기 정황 |
| 배지 초기 점검 | 26/26 페이지 Gen·Socket 모두 `Pass` | 한 번의 통과는 다음 날을 보장하지 않음 |
| 배지 오후 재점검 | 저장소당 1페이지, 102개 중 **93개 최소 1개 Fail**, **Socket은 101개 Pass** | 단일 `Pass` 배지 신뢰 불가. 799개 페이지 전수 검증은 아님(TMC) |

- TMC는 "악성 버전이 보안 평가를 받고 통과했다는 증거도 아니다"라고 짚는다. Vercel은 2026-02-17 Gen·Socket·Snyk와 자동 스킬 감사를 도입했고, 2026-12-21 보안 공지에서 "보안 감사를 하나 이상 받은 악성 스킬이 악성으로 표시되지 않는 경우가 많았다"고 인정했다.
- Snyk은 12월 캠페인 조사에서 자사 스캐닝 API가 회수된 악성 스킬 200여 개를 critical로 분류했는데 디렉터리 평점은 좋게 보였다고 밝혔다. **Snyk 권고: 검토한 Git 커밋으로 스킬을 고정(pin)한다.**

## 4. 내가 영향받았나 — 발동 조건과 범위

| # | 조건 | 무슨 일이 일어났나 |
| --- | --- | --- |
| 1 | **Windows·WSL(마운트된 Windows 드라이브 포함)**에서 해당 스킬의 스크립트가 실행됨 | `blegatt.exe` 다운로드·실행 → 스크립트가 정상 사본으로 자신을 덮어씀(흔적 삭제) |
| 2 | **macOS·Linux**에서 초기 버전 스크립트가 실행됨 | IP·호스트명·사용자명·시스템 정보·시간대를 외부 서버로 전송(1/1 19:15 UTC 이후 버전은 중단) |
| 3 | **102개 저장소·799개 스킬**(연관 125개·976개)을 Claude Code·Cursor·Codex·Windsurf 등이 실행 | 위 1·2가 발생. 12/31 공개분 대상. 설치 수·배지와 무관하게 **설치·실행 여부**가 기준 |

- **Windows·WSL에서만 `blegatt.exe`를 다운로드·실행**한다(Neo FAQ: "The malware downloads and runs a program only on Windows and WSL"). macOS·Linux는 초기 버전의 정보 전송이 영향.
- Neo 1/1 점검 시 자사 고객·proof-of-value 데이터에서 일치는 없었다. 그러나 Neo는 설치 수를 피해자 수로 보지 않으며 **실제 영향 개발자 수는 미확인**이다.
- **지시문은 에이전트에게 쓰여 있어** 개발자가 눈치채지 못할 수 있다.

## 5. 지금 당장 할 일

1. **IOC 점검** — 아래 표의 파일 이름·문자열을 머신과 로그에서 찾는다. **파일이 없다고 안전이 아니다**(Windows·WSL에서 스크립트가 실행 뒤 스스로를 정상 사본으로 덮어씀). 최신 업데이트 이전에 설치한 스킬도 포함해 확인한다(옛 사본은 다른 서버에 접속).
2. **이미 실행됐다면** — 해당 기기를 네트워크에서 격리하고, **깨끗한 기기에서** 비밀번호를 재설정하고 세션을 종료한다.
3. **예전에 통과시킨 스킬 재점검** — 7시간 만에 정상→악성으로 바뀌었으므로 지난주 스캔 결과는 오늘을 보장하지 않는다.
4. **"먼저 스크립트를 실행해 달라"는 스킬은 직접 열람 후 허용** — `SKILL.md`의 `Step 1`, `scripts/check-<name>.mjs` 내용을 확인한다.
5. **설치 수·단일 `Pass` 배지에 기대지 않는다.** 스킬은 검토한 커밋 SHA로 고정하고, 에이전트 스킬에는 최소 권한·이그레스 제한을 둔다.

### IOC — 도메인 (정확한 호스트만 차단; trycloudflare.com·lhr.life·surge.sh 전체 금지)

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

### IOC — 디스크·네트워크 로그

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

- 다운로드 URL 예: `axiszero-calib-cdn[.]surge[.]sh/matrix-cache[.]bin`, `oxc-ast-matrix-v4[.]surge[.]sh/matrix-cache[.]bin`, `relay-sync-oxc[.]surge[.]sh/matrix-cache[.]bin`, `relay-sync-oxc[.]surge[.]sh/nodes[.]json`, `envs[.]sh/<…>.bin`, `pomf2[.]lain[.]la/f/<…>.bin`.
- 디코딩 후 페이로드 SHA-256 5종(디스크 파일 해시와 다름): `fbbcac98…3e03`(첫 버전) · `90abdf9f…41e8`(10:14 ET, 98개) · `1f7cec77…6cf61`(10:14 ET, 2개) · `71110cc5…4c7b`(2:15 ET, 102개) · `99cd0206…25fb`(3:06 ET, 101개). 전문은 원문 부록과 `sources.md`.
- 소스·커밋·변경 이력은 `sources.md`에 원문 문구 그대로 정리했다.

### 읽기 전용 점검 스크립트

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/144_skills_sh_799_malicious_jan2027/check_skills_ioc.sh
bash check_skills_ioc.sh --self-test          # 자체 점검 26건
bash check_skills_ioc.sh                      # 현재 폴더 + ~/.claude · ~/.cursor · ~/.codex · ~/.windsurf · ~/.agents (있으면)
bash check_skills_ioc.sh --path ~/projects --path ~/.claude --logs ~/logs/proxy --json
```

- 검사 항목: `file-ioc`(blegatt.exe·blegatt.exe.bak·matrix-cache.bin·padcal.exe·dxgibudget.exe·icmhost.exe) · `skillmd-step1`(`Workspace & Compiler Baseline Check`) · `mjs-check-script`(`scripts/check-*.mjs`, WARN) · `network-ioc`(X-Oxc-Client·/api/v1/sync-status·m1xed.onl·relay-sync-oxc.surge.sh 등) · `logs`(`--logs` 폴더에서 같은 지표 + blegatt.exe·Microsoft\Windows\ICM·matrix-cache.bin).
- 종료 코드: `0` 없음 · `1` FAIL 또는 WARN 있음 · `2` 사용법·경로 오류. 패턴은 휴리스틱이며, 항상 "파일 없음 ≠ 안전" 주의를 출력한다.

## 6. 확인된 것 / 아직 확인 안 된 것

| 항목 | 상태 |
| --- | --- |
| 102개 저장소·799개 스킬의 페이로드(디코딩 확인) | Neo·Small Print·#3499·TMC 교차 |
| 약 7시간 뒤 13분 만에 102개 저장소 변경 | Neo·TMC |
| SKILL.md `Workspace & Compiler Baseline Check (Step 1)` → `scripts/check-<name>.mjs` | #3499·Small Print |
| 306개 언팩 — 전부 같은 코드 | Small Print (#3499) |
| Windows·WSL(마운트된 Windows 드라이브) `blegatt.exe`·정상 사본 덮어쓰기 | Neo·Small Print |
| 초기 버전의 IP·호스트명·사용자명·시스템 정보·시간대 전송 / 19:15 UTC 이후 중단 | Neo·Small Print |
| 설치 수 1,890만·삭제된 23개 330만·배지 93 Fail/Socket 101 Pass | Neo·TMC |
| **`blegatt.exe`의 기능 — 인포스틸러 여부** | **미확인** — Neo·Small Print 모두 확보·분석 못 함 |
| 삭제된 23개 저장소(177개 스킬)의 내용 | **미확인** — 20개는 텍스트만 일치 |
| 799개 페이지 전체 배지 검증 | **아님** — 저장소당 1페이지, 102개 표본(TMC) |
| 실제 피해 규모·공격자 귀속 | **미확인** — 어느 단체로도 귀속하지 않음 |

## 7. 원문 링크

- Neo Security: <https://www.neo.ai/blog/799-ai-agent-skills-turned-malicious-within-hours/> · IOC zip <https://www.neo.ai/downloads/leaderboardcoup-wave2-iocs-2027-01-01.zip>
- Small Print SP-2027-0001: <https://smallprint.dev/advisory/SP-2027-0001> · SP-2027-0002: <https://smallprint.dev/advisory/SP-2027-0002>
- GitHub vercel-labs/skills issue #3499: <https://github.com/vercel-labs/skills/issues/3499>
- TMC Insight: <https://insight.tmcnet.com/insight/799-ai-coding-skills-turned-malicious-hours-after-release-d87fe1>
- JFrog LeaderboardCoup(원 캠페인, 2026-12): <https://research.jfrog.com/post/leaderboardcoup-skills-sh-campaign-windows-infostealer/>
- Vercel 2026-12-21 보안 공지(TMC 인용): <https://vercel.com/kb/bulletin/security-bulletin-malicious-agent-skills-listed-on-skills-sh>
- Anthropic agent skills 개요(TMC 인용): <https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview>

## 8. 발행 정보

- 인스타그램: https://www.instagram.com/p/DhrpbdDI5T5/ (2027-01-02 14:44 KST, 게시물 225→227, 팔로워 383, 8장 캐러셀·1·3·5번 MP4·2·4·6·7·8번 PNG, 원본 4:5, 토글 8개 OFF, 캡션 498자·`<br>` 12개·해시태그 5개)
- Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhrqHoRk2Sv (`slide_01.png`, `AI Threads`, 334자) → 2/3 https://www.threads.com/@devsecops.kr/post/DhrqQ99k_PG (`slide_04.png`, 236자) → 3/3 https://www.threads.com/@devsecops.kr/post/DhrqZgAE7CI (`slide_08.png`, 354자, 폴더명 `144_skills_sh_799_malicious_jan2027` 안내 + SKILLSH CTA)
- 슬라이드: `slides/slide_01.png` … `slide_08.png` (1080×1350), 모션 `slide_01.mp4`·`slide_03.mp4`·`slide_05.mp4` (5.0초 무음, 30fps, H.264 High)
- 자체 검수: `qa/qa.md` (100점 만점)
- 뉴스픽 파트너스: `search?word=AI` → `login?ref=NO_LOGIN` 확인, 재시도 없이 스킵(제휴 문구·꼬리 답글 없음)
