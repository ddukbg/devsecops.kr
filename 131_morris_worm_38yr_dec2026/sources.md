# 131편 MORRIS — 출처·팩트 대조·미확인 사항

- 제작: 2026-12-30 22:15~22:45 KST (사전 제작) · 2026-12-31 03:45 KST 4·5번 오브 여백 패치
- 대상 슬롯: 2026-12-31(목) 06:00 KST `📰-오전-데브섹옵스-카드뉴스-제작-발행`
- 상태: **2026-12-31 06:00 KST 정규 슬롯 발행 완료** (인스타그램 06:18 공유 완료 · Threads 3타래 06:31 완료 · GitHub `ddukbg/devsecops.kr/131_morris_worm_38yr_dec2026` 푸시 완료 · DM 규칙 `MORRIS` 등록)
  - 인스타그램: https://www.instagram.com/p/DhlmTpJI1Ll/ (8장 캐러셀, 게시물 212, 팔로워 323)
  - Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhlnC81EziZ → 2/3 https://www.threads.com/@devsecops.kr/post/DhlnWjyEySp → 3/3 https://www.threads.com/@devsecops.kr/post/Dhlnv8mE3Q8
  - GitHub: https://github.com/ddukbg/devsecops.kr/tree/main/131_morris_worm_38yr_dec2026 (커밋 `93a2268` → `0494307` 라이브 URL 반영)
  - 뉴스픽 파트너스: `partners.newspic.kr/search/searchWord?word=모리스웜` → `login?ref=NO_LOGIN` 리다이렉트 — 재시도 없이 스킵(뉴스픽 문구·Threads 꼬리 답글 없음).

## 1. 원문(1차) — Stratosphere Laboratory 블로그

- URL: https://www.stratosphereips.org/blog/2026/12/26/hunting-for-the-worm
- 제목: *Hunting for the Worm. The recovery of the Morris Worm's original source code, after 38 years*
- 저자·게시: Sebastian Garcia (`eldraco`), 2026-12-28 (페이지 표기 "December 28, 2026", URL은 /2026/12/26/)
- 2026-12-30 22:17~22:21 KST 브라우저로 직접 열어 본문 확인·캡처 (`sources_captures/blog_hero_full.png`, `blog_ls_full.png`, `blog_dies_full.png`)

### 원문 인용 대조표

| # | 슬라이드/캡션 주장 | 원문 근거(영문 그대로) | 상태 |
|---|---|---|---|
| 1 | 38년 동안 어느 연구자도 원본을 못 봤다 | "In 38 years, no researcher had ever seen the original source code of the most famous worm in history." | 확인 |
| 2 | 원본은 재판을 위해 확보됐고 "너무 위험" 판정 뒤 유실 | "The code was obtained for Robert Morris's trial, declared too dangerous, and then lost." | 확인 |
| 3 | 공개 디컴파일본은 Purdue CERIAS FTP의 한 개뿐 | "There is exactly one decompilation of the worm on the Internet: the one on the CERIAS FTP site at Purdue." | 확인 |
| 4 | `crypt()`와 함수 2개를 의도적으로 비움 | "It is censored. `crypt()` and two host functions were emptied on purpose." | 확인 |
| 5 | 코드 일부 누락·의도적으로 동작 안 함, 432개 내장 비밀번호 중 11개 누락 | "Pieces are missing…" / "It throws away every password hash, 11 of the 432 built-in passwords are missing, and the sendmail attack cannot work." | 확인 |
| 6 | 1988년 관계자 30여 명에게 같은 이메일 발송 | "I made a list of more than 30 people… I wrote to all of them with the same opening: 'Hi. You don't know me, and this is going to sound weird, but I'm searching for the original source code of the Morris worm of 38 years ago.'" | 확인 |
| 7 | 익명 기관의 재판 기록 상자(약 2,000 cubic inches)에 테이프 2개 | "one of them, which I cannot name now because I don't have the authorisation" / "It all fit in about 2,000 cubic inches." / "two magnetic tapes, a 9-track ½" reel and an 8mm data cartridge." | 확인 (기관명은 비공개) |
| 8 | 사본 `morris.tgz`를 받아 `exp/thing.dir` 17개 파일 확인 | `$ wget https://… -O morris.tgz` / `$ tar xzf morris.tgz` / `$ ls exp/thing.dir` → Makefile, crack.c, don.oo, dumb.c, dumb.h, hit.c, hosts.c, if.c, l1.c, mkwds, mkwds.c, objects.c, other.c, tmp.c, wds.c, zs, zs.c | 확인 |
| 9 | 패키지 약 300개 파일, 웜 6개 버전 백업(1988-10-15~11-02) | "The package had around 300 files… six versions of the worm, because Robert made tar backups of his work." / "The six backups run from October 15th to November 2nd, 1988" | 확인 |
| 10 | Unix `crypt`로 암호화, 1988년 11월 Cornell Dean Krafft가 비밀번호 없이 첫 8바이트를 `#include`로 추측해 해독 | "Those backups were encrypted with the Unix `crypt` command. They were readable only because, in November 1988, Dean Krafft at Cornell broke the encryption." / "He didn't need the password. He guessed what was inside: these were C files, and a C file starts with `#include`." | 확인 |
| 11 | 1990년 1월 재판에서 실제 암호는 `simple` | "Later, at the trial in January 1990, Dean asked Robert what the password had been. 'It's in the dictionary.' … The password was `simple`." | 확인 |
| 12 | `fhack.c`(1988-10-07), `fingerd` 512바이트 버퍼에 536바이트 요청. 400바이트 NOP sled + 28바이트 VAX `execve("/bin/sh")` + zeros + 24바이트 call frame | "`fhack.c`, dated October 7th, 1988: a working remote exploit for `fingerd`. It sends a 536-byte request into a 512-byte buffer. Inside there is a 400-byte NOP sled, 28 bytes of VAX code that run `execve("/bin/sh")`, zeros to fill the buffer, and 24 bytes that rebuild a valid VAX call frame…" / "This is the first buffer overflow exploited in the wild." | 확인 |
| 13 | 1988년 규모 6만 호스트 시뮬레이션을 0/7로 바꿔도 인터넷은 마비 | "We built a simulation of the Internet as if it were 1988: 60,000 hosts… Then we set the ratio to 0/7, so that every single worm checks every time if there's a previous infection." / "The Internet still dies." | 확인 |
| 14 | "죽기로 표시된" 웜이 계속 공격하고, 실제로 죽기까지 약 23분 | "one of them is marked to 'die'. But it doesn't die right away. Before it quits, a worm 'marked to die' keeps attacking, with exploits and with every password it has cracked… And a marked worm needs about 23 minutes to actually die.¹" | 확인 (각주: 개략 추정) |
| 15 | 23분 = 메인 루프 대기 15.5분 + 비밀번호 크랙 2~7분 | 각주 1: "A rough estimate. About 15.5 minutes are just the waiting in its main loop, as Donn Seeley calculated in 1989. On top of that comes the password cracking, about 18 guesses per account. On a machine with 271 accounts, that is roughly 4,900 `crypt()` calls: about 2 minutes on a fast VAX 8600, and about 7 minutes on a typical 1988 machine like a VAX-11/780 or a Sun-3." | 확인 |
| 16 | 원본은 Internet Archive에 공개 | "I contacted and worked closely with them to release the original source code, binaries and files of the Morris Worm, for the first time, at archive.org." | 확인 (아래 2번 항목과 함께 읽을 것) |
| 17 | `don.o` 제2 개발자 여부 | "So was there a second coder? Maybe. We don't know. Was the code copied? It is inconclusive." | 원문도 "inconclusive" — 슬라이드 미사용, README에 미확인으로만 기재 |

## 2. 교차 확인 소스

1. **40C3 Fahrplan (공식 발표 페이지)** — *Hunting for the Worm: The Recovery of the Morris Worm's Original Source Code After 38 Years*, 2026-12-28 20:00–21:00 CET, Day 2, speaker `eldraco`. 2026-12-30 22:19 KST 직접 조회.
   https://events.ccc.de/congress/2026/hub/en/event/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years/
   - "to this day, no researcher has ever seen its original source code. Until now, 38 years later." / "during this talk, finally, the original code will be published." (초록에도 "10% of the Internet" 등 통념 표현이 나오지만, 본문은 그 통념을 반박하는 구조)
2. **media.ccc.de 녹화** — 54분, 2026-12-28 (블로그 내 임베드 플레이어에서 재생 시간 54:27 확인).
   https://media.ccc.de/v/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years
3. **Internet Archive** — 아이템 `morris_worm_source_code_release`, *Morris Worm Source Code* (by Robert Tappan Morris, Publication date 1988), Addeddate 2026-12-27 03:43:32, Uploaded by Jason Scott, 컬렉션 malwaremuseum·softwarehistory, Item Size 462.5K, "download 25 Files / 24 Original". 2026-12-30 22:30 KST 직접 열어 확인 (`sources_captures/archive_item.png`).
   https://archive.org/details/morris_worm_source_code_release
   - 다운로드 디렉터리 목록(검색 스니펫): `Makefile`, `crack.c`, `don.oo`, `dumb.c`, `dumb.h`, `hit.c`, `hosts.c`, `if.c`, `l1.c`, `mkwds`, `mkwds.c`, `objects.c`, `other.c`, `tmp.c`, `wds.c`, `zs`, `zs.c` + `morris_worm_source_code.tar`(150 KB) — 즉 `exp/thing.dir` 17개 파일과 tar.
4. **Hacker News 토론** — item 51096981 (2026-12-29 00:30 UTC, "The actual source code: …"), 및 원글 토론 item 51095312. 댓글에서 "It is not the complete actual source code"라는 지적과 "It appears to be all of the source code"라는 반론이 갈림 → 아래 3번 유의사항.
5. **DEV Community 해설** — Michael Montuori, 2026-12-29, "The 1/7 Reinfection Myth Was Wrong: What the Original 1988 Morris Worm Source Code Actually Shows". 1/7 통념 반박·Internet Archive 공개(커레이터 Jason Scott)·`fhack.c` 설명이 원문과 같은 방향.

## 3. 미확인·유의 사항

- **23분은 "rough estimate"**: 원문 각주가 직접 "개략 추정"이라고 밝힘. 15.5분은 Donn Seeley(1989) 계산, 2~7분은 계정 271개·약 4,900회 `crypt()` 기준. 계정 수에 따라 달라진다고 원문에 명시 → 슬라이드 7 각주·README에 그대로 표기.
- **시뮬레이션 성격**: 1988년 실제 인터넷을 다시 돌린 것이 아니라 "known of the real event(감염 호스트 수·지역·시점)"에 맞춰 보정(calibrated)한 60,000 호스트 모델임. 슬라이드 6 각주·README에 표기.
- **Internet Archive 공개 범위**: 블로그는 저자가 받은 패키지를 "around 300 files"로 적었고, Internet Archive 아이템 디렉터리는 `exp/thing.dir` 17개 파일 + 150 KB tar(24 original files)만 보임. 블로그 댓글에서도 "archive.org release is not complete compared to what you describe as receiving"이라는 지적이 있음(독자 주장, 필자 답변은 확인 시점에 없음). 그래서 슬라이드 3은 "약 300개 파일·6개 버전"을 **받은 패키지** 기준으로, "공개"는 **원본 소스가 Internet Archive에 공개됐다**는 범위로만 표기했다.
- **익명 기관**: 블로그는 "I cannot name now because I don't have the authorisation"이라며 기관명을 공개하지 않음. 블로그 댓글에 Cornell University Library RMC를 지목하는 글이 있으나 **원문이 확인한 사실이 아니므로 사용하지 않음**.
- **`don.o` 제2 개발자설**: 원문도 "Maybe. We don't know… inconclusive." → 슬라이드에서는 다루지 않고 README·체크리스트에만 미확인 항목으로 적었다.
- **연대기 표기**: 블로그 게시일은 2026-12-28(40C3 발표일과 같은 날), URL 경로는 /2026/12/26/. 슬라이드에는 2026.12.28로 표기.
- **1988년 감염 규모 수치(약 10% 등)는 슬라이드·캡션에 쓰지 않았다**: 블로그 본문이 수치를 제시하지 않음(40C3 초록에만 "took down 10% of the Internet"이라는 통념 문구).

## 4. 캡처·파일 목록

| 파일 | 내용 |
|---|---|
| `sources_captures/blog_hero_full.png` | 2026-12-30 22:20 KST, Stratosphere 블로그 상단(제목·지도 일러스트). 표지 오브 렌즈의 원본 |
| `sources_captures/blog_headline_crop.png` | 위 캡처에서 제목 영역만 크롭(920×625) — 표지 렌즈에 사용 |
| `sources_captures/blog_ls_full.png`, `blog_ls_crop.png` | 본문 `$ wget … -O morris.tgz` ~ `ls exp/thing.dir` 블록 |
| `sources_captures/blog_dies_full.png`, `blog_still_dies_crop.png` | "The Internet still dies." ~ "about 23 minutes" 문단 |
| `sources_captures/archive_item.png` | Internet Archive 아이템 페이지(2026-12-30 22:30 KST) |
| `slides/slide_01.png`~`slide_08.png` | 1080×1350 정지 8장 |
| `slides/slide_01.mp4`, `slide_03.mp4`, `slide_05.mp4` | 5.0초·30fps·150프레임·H.264 High·yuv420p·무음·faststart |
