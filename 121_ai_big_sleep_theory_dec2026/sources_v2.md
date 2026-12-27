# 121편 v2 — 실제 자료 캡처 배경 재제작 기록

- 작업: 2026-12-28 · 사용자 요청 `"[#40556] 실제 자료캡쳐해서 배경사진으로 넣으면 좋을듯"`에 대한 v2 미리보기
- 상태: **미리보기 전용** — 인스타·Threads 업로드, GitHub 푸시, DM(`BIGSLEEP`) 등록, 뉴스픽 링크 추가 **모두 안 함**
- v1 보존: `../v1_backup/` (기존 `slide_01~07.png`, `slide_01/03/05.mp4`, `qa/`, 빌드 스크립트 복사본). 원래 파일은 손대지 않음.
- 팩트 기준: v1과 동일한 `../sources.md` / `../qa.md`. 슬라이드 문구·숫자는 **한 글자도 바꾸지 않음**. 실제 캡처가 장식 배경으로만 들어가므로 v1의 팩트 교정(`C팀 12.6개월 가장 늦음`, `가격 이력 34개`, `2.5개월마다 반값`, `7.2/3.6개월`)도 그대로 유지된다.
- 캡션·Threads 초안(`../caption.txt`, `../threads.txt`)은 v1 그대로이며 변경 없음.

## 1. 무엇이 바뀌었나 (v1 → v2)

| 항목 | v1 | v2 |
|---|---|---|
| 배경 | 완전히 평평한 다크 `#0B0D14` + 약한 글로우 | **실제 공개 자료 캡처**(arXiv 원문 PDF 288dpi 렌더 · 36Kr 스크린샷 · 나무위키 스크린샷)를 어두운 에디토리얼 톤으로 깐 배경 + 다크 스크림 |
| 레이아웃·타이포·배지·본문 | 116편식 7장 (그대로) | **동일** (좌우 여백 84px, 번호 배지, 제목 100px ExtraBold, 본문 42px SemiBold·실측 42px 유지, 카드 912×456/1080×560) |
| 4번 그림 | 코드로 그린 3팀 막대 카드 | **실제 논문 Figure 1a 원본 픽셀 크롭**을 흰 종이 클리핑 카드(912×456)로. 배경은 실제 **Figure 3**(가격 추이 차트) + `Prices fall in steps` 문단 |
| 6번 그림 | 7개월 게이지 카드(그대로 유지) | 게이지 카드 유지 + 배경에 **실제 Table 4 원문 표** + §6.1 본문 |
| 3·5·7번 모션 | 우주선/갈림길/일출 그림만 모션 | 그림 모션 **그대로** + 그 아래 텍스트 영역 뒤로 실제 논문 문단·표·요약 박스 캡처 |
| 1번 표지 | 픽셀 밤 풍경 + 별/구름/Zzz 모션 | **실제 arXiv 논문 1쪽 전체**(arXiv 사이드바·제목·초록·Keywords·Figure 1a/1b·캡션)를 다크 톤으로 깔고 미세 줌 1.05→1.125 + 천천히 위로 팬(182→112px) 모션 |
| 하단 표기 | `@devsecops.kr`만 | `@devsecops.kr` 유지 + 왼쪽에 작은 `자료:`/`배경:` 출처 한 줄(22px, 1222px) |

### 다크 에디토리얼 톤 변환 규칙 (`build_v2_121.py`)

- 흰 종이 문서(arXiv PDF: `kind="paper"`): 흰 종이 → `#0C0F1A`(배경과 같은 밤색), 검은 잉크 → 슬레이트 블루(ink 64~86, 76~100, 108~134). 즉 **실제 페이지의 글자·차트·표 모양을 그대로** 저채도 다크 톤으로 뒤집어 은은하게 깐다(무가공 원본은 `sources_captures/`에 별도 보존).
- 색 배경 스크린샷(36Kr 헤드라인 카드: `kind="flat"`): 극성 유지, 밝은 헤드라인 글씨만 슬레이트로.
- 공통: 낮은 대비의 고스트(본문 영역 유효 밝기 p95 ≈ 34~43) + 텍스트 밴드에는 `#0B0D14` 스크림(0.56~0.86) + 제목·본문 글자에 부드러운 검은 그림자. 텍스트 영역 글자 크기·위치는 v1과 동일.

## 2. 장별 배경 매핑 (크롭 좌표는 `sources_captures/source_index.md`)

| 장 | 배경 캡처 | 처리 | 하단 출처 표기 |
|---|---|---|---|
| **1 표지** (`slide_01.png`/`slide_01.mp4`) | arXiv 1쪽 전체 (`p1_page_full`, 2448×3168) | 다크 반전 고스트, 초록·Keywords·Figure 1a/1b는 잘 보이게, 제목 밴드만 0.82~0.90 스크림 | `자료: arXiv:2612.38354v1 원문 1쪽 (2026-12-23)` |
| **2** | 위: 36Kr 헤드라인 카드(`w_36kr_card`) / 아래: 나무위키 `1. 개요` 정의(`w_namu_definition`) | 36Kr는 글씨만 은은하게(제목 밴드 스크림 0.60~0.66), 나무위키는 종이 반전 고스트(본문 밴드 0.62) | `배경: 36Kr (2026-12-21) · 나무위키 '대수면 이론'` |
| **3** (`slide_03.mp4`) | PDF 2쪽 §1 Introduction 전체(`p2_intro`: Far Centaurus·Gottbrath 26개월·wait calculation 문단 포함) | 종이 반전 고스트 + 0.9px 블러, 하단만 노출(상단 560px는 우주선 모션 패널) | `배경: arXiv:2612.38354v1 §1 Introduction (Far Centaurus)` |
| **4** | 위: PDF 6쪽 Figure 3(가격 추이 3패널, `p6_figure3`) / 아래: `Prices fall in steps` 문단(`p6_price_paragraph`) / **카드: PDF 1쪽 Figure 1a 세 팀 막대 원본 크롭(`p1_figure1a_bars`)을 흰 종이 카드로** | 배경 고스트는 은은하게, 카드는 무변색 원본(흰 종이 `#FAF9F5` + 그림자 + 헤어라인) | `배경: arXiv:2612.38354v1 Figure 3 · 카드: Figure 1a 원문` |
| **5** (`slide_05.mp4`) | PDF 5쪽 Table 1(Six Big Sleep stories from 2026) 전체(`p5_table1`) | 종이 반전 고스트 + 0.9px 블러, 하단만 노출 | `배경: arXiv:2612.38354v1 Table 1 (Six Big Sleep stories)` |
| **6** | 위: PDF 14쪽 Table 4(When to sleep: a playbook) + 캡션(`p14_table4`) / 아래: §6.1 playbook 본문(`p14_sec6`) | 표는 거의 샤프하게(0.62~0.64 스크림), 아래 본문은 0.9px 블러 + 0.66 스크림 | `배경: arXiv:2612.38354v1 Table 4 (When to sleep: a playbook)` |
| **7** | 위: PDF 1쪽 Abstract 마지막 5줄(`Our advice, …`) + Keywords(`p1_abstract_advice`) / 아래: PDF 2쪽 `Our answer` 요약 박스(`p2_answer`) | 종이 반전 고스트 + 0.6px 블러 | `배경: arXiv:2612.38354v1 Abstract · 'Our answer'` |

### 4번 카드(Figure 1a 원본)에 대해

- PDF 1쪽 Figure 1a(`a Tied work (θ = 1)`)에서 세 팀 막대·라벨·축(`Early Bird starts now / Sleeper naps 4.4 months / Oversleeper naps 12 months`, `0 4 8 12 Months from today`)을 **원본 픽셀 그대로** 크롭(4배 렌더 → 840×488). 비용 열(`κ=0/κ=1`)과 그림 헤더는 카드 폭(912×456)에서 글자가 작아지지 않도록 잘라냈다.
- v1의 코드 막대 카드와 같은 사실: Oversleeper 막대가 12에서 12.6까지 이어짐 → **"C(내내 잠) 12.6개월 가장 늦음"** 그대로. 밈의 "C팀 3주 승리" 주장은 없음.
- 본문 4줄이 한국어로 같은 숫자를 모두 말하므로, 영문 Figure 라벨을 읽지 않아도 핵심 정보가 390px에서 확보됨(본문 42px→15.2px).

## 3. v2 산출물

| 경로 | 내용 |
|---|---|
| `slide_01.png` ~ `slide_07.png` | 1080×1350 RGB PNG 7장 |
| `slide_01.mp4` | 표지 모션 5.0s — arXiv 1쪽 미세 줌 1.05→1.125 + 위로 팬(182→112) + 좌우 12px 드리프트, 제목 고정 |
| `slide_03.mp4` | ② 우주선 모션 5.0s (v1 모션 유지) + §1 캡처 배경 |
| `slide_05.mp4` | ④ 갈림길 모션 5.0s (v1 모션 유지) + Table 1 캡처 배경 |
| `qa/phone_all_390_v2.png` | 7장 390px 폰 실크기 점검 시트 |
| `qa/mp4_frames_121_v2.png` | 인코딩된 v2 mp4 3개에서 직접 뽑은 프레임 시트 |
| `qa/compare_v1_v2.png` | v1 vs v2 비교 시트 (표지·2·4·6번) |
| `qa/metrics_v2.json` | 텍스트 영역 배경 대비 실측 |
| `sources_captures/` | 실제 캡처 원본(원문 PDF·288dpi 페이지·웹 스크린샷·HTML) + 크롭 + `source_index.md` |
| `build_v2_121.py` | v2 정지 슬라이드 렌더 스크립트(배경 엔진 + 7장 + 표지 프레임) |
| `build_motion_v2.py` | v2 모션 MP4 3종 렌더 |
| `make_qa_v2.py` | QA 시트 3종 + metrics JSON 생성 |
| `qa_v2.md` | 자체 검수 기록(점수·대비·안전영역·캡처 성공/실패) |

## 4. 재현 방법

```bash
cd downloads/post_121_big_sleep_theory_20261227/v2
python3 build_v2_121.py          # slide_01~07.png
python3 build_motion_v2.py       # slide_01/03/05.mp4
python3 make_qa_v2.py            # qa/*
```

- 폰트: `../../.cache/fonts/Pretendard-*.otf` (v1과 동일)
- v1 헬퍼(배지·타이포·우주선/갈림길/일출/타임라인/게이트 그림)는 `../build_carousel_121.py`를 import해서 그대로 사용(수정 없음).
