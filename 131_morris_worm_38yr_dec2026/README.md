# MORRIS — 모리스 웜 원본 소스, 38년 만에 발굴 (1988 → 2026)

[한국어](README.md) | [English](README_en.md)

> **2026-12-31 06:00 KST 정규 슬롯 발행 완료** — 인스타그램: <https://www.instagram.com/p/DhlmTpJI1Ll/> · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhlnC81EziZ) → [2/3](https://www.threads.com/@devsecops.kr/post/DhlnWjyEySp) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhlnv8mE3Q8) · 댓글 DM 키워드 **`MORRIS`**.

1988년 11월 2일 인터넷을 마비시킨 최초의 인터넷 웜, **모리스 웜**. 38년 동안 어느 연구자도, 어느 교과서도 그 **원본 소스 코드**를 본 적이 없었습니다. 2026년 12월 28일, Stratosphere Laboratory의 **Sebastian Garcia(`eldraco`)**가 40C3(40th Chaos Communication Congress)에서 원본 소스와 파일 약 300개, 웜 백업 6개 버전을 발표하고 Internet Archive에 공개했습니다. 131편 카드뉴스의 상세 정리본입니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 원문 | [Hunting for the Worm. The recovery of the Morris Worm's original source code, after 38 years](https://www.stratosphereips.org/blog/2026/12/26/hunting-for-the-worm) — Sebastian Garcia, 2026-12-28 |
| 발표 | [40C3 Day 2, 2026-12-28 20:00–21:00 CET (54분)](https://events.ccc.de/congress/2026/hub/en/event/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years/) · 녹화 [media.ccc.de](https://media.ccc.de/v/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years) |
| 공개 | [Internet Archive `morris_worm_source_code_release`](https://archive.org/details/morris_worm_source_code_release) — 2026-12-27 업로드(Jason Scott), `exp/thing.dir` 17개 파일 + `morris_worm_source_code.tar` |
| 38년간의 "원본" | Purdue CERIAS FTP의 **디컴파일본 1개**뿐. `crypt()`와 함수 2개를 의도적으로 비움, 라우팅 등 코드 누락, **432개 내장 비밀번호 중 11개 누락**, sendmail 공격은 동작 안 함 |
| 발굴 | 1988년 관계자 30여 명에게 같은 이메일 → 익명 기관의 재판 기록 상자(약 2,000 cubic inches)에 있던 **자기 테이프 2개**(9-track ½" 릴, 8mm 카트리지)의 사본 `morris.tgz` |
| 규모 | 패키지 **약 300개 파일**, 웜 **백업 6개 버전**(1988-10-15 ~ 11-02), `morris.tgz` 안 `exp/thing.dir` 17개 파일 |
| 백업 비밀번호 | Unix `crypt`로 암호화 → 1988년 11월 Cornell **Dean Krafft**가 비밀번호 없이 첫 8바이트를 `#include`로 추측해 해독(알려진 평문 공격, Crypt Breakers' Workbench). 1990년 1월 재판에서 밝혀진 실제 암호는 **`simple`** |
| 첫 버퍼 오버플로 | `fhack.c`(1988-10-07): `fingerd` **512바이트 버퍼에 536바이트** 요청 — 400바이트 NOP sled + 28바이트 VAX `execve("/bin/sh")` + zeros + 24바이트 VAX call frame. **야생에서 처음 쓰인 원격 버퍼 오버플로** |
| 통념 반전 | "1/7 확률로 중복 검사를 건너뛴 버그가 인터넷을 죽였다" → **틀렸음**. 6만 호스트 1988년 시뮬레이션을 **0/7**(매번 검사)로 고쳐도 인터넷은 마비됨 |
| 진짜 원인 | "죽기로 표시된(die)" 웜이 실제로 죽기까지 **약 23분**(메인 루프 대기 15.5분 + 비밀번호 크랙 2~7분). 그동안에도 계속 공격해, 새 감염이 들어오는 속도가 죽는 속도를 이겼음 |
| 실무 체크리스트 | [retry-storm-checklist.md](retry-storm-checklist.md) — 종료(graceful shutdown)·재시도 폭주·백업 복원·기본 비밀번호 점검 (읽기 전용) |
| DM 키워드 | `MORRIS` |

## 1. 38년 동안 모두가 본 것은 디컴파일본 하나였다

- 인터넷에 돌아다니는 모리스 웜 디컴파일본은 **Purdue CERIAS FTP의 한 개**뿐이고, 나머지는 전부 그 사본입니다.
- 그 파일은 원본이 아닙니다. 원문 표현으로:
  - **"It is censored."** — `crypt()`와 두 host 함수가 의도적으로 비워짐. 원 디컴파일러의 메모: *"These might not be copyrighted, but I'm not taking the chance."*
  - **"Pieces are missing."** — 네트워크 인터페이스·라우트 읽기, 호스트 주소 해석, sendmail 응답 읽기가 비었거나 잘림. *"Fill in exact code later. It's pretty boring."*
  - **"It is broken on purpose."** — 모든 비밀번호 해시를 버리고, **432개 내장 비밀번호 중 11개가 누락**, sendmail 공격은 동작하지 않음.
- 그래서 통념과 달리, 38년간 아무도 실제 코드·주석·디버그 코드를 본 적이 없었습니다.

## 2. 발굴 과정 — "안녕하세요, 절 모르시겠지만"

1. 1988년 분석에 관여한 **30여 명**에게 같은 문장으로 메일을 보냈습니다.
   > "Hi. You don't know me, and this is going to sound weird, but I'm searching for the original source code of the Morris worm of 38 years ago."
2. 실패와 단서들: Gene Spafford의 테이프는 판독 불가, Mark Eichin·Keith Bostic은 없음, Phil Lapsley의 VAX `gcore` 3개는 text segment가 빠져 프로그램 코드가 없음.
3. 재판 기록을 떠올려 익명 기관에 같은 메일을 다시 보냈고, 답은 **"I believe we may have something. Check the description."** — "It all fit in about 2,000 cubic inches."(약 2,000 세제곱인치, 즉 상자 몇 개)에 **자기 테이프 2개**(9-track ½" 릴, 8mm 데이터 카트리지)가 있었습니다.
4. 기관이 원본 테이프를 만질 수 없다고 하자 **"I think someone made a copy of the tapes."** — 링크로 받은 파일이 `morris.tgz`.
5. `$ ls exp/thing.dir` → `Makefile  crack.c  don.oo  dumb.c  dumb.h  hit.c  hosts.c  if.c  l1.c  mkwds  mkwds.c  objects.c  other.c  tmp.c  wds.c  zs  zs.c`
6. 패키지에는 원본 바이너리, Berkeley 디컴파일본, 암호화된 파일, 프로그램, 기사, 편지 등 **약 300개 파일**과, Robert가 tar 백업을 만들어 둔 **웜 6개 버전**이 있었습니다. 이 원본 소스·바이너리·파일은 Internet Archive에 처음 공개됐습니다.

### 백업 6개 버전의 진화 (1988년)

| 날짜 | 원문 요약 |
| --- | --- |
| 10.15 | 가장 이른 사본 — rsh, 인근 게이트웨이 대상 `fingerd` 공격 |
| 10.19 | 인근 네트워크 무작위 스캔 |
| 10.20 | 디버그 빌드, 객체를 숨기는 더 강한 XOR 키 |
| 10.18–20 | finger 공격에 **10초 타임아웃** 하나 추가 |
| 10.29–11.02 | 비밀번호 크랙·sendmail 공격·**1/7 검사**를 넣은 대개편(대부분 공격은 아직 동작 안 함) |
| 11.02 | 전부 동작, 디버그 꺼짐, 문자열 숨김 |

## 3. 잠긴 백업과 비밀번호 `simple`

- 백업 파일들은 Unix `crypt` 명령으로 암호화돼 있었고, **1988년 11월 Cornell의 Dean Krafft**가 해독했습니다.
- 그는 비밀번호가 필요 없었습니다. 안에 든 게 C 파일이고 C 파일은 `#include`로 시작한다고 **추측**해서, 첫 8바이트 암호문 `2a ba ac af aa e1 b5 cc`를 `#include`로 놓고 알려진 평문 공격(Crypt Breakers' Workbench)으로 `crypt` 내부를 하나씩 복원한 것입니다.
- 1990년 1월 재판에서 Dean이 "비밀번호가 뭐였냐"고 묻자 Robert는 **"It's in the dictionary."**라고 답했습니다. 실제 암호는 **`simple`**.
- 실무 포인트: 지금도 사전 단어·기본 비밀번호(`simple`, `admin`, `password`)로 남아 있는 자격증명은 1988년과 같은 방식으로 뚫립니다. 비밀 저장소(vault)와 시크릿 스캐너로 먼저 정리하세요.

## 4. 원본이 새로 보여 준 것

- **`fhack.c` (1988-10-07)** — `fingerd`용 동작하는 원격 익스플로잇. 536바이트 요청을 512바이트 버퍼에 넣습니다. 안에는 **400바이트 NOP sled**, `execve("/bin/sh")`를 실행하는 **28바이트 VAX 코드**, 버퍼를 채우는 zeros, 리턴 주소가 sled를 가리키는 **24바이트 VAX call frame**이 들어 있습니다. **야생에서 처음 쓰인 버퍼 오버플로**입니다. (같은 시기 최초의 NOP sled 기록이기도 합니다.)
- **웜이 자기 안에 숨겨져 있었다** — 1988-11-02 20:51 Berkeley의 VAX에서 채취한 `gcore` 3개에서 네트워크 맵·신뢰 호스트·크랙 중이던 비밀번호 파일과 함께, 설명 안 되던 이진 블록 2개가 나왔고 그것이 `sun3.o`·`vax.o` 웜 바이너리(XOR 난독화)였습니다. XOR 함수 컴파일 코드 첫 10바이트를 키로 **새 바이너리 6개**를 복구했습니다.
- **제2 개발자설** — 1,318개 제어문의 스타일은 일관되지만 `don.o`(표준보다 10% 이상 빠른 `crypt()` 내부 루프)만 예외입니다. `if(x)` vs `if (x)` 같은 차이가 있으나 원문 결론은 **"Maybe. We don't know… It is inconclusive."** (미확인)
- **1/7 통념 반박** — 아래 5항목.

## 5. "1/7 버그"는 아니었다 — 진짜 원인은 약 23분

- 38년간 교과서는 "1/7 확률로 중복 감염 검사를 건너뛴 실수 때문에 컴퓨터가 웜으로 가득 차 죽었다"고 가르쳤습니다.
- 1988년 교수들은 "왜 시뮬레이션을 안 돌려 봤냐"고 했고, 연구팀은 1988년 인터넷을 모델링한 **60,000 호스트 시뮬레이션**을 만들었습니다(실제 사건에서 알려진 감염 호스트 수·지역·시점에 맞춰 **보정**한 모델).
- 비율을 **0/7**로 바꿔 모든 웜이 매번 중복 감염을 확인하게 해도 결과는 같습니다: **"The Internet still dies."**
- 이유: 컴퓨터에서 두 웜이 만나면 하나가 **"죽기로(die)" 표시**되는데, 바로 죽지 않고 **자신이 푼 비밀번호와 익스플로잇으로 계속 공격**한 뒤에야 멈춥니다. 죽기로 표시된 웜이 실제로 죽기까지 **약 23분**이 걸립니다.
  - 원문 각주(개략 추정): 메인 루프 대기 **15.5분**(Donn Seeley, 1989 계산) + 비밀번호 크랙 **약 2~7분**. 계정 271개 기준 약 18번 추측 × 271 = 약 4,900회 `crypt()` 호출 → 빠른 VAX 8600에서 약 2분, 1988년 일반 기기(VAX-11/780, Sun-3)에서 약 7분. 계정 수가 많을수록 늘어납니다.
- 원문의 정리: *"The real bug was not the 1/7 ratio. The real bug was that the worm was doing too many things that took too long; meanwhile other worms got in, saturating the compromised hosts."* — **새 감염이 들어오는 속도 vs. 오래된 웜이 죽는 속도**의 경주에서 웜이 설계상 지고 있었습니다.

## 6. 1988년의 23분 → 오늘의 종료·재시도 설정

| 1988년 모리스 웜 | 오늘의 대응 |
| --- | --- |
| "죽어라" 표시된 웜이 23분간 더 공격 | **graceful shutdown** 종료 대기(termination grace)와 요청 드레인이 길어지면, 그 사이 새 요청·재시도가 같은 인스턴스 위에 쌓임 |
| 중복 확인을 0/7로 고쳐도 마비 | **재시도 폭주(retry storm)**: 부하가 걸린 상태에서 클라이언트가 재시도를 반복하면 죽는 노드의 부하가 되살아남. 지수 백오프·지터·상한·재시도 예산·`Retry-After` 준수 필요 |
| 1988년 "왜 시뮬레이션 안 했나" | 배포 전 **부하·장애 시뮬레이션**(종료·타임아웃·재시도 설정을 실제로 흘려보기) |
| 테이프는 "판독 불가"가 되어 버림 | **백업은 다시 읽어 복원까지 해 봐야** 백업 |
| 백업 비밀번호 `simple` | 기본·사전 단어 자격증명 금지, 비밀 저장소 사용 |

세부 점검 항목은 [retry-storm-checklist.md](retry-storm-checklist.md)에 정리했습니다. 이 체크리스트는 **읽기 전용**(설정을 바꾸지 않고 확인만 하는 항목)이며 장비·서비스 접속 없이 문서만으로 점검할 수 있습니다.

## 7. 미확인·주의 사항

- **23분은 개략 추정**: 원문 각주가 "A rough estimate"라고 명시. 계정 271개 기준 계산이며 계정 수에 따라 달라집니다.
- **시뮬레이션 성격**: 실제 1988년 인터넷을 재현한 것이 아니라 알려진 실제 사건 결과에 맞춰 보정한 60,000 호스트 모델입니다.
- **Internet Archive 공개 범위**: 블로그는 저자가 받은 패키지를 약 300개 파일로 적었지만, 공개 아이템의 디렉터리 목록에는 `exp/thing.dir` 17개 파일과 `morris_worm_source_code.tar`(150 KB)가 보입니다. 블로그 댓글에 "공개분이 받은 것보다 완전하지 않다"는 지적이 있습니다(독자 주장). 카드뉴스에서는 "약 300개 파일·6개 버전 = 받은 패키지", "원본 소스 = Internet Archive 공개"로 구분해 표기했습니다.
- **테이프를 보관한 익명 기관 이름**: 원문이 비공개("I cannot name now because I don't have the authorisation"). 댓글에 Cornell University Library RMC를 지목하는 글이 있으나 확인된 사실이 아닙니다.
- **`don.o` 제2 개발자 여부**: 원문도 "inconclusive".
- **1988년 감염 규모(약 10% 등)**: 블로그 본문에 수치가 없어 카드뉴스·캡션에서 쓰지 않았습니다.

## 출처

- Stratosphere Laboratory (Sebastian Garcia, 2026-12-28): <https://www.stratosphereips.org/blog/2026/12/26/hunting-for-the-worm>
- 40C3 Fahrplan (2026-12-28, Day 2 20:00–21:00 CET): <https://events.ccc.de/congress/2026/hub/en/event/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years/>
- 40C3 녹화 (54분): <https://media.ccc.de/v/40c3-3056-hunting-for-the-worm-the-recovery-of-the-morris-worm-s-original-source-code-after-38-years>
- Internet Archive `morris_worm_source_code_release`: <https://archive.org/details/morris_worm_source_code_release>
- Hacker News 토론: <https://news.ycombinator.com/item?id=51095312> · <https://news.ycombinator.com/item?id=51096981>
