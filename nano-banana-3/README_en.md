# Google Nano Banana 3 — layer editing, transparent backgrounds and editable SVG

[한국어](README.md) | [English](README_en.md)

What changed in **Nano Banana 3**, released by Google on 2026-12-08: the parameters you actually pass through the API, prompt examples, and the limits worth checking before you build on it.

- **DM keyword**: `NANOBANANA` (Reel 21)
- **Verified**: 2026-12-10 (KST) / **Released**: 2026-12-08
- **Primary sources**:
  - [Google Blog — Nano Banana 3 brings precise creative control to your images](https://blog.google/innovation-and-ai/models-and-research/gemini-models/nano-banana-3/)
  - [Google DeepMind — Nano Banana 3 (demos)](https://deepmind.google/models/nano-banana/nano-banana-3)
  - [Google Blog — Introducing Nano Banana 3 and a fresh new image experience in Gemini](https://blog.google/innovation-and-ai/products/gemini-app/nano-banana-3-gemini-app/)
  - [Google Cloud Blog — Developer's guide to Nano Banana 3](https://cloud.google.com/blog/topics/developers-practitioners/devs-guide-to-nano-banana-3)

---

## 1. What changed

- **Object-level editing**: tap, scribble or prompt to select a target's pixel boundary and change only that region; the rest of the scene stays as it was.
- **Layer decomposition**: split a flat image into background, object and text layers, and fill in what was hidden behind each layer using the surrounding texture.
- **Colour and font control**: set colours by HEX code and typefaces by font name.
- **Transparent background**: generate transparent PNGs for stickers and icons (`background="transparent"`).
- **Editable SVG**: layered SVG output in the API and Flow, with editable and repositionable text and shadows, reflections and curved labels that follow the scene.
- **Resolution**: native 1K and 2K, upscaling to 2K, 4K and 8K (`image_size` presets).
- **Provenance**: every generated or edited image carries SynthID and C2PA Content Credentials automatically.

## 2. API parameters (Gemini for business · model ID `gemini-nano-banana-3`)

| Parameter | Values |
| --- | --- |
| `aspect_ratio` | 1:1, 3:2, 2:3, 3:4, 4:3, 4:5, 5:4, 9:16, 16:9, 21:9, 1:4, 4:1, 1:8, 8:1 |
| `image_size` | `1K` (default) · `2K` · `4K` · `8K` |
| `mime_type` | `image/png` · `image/jpeg` |
| `background` | `auto` · `opaque` · `transparent` |
| `thinking_level` | `high` · `medium` (default) · `minimal` |
| Editing | multi-turn conversational editing, binary mask editing, layer decomposition, layered SVG |
| Input | multiple reference images, video (YouTube URL or Cloud Storage URI) |

## 3. Prompt examples

```
1) Layer decomposition
"Split this image into background / subject / props / text layers and export each layer
 as a transparent PNG. Fill the occluded parts using the surrounding texture."

2) Colour and font
"Change the record cover background to #BB800C and set the headline typeface to Phudu Black.
 Keep the hands, lighting and paper texture as they are."

3) Transparent sticker + SVG
"Draw a rocket as a die-cut sticker on a transparent PNG background.
 Also output the same design as a text-editable layered SVG."
```

## 4. What to check first

- Availability differs by product. The Gemini app is free for users 18 and over (limits depend on plan); AI Studio, the API and the advanced Flow tools follow paid plans.
- 8K is an API upscale option; there is no evidence yet that 8K is opened up to free app users.
- Outputs carry SynthID and C2PA automatically, so check that before distributing images where an explicit AI label is expected.

## 5. Sources

- Announcement: https://blog.google/innovation-and-ai/models-and-research/gemini-models/nano-banana-3/
- Product page (demos): https://deepmind.google/models/nano-banana/nano-banana-3
- Gemini app announcement: https://blog.google/innovation-and-ai/products/gemini-app/nano-banana-3-gemini-app/
- Developer guide: https://cloud.google.com/blog/topics/developers-practitioners/devs-guide-to-nano-banana-3
- SynthID: https://deepmind.google/models/synthid/
