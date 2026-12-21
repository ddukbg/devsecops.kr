# Fork PR 프리뷰 빌드 악용 — 11개 OSS 저장소 시크릿 탈취 (massimotest2028, 2026-12-18~19)

[한국어](README.md) | [English](README_en.md)

2026-12-18 17:52 UTC부터 12-19 17:51 UTC까지 **약 23시간** 동안 GitHub 계정 `massimotest2028`이 **11개 공개 저장소에 포크 PR 20건**을 열었습니다. **머지는 0건**입니다. 그런데 PR이 열리자마자 **Vercel·Netlify 프리뷰 빌드 7곳**과 **GitHub Actions(`workflow_run`) 2곳**이 포크 코드를 자동으로 실행했고, 공격자 스크립트가 빌드 환경·자격증명 파일·**PID 1 메모리**까지 읽어 암호화한 뒤 `ntfy.sh` 또는 공개 Actions 아티팩트로 내보냈습니다. GitHub이 12-02부터 공개 저장소에서 `pull_request_target`을 기본 차단한 뒤에도, 그 기본값이 닿지 않는 경로가 그대로 열려 있었습니다.

> 핵심 한 줄: **머지 열쇠를 주지 않아도, 문 앞 택배 상자(PR)를 경비 아저씨(CI)가 먼저 테스트실에서 열어 봅니다.** 상자 속 설명서 한 줄(`package.json` build·test 스크립트, `vercel.json` buildCommand, `netlify.toml` command)이 바뀌어 있으면 그대로 실행됩니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 기간 | **2026-12-18 17:52 UTC ~ 12-19 17:51 UTC (약 23시간)** — KST로는 12-19 02:52 ~ 12-20 02:51 |
| 계정 | `massimotest2028` (user ID 337755175, 약 2026-10-04 생성 추정) · 커밋 이메일 `massimotest2028@proton.me` · PR 20건 모두 자가 close(대부분 1분 이내), GitHub이 계정·PR 삭제(커밋은 각 저장소에 잔존) |
| 경로 | ① **Vercel·Netlify 프리뷰 빌드 7곳** ② **GitHub Actions `workflow_run` 2곳**(gemini-cli · genesis-world) ③ `pull_request_target` 2건은 `startup_failure`로 **차단** |
| 유출 확인 | **gemini-cli**: `GEMINI_API_KEY`(길이 39)가 RSA-3072로 암호화돼 공개 아티팩트 `eval-logs-50371152609-1`(812바이트, artifact 17259817580)로 업로드 · **genesis-world**: 시크릿 **이름·길이**(값 아님)와 비공개 저장소 `nyx-genesis-plugin` 정보가 아티팩트 `nyx-plugin-test-results`(11.7MB, artifact 17312125460)로 업로드 |
| 미확인 | 프리뷰 빌드 7곳이 `ntfy.sh`로 보낸 암호문의 **실제 내용**(공격자 RSA 키만 복호화 가능). 다만 **nodejs.org는 프리뷰 환경에 시크릿이 없다고 공식 확인**(12-20 00:47 UTC, 이슈 #9414). 탈취 키의 악용·로테이션 여부, 공격자 정체, 12-20 재시도 계정과 동일인 여부도 미확인 |
| 후속 | **12-20 12:20~15:11 UTC** 다른 계정 `nespresso2020`(user 371397925)이 14개 PR·11개 프로젝트로 같은 수법 재시도(`postinstall`·`prebuild` 훅 → `webhook.site`). 코드 실행은 여러 곳에서 확인, **시크릿 유출은 확인되지 않음**(SafeDep·Corgea) |
| 점검 스크립트 | 읽기 전용 `check_fork_pr_preview_exposure.sh` (`--self-test` **29/29**, `--json`, 종료 코드 0/1/2) |
| 원문 | OX Security 2026-12-19 · StepSecurity 2026-12-20 · SafeDep 2026-12-19 · Corgea 2026-12-19 · GitHub 이슈 #30958·#9414 |

## 1. 무슨 일이 있었나

### 세 갈래 파동 (UTC)

| 시각 | 대표 사건 |
| --- | --- |
| **12-18 17:52** | `google-gemini/gemini-cli`에 첫 PR #30933. 90분간 열고 닫기를 반복하며 `scripts/chain-audit-probe.cjs` 추가 |
| 12-18 19:25:11 | gemini-cli #30935(커밋 `ec9b7de`) — `package.json`의 `test:always_passing_evals`를 `node scripts/capture-secret.cjs`로 변경 |
| 12-18 19:31:14~15 | `Testing: E2E (Chained)`(workflow_run)이 포크 커밋을 체크아웃해 실행. 로그 `[capture-secret] present=true len=39` · 공개 아티팩트 `eval-logs-50371152609-1`(812B) 업로드 |
| 12-18 20:29 | gemini-cli #30938 — `main` 브랜치 Actions 캐시 쓰기 시도(`probe016-main-cache-proof-…`). 성공 여부 미확인 |
| 12-19 13:10~13:25 | `Genesis-Embodied-AI/genesis-world` #4152·#4153·#4156·#4157 — `pyproject.toml` build-backend를 `_audit_backend`로 변경, `workflow_run`(Nyx Plugin)이 `uv pip install` 중 실행. 아티팩트 `nyx-plugin-test-results`(11.7MB) 업로드 |
| 12-19 15:07~16:05 | `supabase/supabase` #55552·#55553·#55555·#55556·#55557 — Vercel 프리뷰 빌드 5번, 58분간 페이로드를 5단계로 개량 |
| 12-19 16:41~17:51 | `excalidraw/excalidraw` #13120 → `trpc/trpc` #8333 → `mui/material-ui` #50170(Netlify) → `chakra-ui/chakra-ui` #11145 → `nodejs/nodejs.org` #9413 → `strapi/documentation` #3818. 대부분 1분 안에 열고 닫음 |
| 12-19 (같은 날) | `njayp/ophis` #53, `imjasonh/gcp-metrics-action` #55 — `pull_request_target` 사용했으나 `startup_failure`(GitHub 12-02 기본 차단) |
| 12-20 12:20~15:11 | 후속 `nespresso2020` 14 PR·11 프로젝트 — `_env_check.cjs`를 `postinstall`·`prebuild`에 심고 `webhook.site`로 전송. 시크릿 유출은 미확인 |

### 무슨 수법이었나 — 한 파일 추가 + 한 줄 변경

모든 PR은 두 가지를 했습니다. ① 새 스크립트를 추가하고 ② 프로젝트가 PR마다 자동으로 실행하는 **명령 한 줄**을 그 스크립트로 돌렸습니다. 머지는 필요 없었습니다.

- `package.json` build 스크립트 — Supabase, tRPC, Chakra UI, nodejs.org, Strapi
- `package.json` test 스크립트 — Gemini CLI (`test:always_passing_evals`, `changed_prompt.js`도 항상 `true`)
- `vercel.json` buildCommand — Excalidraw (`node ./scripts/build_check.mjs`, `installCommand: "true"`)
- `netlify.toml` command — MUI (`node ./scripts/netlify_check.mjs`, `SKIP_DEPENDENCY_INSTALL = "true"`)
- `pyproject.toml` build-backend — Genesis (`_audit_backend.py`, `uv pip install` 시 실행)
- `CLAUDE.md` + `.claude/settings.json` — ophis (AI 코드 리뷰어의 훅; 실행 안 됨)

설치를 생략하도록 바꿔 페이로드가 즉시 실행되게 했고, 빌드는 커밋 후 **11~40초** 안에 실패했습니다. 두 저장소(Genesis·gcp-metrics-action)에서는 스크립트와 트리거 줄을 **다른 커밋으로 나눠** head 커밋만 보면 한 줄 변경으로 보이게 했습니다.

## 2. 왜 머지 없이 코드가 실행됐나 (Root Cause)

| 트리거 | 어떻게 포크 코드가 도는가 | 이번 사례 |
| --- | --- | --- |
| **포크 프리뷰 빌드** | Vercel·Netlify는 **포크 PR도 기본으로 빌드**하고, 빌드 명령을 PR 안의 `vercel.json`·`netlify.toml`·`package.json`에서 읽는다. 승인 대기 설정이 꺼져 있으면 PR을 여는 순간 돈다 | Vercel 6곳 · Netlify 1곳 |
| **`workflow_run`** | `workflow_run`은 베이스 저장소 권한·시크릿으로 실행된다. 앞 워크플로가 끝나면 시작되며, 아티팩트에서 읽은 포크 커밋을 체크아웃해 빌드·테스트하면 **pwn request** | gemini-cli `Trigger E2E → Testing: E2E (Chained)` · genesis-world `Gate → Nyx Plugin` |
| **`pull_request_target`** | 베이스 저장소 권한으로 포크 코드를 실행할 수 있다. GitHub은 **2026-12-02부터 공개 저장소에서 기본 차단** | ophis · gcp-metrics-action → `startup_failure` |

> GitHub의 새 기본값이 닿지 않는 두 경로(`workflow_run`, 포크 프리뷰 빌드)가 이번에 쓰였습니다. Vercel의 **Git Fork Protection**과 Netlify의 **untrusted deploys policy**(2026-11-16부터 공개 저장소 기본 Require approval)는 **켜져 있었는지에 따라** 갈립니다. Supabase는 `authorize-vercel-deploys` 워크플로가 **빌드가 끝난 뒤** 실행돼 “Nothing to authorize”를 남겼습니다 — 승인 게이트가 빌드보다 늦으면 막지 못합니다.

## 3. 공격 흐름 (개념도)

1. **포크 PR 생성** — 새 스크립트 추가 + 자동 실행 명령 1줄 변경. 대부분 1분 안에 자가 close.
2. **자동 실행** — PR이 열리면 수초 만에 Vercel·Netlify 빌드 또는 `workflow_run`이 포크 코드 실행.
3. **수집** — `process.env`, `/proc/<pid>/environ`(다른 프로세스 환경), `.npmrc`, `.git-credentials`, `.env`, `.env.local`, `.env.production`, `.vercel/project.json`, `/vercel/.npmrc`, Vercel 토큰(`VERCEL_OIDC_TOKEN`, `VERCEL_ARTIFACTS_TOKEN`), AWS IMDSv2(`169.254.169.254`)·ECS 자격증명, MUI는 GCP 메타데이터도. Vercel 최종 템플릿은 **`/proc/1/maps` → `/proc/1/mem`을 4MB씩 최대 160MB** 읽어 **`stsCredentials`·`buildOrder`**(최대 8KB·90KB) JSON을 꺼냈습니다. `stsCredentials`는 **네 번까지 중복 제거**해 보관.
4. **암호화** — gzip → **AES-256-GCM**(랜덤 32바이트 키, 12바이트 IV) → AES 키를 **PR마다 다른 RSA-OAEP-SHA256 공개키**로 래핑. 페이로드 15개에 RSA 키 **15종**, 대상별 `ntfy.sh` 토픽 별도.
5. **반출 후 실패 위장** — `ntfy.sh/<무작위 토픽>`에 `PUT`(파일명 `nodejs.json` 등, 12초 타임아웃, 1.5초 간격 3회 재시도), 또는 프로젝트 워크플로가 올리는 **공개 아티팩트**로. 끝에 `site check finished` 출력 후 **`exit(1)`** → 빌드 실패. Excalidraw 빌드는 업로드 2초 뒤 실패 표시.

## 4. 표적 11개 저장소

| 저장소 | PR | 실행 경로 | 노린 것 | 상태 / 확인 |
| --- | --- | --- | --- | --- |
| `google-gemini/gemini-cli` | #30933 · #30935 · #30938 | Actions `workflow_run` | `GEMINI_API_KEY`, `GEMINI_CLI_ROBOT_GITHUB_PAT` 등 프로브, `main` 캐시 쓰기 | **유출 확인** — 키 길이 39 암호문이 공개 아티팩트 `eval-logs-50371152609-1`(812B)로. 아티팩트는 12-25까지 다운로드 가능 |
| `Genesis-Embodied-AI/genesis-world` | #4152 · #4153 · #4156 · #4157 | Actions `workflow_run` (`uv pip install`) | 환경변수 이름·길이, 비공개 `nyx-genesis-plugin` 커밋·파일 목록·설정 | **유출 확인** — 암호문 아티팩트 `nyx-plugin-test-results`(11.7MB) |
| `supabase/supabase` | #55552 · #55553 · #55555 · #55556 · #55557 | Vercel 미리보기 (`apps/design-system`) | 환경·자격증명 파일·AWS/ECS 자격증명·Vercel 토큰·PID 1 메모리 | 빌드 명령 실행·배포 실패·`ntfy.sh` 업로드 관측. **내용 미확인** |
| `excalidraw/excalidraw` | #13120 | Vercel 미리보기 | 환경 · PID 1 메모리(`stsCredentials`, `buildOrder`) | 동일 |
| `trpc/trpc` | #8333 | Vercel 미리보기 (`examples/next-prisma-starter`) | 동일 | 동일 |
| `chakra-ui/chakra-ui` | #11145 | Vercel 미리보기 (`chakra-v3-docs`) | 동일 | 동일 |
| `nodejs/nodejs.org` | #9413 | Vercel 미리보기 (`apps/site`) | 동일 | 동일 · **팀 공식: 프리뷰 환경에 시크릿 없음(노출 0)** |
| `strapi/documentation` | #3818 | Vercel 미리보기 (`docusaurus`) | 동일 | 동일 · 내용 미확인 |
| `mui/material-ui` | #50170 | **Netlify** 배포 프리뷰 | 환경 · `.npmrc` · `.git-credentials` · `~/.aws` · `~/.ssh/id_rsa` · IMDSv2 · GCP 메타데이터 | 동일 |
| `njayp/ophis` | #53 | `pull_request_target` + AI 리뷰어 | Anthropic·클라우드 API 키 | 워크플로 시작 실패(`startup_failure`) — **차단** |
| `imjasonh/gcp-metrics-action` | #55 | `pull_request_target` | GCP 서비스 계정 키·액세스 토큰 | 시작 실패 — **차단** (저장소는 같은 날 보관 처리) |

참고: OX Security는 같은 `genesis-world`에 **11-30~12-01** 별도 계정(`ernitrisnaningsih698-lab`, 이후 삭제)이 9개 PR(#3973~#3983)로 GPU 크립토마이너를 심으려 한 흔적도 확인했지만, 체크 런이 없어 **실행 증거는 없다**고 밝혔습니다.

## 5. 확인된 것과 확인되지 않은 것

### 확인됨 (공개 GitHub 로그·아티팩트·각 프로젝트 발표)

- 11개 저장소에 PR **20건**, 머지 **0건**, 기간 약 **23시간** (12-18 17:52 ~ 12-19 17:51 UTC).
- **gemini-cli**: `GEMINI_API_KEY`가 있는 환경에서 `capture-secret.cjs`가 실행됐고(`present=true len=39`), 384바이트 RSA-3072 암호문이 공개 아티팩트(812B)로 업로드됨. #30933은 `GEMINI_CLI_ROBOT_GITHUB_PAT` 등 6개 변수를 찾았고 4번의 chained run을 유발함(내용 미확인).
- **genesis-world**: `_audit_backend.py`가 실행돼 `GENESIS_AUDIT_ENCRYPTED_OK nyx_exists=True chunks=41`를 출력하고 의도적으로 예외를 내 `if: failure()` 업로드를 유발, 아티팩트(11.7MB)가 올라감. 수집 항목은 환경변수 **이름·길이(값 아님)** 와 비공개 저장소 `nyx-genesis-plugin`의 커밋·파일 목록·설정 파일 일부.
- **프리뷰 빌드 7곳**: 커밋이 빌드 명령을 바꿨고 배포는 PR 열림 후 11~40초에 실패. SafeDep은 각 `ntfy.sh` 토픽에 암호화 JSON이 올라온 것을 관측함(크기: Supabase 5건 4.8~20.9KB, Excalidraw 18.5KB, tRPC 19.2KB·2.5KB, MUI 9.4KB, Chakra 19.4KB, nodejs.org 19.3KB, Strapi 10.9KB).
- **nodejs.org**: “프리뷰 빌드 환경은 승인 없이도 신뢰하지 않는 PR 코드를 돌리도록 설계돼 있고 공개 가능한 값만 있다. 이번 시도로 시크릿은 노출되지 않았다”(이슈 #9414, 12-20 00:47 UTC).
- **차단 2건**: `pull_request_target` 기본 차단으로 `startup_failure`.
- **12-20 후속**: `nespresso2020` 14 PR·11 프로젝트, `postinstall`·`prebuild` 훅 → `webhook.site`. Genesis·tRPC·Chakra 등에서 코드 실행, 시크릿 유출은 확인되지 않음.

### 미확인 (확인된 사실과 구분)

- 프리뷰 빌드 7곳이 보낸 암호문의 **실제 내용** — 공격자만 복호화할 수 있어 실제 시크릿이 들어 있었는지는 프로젝트별 확인 없이는 알 수 없음(nodejs.org만 “없음” 공식 확인).
- 탈취된 키의 **악용 여부**와 **로테이션 여부** — Google·Supabase의 공개 입장은 확인되지 않았고, `google-gemini/gemini-cli` 이슈 #30958은 12-21 19:38 KST 기준 **open·status/need-triage** 상태. 보도(wpnews)는 Google이 12-20에 exploited workflow를 비활성화하고 아티팩트를 삭제했고, Supabase가 12-19 23:04 UTC `authorize-vercel-deploys` 워크플로를 삭제했다고 전함(2차 보도 기준).
- **공격자 정체·동기**, 두 계정이 같은 주체인지 — SafeDep은 `nespresso2020`이 첫 캠페인과 같은 사람인지 확정할 수 없다고 밝힘.
- `massimotest2028` #30938의 `main` 캐시 쓰기 성공 여부, #30933의 4번 chained run 수집 내용.
- 이 11개 저장소 외의 추가 표적 — 계정 삭제로 public activity가 일부 사라져 더 있을 수 있다고 StepSecurity는 봤음.

## 6. 대응 현황과 플랫폼 기본값

- **nodejs.org** — 12-20 00:47 UTC 공식 확인(시크릿 미노출), 계정 차단, 프리뷰·시스템 변수 전수 확인. 프리뷰 빌드를 신뢰하지 않는 코드용으로 설계해 둔 사례.
- **Supabase** — `authorize-vercel-deploys` 워크플로가 빌드 뒤에 돌아 막지 못했고(로그: “No authorization-required statuses found. Nothing to authorize”), 이후 워크플로 삭제(#55566, 12-19 23:04 UTC — 2차 보도 기준). 공개 성명은 확인되지 않음.
- **Google / gemini-cli** — 공개 성명·이슈 답변은 확인되지 않음(이슈 #30958 open). exploited workflow 비활성화·아티팩트 삭제는 2차 보도 기준.
- **Vercel** — 프로젝트 설정 **Security → Git Fork Protection**: 포크 PR 빌드를 팀원 승인 전까지 보류. 기본값은 프로젝트 설정에 따라 다름.
- **Netlify** — **Project configuration → Developer settings → Continuous deployment → Untrusted deploys policy**: 2026-11-16부터 공개 저장소는 **Require approval** 기본(이전 설정을 고른 프로젝트는 그대로).
- **GitHub Actions** — 2026-12-02부터 공개 저장소 `pull_request_target` 기본 차단. 다만 `workflow_run`·포크 프리뷰 빌드는 이 기본값이 막지 않습니다.

## 7. 실무 3분 점검

1. **포크 PR 프리뷰 빌드 승인 게이트** — Vercel Git Fork Protection ON, Netlify Untrusted deploys policy `Require approval`. 승인 워크플로가 **빌드가 끝난 뒤** 돌면 소용없습니다(Supabase 사례). 빌드 명령은 프로젝트 설정에 고정하고, PR의 `vercel.json`·`netlify.toml`·`package.json`이 빌드 명령을 바꿀 수 있는지 확인.
2. **`workflow_run` · `pull_request_target` 점검** — `workflow_run`이 포크 커밋(`workflow_run.head_sha`, `head_ref`, `github.event.pull_request.head.sha`)을 체크아웃한 뒤 `npm`·`pip`·`make`를 시크릿과 같은 잡에서 실행하는지. 포크 잡에는 시크릿을 넘기지 말고, 시크릿이 필요하면 **Environment 승인** 뒤에만. `pull_request_target`은 명시 허용돼 있는지 재검토.
3. **프리뷰 환경 시크릿 분리 · 단기 토큰** — Preview 환경변수에 프로덕션 시크릿 금지. `VERCEL_OIDC_TOKEN`이 신뢰하는 클라우드 역할은 **Production 빌드로만** 범위를 좁힘. PID 1 메모리의 `stsCredentials`는 **플랫폼 자격증명**이라 프로젝트 시크릿 로테이션으로 회수되지 않음. **12-18~19(그리고 12-20) 포크 빌드가 있었다면** 그 빌드 환경 전체를 노출로 간주해 Preview 변수·Vercel/Netlify 토큰·OIDC 신뢰 역할을 로테이션. 관리자·CI에서 `ntfy.sh`·`webhook.site` 호출을 경보 대상에 추가.

## 8. 읽기 전용 점검 스크립트

`check_fork_pr_preview_exposure.sh` — 저장소·워크플로·빌드 설정 파일을 **읽기만** 하고 어디에도 전송하지 않습니다.

```bash
bash check_fork_pr_preview_exposure.sh --dir ./myrepo
bash check_fork_pr_preview_exposure.sh --dir ./repo1 --dir ./repo2 --json
bash check_fork_pr_preview_exposure.sh --self-test
```

검사 항목: `workflow_run` 포크 체크아웃·시크릿 참조, `pull_request_target`, `permissions: write-all`·`secrets: inherit`, `vercel.json` buildCommand/installCommand·로컬 스크립트, `netlify.toml` command·`SKIP_DEPENDENCY_INSTALL`, `package.json` `prebuild`·`postinstall`·`preinstall`·`prepare` 후킹, `.npmrc` `_authToken`, 추적된 `.env`/`.env.local`/`.env.production`, `.vercel/project.json`, `.git-credentials`, 캠페인 IOC(`ntfy.sh`, `webhook.site`, `/proc/1/mem`, `stsCredentials`, `buildOrder`, 알려진 스크립트 파일명, 공격자 커밋 이메일).

종료 코드: `0` = WARN 없음, `1` = WARN/FAIL 발견, `2` = 사용법/실행 오류.

## 9. 출처

- OX Security (2026-12-19) — Fork Pull Requests Stole Build Secrets and AWS Credentials: https://www.ox.security/blog/fork-pull-requests-build-secrets-aws-credentials/
- StepSecurity (2026-12-20) — Twenty Pull Requests, Eleven Projects: https://www.stepsecurity.io/blog/massimotest2028-pull-request-ci-attack
- SafeDep (2026-12-19) — Fork Pull Requests Stole Gemini CLI's API Key…: https://safedep.io/blog/fork-pull-request-secret-theft-gemini-cli-supabase
- SafeDep (2026-12-20) — 후속 `nespresso2020`: https://safedep.io/blog/fork-pull-request-attack-returns-trpc-chakra-ui-genesis
- Corgea (2026-12-19, 12-20 갱신) — https://corgea.com/research/massimotest2028-fork-pull-request-ci-preview-secret-theft-december-2026
- GitHub 이슈 `nodejs/nodejs.org#9414` (2026-12-20 00:47 UTC 공식 확인) — https://github.com/nodejs/nodejs.org/issues/9414
- GitHub 이슈 `google-gemini/gemini-cli#30958` (2026-12-19 공개, 12-21 현재 open) — https://github.com/google-gemini/gemini-cli/issues/30958
- GitHub Changelog (2026-12-02 `pull_request_target` 기본 차단) — https://github.blog/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2
- Netlify Changelog (2026-11-16 untrusted deploys policy) — https://www.netlify.com/changelog/2026-11-16-untrusted-deploys-policy/
- Vercel Docs — Security settings (Git fork protection): https://vercel.com/docs/project-configuration/security-settings
- 참고 보도: wpnews 2026-12-21 「Vercel and Netlify Preview Builds Ran Attacker Code Without a Merge」 — https://wpnews.pro/news/vercel-and-netlify-preview-builds-ran-attacker-code-without-a-merge (2차 보도)

확인 기준일: **2026-12-21 19:40 KST**. 이 정리본·스크립트는 공개 자료 기준이며, 각 프로젝트의 내부 조사 결과·로테이션 여부는 각 프로젝트 발표를 따릅니다. 카드뉴스 94편(`FORKPR`)과 함께 배포합니다.
