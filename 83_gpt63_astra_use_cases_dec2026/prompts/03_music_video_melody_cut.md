# 재현 프롬프트 3 — 멜로디를 따라 뮤직비디오 컷 편집

OpenAI의 Romain Huet이 공유한 멜로디 기반 뮤직비디오 편집 사례(2026-12-11)와 aiconnections.substack.com의 재현 프롬프트를 바탕으로 정리했습니다.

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

## 확인 포인트

- OpenAI Romain Huet 사례: 프랑스어로 노래를 부르며 기타를 치자 노래를 알아듣고 피치 교정 피드백과 짧은 보컬 연습을 제안했습니다.
- 같은 방식으로 영상 편집 도구 Motion은 같은 영상·프롬프트로 GPT-6.3 Astra · GPT-6.2 · Opus 5.5를 비교해 Astra가 움직임을 네이티브로 읽었다고 평가했습니다.
- 컷 리스트를 함께 받아 두면 나중에 사람이 어느 컷이 왜 바뀌었는지 추적할 수 있습니다.
