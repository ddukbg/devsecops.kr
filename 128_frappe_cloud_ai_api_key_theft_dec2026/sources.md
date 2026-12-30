# 128편 `FRAPPE` — Frappe Cloud 보안 사고(2026-12-23) 출처·검증 노트

- 작성·캡처 시각: 2026-12-30 10:05~10:15 KST (Asia/Seoul)
- 대상: Frappe Cloud 보안 사고 — 2026-12-23 19:00~23:07 IST(약 4시간) 자동 자격증명 수집, 수천 고객 사이트
- 상태: **발행 완료 (2026-12-30 10:38 KST)** — 인스타그램 `https://www.instagram.com/p/DhjfPu3o0EK/` · Threads 1/3 `https://www.threads.com/@devsecops.kr/post/Dhjgd9Ek654` → 2/3 `https://www.threads.com/@devsecops.kr/post/DhjguRok9kp` → 3/3 `https://www.threads.com/@devsecops.kr/post/Dhjg8CwExYb` · GitHub `128_frappe_cloud_ai_api_key_theft_dec2026` 커밋 `0c5b933` · `FRAPPE` DM 규칙 등록 · 자체 검수 `qa/qa.md` 92/100

---

## 1. 1차 출처 (URL · 게시/확인 시각 · 이 편에서 쓴 내용)

### ① Frappe 공식 사고 문서 — Security Incident 2026-12-23 (30 December 2026 갱신)
- URL: https://docs.frappe.io/cloud/security-incident-2026-12-23
- 화면 캡처: 2026-12-30 10:11~10:13 KST (`sources_captures/raw/01_docs_top_20261230.png`, `02_docs_whatknow_20261230.png`, `03_docs_checklist_20261230.png`)
- 크롭: `crops/cover_docs.png`(표지 카드 1), `crops/cover_whatknow.png`(표지 카드 3), `crops/docs_simply_removing.png`(슬라이드 5), `crops/docs_dbpassword.png`(보관), `crops/docs_whatknow.png`(보관)
- 이 편이 쓴 내용:
  - "Last updated on 30 December 2026" · "Status — Contained. Active monitoring and impact assessment in progress."
  - 23 Dec 2026: 공격자가 소프트웨어 취약점을 악용해 내부 시스템·Frappe Cloud 인프라·고객 사이트에 무단 접근, 고객 사이트에 저장된 자격증명을 수집.
  - "The primary objective … discover, extract and exploit API keys, particularly those belonging to large language model (LLM) providers such as OpenAI and Anthropic."
  - "highly automated … largely driven by AI agents. We have not established the identity of the individuals or groups behind the attack."
  - 노출 가능 항목: `site_config.json`, bench 환경변수, 사이트 내 저장 비밀번호·API 키·시크릿·토큰, 사이트 `encryption_key`, Frappe Cloud 연동 GitHub 토큰, AI·결제·메일·클라우드 스토리지 등 제3자 연동 자격증명.
  - 일부 사이트: 무단 로그인·API 키 생성·Server Scripts 추가 (Frappe가 해당 소유자에게 직접 연락).
  - 사고 타임라인(원문): 23 Dec ~15:30 첫 의심 요청 → 17:19 내부 Frappe 사이트 무단 접근 → 18:13 Frappe Cloud 서버 접근 → 19:00~23:07 자동 자격증명 수집 → 23:30 공격 주 계정 비활성 → ~23:50 대시보드 읽기 전용 → 24 Dec 00:36~02:25 SSH 차단·세션 회수·악성 스크립트 중지 → 24 Dec 14:41~14:58경 약 50개 사이트 비밀번호 추측(1곳 성공) → 24 Dec 15:31~22:27 내부 사이트 추가 시도(성공 로그인 없음).
  - 최신 업데이트: 27 Dec 04:46 IST 버지니아 서버 `f4-virginia` 무단 접근 확인·차단 → 28 Dec 01:30 IST 새 서버로 복구(DB 비밀번호 변경) → 29 Dec 21:00 IST 노출 우려 사이트의 **사용자 API 키 초기화**(비밀번호·encryption key·외부 서비스 키는 변경 안 함).
  - "What you need to do": ① 제3자 자격증명 폐기·재발급(AI 공급자 우선 → 결제 → 메일 → 스토리지 → GitHub) **"Simply removing an API key from your Frappe site does not invalidate it. You must revoke it directly with the service provider."** + **"Important: Do not change `db_password`, as this can break your site."** ② 23 Dec 이후 사용량·청구 확인 ③ 대시보드 **Change encryption key** ④ 새 자격증명으로 교체 ⑤ 전체 사용자 비밀번호 변경(Actions → Security Actions → Reset all user passwords) + 2FA ⑥ Activity Log에서 무단 변경 점검.
  - "Changing your site encryption key does not change user login passwords." / "Changing the encryption key protects credentials stored under the new key. It does not invalidate credentials that may have been copied before the change."

### ② Frappe Blog — "An update on the recent security incidents" (28 December 2026, Ankush)
- URL: https://frappe.io/blog/frappe-cloud/security-incident-23-12-2026
- 화면 캡처: 2026-12-30 10:12~10:13 KST (`sources_captures/raw/04_blog_top_20261230.png`, `05_blog_timeline_20261230.png`, `06_blog_after_20261230.png`)
- 크롭: `crops/cover_blog.png`(표지 카드 2), `crops/blog_after.png`(슬라이드 6), `crops/blog_timeline.png`(보관)
- 이 편이 쓴 내용:
  - "There were at least three parallel chains of attack." → 내부 시스템·Cloud 서버 접근 후 여러 리전 고객 DB를 스캔해 자격증명 수집.
  - "AI agents did most of the work. They used ARTEX, a publicly known AI attack framework, **or a modified version of it**." / 출발 IP `8.211.171.15`(일본, Alibaba 네트워크 AS45102), 24 Dec 내부 시스템 공격에 `8.211.134.28`도 사용.
  - 27 Dec 버지니아 서버 별도 침해 발견.
  - "Downloaded saved credentials or settings from **thousands of customer sites**" · "Downloaded the GitHub tokens of **thousands of Frappe Cloud teams**" · "Collected the encryption keys of **thousands of sites**" · "logged in to thousands of customer sites"(대부분 로그인 테스트, 일부는 API 키 생성·Server Scripts 추가).
  - "We believe the attacker wanted credentials, mainly API keys for AI providers like OpenAI and Anthropic. Their scripts searched for these keys and sorted them by provider."
  - "We have found no ransomware and no deleted databases. Nothing we have seen suggests that business data was the main target, **but we can't yet rule out that some of it was read.**"
  - 타임라인 표(IST): 23 Dec ~15:30 / 17:19 / 18:13 / 19:00~23:07 / 23:30 / 24 Dec 00:36~02:25 / 24 Dec 15:31~22:27 / 27 Dec 04:46 / 28 Dec 01:30.

### ③ 독립 보도 — iSec News (29 December 2026, Cristian Lutic)
- URL: https://www.isec.news/2026/12/29/frappe-cloud-attack-exposed-customer-credentials/
- 이 편이 쓴 내용(교차 확인): "at least three parallel attack chains" · "Downloaded material included API keys, email passwords, tokens, GitHub tokens and encryption keys from thousands of sites" · "encryption keys protected secrets saved for integrations but did not protect hashed user login passwords" · "attacker also logged in to thousands of customer sites … smaller number … new API keys or Server Scripts" · "ARTEX, or a modified version" · "No ransomware or deleted databases … cannot yet rule out that some data was read".

---

## 2. 타임라인 (원문 IST → KST = IST + 3시간 30분)

| 원문 (IST / UTC+05:30) | KST (Asia/Seoul) | 사건 |
| --- | --- | --- |
| 23 Dec ~15:30 | 23 Dec ~19:00 | 첫 의심 요청 |
| 23 Dec 17:19 | 23 Dec 20:49 | 내부 Frappe 사이트 무단 접근 |
| 23 Dec 18:13 | 23 Dec 21:43 | Frappe Cloud 서버 접근 |
| 23 Dec 19:00~23:07 | 23 Dec 22:30~24 Dec 02:37 | **여러 리전 자동 자격증명 수집 (약 4시간)** |
| 23 Dec 23:30 | 24 Dec 03:00 | 공격 주 계정 비활성 |
| 23 Dec ~23:50 | 24 Dec ~03:20 | Frappe Cloud 대시보드 읽기 전용 (24 Dec 06:25 IST까지 약 6시간 35분) |
| 24 Dec 00:36~02:25 | 24 Dec 04:06~05:55 | SSH 차단 · 세션 회수 · 악성 스크립트 중지 |
| 24 Dec 14:41~14:58경 | 24 Dec ~18:11~18:28 | 약 50개 사이트 비밀번호 추측, 1곳 성공 |
| 24 Dec 15:31~22:27 | 24 Dec ~19:01~24 Dec 01:57 | 내부 사이트 추가 시도 (성공 로그인 없음) |
| 27 Dec 04:46 | 27 Dec 08:16 | 버지니아 서버 `f4-virginia` 차단 |
| 28 Dec 01:30 | 28 Dec 05:00 | 해당 서버 활성 사이트 새 서버로 복구, DB 비밀번호 변경 |
| 29 Dec 21:00 | 30 Dec 00:30 | 노출 우려 사이트 **사용자 API 키 초기화** |

- 표기 차이 없음(문서·블로그 동일 시각). 비밀번호 추측 시각은 문서에 "predominantly 14:41–14:58"로만 적혀 있어 "경"으로 표기.

---

## 3. 미확인·주의 (슬라이드 6·README에 명시)

- **정확한 CVE·소프트웨어 결함 미공개** — Frappe는 "vulnerabilities in our software"라고만 했고, 상세 포렌식 보고서("A detailed incident report … is underway")는 아직 없음.
- **도구 표현 차이** — 사고 문서(12/25·12/30): "a tool similar to ARTEX" / 블로그(12/28): "ARTEX … or a modified version of it". 슬라이드·README는 "ARTEX 또는 변형(추정)"으로 병기. **공격자 신원 미확인**(문서·블로그 모두 명시).
- **피해 사이트 정확한 수 미공개** — "thousands of customer sites"만 공개.
- **고객 업무 데이터 열람 여부** — 랜섬웨어·삭제된 DB는 없음, "업무 데이터가 주 목표였다는 정황은 없지만 일부 열람 가능성을 아직 배제 못 함".
- **버지니아 서버(12/27) 사고와 본 침해의 연관성**은 문서에 별도 설명 없음(별도 발견으로 서술).
- **사용자 API 키 초기화(12/29 21:00 IST)** 는 "노출됐을 수 있는 사이트" 대상이며 대상 사이트 목록은 비공개.
- 12/24 비밀번호 추측은 소프트웨어 취약점과 별개 시도(약 50개 사이트, 1곳 성공)로 문서에 명시.
- IP `8.211.171.15`·`8.211.134.28`는 Frappe 블로그가 밝힌 공격 출발지(일본·Alibaba AS45102).

---

## 4. 슬라이드 ↔ 근거 매핑

| 슬라이드 | 형태 | 근거 |
|---|---|---|
| 1 표지 `Frappe Cloud,` / `고객 데이터는 두고` / `AI 키만 싹 긁어 갔어요` | MP4 | docs 12/30 갱신·blog 12/28 실캡처 3장(제목/상태/What we know) |
| 2 ROOT CAUSE — 사이트마다 남의 서비스 열쇠를 한 상자에 + 비유(금고 장부 vs 가게 안 AI 카드·GitHub 열쇠) + 3가지 | PNG | docs "What information may have been exposed?"(site_config.json·bench env·encryption_key), blog "sorted them by provider" |
| 3 4단계 흐름(취약점 침입 → 리전 DB 스캔 → AI 에이전트 키 분류·수집 → 수천 사이트 유출) + 22:30~02:37 KST · 4시간 · IP 2개 | MP4 | blog "three parallel chains"·"AI agents did most of the work"·IP, docs 타임라인 19:00~23:07 IST |
| 4 KST 타임라인 5행 + 비밀번호 추측 각주 | PNG | docs Incident timeline + Latest updates(27~29 Dec) |
| 5 지우기 ≠ 폐기 도식 + "Simply removing an API key…" 실캡처 | MP4 | docs What you need to do ① 원문 |
| 6 나간 것 4줄 + blog "What were they after?" 실캡처 + 아직 확인 안 된 것 3줄 | PNG | docs·blog·iSec |
| 7 오늘 바로 할 네 가지(공급자 폐기 / 12/23 이후 청구 / Change encryption key + db_password 금지 / 전체 비번·2FA·Activity Log) | PNG | docs What you need to do ①~⑥, 12/24 비번 추측 |
| 8 정리 3줄 + `FRAPPE` DM CTA + 체크리스트 `check_llm_api_key_hygiene.md` + 독자 질문 | PNG | — |

---

## 5. 캡처·자산 메모

- 모든 캡처는 이 브라우저 세션에서 2026-12-30 10:11~10:13 KST에 직접 촬영(1920×945).
- 표지·본문 캡처는 공개 문서·블로그의 제목과 문단 일부만 크롭(개인정보·인물 사진 없음; blog 캡처의 작성자 아바타는 크롭에서 제외).
- 배경·도식·모션은 자체 제작(이미지 생성 AI 0건). MP4 3개 무음 5.0초 H.264 High yuv420p 30fps 150프레임.
- 자체 검수: `qa/qa.md` (점수 참고), 시트 `qa/contact_sheet.png`·`qa/phone_all_390.png`·`qa/preview_all.png`, 수치 `qa/metrics_128.json`.
