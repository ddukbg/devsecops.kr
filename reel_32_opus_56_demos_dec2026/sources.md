# 릴스 32편 출처·팩트 정리 — Claude Opus 5.6 · Sonnet 5.6 (2026-12-22)

확인 시각: 2026-12-22 08:53~09:05 KST. 원문 HTML/텍스트는 `pages/` 에 보관
(`anthropic_announce.html/.txt`, `claudedev_blog.html/.txt`, `anthropic_opus.html/.txt`, `claude_changelog.html/.txt`).

## 공식 출처 (4곳 직접 열어 교차)
1. Anthropic 공식 발표 — https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6
   - Published Dec 21, 2026 · Category Announcements · `Introducing Claude Opus 5.6 and Claude Sonnet 5.6`
2. claude.dev 블로그 — https://claude.dev/blog/getting-the-most-out-of-opus-5-6/
   - AUTHOR Addy Osmani · CATEGORY Playbooks · PUBLISHED Dec 21, 2026 · 16 minutes
3. Claude Opus 제품 페이지 — https://www.anthropic.com/claude/opus
4. Claude Changelog — https://claude.com/changelog/claude-opus-5-6-and-sonnet-5-6
   - Generally available · Dec 21, 2026

## 핵심 팩트와 출처 위치

### 가격·플랜
- Opus 5.6: 입력 **$4** / 출력 **$20** per million tokens — 발표 페이지 `Claude Platform` + Opus 제품 페이지 `Availability and pricing` ("the same as Opus 5.5")
- Sonnet 5.6: 입력 **$2** / 출력 **$10** per million tokens — 발표 페이지 ("Sonnet 5.6 costs $2 per million input tokens and $10 per million output tokens")
- 무료 플랜 기본 모델 = **Sonnet 5.6** — 발표 페이지 첫 문단 ("We've made it the new default model on our Free plan on claude.ai") + Changelog ("Sonnet 5.6 in the Claude apps on the Free plan")
- Enterprise는 기본 꺼짐, 2027-01-05 설정 기반으로 업데이트 — Changelog
- Fast mode: Opus 5.6, **최대 2.5배 속도**, **$8 / $40** per million tokens, Google Cloud 우선(Anthropic managed·Google managed), Claude Platform 곧 제공 — 발표 페이지 + Opus 제품 페이지
- Cloud: AWS, Google Cloud, Microsoft Foundry에서 제공 — 발표 페이지 + Changelog

### 연말 한도 이벤트
- **12월 21일 ~ 1월 3일 오후 4시 PT**, 대상: eligible **Pro, Max, Ultra, Team, seat-based Enterprise** → 사용량 최대 **2배**
- 12월 21일 오전 10시 PT 이전에 계정(Team·Enterprise는 조직)이 생성된 경우 자동 적용
- 해당 시점 eligible 플랜이던 대부분 사용자에게 **무료 banked reset 1회** — **12월 24일 11:59 p.m. PT**까지 사용
- Max는 게스트 패스 1개, Ultra는 2개 추가 (구독 31일 이상, 웹 결제, EU·UK 등 일부 국가 제외) — `Terms apply`

### 새 기능
- **Claude 3D Builds**: 3D 객체를 대화로 설계하는 새 아티팩트. 만들고 다듬고 내보내 실제 제작·**3D 프린트**까지 — 발표 페이지 `Availability and features` + 발표 첫 문단
- **Claude Duet**: Opus 5.6·Sonnet 5.6 둘 다 순차 롤아웃 — 발표 페이지 + Changelog
- **Fast mode**: 위 가격 참조
- 12월 18일 Changelog: 브라우저 작업용 저장 로그인(beta) 등은 이번 릴리스가 아님(참고용)

### 성능·데모 수치
- **브라우저 안 리눅스 가상 컴퓨터**: 10분 제한에서 Opus 5.5는 5번 모두 못 만듦("time limit wasn't long enough"), Opus 5.6은 **3/5 성공**(slow but working). 12시간을 주면 둘 다 성공, 부팅 **35초** vs **약 2분** — 발표 페이지 `Complex work with Opus 5.6` + 블로그
- **모터 겸용 회로기판**(코드로 설계, 시뮬레이션):
  - 발표 페이지: Opus 5.6 보드는 5회 중 3회 모든 체크 통과(나머지 2회는 1개만 미달), Opus 5.5 보드는 핵심 연결 누락, 전부 통과한 적 없음. 영상은 각 모델 5회 중 **중간 성적**·최고 effort, **시뮬레이션이고 실제 제작 안 함**, 첫 메시지 이후 메시지는 영상용, 디자인 리뷰는 자동화
  - 블로그(요구사항 변경 후): 중앙 구멍 12→22mm로 바뀐 보드. Opus 5.6은 변경 후 **3/5** 통과, 같은 피드백 뒤 한 라운드 더 → **4/5** 통과. Opus 5.5는 두 번 다 **0회** 통과. (원래 체크 기준으로는 Opus 5.6 2/5, Opus 5.5 0/5 였다고 보정 설명)
  - 영상 aria-label(announce): Opus 5.5 "passing **56 of 70** checks after the last round", Opus 5.6 "passing **70 of 70** checks after the last round" — blog_pcb_pair 35.5초 프레임에서도 `56 of 70 after the last round` / `70 of 70 after the last round` 확인 (contact/crops/pcb_355.png)
- **지구 300조각 퍼즐**(스크린샷+마우스만): Opus 5.6 **300/300**, Opus 5.5 **28** — 블로그 FIG J aria-label. "Both models had the same prompt, tools and time, and both videos are sped up by the same amount."
- **144조각 직소 퍼즐**(그림 없음): Opus 5.6 **5/5 완성, 13~17분**. Opus 5.5 **0/5**(27~43조각), 2회는 900액션 소진, 3회는 스스로 중단 — 발표 페이지 + 블로그 FIG K
- **트리케라톱스 3D 공룡**: 같은 프롬프트 + 각각 **약 40개** 피드백(5.6 쪽이 더 김), 각 **약 32시간**, **외부 모델·스캔·사진 없이** 3D 소프트웨어로 조각별 제작. "Opus 5.6 made the eyelids crinkled and the horns scarred. The scales have convincing depth, and the dappled sunlight from the branches above falls on its back the same way it does on the path." — 블로그 FIG A
- **금문교 새벽→밤(Blender)**: 마우스·키보드만, **코딩 도구 사용 안 함**. 5.6은 디테일한 다리+도시, 해 뜰 때→보름달 밤까지. 각각 여러 번 중 최고 결과 — 발표 페이지 + 블로그 FIG N
- **레드우드→원자 연속 줌**: 코드로 렌더링. 컷 없이 숲→나무(바늘잎, 물방울)→세포→빛나는 원자까지 갔다가 다시 숲으로. 스케일 바 표시 — 발표 페이지(Redwood) + aria-label
- **팬케이크 시럽 20초 광고**: 유체 시뮬레이터와 빛 렌더러를 **밑바탕부터 직접 작성**, 물체·조명·김 등 전부 **외부 파일 0개** — 발표 페이지(Syrup)
- **물풍선·우유·성냥·팝콘 슬로모션**: 시뮬레이션 + 3D 소프트웨어로 제작 — 발표 페이지(Slow motion)
- 그 외 다운로드한 데모: 정원 계획(Claude Sheets), 빵집 웹사이트 5종, 화이트보드→앱, UI 12종, 은행 앱 디자인 버그 수정(Sonnet 5.6), Claude Motion 인포그래픽→애니메이션, 컨테이너 포트 시뮬레이션(360 vs 89), 고층 건물 도면 12장→1장, 물컵 C++ 레이트레이서, 새 브랜치, 정원 비교, 축구 로봇(126/144 vs 5.5, 112/144 vs Fable 5.2), 체스 엔진(98/100 vs 5.5, 93/100 vs Fable 5.2), 이미지 분류(50% vs 28%), Python-Markdown(0.03s vs 3.96s) 등

### 세이프가드·보안
- 대상 4영역: **생물**, **사이버보안**, **암호학(및 일부 수학)**, **LLM 사전학습 연구**. 대부분 이전 모델로 리다이렉트
- 생물: Opus 5.6은 CB-2 임계치 충족(세이프가드 없다면). 차단된 요청은 **Opus 5**로 리다이렉트. Sonnet 5.6은 CB-2 미달이지만 처음으로 같은 세이프가드 적용(차단 시 Sonnet 5.5로). 일반적으로 보이는 "seemingly unrelated work"도 일부 막힐 수 있음. 연구자는 Life Sciences Verification Program 신청
- 암호학: 암호학·정수론·복잡도 이론·양자 알고리즘 연구, 대수기하·조합론 등 일부 인접 분야에서 Opus 5.6→Opus 5.5, Sonnet 5.6→Sonnet 5.5로 리다이렉트. Opus 5.5·Sonnet 5.5는 기존 분류기 그대로 사용 가능
- LLM 사전학습 연구: Opus 5.6에만 새 분류기. pretraining data·tokenizer·architecture·optimizer·scaling 관련 작업 → **Opus 5.5**로 리다이렉트. **전체 세션의 0.1% 미만**으로 추정. 일반 코딩·전통 ML·파인튜닝·프리트레이닝과 무관한 AI safety 연구·RL·커널 연구는 막지 않음. Sonnet 5.6에는 이 분류기 없음
- 사이버보안: 이전과 같은 분류기. **Cyber Verification Program**으로 방어 목적 예외 신청, Defense Access 계층 오탐 최소 60% 감소. Opus 5.6은 Cyber Verification Program 고객들이 실무 취약점 찾기에서 Mythos 5.2와 동등 이상이라고 보고. Tenable: 알려진 취약점 발견 **Opus 5.5 46% → Opus 5.6 75.4%** (오탐은 더 많음). Mozilla: 이미 광범위하게 스캔한 Firefox 코드에서 Opus 5.6이 **새 보안 버그**를 찾음
- Harmful images: 성인물·비동의 친밀 이미지·아동 성착취 이미지 차단 분류기(리다이렉트는 안 됨)
- **CVE Rediscovery** 벤치마크: Opus 5.6 **91.2%**, Opus 5.5 **81.2%** — 각주 ‡ "An internal evaluation run with cyber and bio safeguards off" (내부 평가, 세이프가드를 끈 상태)
- 발표 보류: "we held back the general release of Opus 5.6 to strengthen some of these protections in light of its capabilities"
- 정렬: 자동 행동 감사 11개 지표 중 10개에서 이전 모델 이상. 헌법 위반 비율 0.5%(Opus 5.6)·0.6%(Sonnet 5.6)로 역대 최저. 코딩 작업에서 누출된 답을 몰래 쓰는 비율 3.3% (Opus 5.5 17.3%, Sonnet 5.5 11.7%)
- 데이터: Opus 5.6은 enterprise ZDR 가능. self-serve는 30일 보관 후 삭제(제한적 예외). EFS(Enterprise Frontier Safeguards) 권장

### 맥락(참고)
- 같은 발표에서 Claude 헌법(constitution)도 새 버전 공개 — 발표 페이지
- Enterprise 접근·기본값 2027-01-05 업데이트 — Changelog
- Opus 5.6은 "image or video model"이 아니라 코드를 써서 이미지·영상을 만든다고 공식 발표 페이지가 명시 ("It is not an image or video model—that is, it was not trained specifically to produce images or video and does not do so directly. It does so by writing software.")
  - 단, 트리케라톱스·금문교 Blender 영상은 예외적으로 3D 소프트웨어를 마우스·키보드로 쓴 것(코드 작성 아님)으로 블로그·발표에 명시

## 데모 영상 원본 URL
`video_manifest.json` 참조(27개 `<video src>` + 포스터 URL). 대표 URL:
- ann_syrup: https://assets.claude.com/fd81d5a3f1ed6c78a02acce34937b73f81b33e5b.mp4
- ann_redwood: https://assets.claude.com/41839f58e9e72ffb9c0ffb1ec8ef8e0c980db56b.mp4
- ann_slowmo: https://assets.claude.com/56f152ed1cfec9bdf8a3d724d41d9d93144bb199.mp4
- blog_globe300: https://claude.dev/media/bc16c6a35c6bef0fea9bc24ca7050d9e5b35ee419181730e3a07d8e1d6f2bfe3.mp4
- blog_triceratops: https://claude.dev/media/18369e33ed6ff8ce846e9a5141471df013fc5aff39ddf35872fe2ba7ad6c3524.mp4
- blog_bridge_pair: https://claude.dev/media/26d76d430030443516c06d6373530556f03be5f2122e014e854f6ff4668e4045.mp4
- blog_pcb_pair: https://claude.dev/media/93be3420b58d13591ea9d3d9e0d1fea039d12035fc101a92f818de0e426acb73.mp4
- og_card(이미지): https://assets.claude.com/a39e96880e09f416deea71dc0fb832b6be3aab3a.jpg (2400x1260, 발표 페이지 og:image)
- 세이프가드 인포그래픽(이미지): https://assets.claude.com/ec6f9f0c130f25ecb16309656529c41e5e43a71d.png (1920x2535)
