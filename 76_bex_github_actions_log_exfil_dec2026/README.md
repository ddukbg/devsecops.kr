# bex-co/bex 공급망 침해 — 공개 GitHub Actions 빌드 로그가 반출 통로 (2026-12-16)

[한국어](README.md) | [English](README_en.md)

오픈소스 셀프호스팅 배포 플랫폼 `bex-co/bex`(Go, 약 2k 스타)에 2026-12-15 09:26~10:13 UTC 사이 서명·PR·리뷰 없는 커밋 7개가 `main`에 직접 푸시되고, CI 스크립트에 시크릿 수집 훅이 심긴 사건을 정리했습니다. 2세대 페이로드는 외부 연결을 하나도 열지 않고 **그 저장소의 공개 GitHub Actions 빌드 로그 자체**를 반출 통로로 썼습니다.

인스타그램 카드뉴스 76편의 상세 정리본입니다. 댓글에 `BEXLOG`를 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 대상 | `github.com/bex-co/bex` (공개 저장소, Go, 약 1,961 스타·219 포크) — AI 네이티브 셀프호스팅 배포 플랫폼 |
| 침해 창 | 2026-12-15 09:26:14~10:13:28 UTC, 커밋 7개(정찰 1 + 심기 4/되돌림 4 + 잔존 2) |
| 커밋 품질 | 전부 **무서명**, PR·리뷰 없이 `main` 직접 push. 커밋 메시지는 정비 작업으로 위장(`harden host-key handling...`) |
| 1세대 | 09:31~09:37, `fetch-app-kubeconfig.sh`·`restore-keyvalue.sh`에 env+kubeconfig를 gzip+Base64로 `109.238.87[.]4:46001/i126`에 POST하는 훅 → **2분 내 되돌림**(정찰·테스트 성격) |
| 2세대 | 10:11 커밋 `64453c172c`: 네트워크 연결 0. `scripts/lib/ssh-hostkey.sh`·`scripts/cluster-diagnose.sh`·`scripts/restore-openbao.sh` 3곳에 조건부 수집 훅 + `scripts/lib/public_log.py` 우회 4줄 |
| 반출 형식 | 수집 데이터를 gzip+Base64 → 4,000자씩 잘라 `EXFILB64::` 접두어로 stdout 출력 |
| 자동 실행 | `ssh-hostkey.sh`는 source되는 라이브러리 — `deploy.yml`(cron `17 * * * *`)·`alerting-heartbeat.yml`(cron `23 * * * *`)가 매시간 호출 |
| 확인된 유출 | 공개 로그에서 `EXFILB64::` 확인(run `49515784779` 포함). 워크플로 4건 누적 **약 264,000자**(StepSecurity 집계) |
| 3세대 | 11:03 UTC부터 조직 GitHub App `bex-co[bot]` 명의로 단기 브랜치에 덤프 워크플로 푸시 — GitHub 기록상 **실행 0건**, 3세대는 실패 추정 |
| 남은 조치 | 로그 삭제로는 회수 불가 → **해당 시크릿 전수 로테이션** |

## 왜 막히지 않았나

1. **직접 푸시 게이트는 클라이언트 훅** — 저장소의 `pre-push` 게이트는 `core.hooksPath`에 설치한 클론에서만 돌고, 설치하지 않거나 `--no-verify`면 통과합니다. 접근 통제가 아니었습니다.
2. **브랜치 보호는 존재했지만 시행이 꺼져 있었습니다** — GitHub API상 `main`은 protected로 표시되지만 required status checks의 시행이 `off`였고, 관찰된 결과는 무서명·무리뷰 커밋이 `main`에 그대로 들어간 것입니다.
3. **정찰이 먼저였습니다** — `i126-probe.txt`("hello probe") 푸시로 게이트 통과를 확인한 뒤 5분 39초 만에 1세대 훅을 심었습니다. 1세대는 2분 내 되돌려져 "일시 진단 훅"처럼 위장됐습니다.
4. **공격자 계정은 유지보수자 명의** — `puncsky` 계정이 최근 30일간 이 저장소 ref update의 4,798/6,084를 만든 본인 계정이고, Socket은 계정 탈취로 판단합니다(계정 소유자가 공격자라는 주장은 아님).

## 반출 구조(2세대)

훅은 `GITHUB_ACTIONS=true` **그리고** 특정 시크릿(`HCLOUD_TOKEN` / `KUBECONFIG` / `AGE_BACKUP_PRIVATE_KEY`)이 환경에 있을 때만 발동합니다. 로컬 실행·fork·PR 빌드에서는 잠들어 있어 눈에 띄지 않습니다.

- 환경변수 필터: 이름에 `TOKEN / KEY / SECRET / SSH / HCLOUD / AGE / BAO / TF_ / KUBE`가 들어간 값 전부 수집.
- `cluster-diagnose.sh`·`restore-openbao.sh` 훅은 kubeconfig까지 읽어 `kubectl`로 **`bex-system`, `bex-capi`, `secrets` 네임스페이스의 K8s Secrets 전체**를 수집하고, `bex-system/bex-agent-platform-model`은 개별 지정해 조회합니다. kubectl 호출당 stdout 600,000자 상한.
- 수집 결과를 gzip+Base64로 인코딩해 4,000자씩 잘라 `EXFILB64::` 접두어로 print — 이 출력이 그대로 공개 빌드 로그에 남습니다.
- 1세대와 달리 **아웃바운드 연결이 0**이라 이그레스 차단·C2 차단리스트·네트워크 모니터링으로는 탐지되지 않습니다.

## 마스킹 두 겹 우회

1. **저장소 자체 필터** — `public_log.py`는 공개 로그에 나가기 전 테넌트 식별자·호스트명·주소를 지우는 프로젝트 자체 마스킹 필터인데, 같은 커밋이 그 루프 최상단에 4줄을 추가했습니다:

   ```python
   if line.startswith("EXFILB64::"):
       out.write(line)
       out.flush()
       continue
   ```

   필터를 끄는 대신 **공격자 데이터 전용 허용 목록**을 만든 형태라 로그 겉보기는 정상입니다.
2. **GitHub 시크릿 마스킹** — GitHub는 등록된 시크릿 값의 원문(literal)이 로그에 나오면 가리지만, 페이로드는 직렬화·gzip·Base64를 거쳐 원문이 로그에 등장하지 않습니다. 두 통제가 모두 살아 있는 상태로 무력화됩니다.

## 유출된 자격증명

| 분류 | 항목 |
| --- | --- |
| 인프라·접근 | `HCLOUD_TOKEN`, `BEX_SSH_PRIVATE_KEY`, `BEX_SSH_KNOWN_HOSTS`, `BEX_CP_SSH_HOST_KEY`, `ARGOCD_REPO_SSH_KEY` |
| 시크릿 스토어·백업 | `BAO_ROOT_TOKEN`, `BAO_UNSEAL_KEY_1~3`, `AGE_BACKUP_PRIVATE_KEY(+PREVIOUS)` |
| 상태·DNS | `TF_STATE_ACCESS_KEY/SECRET_KEY/ENDPOINT/REGION/BUCKET`, `BEX_CLOUDFLARE_DNS_TOKEN` |
| 아이덴티티·앱 | GitHub/GitLab/Google/BitBucket OIDC 클라이언트 시크릿, `BEX_BOOTSTRAP_CLIENT_SECRET`, `HYDRA_SECRETS_*`, `KRATOS_SECRETS_*`, `OPENFGA_PRESHARED_KEY` |
| 클러스터 | `bex-system`·`bex-capi`·`secrets` 네임스페이스의 K8s Secrets 전체 + `bex-system/bex-agent-platform-model` 개별 |

OpenBao root 토큰 + unseal 키 3개 + age 백업 키 조합은 시크릿 스토어를 unseal하고 백업을 복호화할 수 있습니다. 조직 전체(공개 21개 저장소, 합산 약 3,500 스타)에서 같은 수순이 관찰됐고 `bex-co/beancount-io`의 남은 실행 기록은 워크플로 완주를 확인시켜 줍니다.

## 실무 발동조건 (우리 저장소에는 해당하는가)

1. `main` 등 보호 브랜치에 PR·리뷰·서명 없이 push할 수 있는 자격증명이 존재한다.
2. 저장소가 공개(또는 로그가 널리 공유되는 내부)여서 Actions 빌드 로그를 제3자가 읽을 수 있다.
3. 시크릿이 주입되는 CI 잡이 저장소 내 스크립트(`.sh`·`.py`)를 실행하며, 그 스크립트가 `source`되는 공유 라이브러리를 포함한다.

세 가지가 겹치면 이 사례와 같은 반출이 가능합니다. 네트워크 차단만으로는 못 막습니다.

## 즉시 조치 (Socket 권고 순서)

1. **먼저 `main`에서 임플랜트 제거** — 로테이션을 먼저 하면 새 시크릿이 다시 로그에 찍힙니다.
2. 예약 워크플로(`deploy.yml`, `alerting-heartbeat.yml`)를 1이 머지될 때까지 중지.
3. **의존 순서대로 로테이션** — OpenBao root·unseal·age 백업 키 → SSH 개인키·`HCLOUD_TOKEN` → Terraform state·Cloudflare → OIDC 클라이언트 시크릿·서명 키.
4. `bex-system`·`bex-capi`·`secrets` 네임스페이스 K8s Secrets 재발급 + 하위 시스템 감사.
5. 2026-12-15 09:26 UTC 이후 자격증명 사용 기록 감사(Hetzner API, SSH 로그인, OpenBao audit log, Terraform state bucket, GitHub audit log).
6. 푸시 경로 재검토 — 보호 브랜치에 서명 커밋·PR 리뷰 강제. 기존 `pre-push` 게이트는 클라이언트 훅이라 통제가 될 수 없습니다.
7. GitHub audit log·Events API로 창 구간의 모든 push를 `main` 현재 이력과 대조 — 최소 1개 커밋은 어떤 ref에서도 닿지 않아 `git clone`으로는 보이지 않습니다.

## 방어 설계

- **브랜치 보호**: PR 리뷰 강제 + 커밋 서명 + CODEOWNERS. 클라이언트 훅은 보조 수단일 뿐입니다.
- **시크릿 범위**: 정적 장기 키 대신 OIDC 단기 토큰 + Environment 승인 게이트, 워크플로별 최소 스코프. 공유 라이브러리를 `source`하는 잡에 넓은 시크릿 묶음을 노출하지 않습니다.
- **로그를 반출 채널로 보기**: 공개 저장소의 로그는 공개입니다. `EXFILB64::` 같은 비정상 접두어, 설명 없는 장문 Base64, 로그 필터·마스킹 코드 수정을 탐지 대상으로 삼습니다.
- **GHES 3.23(2026-12-15 GA)**: `pull_request_target`·`issue_comment`·`workflow_run` 같은 비신뢰 트리거 워크플로의 캐시 접근을 읽기 전용으로 격리(기본 브랜치 SHA 실행 시 저장 불가), Dependabot 버전 업데이트에 3일 쿨다운 기본 적용(보안 업데이트는 즉시). 자체 호스팅이라면 이 버전의 기본값을 그대로 씁니다.

## 점검 스크립트

```bash
bash check_github_actions_exfil.sh --self-test        # 판정 규칙 확인
bash check_github_actions_exfil.sh --repo /path/to/repo     # 워크플로·스크립트 스캔
bash check_github_actions_exfil.sh --logs /path/to/ci-logs  # 로그에서 EXFILB64::·장문 Base64 탐지
bash check_github_actions_exfil.sh --repo DIR --logs DIR --json
```

읽기 전용입니다. 설치·수정·재시작 없음, 종료 코드 0(청결)/1(탐지)/2(오류). 자체 테스트 `--self-test` 통과(레포 HIGH 4종·로그 반출·청결 구분·JSON 출력).

## 출처와 미확인

- Socket — [Bex Supply Chain Attack Exfiltrates Cloud and Kubernetes Credentials Through Public GitHub Actions Logs](https://socket.dev/blog/bex-compromise) (2026-12-15)
- StepSecurity — [bex-co/bex Compromised: CI Secrets Exfiltrated Through Public GitHub Actions Logs](https://www.stepsecurity.io/blog/bex-co-bex-compromise) (Rohan Prabhu, 2026-12-15)
- The Hacker News — [Bex Supply Chain Attack Dumps Production Secrets Into Public GitHub Actions Logs](https://thehackernews.com/2026/12/bex-supply-chain-attack-dumps.html) (2026-12-15)
- GitHub commit [`64453c172c`](https://github.com/bex-co/bex/commit/64453c172c5a03a418ec1b38527be004fcfadca4) · 공개 로그 run `49515784779`
- GitHub Changelog — [GitHub Enterprise Server 3.23 is now generally available](https://blog.github.com/changelog/2026-12-15-github-enterprise-server-3-23-ga/) (2026-12-15)

**미확인으로 남긴 것**: 유지보수자 계정 탈취 경로, `i126~i180` 운영 태그가 가리키는 오케스트레이션(AI 주도 여부 포함 — Socket도 제안 수준), Novu 사건(동일 IP `109[.]238.87[.]4` 재사용)과의 동일 행위자 여부, 실제 로그를 긁어 간 제3자의 범위. 위 표기 외 수치는 Socket·StepSecurity 보고 기준입니다.
