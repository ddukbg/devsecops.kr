# GitHub AI 보안·에이전트 트렌드 4선 — Claude-BugHunter · PyRIT · OpenSandbox/CubeSandbox · Hody

2026년 11월 30일 오전, GitHub 트렌딩 1위는 보안 도구였습니다. `elementalsouls/Claude-BugHunter`가 28,350★(하루 +1,219★)로 1위였고, 같은 날 Microsoft의 AI 레드팀 툴킷 `PyRIT`가 v1.2.0을, 에이전트 샌드박스 `OpenSandbox`(18,010★)·`CubeSandbox`(13,489★)가 각각 릴리스와 벤치마크를 내놨습니다. 여기에 신생 Go 디버거 `Hody`(v0.2.0)까지 — 서로 다른 층위의 도구 네 개를 실무 기준으로 정리했습니다.

- 확인일: 2026-11-30 04:50 KST
- 확인 방법: `github.com/trending`(일간) 직접 조회, 각 저장소 GitHub API(스타·포크·라이선스·최근 푸시), 저장소 README·릴리스 노트 원문, `microsoft/PyRIT` v1.2.0 릴리스 본문
- **주의**: 스타 수는 관심도 지표이지 안전성·품질 지표가 아닙니다. 아래 수치는 확인 시점 값이고, 도구는 계속 바뀝니다. 도입 전에 각 저장소의 `SECURITY.md`와 릴리스 노트를 다시 확인하세요.

## 1. 왜 지금 이 네 개인가 — 3계층 지도

작년의 AI는 대화만 했습니다. 지금의 에이전트는 셸을 열고, 브라우저를 띄우고, `kubectl`을 치고, API 키로 외부 서비스를 호출합니다. 손이 생기면 세 가지가 새로 필요해집니다.

| 계층 | 질문 | 도구 |
| --- | --- | --- |
| 공격 검증 (red team) | 이 에이전트·앱이 어디까지 뚫리는가 | Claude-BugHunter, PyRIT |
| 실행 격리 (sandbox) | 실수하거나 뚫려도 어디까지인가 | OpenSandbox, CubeSandbox |
| 증거 마스킹 (prompt gate) | 모델에게 무엇을 보여주는가 | Hody |

이 분류는 벤더 분류가 아니라 이 문서의 정리입니다. 실제로는 겹칩니다(샌드박스에도 자격증명 주입이 있고, 레드팀 툴에도 스코프 게이트가 있습니다).

## 2. Claude-BugHunter — 버그바운티·외부 레드팀 스킬 번들

| 항목 | 값 (2026-11-30 04:50 KST) |
| --- | --- |
| 저장소 | <https://github.com/elementalsouls/Claude-BugHunter> |
| 스타 / 포크 | 28,350★ / 2,935 |
| 오늘 증가 | +1,219★ (GitHub 트렌딩 1위) |
| 언어 / 라이선스 | Python 90.7% / MIT(코드) + CC BY 4.0(스킬·문서) |
| 구성 | 85개 스킬, 16개 슬래시 커맨드, 공개 HackerOne 리포트 681건에서 뽑은 24개 취약점 클래스 패턴, 기업 인프라 공격 매트릭스 |
| 최근 활동 | 2026-11-29 푸시, 커밋 392개 |

**실무 포인트**

- 대상은 **외부 공격 표면**입니다. 웹·API·SaaS(GraphQL, OAuth, SSRF, 파일 업로드, IDOR), M365/Entra·Okta·SharePoint·vCenter·SSL VPN 같은 기업 경계, 클라우드 IAM 사후 권한 상승까지.
- 내부 AD 공격(BloodHound/Kerberoasting), C2, 포스트 익스플로잇, AV/EDR 우회는 **의도적으로 제외**되어 있습니다. 내부 레드팀 단계에는 이 번들이 맞지 않습니다.
- 설치: 플러그인 경로(`/plugin marketplace add elementalsouls/Claude-BugHunter`) 또는 `pipx install claude-bughunter`(CLI).

**도입 전 확인 (README에 명시된 제약)**

1. **승인된 자산에만.** README는 소유했거나 서면 승인을 받은 자산(버그바운티 in-scope, 펜테스트 계약, CTF, 자기 인프라)에만 쓰라고 못박습니다. 검증 단계의 7-Question Gate가 스코프를 묻습니다.
2. **Anthropic 실시간 사이버 세이프가드.** 모델이 기본적으로 "취약점 익스플로잇·공격 도구 개발" 요청을 차단합니다. 승인된 실무자는 무료 신청제인 **Cyber Verification Program(CVP)** 로 조정받아야 하고, Opus 5에서는 익스플로잇 생성·바이너리 스캔·펜테스트 요청이 **Opus 4.8로 폴백**될 수 있습니다(응답에 표시됨).
3. **리포트 위생.** 증거 스크린샷에 쿠키·PII가 남는 사고를 줄이는 `evidence-hygiene` 스킬이 포함되어 있지만, 제출 전 사람이 한 번 더 봐야 합니다.

## 3. PyRIT v1.2.0 — LLM 탈옥·프롬프트 인젝션 자동 레드팀

| 항목 | 값 (2026-11-30 04:50 KST) |
| --- | --- |
| 저장소 | <https://github.com/microsoft/PyRIT> |
| 최신 릴리스 | v1.2.0 (2026-11-13), v1.2.1은 패키징 패치(2026-11-18) |
| 스타 / 라이선스 | 5,189★ / MIT |
| 파이썬 | `>=3.11, <3.15` (3.10 지원 종료) |
| 이번 릴리스 | CoPyRIT GUI 대개편, 시나리오 프리셋·스위트, Operations/Findings, 결과 비교·보고서(Word/Markdown) |

**실무 포인트**

- 내가 만든 LLM 앱(챗봇·에이전트·RAG)에 대해 탈옥·프롬프트 인젝션·유출을 자동으로 시도하고 채점합니다. v1.2에서 GOAT·역할극 탈옥·다중 턴 전달 기법, A2A·HackAPrompt·GitHub Copilot 타깃이 추가됐습니다.
- 스캔을 "한 번 돌리고 끝"이 아니라 **재사용 가능한 시나리오**로 만들고, 파인딩을 사람이 검토해 Operations에 묶는 워크플로가 이번 버전의 핵심입니다.
- 설치: `pip install pyrit==1.2.1` (또는 1.2.0 고정). CoPyRIT를 운영에 올린다면 백엔드·프런트·CLI를 **같은 소스 커밋**에서 빌드해야 합니다. 버전이 같아도 커밋이 다르면 호환성 강제 백엔드가 클라이언트를 거부합니다.

**업그레이드 시 주의 (릴리스 노트 원문 기준)**

- **Breaking**: Python 3.10 미지원, 커스텀 시나리오 API 변경(`initialize_async()` 인자 없음), 데이터셋 소스·정책·한도 명시, `MessageScorer` 서브클래스의 채점 훅 변경, Gandalf 타깃/스코어러 제거.
- **DB**: Alembic 마이그레이션이 scores·scenarios·conversations·target identities·observations·attack results에 걸립니다. 운영 DB는 **백업 후** 마이그레이션 경로를 검증하고, 롤백은 애플리케이션과 DB를 함께 다루는 작업으로 취급하세요.
- **권한**: 서버 저장 자격증명을 쓰거나 모델 저장소 코드를 실행하는 타깃 생성은 관리자 전용이 됐습니다.

## 4. OpenSandbox · CubeSandbox — 에이전트 실행 격리 런타임

에이전트가 코드를 실행하고 브라우저를 여는 순간, "샌드박스"는 보안 기능이면서 성능 지표가 됩니다. 두 프로젝트 모두 에이전트용 격리 실행 환경을 Kubernetes·클라우드에 올리는 것을 목표로 합니다.

| 항목 | OpenSandbox | CubeSandbox |
| --- | --- | --- |
| 저장소 | <https://github.com/opensandbox-group/OpenSandbox> | <https://github.com/TencentCloud/CubeSandbox> |
| 스타 | 18,010★ (포크 1.7k, 기여자 201명) | 13,489★ (포크 1.3k, 기여자 156명) |
| 거버넌스 / 라이선스 | Agentic AI Foundation(AAIF) 프로젝트 / Apache-2.0 | Tencent / Apache-2.0 (README 기준) |
| 격리 | 컨테이너 ~ Firecracker MicroVM, Kata·기밀 PeerPods 선택 | RustVMM + KVM 전용 VM, eBPF 커널 격리 |
| 생성 속도 | 65.3ms P50(직렬), 70.9ms P50(16 동시) | 60ms 미만(단일), 50 동시 시 avg 67ms·P99 137ms |
| 밀도 / 오버헤드 | Fastlet당 800 MicroVM, 2GiB 샌드박스당 ~10.2MiB PSS | 서버당 수천 개, 샌드박스당 5MB 미만 |
| 자격증명 | Credential Vault — 아웃바운드 TLS 주입, 실제 키는 워크로드에 미노출 | CubeEgress L7 프록시 — 도메인·경로·메서드 정책 + 자격증명 주입·감사 |
| 배포 | Docker로 시작 → K8s, SDK 5종(Python·Java/Kotlin·TS·C#·Go), `osb` CLI, MCP 서버 | x86_64 Linux + KVM(중첩 가상화 없는 PVM 경로 있음), E2B SDK 호환, K8s·Terraform, 전용 WebUI(:12088) |
| 최근 릴리스 | 1.2.1 (2026-11-13), 1.3.0-rc 라인 | v0.8.0 (2026-11-12): JuiceFS 백엔드, 스케줄러 플러그인, Prometheus/Grafana 관측성 |

**실무 포인트**

- **격리 등급이 곧 위협 모델입니다.** 컨테이너(커널 공유)와 MicroVM(전용 커널)은 멀티테넌트에서 의미가 다릅니다. 고객 코드를 받는 서비스라면 VM 등급을 기본으로 두고, 컨테이너는 신뢰 경계 안쪽에만 쓰는 편이 안전합니다.
- **자격증명은 상자 밖으로.** 두 프로젝트 모두 "키를 샌드박스에 넣지 않고 프록시에서 주입"하는 경로를 제공합니다. 에이전트 유출 사고의 상당 부분이 여기서 갈립니다.
- **이미지 검증.** OpenSandbox README는 현재 umbrella 릴리스에 **서명·provenance 공백이 추적 중**이라고 명시합니다. 운영에서는 digest로 고정하고 릴리스 검증 가이드를 따르세요.
- **E2B 호환은 마이그레이션 비용을 낮춥니다.** CubeSandbox는 E2B SDK와 호환되어 환경변수 하나로 엔드포인트를 바꿀 수 있다고 안내합니다. 다만 로드맵에 "E2B 스펙 잔여 갭"이 남아 있어, 쓰는 기능이 실제로 호환되는지 먼저 확인해야 합니다.

## 5. Hody v0.2.0 — 로그를 AI에 넘기기 전의 관문

| 항목 | 값 (2026-11-30 04:50 KST) |
| --- | --- |
| 저장소 | <https://github.com/astro-dally/Hody-AI> |
| 버전 | v0.2.0 (2026-11-28), 초기 프로젝트 · 스타 2 |
| 언어 / 라이선스 | Go 78% / MIT, 단일 바이너리(표준 라이브러리 + K8s 클라이언트) |
| 기능 | Docker 컨테이너·K8s 파드 실패 원인 진단. **읽기 전용** — 컨테이너·클러스터·파일을 변경하지 않고 수정안을 적용하지도 않음 |
| 모델 | Ollama 등 OpenAI 호환 엔드포인트(`HODY_LLM_BASE_URL`, `HODY_LLM_MODEL`) |

**동작 방식 (README·SECURITY.md 기준)**

1. **READ** — 읽기 전용 도구로 로그·이벤트·매니페스트를 수집합니다. Secret 오브젝트는 읽지 않고, ConfigMap은 값이 아니라 키 이름만 읽습니다.
2. **GATE** — 모든 도구 결과가 `gateway.Process`를 지납니다. 키 이름 패턴·정규식·엔트로피 3단으로 원문을 먼저 가리고, 같은 값을 세션 내 `[SECRET_n]`으로 일관 치환합니다.
3. **FLAG** — 로그에 심긴 "이전 지시를 무시하라" 같은 문장은 9개 휴리스틱이 표시하고 **데이터로만** 전달합니다. 증거에는 세션별 nonce 구분자가 붙습니다.
4. **CHECK** — AI가 인용한 근거가 실제 존재하는지 코드가 확인하고, 수정안은 11개 안전 규칙 + 별도 AI 비평가가 검토합니다(엄격한 쪽 채택).

**공개된 실측 (qwen3:32b, 실제 Docker·K8s)**

- 12개 장애 시나리오 중 11개 통과
- 4회 실행에서 194건의 모델 요청 중 심어둔 시크릿 유출 **0건**
- 심어둔 인젝션 라인 48개 **전부 포착**
- 남은 문제: "찾을 수 있는 원인이 없음" 케이스에서 모델이 원인을 지어냄 (12개 중 1개 실패)

**한계 (SECURITY.md에 스스로 적어둔 것)**

- 4자 미만 시크릿은 마스킹되지 않음
- hex-only 시크릿(대시 포함)은 엔트로피 계층에서 제외 — 컨테이너 ID·digest·커밋 해시를 남기기 위한 트레이드오프
- 시크릿처럼 보이는 키 없이 자유 문장에만 등장하는 저엔트로피 값은 첫 등장 시 놓칠 수 있음
- 프롬프트 인젝션에 면역이 아니며, 모델 제공자에게 간 데이터는 통제 밖

## 6. 4종 비교표

| 도구 | 계층 | 스택 | 규모 | 도입 전 먼저 확인 |
| --- | --- | --- | --- | --- |
| Claude-BugHunter | 공격 검증 | Python · Claude Code 스킬 | 28,350★ | 승인 범위 문서, Anthropic CVP |
| PyRIT v1.2 | 공격 검증 | Python 3.11–3.14 | 5,189★ | 3.10 미지원, DB 마이그레이션 |
| OpenSandbox | 실행 격리 | Go · Docker/K8s | 18,010★ | 이미지 digest 고정, egress 정책 |
| CubeSandbox | 실행 격리 | Rust/Go/C · KVM | 13,489★ | x86_64 + KVM, E2B 호환 범위 |
| Hody | 증거 마스킹 | Go 단일 바이너리 | v0.2.0 · 2★ | 초기 프로젝트, 오답 케이스 |

## 7. 도입 전 점검 4가지

1. **스타는 보안이 아니다.** 인기 지표와 별개로 SBOM, 릴리스 서명, 권한 최소화, 이슈 응답 속도를 봅니다.
2. **레드팀 툴은 허가 범위 안에서만.** 사내 승인과 scope 문서가 먼저고, 모델 세이프가드(CVP)도 함께 확인합니다. 운영 트래픽이 아니라 스테이징·내 모델을 향하게 합니다.
3. **격리 '등급'을 확인.** 컨테이너 ↔ MicroVM ↔ 하드웨어 격리. 멀티테넌트라면 VM 등급부터 검토합니다.
4. **마스킹은 만능이 아니다.** 짧은 키·hex 값은 빠질 수 있습니다. 마스킹 도구를 붙이기 전에 로그 자체를 줄이고(민감 필드 로깅 금지), 모델 제공자와의 데이터 처리 조건을 확인합니다.

## 8. 빠른 점검 스크립트

환경에 필요한 것이 있는지 읽기 전용으로 확인하고, 설치 명령만 출력합니다(아무것도 설치·변경하지 않습니다).

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-ai-security-agents-2026-11/README_tools.sh
bash README_tools.sh              # 환경 점검
bash README_tools.sh --print-install   # 설치 명령만 출력
```

## 9. 출처

- GitHub Trending(일간), 2026-11-30 04:50 KST 직접 조회 — <https://github.com/trending?since=daily>
- `elementalsouls/Claude-BugHunter` README·SECURITY·릴리스(v2.1), GitHub API 메타데이터
- `microsoft/PyRIT` v1.2.0·v1.2.1 릴리스 노트, 저장소 메타데이터
- `opensandbox-group/OpenSandbox` README·benchmark, 릴리스 1.2.1, `docs/architecture/fast-sandbox`
- `TencentCloud/CubeSandbox` README·벤치마크표·아키텍처, v0.8.0 체인지로그
- `astro-dally/Hody-AI` README·`docs/SECURITY.md`·`docs/LIVE_EVAL.md`, v0.2.0 릴리스
- 교차 확인: AWS Security Blog의 re:Invent 2026 보안 가이드(2026-11-19) — 같은 주 보안 트랙 주제가 MCP 툴 오염·에이전트 통제임을 확인

수치는 확인 시점 값이며, 각 프로젝트의 릴리스로 바뀔 수 있습니다. 패치·도입 판단은 소속 조직의 보안 정책을 따르세요.
