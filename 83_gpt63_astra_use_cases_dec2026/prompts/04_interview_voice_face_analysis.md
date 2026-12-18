# 재현 프롬프트 4 — 인터뷰 음성·표정 분석 (스트레스 신호 표)

@HoodieFade_가 공유한 프롬프트(2026-12-12, aiconnections.substack.com 경유)를 바탕으로 정리했습니다. 결과는 **스트레스 신호**이며 거짓 여부를 판정하는 도구가 아닙니다.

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
Before you finish, re-read your own table against the video, check each timestamp, fix any row you cannot verify (or mark it "unclear"), and review the top 3 for repeated signals.
```

## 확인 포인트

- 원 프롬프트는 "lie detector"라는 별칭으로 화제가 됐지만, 프롬프트 자체가 "이것은 스트레스 신호이지 거짓의 증거가 아니다"라고 명시합니다.
- 음성 원본을 전사문 없이 듣고, 얼굴 프레임을 같은 시간축으로 맞추는 것이 GPT-6.3 Astra의 네이티브 오디오·비디오 이해를 쓰는 부분입니다.
- 실제 인물의 영상을 다룰 때는 동의·초상권·개인정보 정책을 먼저 확인하고, 결과를 판정·낙인에 쓰지 마세요.
