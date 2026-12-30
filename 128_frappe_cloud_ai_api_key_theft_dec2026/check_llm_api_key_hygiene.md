# LLM API 키 위생 체크리스트 — 키 회전 · 월 한도 · IP 제한

128편(Frappe Cloud 사고, 2026-12-23) 기준으로 정리한 실무 체크리스트입니다. Frappe Cloud 고객이 아니어도, **관리형 SaaS·ERP·호스팅에 LLM API 키를 저장해 둔 팀**이라면 그대로 점검할 수 있습니다.
공급자 콘솔의 메뉴 이름은 시점에 따라 바뀔 수 있으니, 아래 경로는 "찾는 위치"로만 쓰세요.

## 1. 지금 당장 (사고·유출 의심 시, 순서대로)

- [ ] **노출된 키 목록을 만든다** — 사이트 설정 파일(`site_config.json`), 환경변수, CI 시크릿, 연동 설정, 노트북·스프레드시트에 적어 둔 키까지.
- [ ] **공급자 콘솔에서 직접 폐기(revoke)하고 새로 발급한다.** 내 SaaS/사이트에서 지우는 것만으로는 키가 죽지 않는다.
      1) OpenAI → 2) Anthropic → 3) Google Gemini → 4) 결제(Stripe·PayPal·Razorpay) → 5) 메일 → 6) 클라우드 스토리지 → 7) GitHub
- [ ] **사고 시점 이후 사용량·청구를 확인한다** — 토큰 사용량 급증, 모르는 프로젝트·조직 호출, 미인식 결제.
- [ ] **새 키를 넣는다** — 새 키는 앱별로 따로 발급하고, 이번에는 한도·제한부터 걸고 넣는다(아래 2번).
- [ ] **GitHub 연동 토큰** — Settings → Applications → Authorized OAuth Apps에서 쓰지 않는 앱 연결 해지, Personal access tokens는 폐기 후 재발급.
- [ ] **기록** — 언제 무엇을 폐기·재발급했는지, 누가 승인했는지 티켓·문서에 남긴다.

## 2. 발급할 때 항상 (예방)

### 공통 원칙

- [ ] **앱·환경별로 키 분리** — 프로덕션/스테이징/개발, 서비스별로 따로. 하나가 새면 그 키만 폐기.
- [ ] **하드 월 한도(spend limit)** — 프로젝트·워크스페이스 단위로 월 상한을 낮게 잡는다. 상한이 없으면 키 유출 = 무제한 과금.
- [ ] **알림 임계값** — 월 한도의 50%·80%·100%에서 이메일·슬랙 알림.
- [ ] **IP·네트워크 제한** — 공급자가 지원하면 키에 허용 IP·리퍼러를 건다. 서버는 고정 이그레스 IP로 나가게.
- [ ] **수명 제한·회전** — 가능하면 단기 토큰/워크로드 아이덴티티. 장기 키는 90일 이하로 돌리고 캘린더에 등록.
- [ ] **평문 저장 금지** — 설정 파일·환경변수·공유 문서 대신 시크릿 매니저·볼트. 불가피하면 암호화 저장 + 최소 권한.
- [ ] **키 인벤토리** — "어느 SaaS·사이트에 무슨 키가 들어 있는지" 표를 유지. 그 서비스가 사고 나면 공급자에서 먼저 폐기하는 절차를 정해 둔다.

### 공급자별로 확인할 것 (콘솔 UI 이름은 바뀔 수 있음)

| 공급자 | 키 관리 | 한도·제한 |
| --- | --- | --- |
| **OpenAI** | Project API keys(프로젝트별) · 조직/프로젝트 분리 발급 | 프로젝트·조직 단위 월 사용 한도(spend limit)와 알림, 프로젝트 멤버 최소화 |
| **Anthropic** | Workspace API keys(워크스페이스별 발급·폐기) | 워크스페이스별 spend limit, 조직 멤버 최소화 |
| **Google Gemini (AI Studio / Vertex AI)** | AI Studio API keys는 프로젝트별 발급, Vertex는 서비스 계정 | API 키에 API 제한·IP/리퍼러 제한, 프로젝트 할당량·예산 알림 |
| **GitHub** | Fine-grained PAT(저장소·권한 최소, 만료일 필수), OAuth App 연결 | 만료일·조직 정책, 쓰지 않는 앱 연결 해지(Authorized OAuth Apps) |
| **결제(Stripe 등)** | Restricted API key(필요한 권한만), 웹훅 시크릿 분리 | IP 제한, 이상 결제 알림 |

## 3. 사고가 안 났을 때도 분기마다

- [ ] 위 `키 인벤토리` 갱신 — 어느 SaaS·사이트에 어떤 키가 남아 있는지
- [ ] 90일 넘은 키 회전, 퇴사·이동 담당자 키 폐기
- [ ] 월 한도·알림이 실제로 걸려 있는지 콘솔에서 확인(한도 없이 만든 키 0개)
- [ ] SaaS·플랫폼의 보안 공지(사고 문서·블로그)를 구독하고, 공지가 오면 이 체크리스트 1번을 실행

## 4. Frappe Cloud라면 따로

- [ ] [Frappe 사고 문서](https://docs.frappe.io/cloud/security-incident-2026-12-23) "What you need to do" 6단계 완료
- [ ] 대시보드 **Change encryption key** — 저장된 연동 비밀 재암호화(로그인 비밀번호는 별개로 전체 변경)
- [ ] **`db_password`는 변경 금지** (사이트가 깨짐)
- [ ] **Actions → Security Actions → Reset all user passwords** + 2FA
- [ ] Activity Log에서 모르는 계정·API 키·Server Scripts 확인
- [ ] 12/29 사용자 API 키 초기화 이후 연동 동작 확인

---
참고: Frappe 공식 사고 문서 https://docs.frappe.io/cloud/security-incident-2026-12-23 · Frappe Blog https://frappe.io/blog/frappe-cloud/security-incident-23-12-2026
