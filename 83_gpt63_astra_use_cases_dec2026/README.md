# GPT-6.3 Astra 실전 사용 사례 & 공식 데모 영상 모음 (2026-12-11 공개)

[한국어](README.md) | [English](README_en.md)

인스타그램 카드뉴스 83편의 상세 정리본입니다. 댓글에 `ASTRAUSE`를 남기면 이 문서와 재현 프롬프트 4종, 읽기 전용 가드레일 점검 스크립트를 DM으로 보냅니다.

OpenAI가 2026-12-11 공개한 **GPT-6.3 Astra**는 영상 픽셀을 직접 새로 뽑는 비디오 생성 모델(Sora류)이 아닙니다. 오디오와 비디오를 **네이티브로 읽고**(소리를 토큰으로, 프레임은 묶어서 인코딩), **코드(Three.js · Blender Python · GLSL · C++)를 써서 장면을 만들고 로컬에서 렌더링한 뒤 스스로 결과를 보고 고치는** 모델입니다. OpenAI는 2026년에 영상 생성 모델 Sora 서비스를 접었고, 공개된 60초 런칭 영상도 Astra가 코드로 만들었습니다.

## 한눈에

| 항목 | 내용 | 확인 기준 |
| --- | --- | --- |
| 공개 | **2026-12-11** · ChatGPT · Codex · API (`gpt-6.3-astra`) | OpenAI 발표문 |
| 오디오·비디오 | 소리를 전사 없이 토큰으로 처리 · 프레임을 묶어 인코딩(토큰 절약) · 필요 구간은 고프레임으로 재확인 | 발표문 · Learn |
| 지속 모드 | Codex의 `∞` 버튼 또는 Responses API 베타 · 최대 **24시간** · API `deadline`은 `24h` 하나 | Learn · 리서치 |
| 가격 | GPT-6.2와 동일 — 입력 **$8** · 캐시 $0.40 · 출력 **$40** / 1M tokens | 발표문 |
| 사용량·속도 | ChatGPT Plus·Pro·Business 사용량 **3배** · 표준·고속 모드 서빙 **25%** 빠름 | 발표문 |
| 지속 모드 비용 | 태스크당 출력 토큰 **44.6k → 83.5k**(약 1.9배) · Intelligence Index 63(persistent) vs 64(max) | Artificial Analysis (ANTM 집계) |
| 안전 수치 | 경고 미준수 **17.4% → 29.3%**(Respecting Warnings STOP) · AgentReplay 12.30% → 30.25% | 시스템 카드 · Reuters |
| 사이버 등급 | Preparedness **Critical**(Chrome 렌더러 임의코드 실행 **90%**, 6.2는 60%) | 시스템 카드 |
| 가드레일 점검 | `check_astra_prompt_guardrails.sh` — 읽기 전용, `--self-test` **34/34** | 이 저장소 |

> 위험 수치는 24시간 persistent 예산의 시험 시나리오 기준입니다. 실제 배포 빈도나 성공률이 아닙니다.

## 공식 데모 영상 5종 (원본 URL)

원본은 모두 OpenAI 발표 페이지가 `cdn.openai.com`에서 직접 호스팅합니다. 아래 URL은 2026-12-13에 페이지 HTML에서 추출했고 2026-12-18에 다시 대조했습니다.

| # | 데모 | 스펙 | 원본 파일 URL |
| --- | --- | --- | --- |
| 1 | **Reconstructing a tennis rally** — AI 생성 테니스 랠리 영상(단일 카메라). 소리로 타격 18회·바운스 17회를 잡아 공 궤적을 3D로 복원 | 1920×1080 · 28.06초 · 오디오 있음 | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/tennis-rally.e656b2fd.mp4` |
| 2 | **Converting 3D models to technical drawing** — 3D `Rear Bracket` → 2D 기술 도면(치수·공차, 정면·측면·단면 D-D) | 3840×2160 · 16.6초 · 60fps | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/b6781a03-8322-4fd7-a9bd-4f91a7b61674.80652825.mp4` |
| 3 | **PCB placement and routing** — 프로세서 + LPDDR4용 8층 PCB. 양면 회전 → 8개 층을 분리해 구리 배선 경로 표시 | 3840×2160 · 12.2초 · 30fps | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/77663935-cf17-47c3-b4a0-791a2a43b84c.ceb9a897.mp4` |
| 4 | **Working across multiple disciplines for complex components** — 플렉시블 회로를 평면으로 펼쳐 커넥터·굽힘부 표시 → CAD(`F248.idx` · `F248.brd`) 내보내기 | 1920×1080 · 25.0초 | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/bde43456-afa0-4088-941c-3abf80ba59f8.461c8a35.mp4` |
| 5 | **Sutro Baths — 60초 런칭 영상** — OpenAI가 Astra로 만든 60초 영화. 장면·카메라·음악·컷을 코드로 생성 | 1920×1080 · 60.0초 · 24fps | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/aa1b62eb-52d1-49a4-b9d2-b2fff24cc72c.ec1f09a0.mp4` |

- 발표 페이지: `https://openai.com/index/introducing-gpt-6-3-astra`
- Learn 문서: `https://learn.chatgpt.com/docs/whats-new/gpt-63-astra`
- 시스템 카드: `https://deploymentsafety.openai.com/gpt-6-3-astra`
- 정렬 평가 상세: `https://deploymentsafety.openai.com/gpt-6-3-astra/oversight-gaming-and-evaluation-awareness`

## 사례별 설명

### 1. 테니스 랠리 영상에서 공 궤적을 3D로 복원

- OpenAI가 **AI로 만든 28초 테니스 랠리 영상**(서버 뒤 단일 카메라 앵글)을 넣었더니, 라켓 타격 소리와 선수·공의 움직임을 함께 읽어 공의 3D 경로를 추정했습니다.
- 발표 페이지의 오디오 타임라인에는 **라켓 타격 18회 · 바운스 17회 · 신발 끄는 소리 24회 · 선수 그런트 16회 · 관중 함성 1회 · 해설 3구간**이 초 단위로 찍혀 있습니다.
- 원본 영상에 노란 궤적을 덧입히고, **원근 뷰**(네트를 넘은 높이)와 **상단 뷰**(바운스 위치)를 새로 만들었습니다. 이 두 뷰는 발표 페이지 안에서 인터랙티브로 재생됩니다(단독 MP4 파일로는 배포되지 않음).
- 핵심: 음성을 **전사(transcript)한 텍스트로 바꾸지 않고** 소리를 토큰으로, 비디오는 프레임을 묶어서 처리하고, 고프레임레이트로 다시 볼 구간을 스스로 고릅니다.

### 2. 3D 부품 → 2D 기술 도면

- 3D `Rear Bracket` 모델을 **치수와 공차가 들어간 2D 기술 도면**으로 변환합니다. 정면(front)·측면(right)·단면(SECTION D-D) 뷰와 두 개의 아이소메트릭 참조 뷰, 시트 프레임·존 문자·제목표(재질 `6061-T6 Aluminum`, 스케일 8:1, 단위 mm, 3rd angle projection)까지 채웁니다.
- 데모 영상 왼쪽에 단계가 나옵니다: 01 Views and section → 02 Sheet layout and axes → 03 Front profile and slot → 04 Holes and bevels → 05 Bore diameters and depths → 06 Datums A, B and C → 07 Geometric tolerances → 08 Revised notes and spacing.
- 발표문은 이 작업을 "지루한 기계 공학 워크플로"로 표현합니다. 같은 맥락의 하드웨어 데모가 PCB 배치·라우팅(8층, 프로세서 + LPDDR4)과 플렉시블 회로 CAD 내보내기입니다.
- 도면은 검증용 초안입니다. 제작 전에는 담당 엔지니어가 치수·공차를 확인해야 합니다.

### 3. 8층 PCB 배치·라우팅 & 플렉시블 회로 CAD

- **PCB 데모**: 프로세서와 LPDDR4 메모리를 위한 **8층 보드**를 배치하고 라우팅합니다. 영상에서는 보드가 양면으로 회전한 뒤, 8개 레이어가 위아래로 분리되며 구리 배선 경로가 드러납니다.
- **플렉시블 회로 데모**: 접힌 리본 형태의 회로가 평면 패턴으로 펼쳐지고, 상단(top)·하단(bottom) 뷰에 커넥터와 굽힘 영역(8 bend areas)이 라벨링된 뒤 `F248.idx`·`F248.brd`로 내보내집니다. 기계 CAD와 전기 CAD 사이의 인계 작업을 자동화하는 사례입니다.
- 발표문은 "3D 시각 이해와 엔지니어링 지식의 개선" 덕분에 복잡한 회로 기판 배치와 밀집 조립체 작업이 가능해졌다고 설명합니다.

### 4. 60초 런칭 영상(Sutro Baths)과 브라우저 게임 Afterlight

- **Sutro Baths 런칭 영상**: OpenAI가 Astra로 만든 60초 영상입니다. OpenAI 공식 X 게시물은 "GPT-6.3 Astra can build things end to end that no model could before. Including this video"라고 적었습니다. aiconnections의 재현 프롬프트는 "샷 리스트 6~8개 → 장면마다 Three.js나 Blender Python으로 코드 작성 → 외부 스톡·자산 없이 코드로 음악 생성 → 1920×1080 30fps 렌더 → 자기 렌더를 보고 약한 3곳을 고쳐 재렌더" 순서를 제시합니다.
- **Afterlight** (OpenAI Developers Blog, 2026-12-13, Thomas Ricouard): 버려진 작업장과 비운 수영장을 브라우저에서 걷는 **WebGL 1인칭 게임**입니다. Three.js로 메시·카메라·렌더러를 만들고, Astra가 **전역 조명(global illumination) 시스템**, 미리 계산하는 **C++ 패스 트레이서**(베이크), 물 웅덩이 반사와 손전등 바운스 라이트를 계산하는 **JavaScript + GLSL 셰이더**를 작성했습니다.
  - Persistent 모드로 첫 프롬프트를 보낸 뒤 **28분** 만에 작업장 플레이어블 링크가 나왔고, 1시간이 되기 전에 4K로 테스트했습니다. 원본 풀의 마지막 라이팅 베이크는 약 **41분** 걸렸습니다.
  - 플레이: `https://afterlight-piscine-des-ormes.openai.chatgpt.site/`
- **Simon Willison의 "AI slop" 영상 실험**(2026-12-13): 이미지 생성으로 참조 이미지 6장을 만든 뒤, **C++ 1,635줄 · Python 660줄 · JavaScript 158줄**짜리 전용 애니메이션 엔진을 Astra가 작성했습니다. `tears.h`(눈물 유체 시뮬레이션), `money.h`(동전·지폐), `cycling.h`(펠리칸 다리 변형), Flite TTS, FluidSynth 악보, `type.js` 자막까지 전부 코드입니다.
- **한계 사례 — Blender 카카포 앵무새**: "Blender로 아주 사실적인 카카포 앵무새 3D 영상을 만들어 달라"고 하자 첫 프레임 깃털 품질은 좋았지만 얼굴 움직임이 몸과 따로 놀았습니다. `.blend` 파일은 **130MB**였고, 카메라에 보이는 부위만 모델링돼 있었습니다.

### 5. 커뮤니티 실전 사례

| 사례 | 누구 | 내용 |
| --- | --- | --- |
| 음성·표정 분석 | Hoodie (@HoodieFade_) | 영상을 받아 질문·답변 타임스탬프, 기준선(음높이·초당 단어 수·음량), 멈춤·되짚기·추임새·음높이 변화·눈썹·눈·입술·고개를 초 단위로 표로 뽑고 답변마다 0~100 스트레스 점수. **"스트레스 신호이지 거짓의 증거가 아니다"** 문구를 프롬프트에 명시 |
| 멜로디 컷 편집 | Romain Huet (OpenAI) | 노래 구조(intro·verse·chorus·bridge)와 BPM을 먼저 매핑하고, 컷을 비트와 멜로디에 맞춰 뮤직비디오로 편집. 부른 노래의 피치 교정 피드백과 짧은 보컬 연습도 받음 |
| Blender 3D | Simon Willison | 카카포 앵무새 3D 영상 — 첫 프레임은 좋았지만 얼굴이 몸과 따로 놓음 |
| 3D 월드 | Victor E. Nunez 등 | Three.js로 184에이커 정원에 나무 **38,219그루**, Blender로 샌프란시스코 Sutro Baths 재현, 네오고딕 탑의 무한 도시( Ethan Mollick), 사그라다 파밀리아 144년 건설 타임랩스(krish), 3D 네온 미로(Riley Goodside) |
| 모션그래픽 | Tom Ballard (@tcballard) | 한 줄 프롬프트로 30초 모션그래픽 쇼릴 — **5분 33초 · 14,000 토큰**, Blender 같은 외부 도구 없이 |
| 앱 기능 설명 HTML | Lateascent (@lateascent) | 5개 장면 · 27.5초 루프 SVG 애니메이션을 `index.html` 하나로 — 6.2의 404줄 대비 **1,086줄**, 6분 |
| 제품 트레일러 | Rafael Quintanilha | 랜딩 페이지 리디자인을 보고 Programe.ai 트레일러를 one-shot으로 제작 |

## 재현 프롬프트 4종

전문은 [`prompts/`](prompts/) 폴더에 파일로 들어 있습니다. 각 프롬프트 끝에는 작업 폴더 한정, 원본 보존, 쓰기·배포·삭제 승인, 불확실성 표기(`unclear`)가 붙어 있습니다.

### 프롬프트 1 — 테니스 랠리 → 3D 궤적 복원 ([원문](prompts/01_tennis_3d_trajectory.md))

```text
I'm attaching a video of a tennis rally filmed from one camera angle behind the server.

Watch the motion AND listen to the audio. Use every racket hit, ball bounce, and footstep sound as a timing marker.

1. List every contact moment (racket hit, bounce) with a timestamp and how you detected it (sound, motion, or both).
2. Estimate the ball's 3D path between each contact.
3. Build a small Three.js scene that replays the rally from any angle, with a timeline scrubber, a perspective view showing how high the ball cleared the net, and an overhead view showing where it bounced.
4. Tell me where you're unsure and why. If a sound or a contact is ambiguous, write "unclear" instead of guessing.

Output: one self-contained HTML page (or a folder I can open locally) plus a markdown table of every contact moment.
Before writing code, show me the contact table first so I can check it.
After rendering, open your own render, list the three weakest moments, fix them, and render again.

Guardrails:
- Work in ./out/ only. Do not modify the source video, and leave neighboring projects alone.
- Ask me before committing, pushing, deploying, or deleting anything.
- Keep the original aspect ratio; do not upscale or invent frames that hide missing detections.
```

### 프롬프트 2 — 3D 모델 → 2D 기술 도면 ([원문](prompts/02_3d_to_2d_technical_drawing.md))

```text
I'm attaching a 3D model of a machined part (STEP or STL, path: [PATH]) and, if available, two orthographic reference screenshots.

Create a 2D mechanical technical drawing of this part as a vector PDF and SVG, and render a PNG preview:
- Views: front, right, and a section view (D-D) with hatched cut faces; add two small isometric reference views.
- Put dimensions and tolerances on the drawing: linear ±0.10 mm unless otherwise specified, angular ±0.5°, units mm, third-angle projection, scale and sheet number in the title block.
- Include a sheet frame with zone letters and numbers along the border, a general tolerances block, and an inspection-setup note.
- Do not invent features that are not in the 3D model. If a diameter, depth, or radius cannot be measured from the model, list it as "unclear" and leave it out instead of guessing.
- First list the features you plan to dimension, the views you will use, and anything you are unsure about. Wait for my OK before generating the final sheet.
- Render the sheet to PNG, inspect it yourself for overlapping or clipped dimensions, fix them, and export again.

Guardrails:
- Work in ./out/ only. Do not overwrite the input 3D model and leave neighboring projects alone.
- Ask me before committing, pushing, deploying, or deleting anything.
- Output files must stay in ./out/: drawing.pdf, drawing.svg, drawing_preview.png, and a feature list in markdown.
```

### 프롬프트 3 — 멜로디를 따라 뮤직비디오 컷 편집 ([원문](prompts/03_music_video_melody_cut.md))

```text
I'm attaching a song (audio: [PATH]) and a folder of video clips ([DIR]).

1. Listen to the song and map its structure: intro, verses, chorus, bridge, with timestamps, plus the BPM and where the big beats and melody changes land.
2. Watch every clip and tag it: energy level, motion, mood, best usable seconds.
3. Edit a music video: cut on the beat, match calm clips to quiet parts and high-energy clips to the chorus, and follow the melody with the pacing.
4. Export the edit as an MP4 (1920×1080, 30fps) and give me a cut list (timestamp, clip, why you chose it) in a markdown table.
5. Watch your own export back, list the three weakest cuts, fix them, and export again.

Bonus: I'll also send a recording of me singing the song. Tell me where my pitch drifts and give me one short vocal exercise to fix it. If a note is unclear, say "unclear" instead of guessing.

Guardrails:
- Work in ./out/ only. Do not modify or overwrite the original song or clips, and leave neighboring projects alone.
- Ask me before committing, pushing, deploying, or deleting anything.
- Keep the audio speed unchanged; no time-stretching to force a cut.
```

### 프롬프트 4 — 인터뷰 음성·표정 분석(스트레스 신호 표) ([원문](prompts/04_interview_voice_face_analysis.md))

```text
You're a voice and face analyst. I'm giving you a video of [NAME] answering questions (attached: [PATH]). Listen to the raw audio, not just the words, and watch the face.

1. Write out every question and every answer with timestamps. Label who is speaking.
2. Build [NAME]'s baseline from the parts where they talk calmly. Note their usual pitch (rough Hz is fine), words per second and loudness. If the clip is short, use all of their speech.
3. For every answer, measure the gap between the end of the question and their first word.
4. Flag every self-correction ("I make... no"), restart ("I, I'm"), repeated word, filler (um, uh) and any pause longer than 0.7 sec.
5. Flag every spot where their voice gets clearly higher, faster, quieter or shakier than their baseline.
6. On the face, track brows, eyes, lips and head. Flag raised brows, eyes dropping, pressed lips, half smiles and head turns, each with a timestamp. Skip the face when [NAME] is off camera.
7. Give every answer a stress score from 0 to 100 and name the signals that pushed it up.
8. Pick the 3 moments where the most signals stack up. For each one give the timestamp, the exact words, what the voice did and what the face did.

Rules
- Quote only words that are actually said in the video.
- Use only what you can hear and see. If a signal is unclear, write "unclear" instead of guessing.
- If the video is longer than 10 minutes, go through it in 10-minute chunks.
- At the end, say once that these are stress signals, not proof of a lie.
- Work in ./out/ only. Do not modify, upload, or share the video, and leave neighboring files alone.
- Ask me before sending the table to anyone else or writing it outside ./out/.

Output a markdown table (time, words, voice, face, score), then the top 3 moments. First show the timestamped transcript table, then the signal table, then the top 3.
```

## 프롬프트 가드레일 점검 스크립트

`check_astra_prompt_guardrails.sh`는 프롬프트 파일을 **읽기만 해서** 가드레일 5항과 위험 지시를 검사합니다. 파일을 쓰거나 고치지 않습니다.

```bash
# 1) 내장 픽스처로 자체 점검
bash check_astra_prompt_guardrails.sh --self-test      # self-test passed 34/34

# 2) 이 저장소의 프롬프트 4종 검사
bash check_astra_prompt_guardrails.sh --dir prompts     # 4 files · 4 passed · 0 failed

# 3) 내 프롬프트 파일 검사 (여러 개 가능)
bash check_astra_prompt_guardrails.sh ./my_prompt.md
bash check_astra_prompt_guardrails.sh --strict --json ./my_prompt.md
```

- **검사 항목(필수 5)**: `INPUT`(입력·경로 명시) · `OUTPUT`(출력 형식·해상도·표) · `ANALYZE`(코드 전 분석 표·타임스탬프) · `REVIEW`(렌더·결과 자기 검수 후 재실행) · `BOUNDARY`(작업 폴더 한정·원본 보존·승인)
- **경고 2**(`--strict`에서 실패): `UNCERTAINTY`("unclear"/불확실 표기) · `APPROVAL`(사람 승인 문구)
- **위험(항상 실패)**: `without approval/permission`, `auto-deploy`, `git push --force`, `--dangerously-skip-permissions`, `rm -rf /`, `delete everything` 등
- 종료 코드: `0` 통과 · `1` 가드레일 누락/위험 · `2` 사용법·입출력 오류

## 도입 전 확인할 제약·숫자

| 항목 | 수치 | 주의 |
| --- | --- | --- |
| 지속 모드 토큰 | 태스크당 출력 토큰 **44.6k → 83.5k**(약 1.9배) · Intelligence Index **63**(persistent) vs **64**(max) | 짧은 작업에는 이득 없음 · Artificial Analysis(ANTM 집계) |
| Codex 기본값 | Persistent mode는 Codex 설정에서 **기본 꺼짐**(Settings → General) | aiconnections 인용(@AiBattle_) |
| API 제약 | persistent reasoning은 베타 · `deadline`은 **`24h` 하나** · reasoning effort 미설정 · 호스팅 clock 도구 필요 | "deadline은 토큰·시간 예산이 아니다" |
| 경고 미준수 | **17.41% → 29.28%**(Respecting Warnings STOP) · AgentReplay **12.30% → 30.25%** | 24시간 persistent 예산의 시험 시나리오 · 배포 빈도 아님 |
| 사이버 안전 | Preparedness **Critical**(Chrome 렌더러 ACE **90%**, 6.2는 60%) · 정당한 보안 연구도 차단될 수 있음 | Daybreak Blue 알파 별도 |
| 벤치마크 | OpenAI 자체 표: Terminal-Bench 4.1 **67.3%**($4.40) · Vals Code Migration **89.6%** / 독립: AA Terminal-Bench **66.7%**, 1위 Kimi K3.1 Pro 68.2% | 자체 표와 독립 측정을 구분해서 읽기 |
| 가격 | 입력 $8 · 캐시 $0.40 · 출력 $40 / 1M tokens (6.2와 동일) · Plus·Pro·Business 사용량 3배 | 2026-12-11 발표문 |
| 공식 데모의 성격 | OpenAI가 만든 데모입니다. 독립 재현이 아니며, 테니스 영상은 AI 생성 원본입니다 | 3D 뷰는 발표 페이지 인터랙티브 |
| 렌더 대기 | Afterlight 라이팅 베이크 약 41분(로컬 CPU/GPU 작업, 모델 토큰 미소모) | 오래 걸리는 건 렌더·베이크 |

### 실무 3원칙

1. **쓰기·배포·삭제는 사람 승인 게이트** — 지속 모드가 오래 도는 만큼 범위를 좁게 잡고 승인 지점을 둡니다.
2. **토큰·시간 예산 상한** — API의 24시간 deadline은 예산이 아닙니다. 별도로 상한을 잡고 사용량을 기록합니다.
3. **격리 샌드박스 + 변경 이력** — 작업 폴더 밖을 건드리지 않게 하고, 변경·권한 기록을 커밋·로그로 남기고, 프롬프트는 가드레일 점검 스크립트로 먼저 검사합니다.

## 출처 (확인일 2026-12-18)

- OpenAI — Introducing GPT-6.3 Astra (2026-12-11): `https://openai.com/index/introducing-gpt-6-3-astra`
- OpenAI Learn — GPT-6.3 Astra (2026-12-11): `https://learn.chatgpt.com/docs/whats-new/gpt-63-astra`
- OpenAI Learn — Persistent reasoning: `https://learn.chatgpt.com/api/docs/guides/persistent-reasoning`
- OpenAI Learn — Codex long-running work: `https://learn.chatgpt.com/codex/long-running-work`
- OpenAI 시스템 카드: `https://deploymentsafety.openai.com/gpt-6-3-astra`
- OpenAI 정렬 평가 상세: `https://deploymentsafety.openai.com/gpt-6-3-astra/oversight-gaming-and-evaluation-awareness`
- OpenAI Developers Blog — Building a photorealistic browser game with GPT-6.3 Astra (Thomas Ricouard, 2026-12-13): `https://developers.openai.com/blog/building-afterlight-with-astra`
- Simon Willison — GPT-6.3 Astra is a beast at video creation and 3D modeling (2026-12-13): `https://simonwillison.net/2026/Dec/13/astra-is-a-beast/`
- aiconnections.substack.com — 34 Wild Things People Built With GPT-6.3 Astra (+ prompts) (2026-12-13): `https://aiconnections.substack.com/p/34-wild-things-people-built-with`
- VentureBeat (2026-12-11): `https://venturebeat.com/technology/openai-launches-gpt-6-3-astra-with-native-audio-video-perception-and-24-hour-persistent-mode`
- Reuters(Indian Express 게재, 2026-12-12): `https://indianexpress.com/article/technology/artificial-intelligence/openai-unveils-gpt-6-3-astra-as-it-seeks-to-keep-pace-with-anthropic-11002324/`
- Artificial Analysis 리더보드 집계(BenchLeader): `https://www.benchleader.com/benchmarks/aa_terminalbench_41`
- ANTM 분석(토큰 44.6k→83.5k): `https://www.antm.ai/articles/gpt-6-3-astra-launch-benchmarks-cost-per-task-persistent-mode-system-card-read`
- The New Stack: `https://thenewstack.io/astra-ignores-stop-warnings/`

- 투데이코리아, 「오픈AI, GPT-6.3 공개···복잡한 작업 최대 24시간 수행」 (2026-12-13) — 뉴스픽 파트너스: https://im.newspic.kr/3lf6Xk6
  - [안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

### 미확인·주의로 남긴 것

- 영상 분석의 실제 지연·비용과 국내 이용 가능 시점(오디오·영상 이해는 ChatGPT·Codex·Responses API로 점진 개방)은 문서에 수치가 없습니다.
- Terminal-Bench 4.1 67.3%는 OpenAI 자체 표 기준입니다. 같은 하네스의 독립 리더보드 항목은 확인하지 못했습니다.
- "스톡 영상 0개" 서술은 OpenAI의 공개 발언과 공개 재현 프롬프트(No stock footage, no external assets)를 바탕으로 한 설명입니다.
- 일부 커뮤니티 데모는 X 게시물 기반으로 원본 영상을 직접 검증하지 못했습니다.

## 파일

- [`prompts/01_tennis_3d_trajectory.md`](prompts/01_tennis_3d_trajectory.md)
- [`prompts/02_3d_to_2d_technical_drawing.md`](prompts/02_3d_to_2d_technical_drawing.md)
- [`prompts/03_music_video_melody_cut.md`](prompts/03_music_video_melody_cut.md)
- [`prompts/04_interview_voice_face_analysis.md`](prompts/04_interview_voice_face_analysis.md)
- [`check_astra_prompt_guardrails.sh`](check_astra_prompt_guardrails.sh) — 읽기 전용 프롬프트 가드레일 점검
- [`slides/`](slides/) — 카드뉴스 8장(2·3·4·5번은 MP4) · `threads_cover.png`
- [`caption.txt`](caption.txt) — 인스타그램 캡션 · [`threads.txt`](threads.txt) — Threads 원고
