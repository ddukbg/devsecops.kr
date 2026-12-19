# 가짜 면접 코딩 과제 — 1Password 24분 침해 · 바이낸스 CITA Lab 8.5조 탈취

[한국어](README.md) | [English](README_en.md)

2026년 11~12월에 공개된 두 사고는 출발점이 같습니다. **가짜 리크루터가 보낸 "라이브 코딩 과제" 저장소를 개발자 PC에서 실행하게 만든 것**입니다. 1Password는 개인 PC에서 시작된 악성코드가 열려 있던 SSH 연결을 타고 사내 Linux 기기로 넘어가 GitHub 토큰·App 개인키를 빼냈고, 악성 릴리스 태그 하나가 PR 리뷰를 건너뛰고 운영 백엔드에 배포되어 **24분간 라이브**로 돌았습니다. 바이낸스에서는 북한 TraderTraitor가 세운 가짜 스타트업 **CITA Lab**의 면접 코딩 과제가 지갑팀 엔지니어 2명의 PC를 거쳐 **$6.3B(약 8.5조 원)** 탈취로 이어졌다고 보도됐습니다.

> 이 문서는 2026-12-19 14:05 KST에 공개 원문을 직접 확인해 정리했습니다. 공격자의 악성코드는 분석하지 않았고, 공개된 보고서·수사 당국 발표·언론 보도만 근거로 씁니다.

## 한눈에

| 항목 | 1Password | 바이낸스 (CITA Lab) |
| --- | --- | --- |
| 공개 | 2026-12-17 · 1Password 공식 블로그(원인·조치) + 기술 분석 | 2026-12-17 FBI PSA I-121726-PSA · 12-18 The Record · 12-19 Bloomberg |
| 시작 | 11월 초 LinkedIn "리크루터" → **11/14 개인 PC**에서 라이브 코딩 과제 실행 | 9월 MaiMai(중국 구직 사이트) 접근 → Telegram 2차 면접 뒤 **코딩 과제** |
| 다음 단계 | 열려 있던 **SSH 연결**로 사내 Linux 기기(보안 툴 일부 미설치) → GitHub CLI OAuth 토큰 탈취 | 업무 PC의 악성코드 → 사내 **AI 코딩 보조 도구** → 지갑팀 엔지니어 2명 덮침 |
| 끝 | 미보호 브랜치 `audit-*`에서 워크플로 덮어쓰기 → GitHub App 개인키 3개 → `release/2026.11.19.dump-git` 태그가 **운영 자동 배포** | 10/20 지갑팀 2명 침투 → 10/29 지갑 서명 서비스에서 **1시간 안에 $6.3B** 탈취 |
| 피해 | 미국(`1Password.com`) 일부 회원 레코드 유출 · **볼트 데이터·Secret Key·`.ca`/`.eu` 미유출** | 약 8.5조 원(최대 규모 가상자산 탈취) · 북한은 부인 |
| 한 줄 | **악성 배포 후 24분 만에 롤백** | **가짜 채용 → 사내 AI 도구 → 지갑** |

## 1Password — 무슨 일이 있었나

1Password 공식 기술 분석(`Technical analysis of the November 2026 security incident`, 2026-12-17)의 단계와 시각(UTC)입니다.

| 시각 (UTC) | 단계 | 사건 |
| --- | --- | --- |
| 11/14 | Zero | 가짜 리크루터의 "live coding challenge" 저장소를 **개인 PC**에서 실행 → 악성코드 감염 |
| 11/14–17 | Zero | 열려 있던 **SSH 연결**로 사내 Linux 기기(보안 툴 일부 미설치) 침투 → GitHub CLI OAuth 토큰 탈취 (스코프 `gist`, `read:org`, `read:packages`, `repo`, `workflow`) |
| 11/17 20:35:39 | One | 탈취한 토큰 첫 사용 · `45[.]155[.]39[.]82` · User-Agent `credential-audit/1.0` · **9분 만에 첫 저장소 클론** |
| 11/19 04:23 | Two | 저장소에 하드코딩된 AWS 키 테스트(비프로덕션 버킷 목록 조회만 가능) |
| 11/19 12:31–13:31 | Three | 레포별 ruleset·시크릿 이름을 훑어 **보호되지 않은 브랜치·태그 경로**를 먼저 찾음 |
| 11/19 13:40:28 | Four | 미보호 브랜치 `audit-<repo>-<number>` 생성, 워크플로를 덮어써 시크릿을 **인코딩해 로그로 출력**(GitHub 시크릿 마스킹은 인코딩 값을 못 잡음) |
| 11/19 13:40:41 | Six | `release/2026.11.19.dump-git` 태그 푸시(작성자 `dump-bot <dump-bot@localhost>`) → **PR 리뷰 없이** 운영 백엔드 자동 배포 |
| 11/19 13:46:49 | Six | 첫 배포 라이브 · 21분 사이 5회 푸시, 3회 배포 성공 · 테스트 스텝은 워크플로 재작성으로 제거 |
| 11/19 13:53 | Seven | 서비스 안에서 DB 덤프 → 고객 첨부 버킷에 청크 저장 → CDN 서명 링크(`f.1passwordusercontent.com`)로 내려받음 |
| 11/19 14:11 | Eight | **라이브 24분 만에 롤백**(24분 중 4분은 CDN 전파) · CD 도구 정지 · App 재활성화 11회 시도는 차단 |
| 11/20–11/26 | Nine | 삭제된 경로·회전된 자격증명 재시도 · User-Agent `OpenCode/1.0.0`, `OpenCode-User/1.0` · 마지막 흔적 11/26 13:58:41 |

### 가져간 것과 안 가져간 것

- **가져간 것**: `users`·`file_references` 테이블의 일부 행 — 이름·이메일·언어 설정, 내부 식별자·계정 메타데이터·타임스탬프, 사용자 상태·유형·권한·환경설정, **SRP 검증자·파라미터·공개키**, Secret Key의 비밀 아닌 형식·식별자 앞부분, 일부 초대·복구 이메일 토큰, 파일 참조 메타데이터, 비공개 저장소 소스 코드.
- **안 가져간 것**: 볼트 데이터와 그 안의 항목, **Secret Key**, Account Password·Device Key(서버가 애초에 갖고 있지 않음). 캐나다(1Password.ca)·유럽(1Password.eu)은 별도 인프라라 영향 없음. 1Password는 침해된 백엔드 서비스가 단일 서비스였고 앱·브라우저 확장·고객 데이터를 바꾸지 않았으며, CrowdStrike가 조사·격리·조치를 검증 중이라고 밝혔습니다(반대 증거 없음).
- **유출 데이터의 위험도**: 1Password는 "다운로드된 데이터만으로 계정이나 볼트에 접근할 수 없다"고 결론 내렸습니다. SRP 검증자는 단방향이고, 초대·복구 링크는 별도 이메일 확인 코드가 있어야 완료됩니다. 다만 확인 코드를 6자리 숫자에서 **10자리 영숫자**로 올렸습니다.

### 1Password가 꼽은 원인 3가지

1. **개인 기기 → 회사 기기 경로**: 개인 PC에서 시작한 원격 세션이 사내 Linux 기기로 들어올 수 있었고, 그 기기는 전체 보안 툴이 깔려 있지 않았습니다.
2. **리뷰 없는 코드 배포**: 조직·레포 Ruleset의 **태그 보호 공백**으로 공격자가 직접 만든 커밋에 `release/...` 태그를 붙여 배포 파이프라인을 탔습니다. 원래는 PR 리뷰 승인이 배포의 신뢰 경계였습니다.
3. **리뷰되지 않은 브랜치의 시크릿 접근**: 브랜치 보호는 `main`·release 브랜치에만 있었고, repository secrets는 어떤 브랜치의 워크플로든 읽을 수 있었습니다. 인코딩해 로그로 출력하면 시크릿 마스킹을 우회했습니다. GitHub CLI 토큰은 기기 바인딩 없이 어디서나 쓸 수 있었습니다.

### 1Password가 바꾼 것

- 사내 기기로 들어오는 **인바운드 원격 접속 기술 차단**(정책이던 것을 기술로 강제).
- 전체 보안 툴을 갖춘 Linux 기기만 민감 리소스 접근 허용, **사내 Linux 기기 단계적 폐지**.
- **승인된 릴리스 자동화만 태그 생성**, 모든 변경은 PR 승인 필수, 리뷰된 코드에만 작업별 배포 자격증명 발급.
- 광범위한 CI 역할 삭제, 장기 릴리스 토큰을 보호된 환경으로 이동, 감지 규칙 강화, 복구·초대 코드 10자리 영숫자.

## 바이낸스 — CITA Lab 가짜 스타트업

- **FBI PSA I-121726-PSA(2026-12-17)**: 북한 TraderTraitor가 **2026년 7월 말부터** 가짜 회사 `CITA Lab`을 운영했습니다. CITA Lab은 블록체인 인프라 회사로 보였고 LinkedIn·Job3.co·Medium·dejob.ai·bebee·jooble·X·Facebook에 구인 공고를 냈습니다. 리크루터는 LinkedIn과 중국 구직 사이트 **Maimai**로 블록체인·가상자산 기업 DevOps 직원에게 접근해 **"skills test" 또는 "code review test"** 를 요구하고 `git.citalab[.]com`·`git.citalab[.]net` 저장소를 클론·실행하게 했습니다. FBI가 밝힌 도메인은 `citalab[.]com`·`git.citalab[.]com`·`citalab[.]net`·`git.citalab[.]net`입니다. 2026년 10월 인프라는 내려갔습니다.
- **Bloomberg / Business Standard(2026-12-19)**: CITA Lab은 싱가포르 소재·2026년 4월 설립이라고 주장했지만 싱가포르 법인 등록부에 없었고, 홈페이지에 적힌 주소는 45년 된 공공주택 단지였습니다. 실제 리크루터를 **USDT로** 고용해 바이낸스 엔지니어에게 접근하게 했습니다. 9월 Maimai로 접근 → 1차 인터뷰 → CITA Lab CEO를 자칭하는 인물과 **Telegram** 2차 면접 → 마지막에 코딩 과제 → CITA Lab 사이트에서 코드를 복사하는 과정에서 악성코드 감염. Binance 대변인은 CITA Lab이 해당 직원을 노린 회사였다는 조사 결과를 확인했습니다. FBI PSA 자체는 바이낸스를 이름으로 지목하지 않았고, 북한은 해킹을 부인했습니다.
- **바이낸스 사후 보고서(2026-11-03, The Register·StepSecurity 등 보도)**: 6월 지갑 DevOps 엔지니어 A가 AI 코딩 도구를 찾다가 변조된 Homebrew 설치를 받았습니다(당시 탐지·기기 교체·자격증명 회전). 9월 엔지니어 B가 정상 구직 플랫폼에서 "프로젝트 디렉터"의 접근을 받아 가짜 HR 영상 통화·"CEO"와의 채팅 인터뷰 끝에 **업무 PC**에서 코딩 과제 저장소를 내려받았고, 설치 과정에서 악성코드가 실행되어 `pyenv`가 바뀌었습니다. 10월 20일 공격자는 B의 PC와 사내 AI 코딩 보조 도구(GitHub Copilot 계열, **바이낸스 CI/CD팀이 개발**)를 이용해 지갑팀 엔지니어 A·C의 PC를 장악했고, 그중 A의 PC에 있던 **컨테이너 배포 권한 토큰**을 찾아냈습니다. 10월 29일 17:15~19:56 UTC 사이 C의 PC에서 A의 자격증명으로 컨테이너를 배포·스크립트를 실행해 내부 지갑 서명 서비스로 정상 출금 절차 밖의 거래를 일으켰습니다. **9일 뒤 1시간 안에 $6.3B**가 빠져나갔고, 바이낸스는 2026년에만 북한 연계로 의심되는 시도 **57건**을 차단했다고 밝혔습니다.

> 바이낸스 사후 보고서는 사내 AI 도구가 어떻게 다른 직원 PC에 접근했는지 구체적으로 설명하지 않았고, 소프트웨어 제로데이·프롬프트 인젝션·MCP 익스플로잇은 확인되지 않았습니다(Bloomberg 인용). "AI가 스스로 해킹했다"기보다 **개발자 PC에 상주한 AI 도구와 자격증명을 공격자가 이용했다**고 읽는 게 현재 근거에 맞습니다.

## 왜 통했나 — 개발자 PC의 3가지 구멍

1. **개인 PC ↔ 사내 기기 원격 연결**: 개인 기기에서 실행한 코드가 회사 기기로 이어지는 통로. FBI도 회사·개인 기기에서 출처 모를 저장소를 클론·실행하지 말고, 필요하면 격리 환경을 쓰라고 권고합니다.
2. **기기 바인딩 없는 장기 토큰**: GitHub CLI OAuth 토큰은 복사되면 어느 네트워크에서나 쓸 수 있었습니다. 사내 AI 도구의 접근 토큰·컨테이너 배포 토큰도 개발자 PC에 있었습니다.
3. **PR 리뷰를 건너뛰는 릴리스 태그 자동화**: 브랜치 보호가 `main`·release에만 있고, 태그 보호가 느슨하면 누구나 만든 커밋에 `release/...` 태그를 붙여 배포할 수 있습니다. 워크플로가 브랜치 보호 밖에서도 repository secrets를 읽는 것도 같은 구멍입니다.

## 3분 점검

### 저장소에서 자동 점검

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/85_fake_interview_coding_trap_dec2026/check_dev_release_isolation.sh
bash -n check_dev_release_isolation.sh
bash check_dev_release_isolation.sh --self-test        # 23건
bash check_dev_release_isolation.sh --dir .            # 이 저장소 점검
bash check_dev_release_isolation.sh --dir . --json     # 기계 판독
```

이 스크립트는 읽기 전용으로 다음을 봅니다: `~/.ssh/config`의 `RemoteForward`·`AllowTcpForwarding yes`·`GatewayPorts yes`·`ForwardAgent yes`, 저장소 안의 개인키 파일(`id_rsa`·`*.pem`·`*.key` 등)과 PEM 키 블록·토큰 유사 문자열, `.github/workflows/*.yml`의 `pull_request_target`·`permissions: write-all`·태그/릴리스 트리거 + `secrets.`·`environment:` 게이트·시크릿 로그 출력 패턴.

### GitHub에서 직접 확인

```bash
gh auth status                                           # 토큰 스코프·만료 확인
gh api repos/{owner}/{repo}/rulesets                     # 태그·브랜치 Ruleset
gh api orgs/{org}/rulesets                               # 조직 차원 Ruleset
gh api repos/{owner}/{repo}/actions/permissions          # Actions 권한
gh api repos/{owner}/{repo}/environments                 # 승인 게이트
```

- 릴리스 태그(`release/*`)는 **승인된 릴리스 자동화만 생성**하게 제한하고, 태그로 배포되는 워크플로는 PR 승인·Environment 승인을 거치게 합니다.
- 시크릿은 **Environment(required reviewers)** 안에만 두고, 브랜치 보호 밖 워크플로가 repository secrets를 못 읽게 합니다.
- `pull_request_target`은 신뢰할 수 없는 PR 코드에 시크릿이 닿지 않게 확인합니다.
- OAuth·PAT는 스코프를 줄이고 만료를 짧게 합니다. 장기 토큰을 쓰는 자동화는 OIDC 단기 자격증명·기기 바인딩·SSO 정책으로 바꿉니다.
- 외부 코딩 과제·출처 모를 저장소는 **일회용 VM·DevContainer·Codespaces**에서만 실행하고 폐기합니다. 개인 기기에서 사내 기기로 들어오는 SSH·원격 접속은 차단합니다.
- 과제를 내는 회사가 실제로 있는지 — 법인 등록부, 도메인 WHOIS(생성일), 독립된 경로의 연락처 — 를 여러 경로로 확인합니다.

### 이미 의심된다면 — 1Password가 공개한 흔적

- IP `45[.]155[.]39[.]82`, User-Agent `credential-audit/1.0`·`repo-inventory/1.0`·`repository-audit-readonly`·`dump-assessment`·`offline-dump-downloader`·`OpenCode/1.0.0`·`OpenCode-User/1.0`
- 브랜치 `audit-{repo}-{number}` / `audit-identity-{repo}-{number}`, 태그 `release/{YYYY.MM.DD}.dump-git`, 커밋 작성자 `dump-bot <dump-bot@localhost>`, 파일 `offline.go`
- 추가된 경로 `/api/v2/template/default/offline`, `/offline/table?table={table}`, AssumeRole 세션 이름 `read-only-inventory`

## 확인·미확인

**확인(공식 문서·수사 당국 발표·주요 보도 직접 조회)**
- 1Password 사고 단계·시각·유출 항목·조치: 1Password 공식 블로그 2편(2026-12-17).
- CITA Lab 위장·도메인·수법·권고: FBI IC3 PSA I-121726-PSA(2026-12-17).
- CITA Lab–바이낸스 연결, 리크루터 USDT 지급, Telegram 면접, $6.3B: Bloomberg(2026-12-19, Business Standard 게재)와 Binance 대변인 확인.
- 바이낸스 6~10월 단계(변조 Homebrew·`pyenv` 치환·사내 AI 코딩 도구·지갑팀 2명·10/29 17:15~19:56 UTC): Binance 사후 보고서(2026-11-03)를 인용한 The Register·StepSecurity·Poisoned Pipeline 정리.

**미확인·주의**
- CITA Lab이 바이낸스를 노렸다는 FBI PSA의 직접 지목은 없습니다(FBI PSA는 가상자산·블록체인 기업 DevOps 일반을 대상으로 씁니다). 연결은 Bloomberg·Binance 조사 결과를 근거로 합니다.
- 바이낸스 사내 AI 도구의 정확한 이름·권한·접근 방식, 해킹에 AI가 어느 정도 자율적으로 관여했는지는 공개되지 않았습니다.
- 1Password의 "볼트·Secret Key 미유출"은 1Password 조사·CrowdStrike 검증(진행 중, 반대 증거 없음) 기준입니다.
- 유출 규모(1Password 회원 수, 바이낸스 자금 동결·회수 규모)는 이 문서에서 다루지 않았습니다.

## 읽기 전용 점검 스크립트

`check_dev_release_isolation.sh` — SSH 설정·개인키·토큰 노출, 워크플로의 태그 배포·시크릿·권한·`pull_request_target` 위험을 점검합니다. `--self-test` 23건, `--dir`, `--json`, `--help`. 아무 파일도 수정하지 않습니다.

## 관련 기사 (뉴스픽 파트너스)

- 이데일리 2026-12-19 「이직 면접서 코딩 과제 풀었더니…北에 8.5조 털린 바이낸스」 — https://im.newspic.kr/tuX8lWP
- [안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

## 출처

- 1Password, *November 2026 security incident: Root cause and remediation* (2026-12-17) — https://1password.com/blog/security-incident-root-cause-remediation-nov-2026
- 1Password, *Technical analysis of the November 2026 security incident* (2026-12-17) — https://1password.com/blog/security-incident-technical-analysis-nov-2026
- FBI IC3, *North Korean TraderTraitor Operated Fictitious Company "CITA Lab" to Target Blockchain and Cryptocurrency Company DevOps Employees*, PSA I-121726-PSA (2026-12-17) — https://www.ic3.gov/PSA/2026/PSA261217
- The Record, *FBI warns of fake 'CITA Lab' company operating as North Korean front for blockchain attacks* (2026-12-18) — https://therecord.media/fbi-warns-of-fake-cita-lab-company-operating-as-north-korean-front
- Bloomberg (Business Standard 게재), *Fake startup CITA Lab linked to record $6.3 billion Binance crypto heist* (2026-12-19) — https://www.business-standard.com/markets/cryptocurrency/fake-startup-cita-lab-linked-to-record-6-3-billion-binance-crypto-heist-126121900091_1.html
- The Register, *North Korean fake job interview led to $6.3B Binance heist* (2026-11-03) — https://www.theregister.com/security/2026/11/03/north-korean-fake-job-interview-led-to-63b-binance-heist/5307398
- StepSecurity, *Binance's $6.34 Billion Hack: Developer Machines, AI Tooling, and Wallet Signing* (2026-10-30) — https://www.stepsecurity.io/blog/binance-hack-developer-machine-security

## 카드뉴스 원본

- `slides/` — 1080×1350 7장(1·3번 MP4 포함) + `threads_cover.png`
- `caption.txt` — 인스타그램 캡션(395자)
- `threads.txt` — Threads 3타래 원고
