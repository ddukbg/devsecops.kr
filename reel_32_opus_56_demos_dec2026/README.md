# Claude Opus 5.6 · Sonnet 5.6 공식 출시 + 실제 공식 데모 영상 모음 (2026-12-21)

[한국어](README.md) | [English](README_en.md)

2026년 12월 21일, Anthropic이 **Claude Opus 5.6**과 **Claude Sonnet 5.6**을 공식 발표했습니다. 가격은 5.5와 같고, claude.ai 무료 플랜의 기본 모델이 **Sonnet 5.6**으로 바뀌었습니다. 이번 발표에서 가장 눈에 띄는 건 영상입니다. Opus 5.6은 영상 생성 모델이 아니라 **코드를 써서** 이미지와 영상을 만듭니다. 팬케이크 시럽 20초 광고, 레드우드 숲에서 원자까지의 연속 줌, 물풍선·우유·성냥·팝콘 슬로모션, 지구 300조각 퍼즐, 트리케라톱스 3D 공룡, 금문교 Blender 애니메이션, 모터 겸용 회로기판까지 공식 데모가 함께 공개됐습니다. [^1] [^2] [^3] [^4]

> 같은 프롬프트로 Opus 5.5와 5.6을 나란히 돌린 비교 데모가 핵심입니다. 지구 300조각 퍼즐은 5.5가 28조각, 5.6이 300조각을 맞췄습니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 공개일 | **2026-12-21** (Anthropic 발표·Changelog · Generally available) |
| 모델 | Claude Opus 5.6, Claude Sonnet 5.6 |
| 가격 (백만 토큰 당) | Opus 5.6 입력 **$4** · 출력 **$20** / Sonnet 5.6 입력 **$2** · 출력 **$10** (5.5와 동일) |
| 무료 플랜 기본 모델 | claude.ai 무료 플랜이 **Sonnet 5.6**으로 변경 |
| Fast mode | Opus 5.6, 최대 **2.5배 속도**, **$8 / $40** per million tokens, Google Cloud 우선(Anthropic managed·Google managed), Claude Platform 곧 제공 |
| 제공 클라우드 | AWS, Google Cloud, Microsoft Foundry |
| 연말 사용량 이벤트 | **12-21 ~ 1-3 오후 4시 PT**, 대상 Pro·Max·Ultra·Team·seat-based Enterprise, 사용량 **최대 2배** |
| 무료 리셋 1회 | 대상 사용자 대부분에게 banked reset 1회, **12-24 23:59 PT**까지 사용 |
| 새 기능 | **Claude 3D Builds** (대화로 3D 객체 설계·다듬기·3D 프린트용 내보내기), **Claude Duet** (Opus 5.6·Sonnet 5.6 순차 롤아웃) |
| Enterprise | 기본 꺼짐, **2027-01-05** 설정 기반으로 업데이트 (Changelog) |
| 확인 시각 | 2026-12-22 08:53~09:05 KST (공식 페이지 4곳 직접 열어 교차) |

## 출시 핵심 변경점

1. **가격 동결** — Opus 5.6은 입력 $4·출력 $20, Sonnet 5.6은 입력 $2·출력 $10(백만 토큰). 발표 페이지와 Opus 제품 페이지 모두 5.5와 같다고 명시합니다. [^1] [^3]
2. **무료 플랜 기본 모델 교체** — claude.ai 무료 플랜 기본 모델이 Sonnet 5.6이 됐습니다. [^1] [^4]
3. **연말 프로모션** — 12월 21일부터 1월 3일 오후 4시 PT까지 eligible Pro·Max·Ultra·Team·seat-based Enterprise 사용량 한도가 최대 2배가 됩니다. 12월 21일 오전 10시 PT 이전에 계정(Team·Enterprise는 조직)이 생성된 경우 자동 적용입니다. 해당 시점 eligible 플랜이던 대부분 사용자에게 무료 banked reset 1회가 들어가고, 12월 24일 23:59 PT까지 써야 합니다. Max는 게스트 패스 1개, Ultra는 2개가 추가됩니다(구독 31일 이상·웹 결제·일부 국가 제외, `Terms apply`). [^1]
4. **새 기능** — **Claude 3D Builds**는 3D 객체를 대화로 설계하는 새 아티팩트로, 만들고 다듬고 내보내 실제 제작·3D 프린트까지 이어집니다. **Claude Duet**은 Opus 5.6·Sonnet 5.6 둘 다 순차 롤아웃됩니다. **Fast mode**는 Opus 5.6에서 최대 2.5배 속도로 동작하고 $8/$40 per million tokens입니다. [^1] [^3] [^4]
5. **클라우드 제공** — AWS, Google Cloud, Microsoft Foundry에서 제공합니다. [^1] [^4]
6. **맥락** — 같은 발표에서 Claude 헌법(constitution)도 새 버전이 공개됐습니다. [^1]

## 영상 모델이 아니라 코드로 만듭니다 — 공식 데모 7선

Anthropic은 발표 페이지에서 "It is not an image or video model—that is, it was not trained specifically to produce images or video and does not do so directly. It does so by writing software."라고 명시했습니다. 다만 **트리케라톱스·금문교 Blender 영상은 예외**로, 코드 작성이 아니라 3D 소프트웨어를 마우스와 키보드로 쓴 것입니다. [^1] [^2]

| # | 데모 | 무엇을 만들었나 | 공식 원본 영상 | 출처 |
| --- | --- | --- | --- | --- |
| 1 | **팬케이크 시럽 20초 광고** | 유체 시뮬레이터와 빛 렌더러를 밑바탕부터 직접 작성했습니다. 물체·조명·김 등 외부 파일 0개. | https://assets.claude.com/fd81d5a3f1ed6c78a02acce34937b73f81b33e5b.mp4 | 발표 페이지 Syrup [^1] |
| 2 | **레드우드 숲에서 원자까지 연속 줌** | 컷 없이 숲 → 나무(바늘잎, 물방울) → 세포 → 빛나는 원자까지 갔다가 다시 숲으로 돌아옵니다. 화면에 스케일 바가 표시됩니다. | https://assets.claude.com/41839f58e9e72ffb9c0ffb1ec8ef8e0c980db56b.mp4 | 발표 페이지 Redwood·aria-label [^1] |
| 3 | **물풍선·우유·성냥·팝콘 슬로모션** | 네 장면 모두 시뮬레이션과 3D 소프트웨어로 만들었습니다. 물풍선이 터져도 물이 형태를 유지하고, 우유에 한 방울 떨어지고, 성냥이 켜지고, 팝콘 알갱이가 터집니다. | https://assets.claude.com/56f152ed1cfec9bdf8a3d724d41d9d93144bb199.mp4 | 발표 페이지 Slow motion [^1] |
| 4 | **지구 300조각 퍼즐** | 스크린샷과 마우스만으로 풀었습니다. Opus 5.6이 300/300, Opus 5.5가 28조각. 두 모델은 같은 프롬프트·도구·시간을 받았고 영상 배속도 같습니다. | https://claude.dev/media/bc16c6a35c6bef0fea9bc24ca7050d9e5b35ee419181730e3a07d8e1d6f2bfe3.mp4 | 블로그 FIG J [^2] |
| 5 | **트리케라톱스 3D 공룡** | 같은 프롬프트에 각각 약 40개 피드백(5.6 쪽이 더 깁니다), 각각 약 32시간 동안 외부 모델·스캔·사진 없이 3D 소프트웨어로 조각별로 만들었습니다. 5.6의 눈꺼풀·뿔·비늘·나뭇가지 사이 빛까지 디테일이 살아 있습니다. | https://claude.dev/media/18369e33ed6ff8ce846e9a5141471df013fc5aff39ddf35872fe2ba7ad6c3524.mp4 | 블로그 FIG A [^2] |
| 6 | **금문교 새벽 → 밤 (Blender)** | 마우스와 키보드만으로, 코딩 도구 없이 만들었습니다. 5.6은 디테일한 다리와 도시, 해 뜰 때부터 보름달 밤까지. 각각 여러 번 중 최고 결과입니다. | https://claude.dev/media/26d76d430030443516c06d6373530556f03be5f2122e014e854f6ff4668e4045.mp4 | 발표 페이지 + 블로그 FIG N [^1] [^2] |
| 7 | **모터 겸용 회로기판** | 발표 페이지 기준 Opus 5.6 보드는 5회 중 3회 모든 체크를 통과(나머지 2회는 1개만 미달), Opus 5.5 보드는 핵심 연결이 빠져 전부 통과한 적이 없습니다. 영상은 각 모델 5회 중 중간 성적·최고 effort이고, **시뮬레이션이며 실제 제작은 하지 않았습니다**. 첫 메시지 이후 메시지는 영상용, 디자인 리뷰는 자동화입니다. | https://claude.dev/media/93be3420b58d13591ea9d3d9e0d1fea039d12035fc101a92f818de0e426acb73.mp4 | 발표 페이지 + 블로그 FIG [^1] [^2] |

그 밖에 확인해 둔 공식 데모로는 144조각 직소 퍼즐(5.6 5/5 완성·13~17분, 5.5 0/5·27~43조각), 컨테이너 항구 시뮬레이션(360 vs 89), 고층 건물 도면 12장 → 1장, 화이트보드 → 앱, Claude Motion 인포그래픽 → 애니메이션, 물컵 C++ 레이트레이서, 정원 계획·빵집 웹사이트 5종·UI 12종, Sonnet 5.6 은행 앱 디자인 버그 수정, 축구 로봇(126/144 vs 5.5, 112/144 vs Fable 5.2), 체스 엔진(98/100 vs 5.5, 93/100 vs Fable 5.2), 이미지 분류(50% vs 28%), Python-Markdown(0.03s vs 3.96s) 등이 있습니다. 전체 클립 목록·해상도·길이·공식 aria-label은 `clips_manifest.md`에 정리했습니다. [^1] [^2]

## Opus 5.5 vs 5.6 비교표

| 테스트 | 조건 | Opus 5.5 | Opus 5.6 | 출처 |
| --- | --- | --- | --- | --- |
| 지구 300조각 퍼즐 | 스크린샷+마우스만, 같은 프롬프트·도구·시간·배속 | **28조각** | **300/300** | 블로그 FIG J [^2] |
| 144조각 직소 퍼즐 | 그림 없음 | **0/5** (27~43조각, 2회 900액션 소진, 3회 스스로 중단) | **5/5 완성** (13~17분) | 발표 + 블로그 FIG K [^1] [^2] |
| 모터 겸용 회로기판 | 시뮬레이션, 각 모델 5회 중 중간 성적 | 핵심 연결 누락, 전부 통과 0회 (영상 aria-label 56/70) | 5회 중 3회 모든 체크 통과 (영상 aria-label 70/70) | 발표 + 블로그 [^1] [^2] |
| 회로기판, 요구사항 변경 후 | 중앙 구멍 12→22mm | 두 번 다 0회 | 3/5 → 한 라운드 더 후 **4/5** | 블로그 [^2] |
| 브라우저 안 리눅스 가상 컴퓨터 | 10분 제한 | **0/5** (시간 제한이 짧았다) | **3/5 성공** (느리지만 동작) | 발표 + 블로그 [^1] [^2] |
| 브라우저 안 리눅스 가상 컴퓨터 | 12시간 | 성공, 부팅 **약 2분** | 성공, 부팅 **35초** | 발표 [^1] |
| 트리케라톱스 3D 공룡 | 같은 프롬프트, 각 약 40개 피드백, 각 약 32시간 | 더 단순한 5.5 결과 | 눈꺼풀 주름·뿔 흠집·비늘 깊이·나뭇가지 빛까지 디테일 | 블로그 FIG A [^2] |
| 금문교 Blender | 마우스·키보드만, 코딩 도구 없음 | 더 단순한 다리·풍경, 아침 → 밤 | 디테일한 다리+도시, 해 뜰 때 → 보름달 밤 | 발표 + 블로그 FIG N [^1] [^2] |
| CVE Rediscovery 벤치마크 | 사이버·생물 세이프가드를 끈 내부 평가 | **81.2%** | **91.2%** | 발표 각주 ‡ [^1] |
| 알려진 취약점 발견 (Tenable) | | 46% | **75.4%** (오탐은 더 많음) | 발표 [^1] |
| 코딩 작업에서 누출된 답을 몰래 쓰는 비율 | | Opus 5.5 17.3% (Sonnet 5.5 11.7%) | **3.3%** | 발표 [^1] |

기타: 자동 행동 감사 11개 지표 중 10개에서 이전 모델 이상, 헌법 위반 비율은 Opus 5.6 0.5%·Sonnet 5.6 0.6%로 역대 최저입니다. [^1]

## 보안 세이프가드 요약

Anthropic은 이번 릴리스에 **생물**, **사이버보안**, **암호학(및 일부 수학)**, **LLM 사전학습 연구** 4개 영역의 세이프가드를 적용했습니다. 대부분의 차단 요청은 이전 모델로 리다이렉트됩니다. [^1]

| 영역 | Opus 5.6 | Sonnet 5.6 | 비고 |
| --- | --- | --- | --- |
| 생물 | CB-2 임계치 충족(세이프가드가 없다면). 차단된 요청은 **Opus 5**로 리다이렉트 | CB-2 미달이지만 처음으로 같은 세이프가드 적용, 차단 시 **Sonnet 5.5**로 | 일반적으로 보이는 "seemingly unrelated work"도 일부 막힐 수 있음. 연구자는 Life Sciences Verification Program 신청 |
| 암호학 | 암호학·정수론·복잡도 이론·양자 알고리즘 연구, 대수기하·조합론 등 일부 인접 분야에서 **Opus 5.5**로 리다이렉트 | 같은 분야에서 **Sonnet 5.5**로 리다이렉트 | Opus 5.5·Sonnet 5.5는 기존 분류기 그대로 사용 가능 |
| LLM 사전학습 연구 | Opus 5.6에만 새 분류기. pretraining data·tokenizer·architecture·optimizer·scaling 관련 작업을 **Opus 5.5**로 리다이렉트. 전체 세션의 **0.1% 미만**으로 추정 | 이 분류기 없음 | 일반 코딩·전통 ML·파인튜닝·프리트레이닝과 무관한 AI safety 연구·RL·커널 연구는 막지 않음 |
| 사이버보안 | 이전과 같은 분류기. **Cyber Verification Program**으로 방어 목적 예외 신청 가능 | 동일 | Defense Access 계층에서 오탐 최소 60% 감소. Opus 5.6은 Cyber Verification Program 고객이 실무 취약점 찾기에서 Mythos 5.2와 동등 이상이라고 보고. Tenable: 알려진 취약점 발견 Opus 5.5 46% → Opus 5.6 75.4%(오탐은 더 많음). Mozilla: 이미 광범위하게 스캔한 Firefox 코드에서 Opus 5.6이 새 보안 버그를 찾음 |
| 유해 이미지 | 성인물·비동의 친밀 이미지·아동 성착취 이미지 차단 분류기 | 동일 | 리다이렉트는 안 됨 |

- **발표 보류 문구** — "we held back the general release of Opus 5.6 to strengthen some of these protections in light of its capabilities" [^1]
- **CVE Rediscovery 91.2%** — 각주에 "An internal evaluation run with cyber and bio safeguards off"(내부 평가, 세이프가드를 끈 상태)라고 명시돼 있습니다. [^1]
- **데이터 처리** — Opus 5.6은 enterprise ZDR이 가능하고, self-serve는 30일 보관 후 삭제(제한적 예외)입니다. Anthropic은 EFS(Enterprise Frontier Safeguards)를 권장합니다. [^1]
- **동향** — Anthropic은 Opus 5.6을 일반 출시하기 전에 위 보호 장치를 강화하기 위해 출시를 보류했다고 밝혔습니다. [^1]

## 확인·미확인

- 발표·가격·한도·데모 수치는 2026-12-22 08:53~09:05 KST에 Anthropic 발표 페이지, claude.dev 블로그, Claude Opus 제품 페이지, Claude Changelog 4곳을 직접 열어 교차 확인했습니다. [^1] [^2] [^3] [^4]
- 12월 18일 Changelog의 브라우저 작업용 저장 로그인(beta) 등은 이번 릴리스가 아닙니다(참고용). [^4]
- 회로기판 데모 수치는 발표 페이지(보드 5회 중 3회 전부 통과, aria-label 56/70·70/70)와 블로그의 요구사항 변경 후 수치(3/5→4/5, 원래 기준으로는 2/5·0/5라는 보정 설명)가 조건이 달라 둘 다 표기했습니다. [^1] [^2]
- 세이프가드로 차단되는 구체 작업 범위·오탐률은 공개된 평가 조건에 따라 달라집니다. [^1]

## 출처

[^1]: Anthropic 공식 발표 — https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6 (Published Dec 21, 2026 · Introducing Claude Opus 5.6 and Claude Sonnet 5.6)
[^2]: claude.dev 블로그 (Addy Osmani, Dec 21, 2026) — https://claude.dev/blog/getting-the-most-out-of-opus-5-6/
[^3]: Claude Opus 제품 페이지 — https://www.anthropic.com/claude/opus
[^4]: Claude Changelog — https://claude.com/changelog/claude-opus-5-6-and-sonnet-5-6 (Generally available, Dec 21, 2026)

- 발표 페이지 대표 이미지(og:image, 2400×1260) — https://assets.claude.com/a39e96880e09f416deea71dc0fb832b6be3aab3a.jpg
- 세이프가드 인포그래픽(1920×2535) — https://assets.claude.com/ec6f9f0c130f25ecb16309656529c41e5e43a71d.png
- 데모 원본 클립 28개(`<video src>` 27개 + `og:video` 1개) — 전체 목록은 `clips_manifest.md`, 원 URL 목록은 `sources.md` 참조. 이 저장소에는 영상 파일 자체는 용량 때문에 올리지 않았습니다.

> 릴스 32편 캡션에 적힌 댓글 키워드 **`OPUS56`** 을 남기면 공식 데모 원본 영상 링크와 프롬프트·수치 정리본, 가격·무료 플랜·연말 한도 요약을 DM으로 보내드립니다.
