# 재현 프롬프트 2 — 3D 모델을 2D 기술 도면으로

OpenAI 공식 데모 「Converting 3D models to technical drawing」(Rear Bracket)을 재현하는 프롬프트입니다. 발표문의 설명(치수·공차, 정면·측면·단면, SECTION D-D)을 바탕으로 정리했습니다.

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

## 확인 포인트

- 공식 데모는 3D Rear Bracket 모델에서 정면·측면·단면 뷰와 치수·공차가 들어간 2D 도면을 만들고, 8단계(뷰·시트 배치·구멍·지오메트릭 공차 등)를 순서대로 채워 넣습니다.
- 같은 발표의 8층 PCB(프로세서 + LPDDR4)와 플렉시블 회로 CAD 내보내기 데모도 같은 계열의 하드웨어 설계 작업입니다.
- 도면은 검증용 초안입니다. 실제 제작·가공 전에는 담당 엔지니어가 치수와 공차를 확인해야 합니다.
