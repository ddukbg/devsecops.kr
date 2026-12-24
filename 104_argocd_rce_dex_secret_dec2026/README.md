# Argo CD 취약점 3종 — Git에 커밋한 파일 하나로 배포 서버 RCE, Dex 평문 SSO 비밀 (2026-12-25 기준)

[한국어](README.md) | [English](README_en.md)

Kubernetes 배포 자동화 도구 **Argo CD**에서 2026-12-15 공개된 보안 권고 2건과 2026-11-25 공개된 Dex 권고 1건이 2026-12-24 **CVE 번호**를 받았습니다. Argo CD 프로젝트의 GitHub Security Advisory는 12-15에 패치를 함께 냈고, 그 뒤 **VulnCheck**가 CNA로 CVE-2026-159562 · CVE-2026-159564 · CVE-2026-159575를 발행했습니다(2026-12-24 20:29 UTC). 두 건은 `argocd-repo-server`(및 Source Hydrator를 쓰면 `argocd-commit-server`)에서 명령을 실행하는 Critical, 한 건은 `/tmp/dex.yaml`에 평문 SSO 자격증명을 `0644`로 쓰는 문제입니다.

> 한 줄 요약: **Argo CD 3.4.19 · 3.5.13 · 3.6.7 (Dex는 3.4.15 · 3.5.9 · 3.6.3) 미만이면 취약합니다. `applications,get` 하나로 발동하는 경로가 있고, v1·v2 라인은 패치가 없습니다. 지금 버전과 `kustomize.buildOptions`를 확인하고 올리세요.** 야생 악용·CISA KEV 등재·공개 PoC는 2026-12-25 기준 **미확인**입니다.

## 한눈에 보기

| CVE / GHSA | 심각도 | 영향 범위 | 고정 버전 | 한 줄 |
| --- | --- | --- | --- | --- |
| **CVE-2026-159562** · [GHSA-32j2-vqvw-hj3m](https://github.com/argoproj/argo-cd/security/advisories/GHSA-32j2-vqvw-hj3m) (GHSA DB [GHSA-m992-v75w-c7fm](https://github.com/advisories/GHSA-m992-v75w-c7fm)) | CVSS 3.1 **9.9 Critical** · CVSS 4.0 **9.4** · CWE-59 | `1.8.0 < 2.0.0` · `2.0.0–2.14.21`(패치 없음) · `3.0.0 < 3.4.19` · `3.5.0 < 3.5.13` · `3.6.0 < 3.6.7` | **3.4.19 · 3.5.13 · 3.6.7** (2026-12-15) | 커밋한 심볼릭 링크로 `.git/HEAD` 덮어쓰기 → 다음 fetch 때 커밋된 git config 명령 실행 |
| **CVE-2026-159564** · [GHSA-43vj-mr2c-f2gw](https://github.com/argoproj/argo-cd/security/advisories/GHSA-43vj-mr2c-f2gw) (GHSA DB [GHSA-5m4x-mj2m-p4j2](https://github.com/advisories/GHSA-5m4x-mj2m-p4j2)) | CVSS 3.1 **9.9 Critical** · CVSS 4.0 **9.4** · CWE-88 | `2.1.0–2.14.21`(패치 없음) · `3.0.0 < 3.4.19` · `3.5.0 < 3.5.13` · `3.6.0 < 3.6.7` | **3.4.19 · 3.5.13 · 3.6.7** (2026-12-15) | Kustomize `helmCharts`의 `releaseName`에 `--post-renderer=/bin/sh` 인자 주입 → `applications,get` 하나로 repo-server RCE |
| **CVE-2026-159575** · [GHSA-8cfq-7w4v-ggm3](https://github.com/argoproj/argo-cd/security/advisories/GHSA-8cfq-7w4v-ggm3) (GHSA DB [GHSA-jmq5-8w58-phm7](https://github.com/advisories/GHSA-jmq5-8w58-phm7)) | 원 권고 Moderate **6.5** (CVSS 3.1) · CVE/GHSA DB **8.2 High** (CVSS 4.0) · CWE-538·CWE-732 | `0.3.3 < 2.0.0` · `2.0.0–2.14.21`(패치 없음) · `3.0.0 < 3.4.15` · `3.5.0 < 3.5.9` · `3.6.0 < 3.6.3` | **3.4.15 · 3.5.9 · 3.6.3** (2026-11-24) | Dex 설정을 `$secret`까지 평문으로 풀어 `/tmp/dex.yaml`에 `0644`로 기록 · `argocd-dex gendexcfg -o` 출력도 `0644` |
| **공통** | — | — | — | 야생 악용·CISA KEV(2026.12.23) 미등재 · 공개 PoC 없음 · 159564는 전체 익스플로잇 스크립트 비공개 |
| **점검 스크립트** | — | — | — | 읽기 전용 `check_argocd_exposure.sh` (`--self-test` **45/45**, `--json`, `--dir`, `--dex-file`, `--gitconfig`, 종료 코드 0/1/2, 네트워크 호출 없음) |
| **DM 키워드** | — | — | — | `ARGOCD3` |

주의: **CVE-2026-159575**는 Argo CD 저장소 원 권고(`GHSA-8cfq-7w4v-ggm3`, 2026-11-25 표기)가 **Moderate 6.5(CVSS 3.1)** 이고, GitHub Advisory Database의 CVE 항목(`GHSA-jmq5-8w58-phm7`)과 CVE 레코드(CNA VulnCheck)는 **CVSS 4.0 8.2 High(CVSS 3.1 6.5 Medium)** 입니다. 두 점수를 함께 적었습니다.

## 1. CVE-2026-159562 — 심볼릭 링크로 `.git/HEAD`를 덮어쓰기

원 권고: `GHSA-32j2-vqvw-hj3m` 「Symlinks into .git let a repository run commands on the repo-server」 — leoluz, 2026-12-15, Critical(9.9), CWE-59. 제보 `@oss-scanner`. CVE는 2026-12-24 20:29 UTC VulnCheck 발행.

### 원인

- `argocd-repo-server`(Source Hydrator를 쓰면 `argocd-commit-server`도)는 저장소를 클론한 뒤 그 안에 파일을 씁니다. 저장소 밖으로 나가는 심볼릭 링크는 거부하지만, **클론 안의 `.git`으로 향하는 링크는 거부하지 않았습니다.**
- repo-server가 링크를 따라 쓰는 곳은 두 곳입니다.
  - Application에 **inline Kustomize patch**가 있으면(Application에 설정했거나 저장소의 `.argocd-source.yaml`에 있거나) `kustomization.yaml`에 patch를 더해 파일을 다시 씁니다 → `kustomization.yaml`이 `.git`을 가리키는 링크면 그 안에 씁니다.
  - **Helm 차트 의존성**을 빌드한 뒤 차트 디렉터리에 마커 파일을 씁니다 → 링크가 이 쓰기를 `.git`으로 돌립니다.
- commit-server는 hydrate할 때 `hydrator.metadata` · `README.md` · `manifest.yaml` · `.gitattributes`를 쓰는데, 이 파일들 중 하나가 `.git`을 가리키는 링크면 같은 일이 생깁니다.
- **HEAD가 덮어써지면** Git이 그 클론을 저장소로 인식하지 않고 체크아웃된 파일을 **bare Git 저장소**로 취급합니다. 저장소에 커밋해 둔 Git 설정 파일까지 그대로 읽어, **다음 fetch 때 그 설정의 명령을 실행**합니다. 결과는 repo-server(또는 commit-server) 사용자 권한의 임의 명령 실행입니다.
- 표준 매니페스트에서 repo-server 환경에는 **Redis 비밀번호**가 들어 있고, 같은 사용자로 모든 저장소 클론을 빌드하므로 **다른 프로젝트 저장소를 읽거나 매니페스트를 바꿀 수 있습니다.** 덮어쓴 클론은 자동으로 복구되지 않아, 클론을 지울 때까지 fetch마다 명령이 다시 실행됩니다.
- commit-server 쪽은 실행 시점에 저장소 **쓰기 자격증명**을 다루고 있고 표준 매니페스트에서 아웃바운드도 열려 있으며, hydration마다 새 클론을 쓰므로 브랜치를 정리할 때까지 매번 다시 실행됩니다.

### 공격자 경로 세 가지 (권고 원문)

| 경로 | 조건 | 메모 |
| --- | --- | --- |
| **Kustomize** | Application 하나를 볼 수 있는 사용자(`applications,get`, 예: 기본 `role:readonly`) + 그 Application이 추적하는 저장소 **어느 브랜치에든 push** | API로 조작된 revision의 매니페스트를 요청 · 레이스 불필요 |
| **Helm** | **Helm 소스**를 쓰는 Application 두 개가 같은 저장소를 추적 · 그 저장소에 push할 수 있는 사람(Argo CD 계정 불필요) | 같은 커밋의 동시 매니페스트 생성 사이에서 레이스 필요 — push webhook이 두 Application을 한꺼번에 갱신하면 확률이 올라감 |
| **Source Hydrator** | Source Hydrator가 hydrated 매니페스트를 쓰는 브랜치(아직 없으면 sync 브랜치)에 push(Argo CD 계정 불필요) | **Beta 기능, 기본 꺼짐** · 새 커밋의 다음 hydration 때 실행 · 레이스 없음 |

### 고정 · 임시 완화

- **고정**: v3.6.7 · v3.5.13 · v3.4.19. Argo CD가 실행하는 Git 명령과 이미지의 시스템 Git 설정에서 **bare 저장소는 이름을 명시했을 때만** 쓰도록 바꿨습니다(`safe.bareRepository=explicit`).
- **임시 완화**: `argocd-repo-server`(와 commit-server)의 시스템 Git 설정에 아래를 넣고 ConfigMap 등으로 `/etc/gitconfig`을 마운트하거나 커스텀 이미지를 빌드합니다. **Git LFS를 쓴다면 기존 이미지 `/etc/gitconfig`의 LFS 필터 설정을 마운트 파일에 유지**해야 합니다.

```gitconfig
[safe]
    bareRepository = explicit
```

## 2. CVE-2026-159564 — Kustomize `helmCharts` `releaseName` 인자 주입

원 권고: `GHSA-43vj-mr2c-f2gw` 「A Kustomize Helm release name can run commands in the repo-server」 — leoluz, 2026-12-15, Critical(9.9), CWE-88. **AI 지원으로 제출된 보고**(권고 페이지 표기), 제보 `@hoang-prod`. CVE는 2026-12-24 20:29 UTC VulnCheck 발행.

### 원인과 발동 조건

- 조건: **`applications,get` 권한**이 있는 인증된 사용자가 Kustomize Application 하나에 접근 가능 · Kustomize Helm 지원이 켜져 있음(`argocd-cm`의 `kustomize.buildOptions`에 `--enable-helm`) · 렌더러가 **Helm 3**.
- `ApplicationService.GetManifestsWithFiles`는 업로드한 소스 파일로 기존 Application 설정을 써서 매니페스트를 만듭니다. Argo CD는 이 요청을 `applications,get`으로 인가합니다.
- 공격자는 업로드한 `helmCharts`에 아래처럼 **release 이름 자리에 Helm 플래그 모양 값**을 넣습니다.

```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

helmCharts:
  - name: test
    releaseName: "--post-renderer=/bin/sh"
    nameTemplate: test
```

- Kustomize는 `releaseName`을 `helm template`의 위치 인자로 `--` 구분 없이 넘기고, Helm 3는 이를 플래그로 해석합니다. Helm 3의 post-renderer는 지정한 실행 파일을 띄워 **렌더된 YAML을 표준입력으로 넘깁니다.** 업로드한 차트의 템플릿에 명령 치환이 들어 있으면 `/bin/sh`가 그 명령을 실행하고, 출력은 API의 `grpc-message` 응답에 실려 돌아옵니다. 권고의 PoC는 `result: "$(hostname >&2)"`로 repo-server 호스트명을 돌려받는 수준이며 **무기화한 전체 익스플로잇 스크립트는 비공개**입니다.
- **sync나 배포는 필요 없습니다** — 매니페스트를 만드는 단계에서 끝납니다. repo-server는 여러 Application·저장소를 처리하므로 성공하면 접근 가능한 저장소 내용·자격증명·데이터가 노출됩니다.
- 같은 Kustomize Helm 통합이 `GHSA-fw5c-w8rc-j7fx`에서 한 번 강화됐고, 이 권고는 그 옆의 **인자 주입** 경로입니다.

### 고정 · 임시 완화

- **고정**: v3.6.7 · v3.5.13 · v3.4.19. Argo CD가 `kustomize build` 서브프로세스의 `PATH` 앞에 설치하는 helm wrapper가 `helmCharts` release 이름으로 들어온 `--post-renderer` 계열 플래그와 이름 규칙에 맞지 않는 release 이름을 거부합니다. Kustomize **v5.8.2 이상**도 플래그 모양 release 이름을 자체적으로 거부합니다.
- **임시 완화**: Kustomize Helm 통합이 필요 없다면 `argocd-cm`의 `kustomize.buildOptions`에서 **`--enable-helm`을 빼세요**(켜져 있을 때만 도달 가능). 번들 kustomize 바이너리를 v5.8.2 이상으로 교체해도 닫힙니다.

## 3. CVE-2026-159575 — `/tmp/dex.yaml` 평문 SSO 자격증명 `0644`

원 권고: `GHSA-8cfq-7w4v-ggm3` 「Generated Dex configuration containing SSO secrets is written world-readable」 — crenshaw-dev, 2026-11-25 표기(원 권고 Moderate 6.5), 제보 `@Wernerina`. 2026-11-24 배포된 v3.6.3 · v3.5.9 · v3.4.15에서 고쳐졌고, 뒤에 VulnCheck가 CVE-2026-159575(2026-12-24 20:29 UTC, CVSS 4.0 **8.2 High** · CVSS 3.1 6.5 Medium)로 발행했습니다.

### 원인

- Dex가 켜져 있으면 `argocd-dex-server`가 `argocd-cm`으로 Dex 설정을 만들며 **모든 `$secret` 참조를 평문 값으로 풀어** 시작 전에 `/tmp/dex.yaml`에 씁니다. 이때 권한이 **`0644`(세계 읽기 가능)** 였습니다. `argocd-dex gendexcfg -o <file>` 명령도 같은 내용을 같은 `0644`로 씁니다.
- 파일에는 Argo CD가 Dex와 쓰는 OAuth2 클라이언트 비밀과 **모든 커넥터 자격증명**(OIDC 클라이언트 비밀, GitHub·GitLab OAuth 앱 비밀, LDAP bind 비밀번호, 그 밖에 `dex.config`에서 참조하는 모든 비밀)이 들어 있습니다.
- **로컬 접근이 필요합니다**: Dex와 **다른 사용자 ID**로 `argocd-dex-server` 컨테이너 안에서 코드를 실행하거나, `/tmp` 볼륨을 마운트한 다른 컨테이너·프로세스로 읽거나, 운영자가 `argocd-dex gendexcfg -o`를 실행한 머신의 로컬 계정으로 읽을 수 있을 때입니다.
- **기본 설치는 `/tmp`가 Dex 컨테이너만 쓰는 전용 볼륨이고 Dex가 유일한 프로세스**라 노출은 **사이드카·공유 볼륨·멀티유저 호스트** 같은 조건에 달려 있습니다. 이미 Dex 사용자나 노드 root로 실행 중인 사람은 권한과 무관하게 읽을 수 있고, 패치는 그 부분을 바꾸지 않습니다.
- 자격증명을 읽은 공격자는 **업스트림 IdP에 Argo CD의 등록된 애플리케이션으로 인증**할 수 있고, 다른 서비스와 공유하는 OAuth 앱이면 그 서비스까지 노출되며, Dex에 Argo CD 클라이언트로 행세할 수도 있습니다.
- `0.3.3`부터 영향, `0.3.2` 이하와 `3.3` 라인 이하는 지원 종료로 패치가 없습니다.

### 고정 · 임시 완화

- **고정**: v3.6.3 · v3.5.9 · v3.4.15 — 생성 파일을 소유자만 읽고 쓸 수 있게(`0600`) 씁니다. Dex가 파일을 쓰는 사용자와 같은 사용자로 돌기 때문에 SSO 설정 변경은 필요 없습니다.
- **임시 완화**: `argocd-dex-server` pod에 `/tmp` 볼륨을 공유하는 다른 UID의 사이드카·컨테이너를 붙이지 않기 · `argocd-dex gendexcfg`는 나만 읽을 수 있는 디렉터리에 출력하거나 `umask 077`로 실행하고 끝나면 지우기 · Dex가 필요 없다면 기존 OIDC 공급자를 직접 쓰고 `argocd-dex-server`를 띄우지 않기.

## 4. 영향 범위 (Who is exposed)

| CVE | 영향 버전 | 조건 / 예외 |
| --- | --- | --- |
| **159562** | `1.8.0 < 2.0.0`, `2.0.0–2.14.21`, `3.0.0 < 3.4.19`, `3.5.0 < 3.5.13`, `3.6.0 < 3.6.7` | v1.7.14 이하 비영향 · v1 1.8.0+와 v2는 패치 없음 · Kustomize 경로는 `applications,get`+push, Helm 경로는 Helm 소스 App 2개+레이스, Source Hydrator 경로는 Beta(기본 꺼짐) |
| **159564** | `2.1.0–2.14.21`, `3.0.0 < 3.4.19`, `3.5.0 < 3.5.13`, `3.6.0 < 3.6.7` | **`--enable-helm`이 켜진 Kustomize Application** + Helm 3 + `applications,get` · 끄거나 Kustomize 5.8.2+로 교체하면 우회로가 닫힘 |
| **159575** | `0.3.3 < 2.0.0`, `2.0.0–2.14.21`, `3.0.0 < 3.4.15`, `3.5.0 < 3.5.9`, `3.6.0 < 3.6.3` | Dex 활성 + 다른 UID가 `/tmp` 볼륨·gendexcfg 출력에 접근 · 기본 설치는 Dex 전용 `/tmp` 볼륨이라 해당 없음 |
| **고정** | — | 159562·159564 → **3.4.19 / 3.5.13 / 3.6.7** (2026-12-15 17:59–18:09 UTC 릴리스) · 159575 → **3.4.15 / 3.5.9 / 3.6.3** (2026-11-24 16:42–17:56 UTC 릴리스) |

같은 2026-12-15 릴리스(3.6.7·3.5.13·3.4.19)에는 Argo CD의 다른 보안 수정도 함께 들어 있습니다: 상태 배지 Stored XSS(`GHSA-88wr-8qw5-5gwv`, High), 확장 프록시의 클라이언트 제공 헤더 전달(`GHSA-fjhc-m6c2-3224`, High) 등입니다. 2026-11-24 릴리스(3.6.3·3.5.9·3.4.15)는 7건의 권고를 함께 고쳤고 Dex 항목 외에 Helm release 이름 템플릿 평가(`GHSA-v2hj-322q-6cg4`) 등이 포함됩니다. 버전을 올릴 때는 최신 패치 릴리스로 한 번에 올리는 편이 안전합니다.

## 5. 지금 할 일 (체크리스트)

| 순서 | 할 일 | 확인 방법 |
| --- | --- | --- |
| 1 | **버전 확인** — repo-server·commit-server·dex-server 이미지 태그 | `kubectl -n argocd get deploy -o yaml \| grep -E 'argocd.*:v?[0-9]'` · 또는 `check_argocd_exposure.sh --dir ./argocd` |
| 2 | **고정 버전으로 업그레이드** — 3.4.19 · 3.5.13 · 3.6.7 (그 이전 버전이면 Dex 고정 3.4.15 · 3.5.9 · 3.6.3까지 포함됨) | 릴리스 태그 `v3.6.7` · `v3.5.13` · `v3.4.19` |
| 3 | **`--enable-helm` 확인** — 필요 없으면 `argocd-cm`의 `kustomize.buildOptions`에서 제거, 필요하면 Kustomize 5.8.2+ | `kubectl -n argocd get cm argocd-cm -o yaml \| grep -A2 kustomize.buildOptions` |
| 4 | **임시 완화** — repo-server·commit-server(Source Hydrator 시)의 `/etc/gitconfig`에 `[safe] bareRepository = explicit` 마운트 | Git LFS 필터 설정 유지 · `--gitconfig FILE`로 점검 가능 |
| 5 | **저장소 확인** — `.git`을 가리키는 심볼릭 링크, `helmCharts.releaseName`이 `--`로 시작하는지 | `find . -type l -not -path '*/.git/*' -exec readlink {} + \| grep '\.git'` |
| 6 | **Dex 확인** — `dex.config` 유무, `argocd-dex-server` 사이드카(`/tmp` 공유), `/tmp/dex.yaml` 권한 `0644`인지 | `kubectl -n argocd exec deploy/argocd-dex-server -- ls -l /tmp/dex.yaml` |
| 7 | **패치 후** — 덮어쓴 클론은 자동 복구되지 않으므로 repo-server 저장소 캐시(클론)를 지우기 | repo-server 볼륨의 저장소 캐시 정리 |

```bash
# 1) 받아서 자체 점검
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/104_argocd_rce_dex_secret_dec2026/check_argocd_exposure.sh
bash check_argocd_exposure.sh --self-test        # 45 checks

# 2) 매니페스트·Helm values 디렉터리 점검
bash check_argocd_exposure.sh --dir ./argocd --json

# 3) 클러스터에서 덤프한 뒤 점검 + Dex 파일·gitconfig까지
kubectl -n argocd get deploy,cm -o yaml > argocd-dump.yaml
bash check_argocd_exposure.sh --dir . --dex-file ./dex.yaml --gitconfig ./gitconfig
```

## 6. 점검 스크립트 — `check_argocd_exposure.sh`

매니페스트·Helm values·Kustomize 파일·저장소 디렉터리와 로컬 dex 파일만 읽는 **읽기 전용** 스크립트입니다. 아무것도 바꾸지 않고 네트워크 호출·Kubernetes API 호출이 없습니다.

- **버전 판정**: `quay.io/argoproj/argocd:vX.Y.Z` · `argoproj/argocd:vX.Y.Z` 이미지 태그와 Argo CD Helm values의 `tag`를 찾아, 159562/159564(3.4.19·3.5.13·3.6.7)와 159575(3.4.15·3.5.9·3.6.3) 고정 여부를 각각 판정합니다. v1 1.8.0+, v2 2.14.21 이하는 "패치 없음"으로 표시합니다.
- **조건 점검**: `argocd-cm`의 `kustomize.buildOptions`에 `--enable-helm` · `helmCharts` `releaseName`이 `--`로 시작하는지 · `.git`을 가리키는 심볼릭 링크 · `dex.config`·`argocd-dex-server` 컨테이너 2개 이상(사이드카) · `dex.yaml` 권한(`0644` 등 세계 읽기) · `--gitconfig`의 `safe.bareRepository = explicit`.
- **종료 코드**: `0` 양호 · `1` 조치 필요(HIGH/WARN) · `2` 판단 불가(Argo CD 산출물을 못 찾음).
- **옵션**: `--dir DIR`(여러 번 가능) · `--dex-file PATH` · `--gitconfig PATH` · `--json` · `--quiet` · `--self-test`(45 checks).
- 한계: 이미지 태그가 이미지 digest(`@sha256:`)만 있는 매니페스트, 클러스터 런타임 상태, Argo CD API 권한(`applications,get`) 보유 사용자, 저장소 히스토리는 보지 않습니다. 결과는 참고용이고 최종 판단은 버전·설정을 직접 확인하세요.

## 7. 확인 / 미확인

**확인 (2026-12-25 08:20~08:35 KST 원문 직접 조회)**
- GHSA-32j2-vqvw-hj3m(2026-12-15, Critical 9.9) · GHSA-43vj-mr2c-f2gw(2026-12-15, Critical 9.9) · GHSA-8cfq-7w4v-ggm3(2026-11-25 표기, Moderate 6.5) — 영향 범위·고정 버전·경로·완화 문구 원문 확인.
- GitHub Advisory Database: GHSA-m992-v75w-c7fm(CVE-2026-159562, Critical 9.4), GHSA-5m4x-mj2m-p4j2(CVE-2026-159564, Critical 9.4), GHSA-jmq5-8w58-phm7(CVE-2026-159575, High 8.2) — 2026-12-24 게시, CVSS 4.0 9.4 / 9.4 / 8.2.
- CVE.org/CVE JSON(CNA VulnCheck, 2026-12-24 20:29 UTC): CVSS 4.0 9.4·9.9·8.2, CVSS 3.1 9.9·9.9·6.5, CWE-59·CWE-88·CWE-538, 제보 hoang-prod(159564)·@oss-scanner(159562)·@Wernerina(159575).
- 릴리스: `v3.6.7`(2026-12-15 17:59 UTC) · `v3.5.13`(18:09 UTC) · `v3.4.19`(18:00 UTC) — changelog에 `fix(git): refuse implicit bare repositories`, `fix: refuse helm post-renderer in kustomize helm wrapper`, `fix(badge)`, `fix(extension)` 포함. `v3.6.3`(2026-11-24 16:53 UTC) · `v3.5.9`(17:56 UTC) · `v3.4.15`(16:42 UTC) — Security fixes 7건에 Dex 권고 포함.
- NVD: 2026-12-24 게시, Status Received, CVSS 4.0 9.4 / 8.2(VulnCheck).
- **야생 악용 미확인 · CISA KEV(2026.12.23 카탈로그) 미등재 · 공개 PoC 없음**(159564는 권고의 PoC 수준 코드만 있고 무기화 스크립트는 비공개).

**미확인 / 이 문서에서 확인하지 않은 것**
- 실제 야생 악용 사례, 국내 노출 클러스터 수, 조건을 모두 만족하는 대상 규모.
- 159564 전체 익스플로잇의 세부 기법, 159562의 실제 공격 페이로드.
- Dex 권고에서 `argocd-dex-server`가 아니라 다른 컨테이너/호스트로 노출된 사례(권고는 조건부 노출로 설명).
- 세 CVE 모두 영향 받는 모든 릴리스가 각 고정 버전에 도달 가능한지는 보지 않았습니다(고정 버전 태그와 릴리스 노트만 확인).

**출처**
- GHSA-32j2-vqvw-hj3m — https://github.com/argoproj/argo-cd/security/advisories/GHSA-32j2-vqvw-hj3m
- GHSA-43vj-mr2c-f2gw — https://github.com/argoproj/argo-cd/security/advisories/GHSA-43vj-mr2c-f2gw
- GHSA-8cfq-7w4v-ggm3 — https://github.com/argoproj/argo-cd/security/advisories/GHSA-8cfq-7w4v-ggm3
- GitHub Advisory Database — https://github.com/advisories/GHSA-m992-v75w-c7fm · https://github.com/advisories/GHSA-5m4x-mj2m-p4j2 · https://github.com/advisories/GHSA-jmq5-8w58-phm7
- CVE — https://www.cve.org/CVERecord?id=CVE-2026-159562 · https://www.cve.org/CVERecord?id=CVE-2026-159564 · https://www.cve.org/CVERecord?id=CVE-2026-159575
- NVD — https://nvd.nist.gov/vuln/detail/CVE-2026-159562 · https://nvd.nist.gov/vuln/detail/CVE-2026-159564 · https://nvd.nist.gov/vuln/detail/CVE-2026-159575
- Argo CD releases — https://github.com/argoproj/argo-cd/releases/tag/v3.6.7 · https://github.com/argoproj/argo-cd/releases/tag/v3.5.13 · https://github.com/argoproj/argo-cd/releases/tag/v3.4.19

> **뉴스픽 파트너스**: 이번 편은 제휴 링크를 넣지 않았습니다(파트너스 검색 로그인 `NO_LOGIN`).
