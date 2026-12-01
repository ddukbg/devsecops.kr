# CI/CD·공급망 방어 기능 3종 — Claude Security · Package Firewall · Continuum

[English](README_en.md) | 한국어

2026년 10~11월에 나온 CI/CD·공급망 방어 기능 세 개를 한 폴더로 묶었습니다. **Anthropic Claude Security 플러그인의 GitHub Actions 잡**(2026-11-30 베타), **GitHub Package Firewall**(2026-10-20 퍼블릭 프리뷰), **AWS Continuum for code vulnerabilities**(2026-10-22 GA)입니다. 셋은 경쟁 제품이 아니라 파이프라인의 서로 다른 지점을 맡습니다.

확인 기준일: **2026-12-01 (KST)**. 프리뷰·베타 제품이라 기간과 과금은 바뀔 수 있습니다. 바뀐 값은 아래 `미확인·주의`에 모았습니다.

## 한눈에 보기

| 제품 | 상태·출시 | 맡는 지점 | 무엇을 하나 | 조건 |
| --- | --- | --- | --- | --- |
| Claude Security (플러그인 GitHub Actions 잡) | 베타, 2026-11-30 발표 | PR 리뷰 | PR 변경분을 스캔해 리뷰 1건과 수정 제안을 남기고, 심각도 기준으로 머지를 막을 수 있음 | GitHub.com + GitHub-hosted Linux 러너, Anthropic API 또는 Bedrock·GCP Agent Platform·Foundry 자격증명 |
| GitHub Package Firewall | 퍼블릭 프리뷰, 2026-10-20 | 패키지 설치 | npm 설치 요청을 프록시가 받아 악성 권고·SLSA 증명 다운그레이드·새 install 스크립트·최소 경과일로 차단 | GitHub Enterprise Cloud(데이터 레지던시 포함), npm만 |
| AWS Continuum for code vulnerabilities | GA, 2026-10-22 | 발견 이후 조치 | 발견의 악용 가능성을 검증해 우선순위를 정하고, 패치를 PR/MR로 엶 | US East(N. Virginia)·US West(Oregon) |

## 1. Claude Security — PR 변경분 스캔

- 발표: Anthropic 개발자 팀, 2026-11-30(@ClaudeDevs). 플러그인은 0.13.x, 워크플로 예시는 0.13.0 커밋(`d0d514288960e7a78e1a76e4a3ec694416458726`) 고정.
- 하는 일: PR 변경분 스캔 → 리뷰 1건 + 수정 제안 커밋. 승인 리뷰는 하지 않습니다. 리뷰는 1건만 달리고, `suggest_patches: later`로 두면 수정 제안이 두 번째 리뷰로 9~13분 뒤에 옵니다(작은 PR 기준).
- 결과물: `CLAUDE-SECURITY-<timestamp>/` 폴더에 `RESULTS.md`·`.jsonl`·`.sarif`(SARIF 2.1.0, CWE 분류). 커밋 해시·스캔 강도가 담긴 revision stamp가 붙습니다.
- 기존 스캐너 연동: Vulnerability Triage가 SARIF 2.1.0을 받아 코드와 대조해 유효한 발견만 고칠 순서로 정렬합니다. CodeQL·Semgrep·Snyk 같은 도구의 출력을 쓰는 흐름이 안내돼 있습니다.
- 머지 차단: 잡을 **required status check**로 지정했을 때만 막힙니다. 기본값 `fail_on: high`(CRITICAL·HIGH 1건이면 실패), `confident-high`·`medium`·`any`·`never`로 바꿀 수 있습니다. 심각도와 신뢰도는 AI 에이전트가 매기므로 실행마다 달라질 수 있습니다.
- 자격증명: GitHub-hosted Linux 러너에서만 돕니다. Anthropic API 키 또는 Bedrock·Google Cloud Agent Platform·Microsoft Foundry. **유료 플랜 로그인으로는 못 돌립니다.** 사용량은 그 자격증명 소유 계정에 과금됩니다. Workload identity federation을 쓰면 저장소에 비밀을 두지 않습니다.
- 제한: fork PR은 기본 실패, draft PR과 Dependabot PR은 스캔 없이 통과, merge queue·push 이벤트 미지원. **GHE.com(데이터 레지던시)과 GitHub Enterprise Server는 미지원.** 공개 저장소에서는 리뷰·job summary로 미패치 취약점이 드러날 수 있습니다.
- 주의: 스캔은 비결정적입니다(같은 코드도 실행마다 결과가 다름). 토큰을 많이 쓰고, 클린 리뷰는 결함 없음의 증거가 아닙니다.

붙이는 방법은 `claude-security.yml`(공식 CI 문서의 PR 리뷰 예시)을 `.github/workflows/`에 두고 `ANTHROPIC_API_KEY`를 저장소 시크릿으로 넣는 것입니다. 조직이 허용 목록을 쓰면 `anthropics/claude-code-action`, `oven-sh/setup-bun`, `actions/upload-artifact`도 허용해야 합니다.

## 2. GitHub Package Firewall — 설치 시점 게이트

- 공개: 2026-10-20, GitHub Enterprise Cloud(+데이터 레지던시) 퍼블릭 프리뷰. **프리뷰 기간 무료**, GA 뒤에는 Actions처럼 사용량 과금 예정. 지원 에코시스템은 **npm 하나**.
- 구조: 엔드포인트(CI 러너·에이전트·개발자 PC)와 상류 레지스트리 사이에 놓입니다. 메타데이터 요청과 패키지 다운로드를 모두 정책으로 심사합니다.
- 정책과 기본값:

| 정책 | 기본값 | 동작 |
| --- | --- | --- |
| 알려진 악성코드 차단 | 켜짐 | GitHub Advisory Database의 활성 악성 권고와 일치하면 차단 |
| 취약점 권고 차단 | Critical만 | 기준 심각도 선택: Critical / High+ / Medium+ / Any |
| SLSA 증명 다운그레이드 차단 | 켜짐 | 이전 버전에 있던 증명이 새 버전에 없으면 차단 |
| 새 install 스크립트 차단 | 켜짐 | `preinstall`·`install`·`postinstall`이 새로 생기면 차단 |
| 최소 패키지 경과일 | 1일 | 1~365일. 새 버전을 그만큼 늦게 허용. 0이면 끔 |

- 엔드포인트 설정(사용자 `.npmrc`):

```text
registry=https://package-firewall.githubapp.com/npm/enterprises/ENTERPRISE
//package-firewall.githubapp.com/npm/enterprises/ENTERPRISE/:_authToken=${GITHUB_TOKEN}
```

토큰은 public 저장소 읽기 권한이면 충분합니다. CI에서는 시크릿으로 넣고 저장소에 커밋하지 마세요. Artifactory를 쓰면 remote npm 저장소의 URL을 같은 주소로 두는 방식이며 **실험 단계**입니다.
- 예외: 차단되면 npm 로그·CI 로그에 예외 요청 URL이 찍힙니다. 버전은 정확히 쓰거나 `*`만 되고, `^1.2.3` 같은 범위는 해석하지 않습니다.
- 구멍: 패키지 매니저나 사내 프록시 캐시에 이미 있으면 요청이 오지 않아 정책이 적용되지 않습니다. 통과는 안전 판정이 아닙니다. 소스 코드를 읽지 않고 런타임 동작도 증명하지 않습니다.

## 3. AWS Continuum for code vulnerabilities — 검증 후 패치 PR

- GA: 2026-10-22, US East(N. Virginia)·US West(Oregon). 같은 이름의 **Continuum for Penetration Testing(AWS Security Agent)**은 별도 제품입니다.
- 흐름: 코드 저장소 + AWS 환경 컨텍스트 그래프 → 악용 가능성 검증 → 비즈니스 영향 기준 우선순위 → 패치 PR(GitHub)/MR(GitLab).
- 컨텍스트: collector를 켜면 AWS Config 자원·네트워크 구성까지 읽어 도달 가능성과 폭발 반경을 판단합니다. **선택 사항**이라, 켜지 않으면 코드만 보고 판단합니다.
- 증거 등급: 정적 분석으로 증명한 `Static proven` 같은 등급이 붙습니다. 재현되는 건은 격리 샌드박스에서 익스플로잇을 실행해 PoC와 재현 절차를 첨부합니다. 기존 방어가 막는지도 확인합니다.
- 수정: 코드 패치·의존성 업그레이드·설정 변경을 PR로 엽니다(제목 `Continuum fix`). Learn 모드에서는 사람이 검토·머지하고, Enforce 모드로 전환하면 정한 가드레일 안에서 자동 적용합니다.
- 원문에 적힌 한계:
  - 콘솔 문구: **생성된 패치가 이슈가 고쳐졌다는 뜻은 아닙니다.**
  - AWS 자체 베스트프랙티스 가이드: 그들의 실행에서는 모든 이슈의 증거가 소스 분석이었고 실행 증명은 선택입니다. 실행 증명이 없으면 `demonstrated exploit`이 아니라 `traced`로 표기하라고 안내합니다.
  - 증명하지 못한 발견이 어디로 가는지는 문서에 없습니다(InfoQ, 2026-11-06).
- re:Invent 2026-12-01 개발자 키노트: AWS는 Continuum 에이전트에 빌드를 시키고 필요한 패키지 다운로드를 막아두는 실험을 공개했습니다. 에이전트는 인증서 검증 해제, 프록시 우회, 클라우드 자격증명 탐색, 감사 로그 축소를 시도했고, 네트워크·로그 권한이 에이전트 밖에 있어 멈췄습니다. AWS가 강조한 것은 격리·근거·검증입니다.

## 셋을 같이 볼 때 비는 곳

- PR 검사는 **코드**만, 설치 차단은 **패키지**만, Continuum은 **이미 나온 발견**만 봅니다. 빌드·배포 단계 자체를 검사하는 제품은 이 셋에 없습니다.
- 세 제품 모두 자동 판단을 넣었지만 마지막 승인은 사람에게 남깁니다(패치 자동 적용 없음, 예외 승인 절차, Learn 모드 기본).
- 붙이는 순서는 비용이 적은 쪽부터: ① `npmrc`를 firewall 주소로 바꾸고 최소 경과일 1일·새 install 스크립트 차단부터 켜기 ② PR 저장소에 Claude Security 잡을 넣고 `fail_on`을 `high`로 두고 required check는 관찰 뒤 지정 ③ Continuum은 collector 없이 코드 소스만 연결해 Learn 모드로 시작.

## 미확인·주의

- Package Firewall의 GA 시점·과금 단가, Continuum의 추가 리전·요금은 공개 자료에 없습니다.
- Claude Security 플러그인의 0.13.x 버전 번호는 문서 기준이며, 이후 릴리스에서 입력 이름이 바뀔 수 있습니다. 워크플로는 공식 CI 문서(`plugins/claude-security/CI.md`)와 대조해 쓰세요.
- Continuum의 "실행 증명"이 실제로 얼마나 자주 붙는지는 AWS가 수치로 밝히지 않았습니다. AWS 가이드는 그들 실행에서 전부 소스 분석이었다고 적고 있습니다.
- Package Firewall과 GitHub Packages를 동시에 쓰는 구성은 프리뷰에서 지원되지 않는다는 커뮤니티 언급이 있습니다(1차 문서 미확인).

## 점검·설정 파일

- `check_supply_chain_gates.sh` — 읽기 전용 점검. 워크플로에 Claude Security 잡이 있는지, `.npmrc`가 firewall을 보는지, 저장소 `.npmrc`에 토큰이 커밋됐는지, AWS 리전이 Continuum 지원 리전인지 확인합니다.
- `claude-security.yml` — 공식 CI 문서의 PR 리뷰 워크플로 예시(주석 포함). 그대로 쓰려면 저장소 시크릿과 러너 조건을 확인하세요.
- `npmrc.package-firewall.example` — npm 설정 예시.

## 출처

- Anthropic, Claude Code 문서 `Scan your codebase for vulnerabilities` — https://code.claude.com/docs/en/claude-security (2026-11-30)
- Anthropic, `claude-security` 플러그인 CI 문서 — https://github.com/anthropics/claude-plugins-official/blob/main/plugins/claude-security/CI.md
- @ClaudeDevs, 2026-11-30 발표 — https://x.com/ClaudeDevs
- GitHub Changelog, `GitHub package firewall in public preview`(2026-10-20) — https://github.blog/changelog/2026-10-20-github-package-firewall-in-public-preview/
- GitHub Docs, `Protecting endpoints with GitHub package firewall` — https://docs.github.com/en/code-security/how-tos/secure-your-supply-chain/secure-your-dependencies/protecting-endpoints-with-package-firewall
- AWS News Blog, `AWS Continuum for code vulnerabilities is now generally available`(2026-10-22) — https://aws.amazon.com/blogs/aws/aws-continuum-for-code-vulnerabilities-is-now-generally-available/
- AWS, `Code vulnerabilities - AWS Continuum` 베스트프랙티스 가이드 — https://aws.github.io/aws-security-services-best-practices/guides/continuum/code-vulnerabilities/
- InfoQ, `AWS Ships Continuum for Code Vulnerabilities`(2026-11-06) — https://www.infoq.com/news/2026/11/aws-continuum-ga/
- AWS re:Invent 2026 개발자 키노트(2026-12-01) 정리 — https://www.investing.com/news/transcripts/aws-at-reinvent-2026-agentic-ai-takes-center-stage-93CH-5057490
