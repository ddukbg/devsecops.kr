# 116편 「AI가 슈퍼마리오를 56초 만에」 팩트체크 · 출처 (2026-12-27 교차검증)

주제: Reddit r/ChatGPT 화제 글 "AI가 슈퍼마리오 브라더스를 1분 안에 깼다" (12/24 전후) + Mastodon `@nep` 요약 글.
카드뉴스 7장과 릴스 36편이 같은 팩트 기준을 씁니다.

## 슬라이드 ↔ 주장 매핑

| 슬라이드 | 표현 | 근거 |
| --- | --- | --- |
| 1 표지 | AI가 슈퍼마리오를 56초 만에 깬 비결 · `AI 게임 실험` | 3,416프레임 = 0:56.839 (`ratnes` `runs/README.md`) |
| 2 | 보통 5분, AI는 56초 | 사람 실시간 최고 4:54.299(Niftski)·"보통 사람은 5분 가까이" |
| 3 | 63칸 메모장에 86줄 우겨넣기 | 같은 프레임 다수 적 처치 → `$0300` 목록 63칸 → 86칸 초과 |
| 4 | 버튼이 명령어로 착각 · 위+아래 동시 입력 | 컨트롤러 바이트(`$06FC`)가 6502 명령어로 실행 · 상+하 동시 7프레임 |
| 5 | 보스도 안 잡고 엔딩 직행 | `JMP ($008C)`→World 8, `JMP ($0086)`→`$82EE` 엔딩 모드 |
| 6 | 잠깐, 실제 게임기는 아니에요 · 사람 최고 기록 4분 54초와 달라요 | "Not yet tested on a real console" · 4:54.299 별도 부문 |
| 7 | 은행 앱과 서버도 똑같아요 | 버퍼 오버플로우·입력 검증 일반 개념(익스플로잇 코드 없음) |

## 1. 확인한 원출처·교차 소스

| 구분 | 링크 | 확인 내용 |
|---|---|---|
| 원 화제 글 (Reddit r/ChatGPT) | https://www.reddit.com/r/ChatGPT/s/gc2zHKuXA5 (직접 fetch 403) | 제목 "AI found a way to beat Super Mario Bros in under a minute. The record stood at 4:54 for 15 years", 작성 u/neeraj1bh — 레딧 미러 reddtastic.com/r/ChatGPT 목록과 한국어 번역 미러 noriter.com/posts/5358671 에서 제목·작성자·댓글 반응 확인 |
| Mastodon 요약 | https://mstdn.ca/@nep/117844260629515756 (2026-12-24 20:05, Travis 'Nep' Smith) | "같은 순간 다수 적 처치 → 버퍼 오버플로우 → 최종 완료 상태 조작", "좌·우 동시 입력 가능(패드는 불가)", "AI가 코드를 인간 경험에 갇히지 않은 관점으로 봤다"는 주장. 원문 fetch 성공 |
| 프로젝트 원문 (1차) | https://github.com/mikolalysenko/ratnes (README, runs/README.md) | Mikola Lysenko의 NES 사이클 정확 정형 모델/에뮬레이터 `ratnes`(Rattle 작성, MIT, 2026-12-19 공개). Mario 3,416프레임 = 0:56.839, `runs/mario-3416.fm2`. ratnes·Mesen 2.1.1(4,976/4,976 프레임 RAM 일치)·FCEUX에서 재생 확인, "Not yet tested on a real console", TASVideos 게재 없음. 하한 증명은 372프레임(미완) |
| 메커니즘 추적 (1차) | https://github.com/ntuaha/mario_speedrun_2026 , https://raw.githubusercontent.com/ntuaha/mario_speedrun_2026/main/docs/faster-1-2.md | 1-2 경로 프레임별 추적. 3342~3343 적 점수·코인·벽돌로 그리기 목록 `$0300` 63칸 → 86칸 초과(`$0340` 덮어씀), 3378 첫 벽돌, 3385~3429 일시정지, 3448 마리오 상태 40, 3449 점프 테이블 이탈, 3450~3456 `$06FC`(P1·P2 버튼 바이트+00)를 매 프레임 명령어로 실행: 3450 `0E 8C` ASL $008C / 3451 `0E 8D` / 3452 `EE 87` INC $0087 / 3453 `0E 1D` / 3454 `6C 8C` JMP ($008C)→$82A0 World 8 / 3455 `0E 86` / 3456 `6C 86` JMP ($0086)→$82EE 모드 2(엔딩). NesHawk(BizHawk) 재현, 실기 미검증. 이 프로젝트는 "첫 JMP 메커니즘은 Kan18/smb1 'Memory corruption'이 먼저 기술했다"고 명시 |
| 언론/기술 정리 | https://pasqualepillitteri.it/en/news/47024/claude-assisted-exploit-beats-super-mario-bros-57-seconds (12-25) | Lysenko가 "주로 claude 5.6"과 함께 ratnes 개발. 3,416프레임 파일에 좌+우 동시 21프레임, 상+하 동시 7프레임, 2P 컨트롤러 사용 포함. 사람 기록 4:54와 별개(TAS), 실기 미검증, 최소 시간 증명 아님 |
| 영문 정리 | https://www.eyerys.com/articles/timeline/how-ai-helped-finish-super-mario-bros-under-90-seconds-and-cut-three-minutes-best-time , https://aifrontierpost.com/articles/mario-ace-ratnes-formal-nes-model-video-dec24/ | 12-22 버퍼 오버플로우 발견 → 4:24.514 → 4:16 → 1:59 → 1:27.652 → 56.8초. AI는 에뮬레이터 안이 아니라 탐색·스크립트 조향 계층. 12-24 기준 "not yet optimal or formally verified, not yet on real hardware" |
| SNS 반응 | https://digg.com/ai/cab1j2bn (SummoningSalt·mmitchell_ai·yoavgo), https://www.speedrun.com/smb1/forums/brkwf (SMB1 포럼, KingKappa "ACE in 2-1 (and later 1-2) was discovered (mostly by AI)... separate categories for ACE") | "TAS·실시간 아님", "기록 대체 아님·별도 부문" 논쟁. 커뮤니티도 메커니즘 파악 중 |
| 이전 연구 | https://negative-seven.github.io/smb1explained/ (VRAM_Buffer1 63바이트·`$340` 덮어쓰기 설명), https://negative-seven.github.io/smb1ace/ (SMB1 ACE FAQ), Kan18/smb1 | 63바이트 VRAM 버퍼 오버플로우 자체는 신규 발견이 아님(오래전부터 문서화). Clipzag 요약(https://clipzag.com/watch?v=p7nSALQKN68)은 "overflow itself was not new: negative-seven documented it by 2021"이라고 정리 |

## 2. 사실로 확인된 것

- 2026-12-19 `ratnes` 공개(Claude와 함께 개발, Rattle 언어). 목표는 슈퍼마리오 브라더스 완주 최소 프레임 **하한 증명**.
- 12-22 버퍼 오버플로우 발견 → 12-24~25 사이 World 2-1 경로(약 91초)와 World 1-2 경로 **3,416프레임 = 0:56.839** 공개.
- 메커니즘: 한 프레임에 적 점수·코인·벽돌 갱신이 겹쳐 **63칸 화면 갱신(VRAM) 목록이 86칸으로 초과** → 목록 포인터·메모리 손상 → 마리오 상태 값이 점프 테이블 범위를 벗어남 → **7프레임 동안 컨트롤러 바이트 2개(`$06FC`)가 그대로 6502 명령어로 실행** → `JMP ($008C)`로 World 8, `JMP ($0086)`으로 엔딩 모드.
- 입력 파일에 **실제 NES 패드로는 불가능한 조합**이 포함됨: 좌+우 동시 21프레임, 상+하 동시 7프레임, 2P 컨트롤러 동시 사용. (영상의 "상·하 동시 입력" 문구는 이 부분)
- 검증 범위: ratnes, Mesen 2.1.1(RAM 4,976프레임 전부 일치), FCEUX, NesHawk 재생. **실기(NES) 미검증**, TASVideos 미등재, 최소 시간 증명 아님(현재 증명된 하한 372프레임 ≈ 6.2초).
- 사람 실시간 Any% 최고 기록(4:54.299, Niftski 2026-10-31)과는 **다른 부문**(TAS·ACE). 사람 기록은 그대로 유효.

## 3. 미검증·과장·논쟁 (영상·캡션에 반영한 방식)

| 주장 | 판정 | 반영 |
|---|---|---|
| "AI가 (단독으로) 새 버그를 발견했다" | 과장·논쟁. ratnes는 Claude와 함께 만든 도구이고, AI는 탐색·스크립트 계층. 63바이트 버퍼 오버플로우와 첫 JMP 메커니즘은 negative-seven·Kan18 등이 이전에 문서화 | 상단 검증 칩 "커뮤니티 화제 · TAS · 에뮬레이터 검증만 (실기 미확인)", 마지막 패널 "에뮬레이터만 검증 / 실기(NES) 미검증", 캡션 "예전부터 알려진 버그, AI는 탐색과 입력을 찾는 데 쓰임" |
| "좌·우 동시 입력이 버퍼 오버플로우를 일으킨다" | 부분적. 1-2 경로에서 오버플로우는 같은 프레임 다수 갱신(적 점수·코인·벽돌)이 원인이고, 동시 방향 입력은 이후 컨트롤러 바이트를 명령어로 쓰는 단계에서 사용됨(상+하 동시 등) | 영상 8.6초 터미널 "상·하 동시는 실제 패드로 불가", 캡션 "상·하 동시 입력 같은 비정상 값도 들어갔어요" |
| "4분 54초 기록을 깼다" | 아님. TAS·ACE 별도 부문, 리더보드 미등재 | 영상 자막 "인간 실시간 최고 4:54.299 · 이건 에뮬레이터 TAS", 마지막 패널 "비교 대상 아님", 캡션 명시 |
| "실제 하드웨어에서도 된다" | 미검증 (원문 "Not yet tested on a real console") | "실기(NES) 미검증" 표기 |
| Reddit 원문 점수·댓글 수 | 직접 확인 불가(레딧 fetch 403). 미러·번역으로 제목·작성자·주요 반응만 확인 | 점수·댓글 수는 영상·캡션에 쓰지 않음 |

## 4. 영상·캡션에 쓴 수치의 출처 매핑

- 3,341→3,456 프레임, 3,416프레임(0:56.839), 63→86칸, `$06FC`, 3450~3456 바이트/명령어 표, `$82A0` World 8, `$82EE` 엔딩: ntuaha/mario_speedrun_2026 `docs/faster-1-2.md` + ratnes `runs/README.md`
- 좌+우 21프레임·상+하 7프레임, 2P 사용: pasqualepillitteri.it 정리(12-25)
- 하한 372프레임: ratnes README
- 사람 기록 4:54.299(Niftski, 2026-10-31): eyerys / aifrontierpost
