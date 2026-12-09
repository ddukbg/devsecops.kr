# GitHub `gh secure` · Actions 워크플로 로그 시크릿 스캐닝 GA (2026-12-08)

[한국어](README.md) | [English](README_en.md)

2026-12-08 같은 날 나온 두 가지를 한 문서로 정리했습니다. 하나는 리포지토리 보안 설정 5개를 한 번에 켜는 CLI 확장 `gh secure`, 다른 하나는 **Actions 워크플로 로그에 찍힌 시크릿을 실행이 끝난 뒤에 탐지**하는 시크릿 스캐닝의 GA입니다.

- `gh secure`는 **공개 저장소 + admin 권한**이면 무료로 바로 쓸 수 있고, 설정만 바꾸고 코드는 건드리지 않습니다.
- Actions 로그 스캐닝은 **GitHub Enterprise Cloud + Secret Protection 또는 GHAS** 고객만 쓸 수 있고, **기본값이 꺼져 있으며**, 켠 뒤에 완료된 실행만 봅니다.
- 둘 다 **알림을 띄울 뿐 시크릿을 지우거나 로테이션하지 않습니다**. 이미 노출된 값은 직접 폐기해야 합니다.

확인 기준일: 2026-12-10 (KST). 1차 출처는 GitHub Blog(2026-12-08), GitHub Changelog(2026-12-08), `GitHubSecurityLab/gh-secure` README입니다.

---

## 1. `gh secure` — 설정 5개를 한 번에

GitHub Security Lab이 만든 무료 GitHub CLI 확장입니다(MIT, 2026-12-10 기준 ★783 · fork 116 · 최신 커밋 `a04d1c1`). 저장소 설정을 읽어서 켜져 있지 않은 것을 켭니다.

### 켜는 5가지

| 기능 | 명령 쇼트컷 | 꺼져 있을 때 실제로 생기는 일 |
| --- | --- | --- |
| 브랜치 보호 | `bp` | 리뷰 없이 기본 브랜치에 바로 push — 2021년 PHP 저장소에 `[skip-ci] Fix typo` 커밋으로 백도어가 들어간 사례가 이 경로입니다 |
| 비공개 취약점 제보(PVR) | `vr` | 제보자가 창구를 못 찾아 **공개 이슈**로 취약점을 올립니다 |
| 시크릿 스캐닝 + push 보호 | `ss` | 지원 토큰이 든 push가 그대로 통과하고, 히스토리 검사도 돌지 않습니다 |
| Dependabot 알림·보안 업데이트 | `dep` | 공지와 수정 버전이 나와 있어도 취약 버전이 운영에 남습니다(Equifax–Struts 유형) |
| CodeQL 코드 스캐닝 | `cs` | PR과 기본 브랜치에서 주입·XSS 같은 패턴을 아무도 검사하지 않습니다 |

Secret scanning의 push 보호는 README 기준 **180개 이상 프로바이더의 300개 이상 토큰 유형**을 막습니다.

### 설치와 실행

```bash
gh extension install GitHubSecurityLab/gh-secure

gh secure status                 # 상태만 확인 (변경 없음)
gh secure --yes --dry-run        # 무엇이 켜질지 미리 보기 (변경 없음)
gh secure --yes                  # 5개 전부, 확인 프롬프트 없이
gh secure bp ss cs -y            # 원하는 것만
gh secure --repo owner/repo code-scanning
```

| 플래그 | 설명 |
| --- | --- |
| `-r`, `--repo <owner/repo>` | 대상 저장소 지정 (기본: 현재 디렉터리 저장소) |
| `-y`, `--yes` | 확인 프롬프트 없이 진행 |
| `-n`, `--dry-run` | 변경 없이 시뮬레이션 |
| `-v`, `--version` / `-h`, `--help` | 버전 / 도움말 |

### 발동 조건과 제약

- **공개 저장소 + admin(또는 maintain) 권한**이 필요합니다. 조직 저장소에서 403이 나면 `gh auth refresh -s admin:org`로 스코프를 추가해야 합니다.
- 이미 **rulesets가 켜진 저장소**라면 legacy 브랜치 보호를 켜기 전에 **경고하고 물어봅니다**. 규칙이 겹치는 것을 막기 위한 동작이라, 자동화 파이프라인에서 `--yes`로 돌릴 때는 이 프롬프트가 나올 수 있다는 점을 감안해야 합니다.
- **소스 코드는 바뀌지 않습니다.** 다만 CodeQL은 분석을 시작하고, Dependabot은 의존성 업데이트 PR을 열기 시작합니다. 브랜치 보호는 기본 브랜치에 직접 push하던 릴리스 스크립트·봇을 깨뜨릴 수 있으니 워크플로를 먼저 확인하세요.
- 6개 설정 목록에 있는 **`SECURITY.md` 파일은 만들어 주지 않습니다**(블로그 명시). 이것만은 직접 추가해야 합니다.
- CodeQL은 지원 언어가 정해져 있고, 비공개 저장소에서는 플랜에 따라 동작이 다릅니다.
- **이미 유출된 시크릿은 자동 삭제되지 않습니다.** 최신 커밋에서 지워도 히스토리에 남으므로 **폐기(revoke) 후 재발급**이 필요합니다.

---

## 2. Actions 워크플로 로그 시크릿 스캐닝 — 2026-12-08 GA

기존 Actions 마스킹은 **이미 아는 비밀**만 가립니다. 이 기능은 워크플로가 끝난 뒤 로그를 읽어서, 마스킹을 피해 남은 **지원 프로바이더 패턴**을 찾아 알림을 만듭니다.

### 동작

1. 워크플로 실행이 **완료**되면 로그를 스캔합니다.
2. 지원 패턴이 보이면 저장소에 시크릿 스캐닝 알림이 생깁니다.
3. 알림 목록에서 `location:actions-logs` 로 필터링해 찾습니다.
4. **알림은 로그에서 값을 지우지 않습니다.** 해당 자격증명을 로테이션하고, **같은 워크플로의 다른 실행**도 확인해야 합니다.

### 제약 (실무에서 걸리는 지점)

| 제약 | 내용 |
| --- | --- |
| 플랜 | **GitHub Enterprise Cloud + GitHub Secret Protection 또는 GitHub Advanced Security** 고객만. 공개 저장소 무료 시크릿 스캐닝에는 **포함되지 않습니다** |
| 켜는 곳 | 엔터프라이즈 설정 `Policies > Advanced Security` → "Secret scanning for Actions workflow logs" → All repositories: Enabled. **기본값 OFF**이고, 시크릿 스캐닝이 켜진 저장소에만 적용됩니다 |
| 범위 | **기능을 켠 뒤 완료된 실행만** 스캔. 과거 로그는 소급 스캔하지 않습니다 |
| 패턴 | 지원 프로바이더 패턴만. **범용(generic) 패턴·커스텀 패턴·AI 탐지 시크릿은 제외** |
| 상한 | 비공개·내부 저장소는 **워크플로당 시크릿 유형별 최대 10건**(닫힌 알림도 포함). 공개 저장소에는 이 상한이 없습니다 |

### 기존 마스킹이 가리는 것 (모든 사용자, 플랜 무관)

Actions는 로그를 저장하기 전에 다음을 가립니다. 여기 걸린 값은 알림을 만들지 않습니다.

| 프로바이더 | 이미 마스킹되는 예 |
| --- | --- |
| GitHub | 40자 classic PAT, 93자 fine-grained PAT |
| Azure | 식별 가능한 Storage·Cosmos DB 키 |
| npm | 36자 접미사가 붙은 `npm_` 토큰 |
| NuGet | `oy2` API 키 |

그 외에 잡에 전달된 시크릿, `GITHUB_TOKEN`, `add-mask`로 가린 값도 마스킹됩니다. **API 응답에서 받은 토큰, 빌드 산출물에 박힌 키**처럼 마스킹이 모르는 값은 그대로 남습니다.

---

## 3. 두 기능은 대체 관계가 아닙니다

| | `gh secure` | Actions 로그 스캐닝 |
| --- | --- | --- |
| 대상 | 저장소 설정 | 워크플로 실행 로그 |
| 탐지 시점 | 설정을 켠 뒤부터 (지속) | 실행 **완료 후** |
| 놓치는 것 | 런타임에 찍힌 값, 이미 유출된 히스토리 | 커밋된 코드, 과거 로그, 범용·커스텀 패턴 |
| 요금 | 무료(공개 저장소) | Enterprise Cloud + SP/GHAS |
| 기본값 | 꺼져 있음 | 꺼져 있음 |
| 자동 조치 | 설정만 변경 | 알림만 생성 |

커밋된 시크릿은 secret scanning·push protection이, 커밋되지 않고 로그에만 찍힌 값은 Actions 로그 스캐닝이 봅니다. 둘 다 **사람이 로테이션하는 것**을 전제로 합니다.

---

## 4. 실무 체크리스트

1. **현재 상태부터**: `gh secure status` — 아무것도 바꾸지 않고 5개 설정 상태만 봅니다.
2. **바꿀 목록 확인**: `gh secure --yes --dry-run` 후 조직 정책 소유자와 합의합니다. 기본 모드는 실제로 설정을 바꿉니다.
3. **브랜치 보호 충돌 확인**: 기본 브랜치에 직접 push하는 릴리스·봇 워크플로가 있는지 먼저 봅니다(있으면 PR 필수 규칙이 깨집니다).
4. **로그 알림 확인**: 시크릿 스캐닝 알림에서 `location:actions-logs` 로 필터. Enterprise 고객이면 정책이 켜져 있는지 먼저 봅니다.
5. **노출된 값 처리**: 알림이 가리키는 자격증명을 폐기·로테이션하고 같은 워크플로의 다른 실행도 확인합니다.
6. **런타임 토큰 가리기**: 마스킹이 모르는 값은 출력 전에 `::add-mask::`로 가립니다.
7. **SECURITY.md와 `permissions:`** 는 `gh secure`가 해주지 않습니다. 직접 추가하고 워크플로 권한을 최소화합니다.

```yaml
# 워크플로에서 런타임 토큰을 가리는 예
- run: |
    TOKEN=$(curl -s "$API" | jq -r .token)
    echo "::add-mask::$TOKEN"
```

---

## 5. 점검 스크립트

`check_gh_secure_readiness.sh` — 읽기 전용입니다(GET/status 조회만, 설정·코드 변경 없음, 토큰 값을 출력하지 않음).

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-gh-secure-actions-log-scanning-2026-12/check_gh_secure_readiness.sh
bash check_gh_secure_readiness.sh --self-test      # 판정 로직 5건
bash check_gh_secure_readiness.sh --repo owner/repo
bash check_gh_secure_readiness.sh --dir .          # .github/workflows 패턴 스캔
```

검사 항목:

- `gh` 설치·로그인, `gh-secure` 확장 설치 여부
- (확장이 있으면) `gh secure status` 출력
- secret scanning / push protection / Dependabot security updates 상태
- private vulnerability reporting, 브랜치 보호, rulesets 개수
- `.github/workflows`에서: `secrets.*`를 직접 출력하는 줄, `set -x`, `::add-mask::` 사용, `permissions:` 블록

종료 코드: `0` 모두 확인, `1` 손볼 항목 있음, `2` 확인 불가 항목 있음.

**확인하지 못한 것**: 개별 저장소의 "Actions 워크플로 로그 스캐닝" 정책 상태를 읽는 공개 API는 확인하지 못했습니다(`[미확인]`). 엔터프라이즈 설정에서 직접 확인해야 합니다.

---

## 참고

- GitHub Blog, "Secure your repository in two minutes with gh secure" (2026-12-08, Xavier René-Corail) — https://blog.github.com/security/secure-your-repository-in-two-minutes-gh-secure/
- GitHub Changelog, "Secret scanning for GitHub Actions workflow logs is generally available" (2026-12-08) — https://blog.github.com/changelog/2026-12-08-secret-scanning-alerts-for-github-actions-workflow-logs/
- `GitHubSecurityLab/gh-secure` README·플래그·특징 이름 (MIT) — https://github.com/GitHubSecurityLab/gh-secure
- Help Net Security, "GitHub repository security gaps close in one pass with gh secure" (2026-12-09)
- Kyberkit, "gh secure: GitHub turns on repo protections in one command" (2026-12-09) — 2차 정리(브랜치 보호가 자동화를 깨뜨릴 수 있다는 주의 포함)
- Azeem Hassni, "GitHub secret scanning now checks your Actions workflow logs" (2026-12-09) — 프리뷰가 11월에 시작됐다는 2차 서술

가격·플랜·기능 범위는 GitHub이 바꿀 수 있습니다. 적용 전에 위 1차 문서의 최신 내용을 확인하세요.
