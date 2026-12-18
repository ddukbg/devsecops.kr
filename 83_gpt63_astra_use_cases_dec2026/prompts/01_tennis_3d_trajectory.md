# 재현 프롬프트 1 — 테니스 랠리 영상에서 공 궤적 3D 복원

OpenAI 공식 데모 「Reconstructing a tennis rally」를 재현하는 프롬프트입니다. 공개 데모 설명과 aiconnections.substack.com(2026-12-13)의 재현 프롬프트를 바탕으로 정리했습니다.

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

## 확인 포인트

- OpenAI 공개 데모는 라켓 타격 **18회**, 바운스 **17회**, 신발 끄는 소리 24회, 선수 그런트 16회, 관중 함성 1회, 해설 3구간을 오디오 타임라인에 표시합니다.
- 영상은 AI로 만든 28초 테니스 랠리(1920×1080)입니다. 원본 영상 파일은 OpenAI 발표 페이지의 CDN 링크를 참고하세요.
- 3D 원근·상단 뷰는 데모 페이지 안에서 재생되는 인터랙티브 화면입니다.
