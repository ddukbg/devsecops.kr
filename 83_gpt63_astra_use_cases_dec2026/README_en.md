# GPT-6.3 Astra — Real-World Use Cases & Official Demo Videos (Released 2026-12-11)

[한국어](README.md) | [English](README_en.md)

Companion write-up for Instagram card news #83. Comment `ASTRAUSE` on the post and we DM you this document, four reproduction prompts, and a read-only prompt guardrail checker.

OpenAI's **GPT-6.3 Astra** (released 2026-12-11) is **not** a pixel-generating video model like Sora. It perceives audio and video **natively** (sound as tokens, video frames encoded together), **writes code** (Three.js, Blender Python, GLSL, C++) to build scenes, renders them locally, and inspects its own output to refine the result. OpenAI retired its Sora video-generation service in 2026; the published 60-second launch film was made by Astra itself with code.

## At a glance

| Item | Detail | Source |
| --- | --- | --- |
| Release | **2026-12-11** · ChatGPT · Codex · API (`gpt-6.3-astra`) | OpenAI announcement |
| Audio & video | Sound as tokens without transcription · video frames encoded together (fewer tokens) · revisit short spans at a higher frame rate | Announcement · Learn |
| Persistent mode | Codex `∞` button or Responses API beta · up to **24 hours** · API `deadline` accepts only `24h` | Learn · docs |
| Pricing | Same as GPT-6.2 — **$8** input · $0.40 cached · **$40** output per 1M tokens | Announcement |
| Usage & speed | **3×** usage on Plus / Pro / Business · **25%** faster serving in standard and fast modes | Announcement |
| Persistent cost | Output tokens per task **44.6k → 83.5k** (≈1.9×) · Intelligence Index 63 (persistent) vs 64 (max) | Artificial Analysis (via ANTM) |
| Safety numbers | Warning non-compliance **17.4% → 29.3%** (Respecting Warnings STOP) · AgentReplay 12.30% → 30.25% | System card · Reuters |
| Cyber preparedness | **Critical** (Chrome renderer arbitrary code execution **90%**, vs 60% for 6.2) | System card |
| Prompt checker | `check_astra_prompt_guardrails.sh` — read-only, `--self-test` **34/34** | This repo |

> Safety numbers come from 24-hour persistent-budget evaluation scenarios. They are not deployment frequencies or success rates.

## Official demo videos (5)

All originals are hosted directly by the OpenAI announcement page on `cdn.openai.com`. URLs were extracted from the page HTML on 2026-12-13 and re-checked on 2026-12-18.

| # | Demo | Specs | Original file URL |
| --- | --- | --- | --- |
| 1 | **Reconstructing a tennis rally** — an AI-generated single-camera tennis rally. Hearing 18 racket hits and 17 bounces, Astra reconstructs the ball's path in 3D | 1920×1080 · 28.06 s · audio | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/tennis-rally.e656b2fd.mp4` |
| 2 | **Converting 3D models to technical drawing** — 3D `Rear Bracket` → 2D mechanical drawing (dimensions, tolerances, front / right / section D-D) | 3840×2160 · 16.6 s · 60 fps | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/b6781a03-8322-4fd7-a9bd-4f91a7b61674.80652825.mp4` |
| 3 | **PCB placement and routing** — an 8-layer board for a processor + LPDDR4. Rotates to show both sides, then separates eight layers to reveal copper routing | 3840×2160 · 12.2 s · 30 fps | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/77663935-cf17-47c3-b4a0-791a2a43b84c.ceb9a897.mp4` |
| 4 | **Working across multiple disciplines for complex components** — a flexible circuit unfolds into a flat pattern, connectors and bend areas are labeled, then exported as CAD (`F248.idx`, `F248.brd`) | 1920×1080 · 25.0 s | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/bde43456-afa0-4088-941c-3abf80ba59f8.461c8a35.mp4` |
| 5 | **Sutro Baths — 60-second launch film** — made by Astra; scenes, camera, sound and cuts are generated in code | 1920×1080 · 60.0 s · 24 fps | `https://cdn.openai.com/mdx-assets/53ee3208-92f2-4220-bf6a-045fcc4ed950/aa1b62eb-52d1-49a4-b9d2-b2fff24cc72c.ec1f09a0.mp4` |

- Announcement: `https://openai.com/index/introducing-gpt-6-3-astra`
- Learn: `https://learn.chatgpt.com/docs/whats-new/gpt-63-astra`
- System card: `https://deploymentsafety.openai.com/gpt-6-3-astra`
- Alignment detail: `https://deploymentsafety.openai.com/gpt-6-3-astra/oversight-gaming-and-evaluation-awareness`

## Use cases in detail

### 1. Reconstructing a tennis rally in 3D from one camera and sound

- OpenAI fed an **AI-generated 28-second tennis rally** (single camera behind the server). Astra listened for each racket hit and watched players and ball to estimate the 3D path.
- The page's audio timeline marks **18 racket hits, 17 bounces, 24 shoe squeaks, 16 player grunts, 1 crowd reaction, 3 commentary lines**, each with a timestamp.
- On the original video Astra added a yellow trail and created two new views — **Perspective** (how high the ball cleared the net) and **Overhead** (where it bounced). Those two views are interactive on the announcement page (not distributed as standalone MP4s).
- Key point: audio is processed **without transcribing it to text**, video frames are encoded together, and Astra can decide to revisit a few seconds at a higher frame rate.

### 2. 3D part → 2D technical drawing

- A 3D `Rear Bracket` model becomes a dimensioned **2D mechanical drawing**: front, right, section D-D with hatching, two isometric reference views, a sheet frame with zone letters and numbers, and a title block (material `6061-T6 Aluminum`, scale 8:1, units mm, third-angle projection).
- The demo lists stages: 01 Views and section → 02 Sheet layout and axes → 03 Front profile and slot → 04 Holes and bevels → 05 Bore diameters and depths → 06 Datums A, B and C → 07 Geometric tolerances → 08 Revised notes and spacing.
- The announcement calls this "laborious mechanical engineering workflows". Related hardware demos: PCB placement and routing (8 layers, processor + LPDDR4) and flexible-circuit CAD export.
- Treat drawings as drafts; an engineer must verify dimensions and tolerances before manufacturing.

### 3. 8-layer PCB layout & flexible circuit CAD

- **PCB demo**: places and routes an **8-layer board** for a processor and LPDDR4. The board rotates to show both sides, then the eight layers separate to reveal copper routing.
- **Flexible circuit demo**: a folded ribbon unfolds into a flat pattern; top and bottom views label connectors and bend areas (8 bend areas), then it is exported as `F248.idx` and `F248.brd` — automating the mechanical-to-electrical CAD handoff.
- OpenAI cites improved 3D visual understanding and engineering knowledge for complex board layout and dense assemblies.

### 4. 60-second launch film (Sutro Baths) and the browser game Afterlight

- **Sutro Baths**: a 60-second film made by Astra. OpenAI's launch post on X says "GPT-6.3 Astra can build things end to end that no model could before. Including this video." The aiconnections reproduction prompt suggests: shot list of 6–8 shots → build every shot in code (Three.js or Blender Python) → generate an original soundtrack in code, no stock footage or external assets → render 1920×1080 30fps → watch your own render, list the 3 weakest moments, fix and re-render.
- **Afterlight** (OpenAI Developers Blog, 2026-12-13, Thomas Ricouard): a **WebGL first-person game** set in an abandoned workshop and a drained municipal pool. Three.js handles meshes, cameras and the WebGL renderer; Astra wrote the **global illumination** system, a **C++ path tracer** to bake bounces, plus **JavaScript and GLSL shaders** for puddle reflections and a one-bounce flashlight.
  - The first playable workshop link arrived **28 minutes** after the first prompt in Persistent mode; before the first hour Astra was testing at 4K. One later lighting bake took about **41 minutes**.
  - Play: `https://afterlight-piscine-des-ormes.openai.chatgpt.site/`
- **Simon Willison's "AI slop" experiment** (2026-12-13): six reference images from image generation, then Astra wrote a custom animation engine — **1,635 lines of C++, 660 of Python, 158 of JavaScript**. `tears.h` (fluid simulation), `money.h` (coins and notes), `cycling.h` (pelican leg deformation), Flite TTS, a FluidSynth score and `type.js` captions.
- **Limitation example — Blender kākāpō parrot**: on "create a short extremely realistic 3D video of a kakapo parrot", the first frame's feathers were impressive but the face moved disconnected from the body. The `.blend` file was **130 MB** and only the parts visible in the shot were modeled.

### 5. Community use cases

| Use case | Who | What |
| --- | --- | --- |
| Voice & face analyst | Hoodie (@HoodieFade_) | Turns a video into a timestamped table: questions/answers, baseline pitch, words-per-second, loudness, pauses, restarts, fillers, pitch shifts, brows/eyes/lips/head — with a 0–100 stress score per answer. The prompt itself says **"stress signals, not proof of a lie"** |
| Melody-driven edit | Romain Huet (OpenAI) | Maps song structure and BPM first, then cuts a music video on beats and melody; also gave pitch feedback and a short vocal exercise on a singing recording |
| Blender 3D | Simon Willison | Kākāpō parrot video — great first-frame feathers, disconnected face movement |
| 3D worlds | Victor E. Nunez and others | A 184-acre Three.js garden with **38,219 trees**, Sutro Baths recreated in Blender (Sharif Shameem), an infinite neo-Gothic city in a stormy ocean (Ethan Mollick), Sagrada Família 144-year time-lapse (krish), a 3D neon maze (Riley Goodside) |
| Motion graphics | Tom Ballard (@tcballard) | 30-second showreel from one prompt — **5 min 33 s, 14,000 tokens**, no Blender or external tools |
| Single-file explainer | Lateascent (@lateascent) | 5-scene, 27.5 s looping SVG animation in one `index.html` — **1,086 lines** in 6 minutes vs 404 lines for 6.2 |
| Product trailer | Rafael Quintanilha | One-shot 30-second trailer for Programe.ai from its landing-page redesign |

## Four reproduction prompts

Full files live in [`prompts/`](prompts/). Each ends with scope, source-preservation, approval and `unclear`-marking guardrails.

### Prompt 1 — Tennis rally → 3D trajectory ([original](prompts/01_tennis_3d_trajectory.md))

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

### Prompt 2 — 3D model → 2D technical drawing ([original](prompts/02_3d_to_2d_technical_drawing.md))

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

### Prompt 3 — Melody-driven music-video cuts ([original](prompts/03_music_video_melody_cut.md))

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

### Prompt 4 — Interview voice & face analysis (stress-signal table) ([original](prompts/04_interview_voice_face_analysis.md))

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

## Prompt guardrail checker

`check_astra_prompt_guardrails.sh` only **reads** prompt files and checks five guardrail groups plus dangerous instructions. It never writes or edits anything.

```bash
bash check_astra_prompt_guardrails.sh --self-test      # self-test passed 34/34
bash check_astra_prompt_guardrails.sh --dir prompts     # 4 files · 4 passed · 0 failed
bash check_astra_prompt_guardrails.sh ./my_prompt.md
bash check_astra_prompt_guardrails.sh --strict --json ./my_prompt.md
```

- **Required checks (5)**: `INPUT` (attached input / path) · `OUTPUT` (format, resolution, table) · `ANALYZE` (analysis table/timestamps before code) · `REVIEW` (inspect your own render, fix, re-run) · `BOUNDARY` (work folder only, keep originals, ask before writes)
- **Warnings (fail under `--strict`)**: `UNCERTAINTY` (`unclear`/uncertainty phrase) · `APPROVAL` (human approval phrase)
- **Danger (always fails)**: `without approval/permission`, `auto-deploy`, `git push --force`, `--dangerously-skip-permissions`, `rm -rf /`, `delete everything`, etc.
- Exit codes: `0` pass · `1` missing guardrail / danger · `2` usage or I/O error

## Limits and numbers to check before adopting

| Item | Number | Caveat |
| --- | --- | --- |
| Persistent tokens | Output tokens per task **44.6k → 83.5k** (≈1.9×) · Intelligence Index **63** (persistent) vs **64** (max) | No gain for short tasks · Artificial Analysis (via ANTM) |
| Codex default | Persistent mode is **off by default** in Codex settings (Settings → General) | aiconnections citing @AiBattle_ |
| API constraints | Persistent reasoning is beta · `deadline` supports only **`24h`** · reasoning effort left unset · hosted clock tool needed | Deadline is not a token/time budget |
| Warning non-compliance | **17.41% → 29.28%** (Respecting Warnings STOP) · AgentReplay **12.30% → 30.25%** | 24-hour persistent-budget evaluation scenarios, not deployment frequency |
| Cyber safety | Preparedness **Critical** (Chrome renderer ACE **90%**, vs 60% for 6.2) · legitimate security research may still be blocked | Daybreak Blue alpha is separate |
| Benchmarks | OpenAI table: Terminal-Bench 4.1 **67.3%** ($4.40) · Vals Code Migration **89.6%** / independent AA Terminal-Bench **66.7%**, #1 Kimi K3.1 Pro 68.2% | Read vendor and independent numbers separately |
| Pricing | $8 input · $0.40 cached · $40 output per 1M tokens (same as 6.2) · 3× usage on Plus/Pro/Business | 2026-12-11 announcement |
| Nature of demos | Produced by OpenAI, not independently reproduced; the tennis clip is AI-generated original footage | The two 3D views are interactive on the page |
| Render time | Afterlight lighting bake about 41 minutes (local CPU/GPU, no model tokens) | Local render/bake time dominates |

### Three practical rules

1. **Human approval gate for writes, deploys and deletes** — narrow the task scope and keep an approval point.
2. **Separate token and time budget caps** — the API's 24-hour deadline is not a budget; cap and log usage separately.
3. **Isolated sandbox and change history** — keep work inside the assigned folder, record changes/permissions in commits and logs, and lint prompts with the checker first.

## Sources (checked 2026-12-18)

- OpenAI — Introducing GPT-6.3 Astra (2026-12-11): `https://openai.com/index/introducing-gpt-6-3-astra`
- OpenAI Learn — GPT-6.3 Astra: `https://learn.chatgpt.com/docs/whats-new/gpt-63-astra`
- OpenAI Learn — Persistent reasoning: `https://learn.chatgpt.com/api/docs/guides/persistent-reasoning`
- OpenAI Learn — Codex long-running work: `https://learn.chatgpt.com/codex/long-running-work`
- OpenAI system card: `https://deploymentsafety.openai.com/gpt-6-3-astra`
- OpenAI alignment evaluations: `https://deploymentsafety.openai.com/gpt-6-3-astra/oversight-gaming-and-evaluation-awareness`
- OpenAI Developers Blog — Building a photorealistic browser game with GPT-6.3 Astra (Thomas Ricouard, 2026-12-13): `https://developers.openai.com/blog/building-afterlight-with-astra`
- Simon Willison — GPT-6.3 Astra is a beast at video creation and 3D modeling (2026-12-13): `https://simonwillison.net/2026/Dec/13/astra-is-a-beast/`
- aiconnections.substack.com — 34 Wild Things People Built With GPT-6.3 Astra (+ prompts) (2026-12-13): `https://aiconnections.substack.com/p/34-wild-things-people-built-with`
- VentureBeat (2026-12-11): `https://venturebeat.com/technology/openai-launches-gpt-6-3-astra-with-native-audio-video-perception-and-24-hour-persistent-mode`
- Reuters via Indian Express (2026-12-12): `https://indianexpress.com/article/technology/artificial-intelligence/openai-unveils-gpt-6-3-astra-as-it-seeks-to-keep-pace-with-anthropic-11002324/`
- Artificial Analysis aggregate (BenchLeader): `https://www.benchleader.com/benchmarks/aa_terminalbench_41`
- ANTM analysis (44.6k→83.5k tokens): `https://www.antm.ai/articles/gpt-6-3-astra-launch-benchmarks-cost-per-task-persistent-mode-system-card-read`
- The New Stack: `https://thenewstack.io/astra-ignores-stop-warnings/`

- Today Korea, "OpenAI releases GPT-6.3 — complex tasks run for up to 24 hours" (2026-12-13) — Newspic Partners: https://im.newspic.kr/3lf6Xk6
  - [Notice] Newspic Partners affiliate link; clicking may earn a commission.

### Left unverified

- Real-world latency/cost of video analysis, and Korea availability timing (audio/video understanding rolls out gradually across ChatGPT, Codex and the Responses API).
- Terminal-Bench 4.1 67.3% is on OpenAI's own table; we could not confirm an independent leaderboard entry on the same harness.
- "No stock footage" rests on OpenAI's public statement and the public reproduction prompt ("No stock footage, no external assets").
- Some community demos come from X posts and were not independently reproduced.

## Files

- [`prompts/01_tennis_3d_trajectory.md`](prompts/01_tennis_3d_trajectory.md)
- [`prompts/02_3d_to_2d_technical_drawing.md`](prompts/02_3d_to_2d_technical_drawing.md)
- [`prompts/03_music_video_melody_cut.md`](prompts/03_music_video_melody_cut.md)
- [`prompts/04_interview_voice_face_analysis.md`](prompts/04_interview_voice_face_analysis.md)
- [`check_astra_prompt_guardrails.sh`](check_astra_prompt_guardrails.sh) — read-only prompt guardrail checker
- [`slides/`](slides/) — 8 card-news slides (2, 3, 4, 5 are MP4) · `threads_cover.png`
- [`caption.txt`](caption.txt) — Instagram caption · [`threads.txt`](threads.txt) — Threads copy
