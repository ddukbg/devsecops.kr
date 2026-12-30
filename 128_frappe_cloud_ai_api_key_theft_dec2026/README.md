# Frappe Cloud 보안 사고 — 고객 데이터는 두고, AI 에이전트가 API 키만 싹 긁어 갔다 (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> 2026-12-30 10:38 KST 발행 · 인스타그램 [@devsecops.kr](https://www.instagram.com/p/DhjfPu3o0EK/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/Dhjgd9Ek654) → [2/3](https://www.threads.com/@devsecops.kr/post/DhjguRok9kp) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhjg8CwExYb) · DM 키워드 `FRAPPE`

2026년 **12월 23일**, Frappe Cloud가 대규모 자동 공격을 받았습니다. 공격자는 Frappe 소프트웨어의 취약점으로 내부 시스템·Frappe Cloud 서버·고객 사이트에 접근한 뒤, 여러 리전의 고객 사이트 데이터베이스를 훑어 저장된 자격증명을 모았습니다. 노린 것은 **OpenAI·Anthropic 같은 LLM 공급자의 API 키**였습니다. Frappe는 공격이 "크게 자동화됐고 대부분 AI 에이전트가 처리했다"고 밝혔습니다. 사고 문서는 **2026-12-30**에 갱신됐습니다.

> 한 줄 요약: **금고 안의 회계장부는 놔두고, 가게 안에 넣어 둔 AI 카드(OpenAI·Anthropic API 키)와 GitHub 열쇠만 골라 털어 간 자동화 도둑입니다. 사이트에서 키를 지워도 키는 죽지 않습니다. 공급자 대시보드에서 직접 폐기해야 합니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 대상 | Frappe Cloud (ERP·SaaS 호스팅) — 여러 리전의 고객 사이트 **수천 곳** |
| 사고 시각 | **2026-12-23 19:00~23:07 IST = 22:30~24일 02:37 KST (약 4시간)** 자동 자격증명 수집 |
| 침입 경로 | Frappe 소프트웨어 취약점 → 내부 Frappe 사이트(17:19 IST) → Frappe Cloud 서버(18:13 IST) → 리전별 고객 사이트 DB 스캔. 블로그: "최소 세 갈래 병렬 공격 경로" |
| 공격 주체 | **미확인**. AI 에이전트가 대부분 처리, "ARTEX 또는 변형"(블로그) / "ARTEX 유사 도구"(문서). 출발 IP `8.211.171.15`(일본·Alibaba AS45102), 24일 `8.211.134.28` |
| 노출 가능 항목 | `site_config.json`·bench 환경변수 자격증명, 사이트 내 비밀번호·API 키·시크릿·토큰, 사이트 `encryption_key`, Frappe Cloud 연동 GitHub 토큰, AI·결제·메일·클라우드 스토리지 연동 키 |
| 추가 침해 | 일부 사이트에서 무단 로그인·새 API 키 생성·Server Scripts 추가(Frappe가 해당 소유자에게 직접 연락). 12/24 약 50개 사이트 비밀번호 추측(1곳 성공) |
| 별도 사고 | 12/27 04:46 IST 버지니아 서버 `f4-virginia` 무단 접근 확인 → 12/28 01:30 IST 새 서버로 복구(DB 비밀번호 변경) |
| Frappe 조치 | 12/24 00:36~02:25 IST SSH 차단·세션 회수·악성 스크립트 중지, Administrator 자격증명 초기화 / 12/27 전체 사용자 비밀번호 일괄 초기화 기능 / **12/29 21:00 IST 노출 우려 사이트 사용자 API 키 초기화** |
| 지금 할 일 | ① 공급자에서 키 폐기·재발급(AI 먼저) ② 12/23 이후 사용량·청구 확인 ③ 대시보드 **Change encryption key** ④ 전체 비밀번호 변경 + 2FA ⑤ Activity Log 점검. **`db_password`는 바꾸면 사이트가 깨지니 건드리지 말 것** |
| DM 키워드 | `FRAPPE` |

## 무슨 일이 있었나

### 1) 12월 23일 저녁, 4시간 자동 수집

| 시각 (IST) | 시각 (KST) | 사건 |
| --- | --- | --- |
| 23 Dec ~15:30 | 23 Dec ~19:00 | 첫 의심 요청 |
| 23 Dec 17:19 | 23 Dec 20:49 | 공격자가 내부 Frappe 사이트에 무단 접근 |
| 23 Dec 18:13 | 23 Dec 21:43 | Frappe Cloud 서버 접근 |
| 23 Dec 19:00~23:07 | 23 Dec 22:30~24 Dec 02:37 | **여러 리전 서버에서 자동 자격증명 수집 (약 4시간)** |
| 23 Dec 23:30 | 24 Dec 03:00 | 공격 주 계정 비활성 (~23:50 IST 대시보드 읽기 전용) |
| 24 Dec 00:36~02:25 | 24 Dec 04:06~05:55 | SSH 차단 · 세션 회수 · 악성 스크립트 중지 |
| 24 Dec 14:41~14:58경 | 24 Dec ~18:11~18:28 | 약 50개 사이트 비밀번호 추측, 1곳 성공 |
| 24 Dec 15:31~22:27 | 24 Dec ~19:01~25 Dec 01:57 | 내부 사이트 추가 시도 (성공 로그인 없음) |
| 27 Dec 04:46 | 27 Dec 08:16 | 버지니아 서버 `f4-virginia` 차단 |
| 28 Dec 01:30 | 28 Dec 05:00 | 해당 서버 활성 사이트 새 서버로 복구, DB 비밀번호 변경 |
| 29 Dec 21:00 | 30 Dec 00:30 | 노출 우려 사이트 **사용자 API 키 초기화** |

- 원문 타임라인은 IST(UTC+05:30) 기준. 위 표의 KST는 +3시간 30분 환산입니다.

### 2) 무엇이 새었나

Frappe 공식 사고 문서("What information may have been exposed?")와 블로그 기준:

- `site_config.json`과 bench 환경변수에 저장된 자격증명
- 고객 사이트 안에 저장된 비밀번호·API 키·API 시크릿·토큰
- 사이트 `encryption_key` (연동 비밀을 암호화하는 키. **로그인 비밀번호는 해시돼 있어 이 키로 풀리지 않음**)
- Frappe Cloud와 연결된 GitHub 토큰 (수천 팀 규모)
- 제3자 연동 자격증명 — AI 공급자(OpenAI, Anthropic, Google Gemini 등), 결제(Stripe, PayPal, Razorpay 등), 메일, 클라우드 스토리지
- 블로그는 "**수천 개 고객 사이트**에서 저장된 자격증명·설정", "**수천 개 팀**의 GitHub 토큰", "**수천 개 사이트**의 encryption key"를 내려받았다고 했습니다. "수천 개 고객 사이트에 로그인"도 있었고, 대부분은 로그인 테스트였으며 일부 소수에서만 API 키 생성·Server Scripts 추가가 확인됐습니다.

### 3) 왜 AI API 키였나

- 블로그: "공격자는 자격증명, 그중에서도 OpenAI·Anthropic 같은 AI 공급자의 API 키를 원했다. 스크립트가 이 키를 찾아 **공급자별로 정렬**했다."
- 사고 문서: "1차 목표는 API 키, 특히 LLM 공급자(OpenAI, Anthropic)의 키를 발견·추출·악용하는 것으로 보인다."
- 랜섬웨어나 삭제된 DB는 발견되지 않았고 "업무 데이터가 주 목표였다는 정황은 없지만 일부가 읽혔을 가능성은 아직 배제하지 못한다"고 밝혔습니다.

### 4) 왜 "사이트에서 삭제"로는 안 되나

Frappe 문서 원문: **"Simply removing an API key from your Frappe site does not invalidate it. You must revoke it directly with the service provider."**
사이트에서 지우는 것은 내 화면의 사본을 지우는 것입니다. 공격자가 이미 복사한 키와 공급자 서버에 등록된 키는 **공급자 대시보드에서 폐기(revoke)해야** 비로소 무효가 됩니다.
또한 encryption key를 바꿔도 **이미 복사된 자격증명은 무효화되지 않습니다**("It does not invalidate credentials that may have been copied before the change").

## Frappe Cloud 고객 체크리스트 (문서 "What you need to do" 순서)

1. **제3자 자격증명 폐기·재발급** — AI 공급자(OpenAI, Anthropic, Google Gemini) → 결제(Stripe, PayPal, Razorpay) → 메일 → 클라우드 스토리지 → GitHub → 기타 연동 순서. 암호화 필드·Flow Providers에 저장된 키도 포함. **공급자 계정에서 직접 폐기**하고 새로 발급하세요.
   - ⚠️ **`db_password`는 바꾸지 마세요. 사이트가 깨질 수 있습니다.** (Frappe 문서 Important)
2. **12월 23일 이후 사용량·청구 확인** — 연결된 모든 서비스의 활동, 특히 AI 공급자 계정의 토큰 사용량·과금·미인식 거래를 확인. 수상하면 공급자와 Frappe support에 즉시 알리기.
3. **사이트 encryption key 교체** — 대시보드의 **Change encryption key** 액션 사용(기존 저장 자격증명을 안전하게 재암호화).
4. **사이트에 저장된 자격증명 교체** — encryption key 교체 후 Site Config, bench 환경변수, Email Accounts, 결제·연동 설정, Flow Providers, 표준·커스텀 앱의 Password 필드에 새로 발급한 값 넣기.
5. **전체 사용자 비밀번호 변경** — Administrator → System Manager → 고권한 사용자 → 민감 정보 접근 사용자 우선. 대시보드 **Actions → Security Actions → Reset all user passwords**로 일괄 가능(사용자에게 미리 안내). **encryption key 교체로는 비밀번호가 바뀌지 않음.** 2FA 켜기.
6. **무단 변경 점검** — Activity Log에서 12/23 이후 모르는 계정·권한 변경·새 API 키·모르는 Server Scripts 확인. 12/24 비밀번호 추측(약 50개 사이트, 1곳 성공)은 취약점과 별개 시도이니 전체 비밀번호 변경은 따로 해야 합니다.

### 추가 확인

- **12/29 21:00 IST 사용자 API 키 초기화**: 노출 우려 사이트의 사용자 API 키가 Frappe에 의해 재설정됐습니다. 연동이 끊겼다면 Administrator로 로그인 → 해당 사용자 → API Access → Generate Keys 후 새 키·시크릿을 연동에 다시 넣으세요. "12/29 이전에 이미 교체했더라도 다시 동작하는지 확인"하라고 안내합니다.
- **버지니아 `f4-virginia` 사이트**라면 12/26 이후 변경분을 확인하고, **12/27 04:46 IST 이전에 조치했더라도** 비밀번호·encryption key·연결 서비스 API 키를 다시 교체하세요.
- 접근 로그가 필요하면 support.frappe.io 티켓(사이트 이름·bench ID·기간·시간대). 답변에 몇 일 걸릴 수 있습니다.
- GDPR 등 규제 통지 의무가 있으면 Frappe의 최종 보고서·로그를 기다리지 말고 법무·DPO와 먼저 상의하라고 문서에 적혀 있습니다.

## 일반 DevSecOps 교훈 — LLM API 키는 '비용 카드'처럼 다루기

이번 사고는 특정 벤더만의 문제가 아닙니다. 관리형 SaaS·ERP·호스팅이 LLM API 키를 저장하는 순간, 그 플랫폼을 뚫은 공격자는 **과금이 가능한 열쇠**를 손에 넣습니다.

- **키를 앱별로 분리** — 한 키를 여러 앱·환경이 같이 쓰지 말고, 앱·환경마다 키를 따로 발급해 유출 시 하나만 폐기하면 되게.
- **하드 월 한도(spend limit) 설정** — 공급자 콘솔의 프로젝트·워크스페이스 단위 사용 한도를 낮게 잡고 알림을 걸기. 키가 유출돼도 피해 상한을 정해 두기.
- **IP·네트워크 제한** — 가능한 공급자는 API 키에 허용 IP·리퍼러 제한을 걸고, 서버는 고정 이그레스 IP로 나가게.
- **짧은 수명 + 정기 회전** — 장기 키 대신 단기 토큰, 90일 이하 회전, 퇴사·이전 담당자 키 즉시 폐기.
- **사용량 모니터링** — 주간이 아니라 일 단위로 토큰 사용량·과금 급증 알림. 사고 후에는 12/23 이후 청구 내역을 먼저 봅니다.
- **키를 설정 파일·환경변수에 평문 저장하지 않기** — 가능하면 시크릿 매니저·볼트에서 주입하고, 저장 시 최소 권한·감사 로그를 남기기.
- **남의 플랫폼에 둔 키는 재고로 관리** — "어느 SaaS에 어떤 키가 저장돼 있는지" 목록을 두고, 그 플랫폼이 사고 나면 **공급자에서 직접 폐기**하는 절차를 미리 정해 두기.

자세한 단계별 체크리스트는 [`check_llm_api_key_hygiene.md`](check_llm_api_key_hygiene.md)에 정리했습니다.

## 미확인·주의 (사실과 추정 구분)

- **정확한 CVE·소프트웨어 결함은 아직 미공개.** Frappe는 "소프트웨어 취약점"이라고만 했고, 상세 포렌식 보고서는 "진행 중"이라고 밝혔습니다.
- **공격 도구 표현 차이**: 사고 문서는 "ARTEX 유사 도구(a tool similar to ARTEX)", 블로그는 "ARTEX 또는 그 변형(or a modified version of it)"이라고 씁니다. 공격자 신원은 문서·블로그 모두 "미확인"입니다.
- **정확한 피해 사이트 수 미공개** — "수천 곳(thousands)"만 공개됐습니다.
- **고객 업무 데이터 열람 여부** — 랜섬웨어·삭제된 DB는 없지만 "일부가 읽혔을 가능성"은 배제하지 못했습니다.
- 12/27 버지니아 서버 사고가 본 침해와 같은 공격자인지는 문서에 명시되지 않았습니다.
- 12/29 사용자 API 키 초기화 대상 사이트 목록은 공개되지 않았습니다.

## 출처

- Frappe 공식 사고 문서 (2026-12-30 갱신): https://docs.frappe.io/cloud/security-incident-2026-12-23
- Frappe Blog, "An update on the recent security incidents" (2026-12-28, Ankush): https://frappe.io/blog/frappe-cloud/security-incident-23-12-2026
- iSec News (2026-12-29): https://www.isec.news/2026/12/29/frappe-cloud-attack-exposed-customer-credentials/
- HOL Blog (2026-12-28): https://hol.org/blog/frappe-cloud-security-incident-2026-12-23
- ARTEX.sh (2026-12-29): https://www.artex.sh/incidents/frappe-cloud-attack
- Frappe 안내 가이드: https://docs.frappe.io/cloud/how-to-rotate-your-site-encryption-key · https://docs.frappe.io/cloud/how-to-reset-all-user-passwords

## 파일

- `slides/` — 카드뉴스 8장(1080×1350). 1·3·5번은 5.0초 무음 MP4, 2·4·6·7·8번은 PNG
- `caption.txt` / `threads.txt` — 인스타그램 캡션, Threads 3타래
- `sources.md` — 원문·캡처·타임라인·미확인 정리
- `check_llm_api_key_hygiene.md` — LLM API 키 위생 체크리스트
