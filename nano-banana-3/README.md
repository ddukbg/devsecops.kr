# 구글 나노바나나 3 (Nano Banana 3) — 레이어 편집·투명 배경·편집 가능한 SVG 정리본

[한국어](README.md) | [English](README_en.md)

2026-12-08 구글이 공개한 이미지 모델 **나노바나나 3**의 달라진 점과 API에서 실제로 쓰는 값, 프롬프트 예시, 확인해야 할 제약을 정리했습니다.

- **DM 키워드**: `NANOBANANA` (릴스 21편)
- **확인 기준일**: 2026-12-10 (KST) / **출시**: 2026-12-08
- **공식 소스**:
  - [구글 블로그 — Nano Banana 3 brings precise creative control to your images](https://blog.google/innovation-and-ai/models-and-research/gemini-models/nano-banana-3/)
  - [Google DeepMind — Nano Banana 3 (데모)](https://deepmind.google/models/nano-banana/nano-banana-3)
  - [구글 블로그 — Introducing Nano Banana 3 and a fresh new image experience in Gemini](https://blog.google/innovation-and-ai/products/gemini-app/nano-banana-3-gemini-app/)
  - [Google Cloud Blog — Developer's guide to Nano Banana 3](https://cloud.google.com/blog/topics/developers-practitioners/devs-guide-to-nano-banana-3)

---

## 1. 뭐가 달라졌나

- **객체 단위 편집**: 탭·낙서·프롬프트로 대상의 픽셀 경계를 잡아 그 부분만 수정합니다. 나머지 장면은 그대로 둡니다.
- **레이어 분리**: 평면 이미지를 배경·사물·글자 레이어로 나누고, 각 레이어 뒤에 가려져 있던 부분을 주변 질감에 맞춰 채웁니다.
- **색·폰트 지정**: HEX 코드로 색을, 폰트 이름으로 서체를 지정합니다.
- **투명 배경**: 스티커·아이콘용 투명 PNG를 만듭니다(`background="transparent"`).
- **편집 가능한 SVG**: API·Flow에서 레이어 SVG를 출력합니다. 텍스트 수정·재배치가 되고 그림자·반사·곡면 라벨이 장면에 맞춰 변형됩니다.
- **해상도**: 네이티브 1K·2K, 업스케일 2K·4K·8K(`image_size` 프리셋).
- **워터마크**: 모든 생성·편집물에 SynthID + C2PA Content Credentials가 자동 삽입됩니다.

## 2. API에서 쓰는 값 (Gemini for business · 모델 ID `gemini-nano-banana-3`)

| 항목 | 값 |
| --- | --- |
| `aspect_ratio` | 1:1, 3:2, 2:3, 3:4, 4:3, 4:5, 5:4, 9:16, 16:9, 21:9, 1:4, 4:1, 1:8, 8:1 |
| `image_size` | `1K`(기본) · `2K` · `4K` · `8K` |
| `mime_type` | `image/png` · `image/jpeg` |
| `background` | `auto` · `opaque` · `transparent` |
| `thinking_level` | `high` · `medium`(기본) · `minimal` |
| 편집 | 멀티턴 대화 편집, 바이너리 마스크 편집, 레이어 분해, 레이어 SVG |
| 입력 | 다중 참조 이미지, 영상(YouTube URL·Cloud Storage URI) |

## 3. 프롬프트 예시

```
1) 레이어 분리
"이 이미지를 배경 / 인물 / 소품 / 텍스트 레이어로 나눠서 각 레이어를 투명 PNG로 분리해줘.
 가려진 부분은 주변 질감에 맞춰 채워줘."

2) 색·폰트 지정
"레코드 표지의 배경색을 #BB800C로 바꾸고, 제목 서체는 Phudu Black으로 바꿔줘.
 손과 조명, 종이 질감은 그대로 둬."

3) 투명 스티커 + SVG
"다이컷 스티커로 로켓을 그려줘. 배경은 투명 PNG.
 같은 디자인을 텍스트 편집이 가능한 레이어 SVG로도 출력해줘."
```

## 4. 확인할 점

- 제품별 제공 범위가 다릅니다. Gemini 앱은 18세 이상이면 무료(한도는 요금제별), AI Studio·API·Flow 고급 도구는 유료 요금제 기준입니다.
- 8K는 API의 업스케일 옵션이며, 무료 앱 사용자에게 8K가 열린다는 근거는 아직 확인하지 못했습니다.
- 생성물에는 SynthID·C2PA가 자동으로 붙습니다. 별도 표기가 필요 없는 배포용 이미지라면 이 점을 먼저 확인하세요.

## 5. 공식 자료

- 발표: https://blog.google/innovation-and-ai/models-and-research/gemini-models/nano-banana-3/
- 제품 페이지(데모): https://deepmind.google/models/nano-banana/nano-banana-3
- Gemini 앱 발표: https://blog.google/innovation-and-ai/products/gemini-app/nano-banana-3-gemini-app/
- 개발자 가이드: https://cloud.google.com/blog/topics/developers-practitioners/devs-guide-to-nano-banana-3
- SynthID: https://deepmind.google/models/synthid/
