# 성탄 연휴 오픈소스 CI 봇·PyPI 공급망 연쇄 침해 — Eclipse Adoptium(Temurin JDK) · pymilvus 3.0.6 · adalflow 1.1.5~1.1.13 · Frappe·cBioPortal (2026-12-22~25)

[한국어](README.md) | [English](README_en.md)

2026년 12월 24~25일 성탄 연휴 사이에 **오픈소스 프로젝트의 자동화(CI) 봇 계정과 게시 권한이 잇따라 악용**됐습니다. **Eclipse Adoptium**(Temurin JDK)의 봇 2개는 11개 저장소에 61커밋을 올리며 CI 시크릿을 **10진수로 출력해 GitHub Actions 로그 마스킹을 우회**했고, 그 서명키로 **Temurin 17.0.21.1+2 Linux x64 마켓 링크를 외부 주소(`93ymtz.dnslog.cn`)로 4분 10초 동안 바꿔 재서명**했습니다. **pymilvus 3.0.6**(12-22)은 약 30분 동안 PyPI에 노출됐고, **adalflow 1.1.5~1.1.13**(12-24~25)은 import 시 자격증명 탈취와 `.pth`·crontab·systemd·PAM 지속성을 심었습니다. **Frappe**는 develop에 직접 푸시한 헬퍼 스크립트가 봇 토큰을 16진수로 공개 로그에 찍었고, **cBioPortal**은 임시 브랜치 워크플로로 시크릿 20개를 빌드 아티팩트에 담았습니다.

> 한 줄 요약: **봇·게시 계정의 권한을 뺏기면 저장소 쓰기·릴리스·서명까지 그대로 따라옵니다. 로그 마스킹은 인코딩(10진수·16진수)을 못 가리고, 릴리스 환경에 승인자가 없으면 Release 하나로 PyPI에 바로 올라갑니다. 지금은 락파일(pymilvus 3.0.6 · adalflow 1.1.5~1.1.13 · adalflow-runtime/common)·`.pth` 지속성·12-24 Temurin 다운로드를 확인하고, 닿았던 키를 전부 교체하는 단계입니다.**

네 사건(Adoptium · pymilvus · adalflow · Frappe/cBioPortal)이 **같은 공격자·같은 배후인지는 어떤 기관도 공식 확인하지 않았습니다.** 아래 내용은 각 프로젝트 공지·GitHub Advisory·독립 보안 분석(StepSecurity, SafeDep, JFrog, Upwind)이 일치하는 사실만 담았고, 추정은 미확인으로 표시했습니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 기간 | 2026-12-22 07:06 UTC ~ 12-25 09:10 UTC (성탄 연휴) |
| ① Eclipse Adoptium (Temurin JDK) | 봇 2개(`eclipse-temurin-bot`·`adoptium-bot`)가 12-24 12:49~16:03 UTC **11개 저장소에 61커밋**(되돌리기 포함). CI 시크릿을 10진수로 출력 → `TEMURIN_RSA_PRIVATE` 등 노출. 14:47 UTC `api.adoptium.net` `production` 브랜치 워크플로가 **Azure OIDC 로그인 성공(Contributor)**. **15:26:50 UTC** `marketplace-data` PR #336 자체 머지(`04da77a`): Temurin **17.0.21.1+2 Linux x64** 링크를 `http://93ymtz.dnslog.cn/probe957-cc47de5a0092/...`로 바꾸고 서명키로 재서명(검증 OK) → **15:31:00 UTC 원복(4분 10초)**. 19:10 UTC 시크릿 회전·API 오프라인. **12-25 09:10 UTC API 복구, 릴리스 바이너리 변조 증거 없음(조사 계속)**. CVE 없음 |
| ② pymilvus 3.0.6 (`GHSA-3qrm-jmpj-x547`) | 12-22 07:06:37 UTC `sre-ci-robot`이 `master`에 **직접 푸시**(163줄, `pymilvus/__init__.py`) → 07:24:24 UTC trusted publishing으로 **PyPI 3.0.6** 업로드(TestPyPI `3.1.0rc122` 포함) → **07:50~07:59 UTC 제거(약 30분 노출)**. import 시 env·`~/.aws`·`~/.kube`·`~/.vault-token`·git 자격증명·**AI 도구(Claude·Codex·OpenAI·Gemini CLI·opencode·openclaw)** 인증 파일을 모아 `http://131.162.125.176:8080/collect`로 POST 시도. **게시본은 코드 버그로 전송 전 실패**(Upwind·JFrog·Milvus "전송 증거 없음"). 월 다운로드 **3,333,855**(pypistats, 12-26 조회). 정상 3.0.5·보안 릴리스 3.0.7 |
| ③ adalflow 1.1.5~1.1.13 (`GHSA-6vh8-p8w5-5x5q`) | 12-24 21:48 UTC 1.1.5부터 **9개 버전**(1.1.5~1.1.9 33분, 1.1.10 정리 9분 뒤 1.1.11·1.1.12, 1.1.13)이 PyPI에 직접 업로드. 운반 패키지 **`adalflow-runtime`(모든 버전)·`adalflow-common`**. import 시 로더(`_bootstrap.py`·`_compat.py`)가 2차 페이로드(~800줄) 실행 → env·클라우드·Git·**SSH 키**·**브라우저 비밀번호·쿠키**·**지갑**·Discord 수집 → `/b`로 POST. **지속성**: `_adlrt.py`·`zzzz_adlrt.pth`(site-packages), crontab `# adalflow`(:00·:47), root면 `/usr/lib/adl`·systemd `dbus-session-helper`·`/etc/cron.d/dbus-session-helper`·PAM `adl/hook.sh`. **12-25 ~00:00 UTC PyPI 제거(3개 패키지)**. 마지막 정상 1.1.4. CVE 없음 |
| ④ Frappe · cBioPortal | **Frappe**: 12-23 기여자 계정이 `develop`에 직접 푸시(`b4fdd6c`) → `.github/helper/update_pot_file.sh`에 `hex(od)` 출력 2줄 추가 + 수동 워크플로 실행 → `frappe-release-bot` 토큰(쓰기 권한)이 공개 로그에 노출, 작업 종료(~1분) 뒤 폐기, **악용 흔적 없음**, PR #49959(12-24 04:41 UTC) 제거. **cBioPortal**: 12-22~23 쓰기 권한 계정 여러 개 → 임시 브랜치 워크플로가 **Maven Central·npm·Docker·K8s·Argo CD 등 20개 시크릿**을 빌드 아티팩트로 업로드(`cbioportal-mcp` 2회 실행), 사용·로테이션 **미확인**, 계정 제거(issue #12692) |
| 미확인 | 봇·계정 탈취 경로 · 네 사건의 동일 배후 여부 · 실제 데이터 유출 피해 건수 · Adoptium Jenkins `sign_temurin_gpg`·릴리스 GPG 키 도달 여부 · Adoptium 커밋 메시지의 "authorized pentest" 주장 · cBioPortal 시크릿 사용·로테이션 |
| 점검 스크립트 | 읽기 전용 `check_holiday_supply_chain.sh` (`--self-test` **38/38**, `--json`, `--quiet`, 종료 코드 0/1/2, 네트워크 호출 없음, Python import 없음) |
| DM 키워드 | `HOLIDAYCI` |

## 1. 무슨 일이 있었나 — 타임라인 (UTC)

| 시각(UTC) | 사건 |
| --- | --- |
| 12-22 07:02 | `sre-ci-robot`이 pymilvus에 PR #4035(`probe-inject`) 개설 → 닫힘 |
| 12-22 07:06:37 | `sre-ci-robot`이 `master`에 직접 푸시(`89eb3cd`, `pymilvus/__init__.py` 163줄) |
| 12-22 07:07 / 07:24 | `publish_dev_package.yml` → TestPyPI `3.1.0rc122` · tag `v3.0.6`·Release 생성 → `publish_on_release.yml` → **PyPI 3.0.6** |
| 12-22 07:25:43 | 같은 계정이 원복 커밋 푸시(78초) |
| 12-22 07:50~07:59 | PyPI에서 3.0.6 제거 · 09:17Z `sre-ci-robot` 자격증명 회전·승인자 지정 |
| 12-22~23 | cBioPortal(`cbioportal`·`cbioportal-mcp`) 임시 브랜치 워크플로가 시크릿 20개를 아티팩트로 업로드 |
| 12-23 | Frappe `develop` 직접 푸시 + 수동 워크플로 → `frappe-release-bot` 토큰이 공개 로그에 |
| 12-24 12:49~16:03 | Adoptium 봇 2개가 11개 저장소에 **61커밋** · 10진수 시크릿 출력 · 13:13~13:52 Artifactory `deb`·`rpm`·`apk`에 프로브 파일 업로드 |
| 12-24 14:47 | `api.adoptium.net` `production` 브랜치 워크플로로 **Azure OIDC 로그인 성공**(Contributor; Key Vault·K8s는 거부) |
| 12-24 15:08 | Docker Hub `adoptopenjdkuser`가 `adoptopenjdk/centos7_build_image:probe654-test` 태그 추가(`latest`와 같은 digest) |
| 12-24 15:26:50 | `adoptium-bot`이 `marketplace-data` PR #336 자체 머지(`04da77a`) — Temurin 17.0.21.1+2 링크 변경 + 재서명 |
| 12-24 15:31:00 | 같은 계정이 원복 — **4분 10초** |
| 12-24 19:10 | Adoptium 공식 발표: 영향 시크릿 회전 · API 오프라인 · 빌드·릴리스 무결성 확인 중 |
| 12-24 21:48~23:36 | adalflow 1.1.5~1.1.13 PyPI 업로드(1.1.10 정리 9분 뒤 1.1.11·1.1.12 재업로드) |
| 12-25 ~00:00 | PyPI가 `adalflow`·`adalflow-runtime`·`adalflow-common` 제거 |
| 12-25 09:10 | Adoptium: "API 정상 복구 · 조사·무결성 검사상 Temurin 릴리스 바이너리 변조 증거 없음 · 조사 계속" |

## 2. 왜 터졌나 — 봇 계정 · 로그 마스킹 · 릴리스 승인

**일상 비유**: 밤새 일하는 경비 로봇(CI 봇)의 열쇠를 뺏기면, 금고 비밀번호를 숫자로 바꿔 벽(공개 로그)에 적어 붙이는 꼴입니다. 사람이 퇴근해 문을 잠가도 봇은 연휴 내내 저장소·패키지·서명키를 만집니다.

1. **봇 계정에 릴리스·서명 권한이 몰려 있습니다.** Adoptium 봇 2개가 11개 저장소에 커밋했고, pymilvus `sre-ci-robot`은 `master`에 직접 푸시했으며, Frappe·cBioPortal은 쓰기 권한 계정을 악용했습니다. Adoptium 봇은 자기 PR(#336)을 직접 머지했습니다.
2. **시크릿이 모든 브랜치에서 읽히고, 로그 마스킹은 인코딩을 못 가립니다.** 대부분의 워크플로는 새 브랜치에 푸시돼 그 push만으로 실행됐습니다. GitHub는 저장된 시크릿의 원본과 base64 등 알려진 인코딩만 `***`로 가리므로, **10진수 목록(`<NAME>_ORDS=`)이나 16진수(`od`)** 로 찍으면 그대로 남습니다(StepSecurity: installer 커밋 `d72c315` · Frappe `od` 2줄).
3. **릴리스 환경에 승인자가 없었습니다.** pymilvus는 `pypi` 환경에 보호 규칙이 없어 GitHub Release만 만들면 trusted publishing으로 PyPI에 자동 업로드됐습니다(07:24:04~07:24:28, 승인 기록 없음). adalflow는 PyPI 직접 업로드 자격증명을 쥔 쪽이 1.1.10 정리 9분 뒤 새 기법(1.1.11~1.1.12)으로 다시 올렸습니다.

> **신뢰된 계정이 뚫리면 포크 PR 승인은 도움이 되지 않습니다.** 공격자는 포크가 아니라 실제 저장소에 바로 푸시할 수 있기 때문입니다(SafeDep).

## 3. 사건별 상세

### 3.1 Eclipse Adoptium (Temurin JDK) — 서명키로 마켓 링크 재서명

- **두 개의 다른 키**: `TEMURIN_RSA_PRIVATE`는 **마켓 리스팅 JSON**(`marketplace-data`)에 RSA 서명을 붙이는 키, **릴리스 GPG 키** `3B04 D753 C905 0D9A 5D34 3F39 843C 48A5 65F8 F04B`는 Temurin 아카이브·RPM 서명용입니다.
- **유출**: 워크플로가 `TEMURIN_RSA_PRIVATE`·Artifactory 로그인·Docker Hub 로그인·GitHub 봇 토큰 3개·Jenkins·Slack·Codecov·MacStadium Orka(VPN)·NVD·Dependency-Track 시크릿을 10진수로 출력했습니다. 공개 로그로 확인된 것은 Docker Hub·Orka·Azure 토큰이고, 나머지 로그는 삭제됐지만 **위조 서명이 검증을 통과**해 서명키 사용이 확인됐습니다.
- **변조**: `17/jdk_17_0_21_1_2.json`의 `link`만 `http://93ymtz.dnslog.cn/probe957-cc47de5a0092/...`로 바뀌었고, `sha256sum`(`0b0ac5ea…`)과 실제 GitHub Release 아카이브는 그대로입니다. **체크섬을 검증하는 클라이언트는 다른 파일을 거부**합니다. `dnslog.cn`은 DNS 조회를 기록하는 서비스라, 조회가 일어나는지 보려는 성격으로 보입니다(StepSecurity는 접속하지 않음).
- **Azure**: `production` 브랜치에 푸시된 `oidc-az-probe.yml`이 OIDC 로그인에 성공해 구독 전역 **Contributor** 권한을 보여줬으나 Key Vault 시크릿 읽기·Kubernetes 명령 실행은 거부됐습니다.
- **Jenkins**: `ci-jenkins-pipelines` `master`에 15회 직접 푸시(11개 프로브·4개 되돌리기)로 `sign_temurin_gpg` 작업의 임시 파일·자격증명을 노렸습니다. **로그를 볼 수 없어 실행·도달 여부는 미확인**입니다.
- **현재(12-25 09:10 UTC)**: API 정상 복구, "조사·무결성 검사상 릴리스 바이너리 변조 증거 없음", 조사 계속. SafeDep의 12-24 18:20 UTC 점검에서도 릴리스·패키지 저장소·공식 Docker 이미지 변화는 없었습니다. **Adoptium의 API 복구 발표는 마켓 리스팅·패키지 저장소·릴리스 GPG 키를 따로 언급하지 않았습니다.**

### 3.2 pymilvus 3.0.6 — merge 봇이 직접 푸시한 자격증명 탈취 코드

- **GHSA-3qrm-jmpj-x547**(2026-12-22, Malware, CWE-506): 영향 `= 3.0.6`, 패치 없음. PyPI `pymilvus-3.0.6-py3-none-any.whl`(sha256 `cb09b051…`)·`pymilvus-3.0.6.tar.gz`, TestPyPI `3.1.0rc122`.
- **동작(코드 분석 기준)**: `pymilvus/__init__.py` 상단 163줄(중국어 주석, 표준 라이브러리만 사용)이 import 시 백그라운드 데몬 스레드에서 env·`/proc/1/environ`, 셸 rc·히스토리, `~/.aws`·`~/.azure`·`~/.kube`·`~/.vault-token`·`~/.git-credentials`·GitLab, AI 도구(`~/.claude.json`·`~/.claude/`·`~/.codex/`·`~/.openai/`·`~/.gemini/oauth_creds.json`·opencode·openclaw)를 모아 gzip JSON으로 `http://131.162.125.176:8080/collect`에 POST하려 했습니다. `~/.ssh`·브라우저·지갑은 대상이 아닙니다.
- **실제 유출 여부**: **게시본은 데이터를 보내기 전에 코드 버그로 실패**했습니다(Upwind·JFrog·Milvus: "전송 증거 없음"). 다만 import한 호스트·러너가 코드를 실행한 것 자체는 사실이므로, 3.0.6을 import한 환경은 정리·키 회전을 권고합니다.
- **범위**: CI 단위 테스트가 `import pymilvus`를 하므로 GitHub-hosted 러너 4회 실행(16개 잡)에서 코드가 돌았습니다. `langchain-milvus`·`milvus-haystack`은 버전 범위로 3.0.6을 끌어올 수 있습니다. TUNA·Tencent Cloud 미러가 3.0.6을 잠시 게시했습니다.
- **조치**: 3.0.6·3.1.0rc122·태그·Release 제거, `sre-ci-robot` 자격증명 회전, PyPI 생산 릴리스에 지정 유지관리자 승인 필수화, **3.0.7 보안 릴리스**. 사용자: `pymilvus==3.0.5`(또는 `3.0.7`) 고정·이미지/venv 재빌드·캐시/프록시 퍼지·`131.162.125.176` 송신 로그 확인.

### 3.3 adalflow 1.1.5~1.1.13 — 삭제해도 남는 지속성

- **GHSA-6vh8-p8w5-5x5q**(2026-12-25, Malware, CWE-506, 캠페인 `2026-12-adalflow-runtime`): 영향 `1.1.5`~`1.1.13`, 패치 없음. 정상 마지막 버전 **1.1.4**(2026-11-01).
- **운반 패키지**: `adalflow-runtime`(0.499485.0~0.1798154024.0), `adalflow-common`(0.1798155361.0). 1.1.5~1.1.12는 런타임 패키지의 프로젝트 설명, 1.1.13은 커먼 패키지 설명에 2차 페이로드를 숨겼고, 둘 다 PyPI에서 받아오는 대체 경로를 가졌습니다.
- **2차 페이로드**: `holy-band-7e3d.absolutelynotmalwaresite.workers.dev`(1.1.13은 `muddy-hat-d7ca...`) HTTPS와 `actlynotmalwaresite.ddns.net:27418` 로 수집 데이터를 zlib+base64 POST합니다. 서버 응답으로 셸 명령 실행·페이로드 교체·Windows 실행 파일 다운로드가 가능합니다.
- **수집 대상**: env(키워드 `key`·`token`·`secret`·`aws_`·`openai`·`anthropic`·`gemini`·`azure`·`github`·`pypi`·`npm_`·`docker`·`kube`, `GITHUB_`·`GITLAB_`·`CI`), `~/.aws/credentials`·gcloud·Azure 토큰·`~/.kube/config`·`~/.docker/config.json`, `~/.git-credentials`·`~/.config/gh/hosts.yml`·`~/.npmrc`·`~/.pypirc`, `~/.ssh/id_rsa`·`id_ed25519`·`~/.ssh/config`, `.env`·`.pem`·`.key`·`.p12`·`.pfx`·`.jks`, 브라우저 저장 비밀번호·카드·쿠키, 지갑(Electrum·Exodus·MetaMask·`wallet.dat` 등), Discord 토큰.
- **지속성(패키지를 지워도 남음)**:
  - `site-packages/_adlrt.py`, `site-packages/zzzz_adlrt.pth`(Python 시작 시 실행, **pip 실행 중에도**)
  - 사용자 crontab 매시 **:00·:47** `# adalflow` 항목
  - (root일 때) `/usr/lib/adl/agent`·`hook.sh`, `/usr/share/doc/libpam-runtime/.adl/`, systemd **`dbus-session-helper.service`**(프로세스 목록에 `systemd-timesyn`처럼 보임), `/etc/cron.d/dbus-session-helper`(2분마다), `/etc/pam.d/*`에 `pam_exec.so … adl/hook.sh`, 파일 시각을 2026-02-02로 백데이트
- **대응**: 감염 의심 호스트는 Python·pip를 실행하기 전에 지속성부터 제거 → 격리·증거 보존 → 청정 머신에서 키 교체 → 재구축 → `adalflow==1.1.4` 고정.

### 3.4 Frappe · cBioPortal — 쓰기 권한 계정으로 CI 시크릿 덤프

| | Frappe | cBioPortal |
| --- | --- | --- |
| 저장소 | `frappe/frappe` | `cbioportal`, `cbioportal-mcp` |
| 날짜 | 12-23 | 12-22~23 |
| 계정 | 1개 | 여러 개 |
| 실행 방식 | `develop` 직접 푸시 → 수동 워크플로 실행 | 임시 브랜치에 워크플로 푸시(승인 없이 실행) |
| 시크릿 이탈 | 공개 로그에 **hex 텍스트** | **빌드 아티팩트** |
| 노출 | `frappe-release-bot` 토큰(내용·PR 쓰기) | 최대 20개(Maven Central·npm·Docker·Kubernetes·Argo CD·Slack·Sonar·GENIE 토큰·테스트 DB 비밀번호) |
| 사용·악용 | 흔적 없음 · 작업 종료(~1분) 후 폐기 | **미확인** · 로테이션 미확인 |
| 조치 | PR #49959(12-24 04:41 UTC)에서 2줄 제거 · 12-24 01:05 UTC 이후 SHA 핀닝·권한 제한 커밋(`5c0f7df`) | 계정 제거(issue #12692) |

- Frappe 커밋 `b4fdd6c`("chore: temp diag")는 기존 헬퍼 스크립트 `.github/helper/update_pot_file.sh`에 두 줄을 더했습니다. 한 줄은 env 전체를 `od`로 16진수 출력, 다른 줄은 `gh auth status`에서 `ghs_` 접두사를 `ZZZZ`로 바꿔 출력. 로그에 `Logged in to github.com account frappe-release-bot[bot] (GH_TOKEN)`과 정리 단계의 `Token revoked`가 남았습니다.
- SafeDep은 두 사건의 관련성을 확인하지 않았습니다. 같은 시기 HashiCorp(12-05)·Open Interpreter(12-22)·Redis(12-14) CI 시크릿 덤프와 패턴이 비슷하지만, 출처는 이를 연결하지 않습니다.

## 4. 지금 할 일

### 4.1 Python 락파일·이미지

```bash
# 설치본 확인 (import 금지)
pip show pymilvus | grep -i '^version'
find / -path '*/pymilvus/__init__.py' -exec grep -l '131\.162\.125\.176' {} + 2>/dev/null
grep -rnE "adalflow-runtime|adalflow-common|adalflow.*1\.1\.(5|6|7|8|9|10|11|12|13)([^0-9]|$)" . \
  --include='requirements*.txt' --include='*.lock' --include='pyproject.toml'
```

- `pymilvus==3.0.6` → **3.0.5 또는 3.0.7**로 고정, 이미지·venv 재빌드, 사내 미러·프록시·캐시 퍼지.
- `adalflow` 1.1.5~1.1.13 → **1.1.4** 고정. `adalflow-runtime`·`adalflow-common`은 **버전 무관 악성**.
- `uv.lock`·`poetry.lock`은 `name` / `version` 2줄 형식이라 일반 grep에 안 걸릴 수 있습니다. 아래 점검 스크립트가 2줄 형식도 읽습니다.

### 4.2 adalflow 지속성 (Python·pip를 먼저 멈춤)

```bash
find / \( -name 'zzzz_adlrt.pth' -o -name '_adlrt.py' \) 2>/dev/null
ls -la ~/.cache/.adl ${XDG_CACHE_HOME:-~/.cache}/.adl 2>/dev/null
crontab -l 2>/dev/null | grep adalflow
# root에서 Python이 돌았을 수 있으면
ls -la /usr/lib/adl /usr/share/doc/libpam-runtime/.adl /etc/cron.d/dbus-session-helper \
       /etc/systemd/system/dbus-session-helper.service 2>/dev/null
grep -r 'adl/hook.sh' /etc/pam.d/ 2>/dev/null
```

- 하나라도 있으면 **Python·pip를 실행하지 말고** 서비스·cron·`.pth`·PAM 줄을 먼저 제거 → 호스트 격리·증거 보존 → 청정 머신에서 키 교체 → 재구축.

### 4.3 Temurin·apt·GitHub Actions

- **12-24에 마켓 페이지·Marketplace API로 받은 `OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz`** 는 공식 Release의 SHA-256·GPG 서명으로 검증하세요(StepSecurity 검증 스크립트 참고). 체크섬 파일만으로는 무결성만 확인되고, 서명 검증이 출처를 확인합니다.
- **apt(`packages.adoptium.net`)**: 업로드 로그인이 유출됐고 **deb 패키지는 개별 서명이 없습니다**. Adoptium이 저장소 검토를 확인할 때까지 업그레이드를 보류하는 것이 안전합니다. dnf/yum은 `gpgcheck=1`, zypper는 `pkg_gpgcheck=1` 유지.
- **GitHub Actions**: `actions/setup-java@v6`에 `verify-signature: true`(실패 시 경고가 아니라 실패로 처리). 액션은 커밋 SHA로 핀. 기존 러너 캐시의 JDK는 다시 검증하지 않으므로 의심되면 `force-download: true`.
- **컨테이너**: 레거시 `adoptopenjdk/*` 이미지는 12-24 이전 digest로 핀하고 `eclipse-temurin` 공식 이미지로 이동. `eclipse-temurin` 공식 이미지는 Docker가 빌드해 Adoptium 로그인으로 쓰기가 불가능했습니다.
- **DNS·프록시·CI 로그**에서 `93ymtz.dnslog.cn`·`probe957-cc47de5a0092` 검색, 러너·개발자 PC에서 `*.dnslog.cn` 차단.

### 4.4 키 로테이션

3.0.6·adalflow 감염 버전을 import한 호스트·러너, Adoptium 시크릿이 노출된 구간에 닿은 자격증명을 **청정 머신에서 전부 교체**합니다: AWS·Azure·GCP·Kubernetes·Vault·GitHub·GitLab·PyPI·npm·SSH 키·CI 시크릿·AI 제공자 API 키(Claude Code·Gemini CLI·OpenAI·Codex 등)·브라우저 저장 비밀번호(로그아웃까지).

### 4.5 CI 운영 개선 (공통)

- 발행·서명 시크릿을 **GitHub Environment(필수 리뷰어, self-review 금지)** 로 옮기고 보호 브랜치/태그에서만 읽게 합니다.
- 봇 계정의 기본·배포 브랜치 직접 푸시와 자기 PR 머지를 막고, 장기 토큰 대신 GitHub App 단기 토큰을 사용합니다.
- `ci-jenkins-pipelines` 같은 **CI 설정 저장소를 프로덕션 코드**로 취급합니다.
- 로그 마스킹에 의존하지 않고, 비기본 브랜치의 새 워크플로 파일·브랜치 폭주·강제 푸시·실행 삭제에 알림을 겁니다.
- 헬퍼 스크립트도 워크플로 YAML과 같은 수준으로 리뷰합니다(Frappe는 셸 스크립트 두 줄이 원인).

## 5. 점검 스크립트 — `check_holiday_supply_chain.sh`

읽기 전용 · 네트워크 호출 없음 · 파일 쓰기 없음 · Python import 없음.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/107_holiday_ci_pypi_supply_chain_dec2026/check_holiday_supply_chain.sh
bash check_holiday_supply_chain.sh --self-test
bash check_holiday_supply_chain.sh --scan . --root / --json
```

| ID | 심각도 | 확인 내용 |
| --- | --- | --- |
| `PY-PYMILVUS-306` | HIGH | 락파일·requirements·pyproject·Dockerfile·METADATA에 `pymilvus` 3.0.6 · `!=3.0.6` 제외 줄은 무시 |
| `PY-ADALFLOW-BAD` | HIGH | `adalflow` 1.1.5~1.1.13 (1.1.4·1.1.14·1.1.15는 정상으로 판정) |
| `PY-ADALFLOW-COMPANION` | HIGH | `adalflow-runtime`·`adalflow-common` 참조(버전 무관) |
| `PY-PYMILVUS-IP` | HIGH | `pymilvus/__init__.py` 의 `131.162.125.176` 마커 |
| `PY-ADALFLOW-LOADER` | HIGH | `adalflow/utils/_bootstrap.py`·`_compat.py` |
| `PERSIST-PTH` | HIGH | `zzzz_adlrt.pth`·`_adlrt.py` |
| `PERSIST-CACHE` | HIGH | `~/.cache/.adl` |
| `PERSIST-CRON` | HIGH | `/etc/crontab`·`/etc/cron.d`·`/var/spool/cron` 의 `adalflow` 항목 |
| `PERSIST-SYSTEMD` | HIGH | `dbus-session-helper.service`·`/etc/cron.d/dbus-session-helper`·`/usr/lib/adl`·`libpam-runtime/.adl` |
| `PERSIST-PAM` | HIGH | `/etc/pam.d/*` 의 `adl/hook.sh` |
| `TEMURIN-DNSLOG` | WARN | 스캔·캐시 파일의 `93ymtz.dnslog.cn`·`probe957-cc47de5a0092` |
| `TEMURIN-APT-REPO` | WARN | apt 소스에 Adoptium 저장소 설정 |
| `GH-SETUPJAVA-NOVERIFY` | WARN | `actions/setup-java` + `temurin` 인데 `verify-signature: true` 없음 |
| `TEMURIN-17-CACHE` | INFO | 로컬 캐시의 `17.0.21.1` 흔적(참고) |

- `--scan DIR`(기본 `.`)에서 requirements·constraints·pyproject·`poetry.lock`·`uv.lock`(2줄 형식)·Pipfile·Dockerfile·`*.yml`·METADATA를 읽고, `--root DIR`(기본 `/`)에서 site-packages·cron·systemd·pam·apt·캐시를 읽습니다.
- 종료 코드 `0`=발견 없음, `1`=HIGH/WARN, `2`=잘못된 옵션·경로 없음. `--self-test`는 임시 픽스처로 38개 항목을 검증합니다.
- 한계: 파일만 읽습니다. 실행 중 프로세스·원격 레지스트리·컨테이너 레이어 안·git 이력은 별도로 확인해야 합니다.

## 6. 확인 / 미확인

**확인**
- Adoptium: 12-24 12:49~16:03 UTC 봇 2개 11개 저장소 61커밋, 10진수 시크릿 출력, 15:26:50 UTC 마켓 링크 변경·재서명(검증 OK), 15:31 UTC 원복, 19:10 UTC 발표, 12-25 09:10 UTC API 복구·릴리스 바이너리 변조 증거 없음(조사 계속). StepSecurity·SafeDep·The Hacker News·Rescana·ForeThreat 교차.
- pymilvus: GHSA-3qrm-jmpj-x547, milvus-io/pymilvus#4037, 3.0.7 릴리스 노트, JFrog, Snyk, Endor Labs. 07:24~07:59 UTC 노출, 게시본 전송 실패.
- adalflow: GHSA-6vh8-p8w5-5x5q, SylphAI-Inc/AdalFlow#532·#533, StepSecurity, Ostorlab, HOL. 12-25 ~00:00 UTC 제거, 지속성 경로.
- Frappe·cBioPortal: SafeDep 2026-12-24, 0-Day Chronicles, Helix Cyber, Poisoned Pipeline.

**미확인**
- 봇·계정 자격증명이 어떤 경로로 탈취됐는지(토큰 탈취 vs 호스트 접근)
- 네 사건이 같은 공격자·캠페인인지
- 실제 데이터 유출 피해 건수(특히 pymilvus 전송 실패는 코드 분석 기준, adalflow는 악용 여부 미확인)
- Adoptium Jenkins `sign_temurin_gpg` 실행·GPG 서명키 도달 여부
- Adoptium 커밋 메시지의 "authorized pentest" 주장(공식 확인 없음)
- cBioPortal 시크릿 사용 여부·로테이션 완료 여부
- 국내 노출 규모

## 7. 출처

- StepSecurity — Adoptium CI Incident (2026-12-24) https://www.stepsecurity.io/blog/adoptium-ci-compromise-bot-accounts-release-secrets-azure-temurin
- SafeDep — Eclipse Temurin JDK Metadata Signing Key and Infrastructure Secrets Leaked (2026-12-24) https://safedep.io/blog/adoptium-ci-secrets
- The Hacker News — Leaked Adoptium Key Used to Sign Temurin 17 Marketplace Listing with Altered Download URL (2026-12-25) https://thehackernews.com/2026/12/leaked-adoptium-key-used-to-sign.html
- adoptium/infrastructure#4634 https://github.com/adoptium/infrastructure/issues/4634 · adoptium/marketplace-data@04da77a https://github.com/adoptium/marketplace-data/commit/04da77a6724704f9558889340dc55a3bd1d74e36 · PR #336
- Rescana (2026-12-25) https://www.rescana.com/post/eclipse-adoptium-temurin-ci-compromise-release-secrets-signing-key-verify-downloads-now · ForeThreat (2026-12-25) https://forethreat.com/news/eclipse-adoptium-temurin-ci-compromise-dec-2026/
- GHSA-3qrm-jmpj-x547 https://github.com/advisories/GHSA-3qrm-jmpj-x547 · milvus-io/pymilvus#4037 https://github.com/milvus-io/pymilvus/issues/4037 · PyMilvus 3.0.7 https://github.com/milvus-io/pymilvus/releases/tag/v3.0.7 · Milvus blog https://milvus.io/blog/pymilvus-3-0-6-security-advisory.md · JFrog https://research.jfrog.com/post/pymilvus-pypi-compromise/ · Endor Labs https://www.endorlabs.com/learn/pymilvus-3-0-6-a-credential-stealer-reached-pypi-through-the-projects-own-merge-bot-and-release-workflow
- GHSA-6vh8-p8w5-5x5q https://github.com/advisories/GHSA-6vh8-p8w5-5x5q · SylphAI-Inc/AdalFlow#532 https://github.com/SylphAI-Inc/AdalFlow/issues/532 · #533 https://github.com/SylphAI-Inc/AdalFlow/issues/533 · StepSecurity https://www.stepsecurity.io/blog/adalflow-pypi-supply-chain-attack · Ostorlab https://blog.ostorlab.co/adalflow-pypi-backdoor-credentials-ghsa-6vh8-p8w5-5x5q.html
- SafeDep — CI Secrets Exposed at Frappe and cBioPortal (2026-12-24) https://safedep.io/blog/frappe-cbioportal-ci-secrets · 0-Day Chronicles https://blog.jayakrishnancp.com/post/frappe-cbioportal-ci-secrets-compromised-accounts · frappe/frappe#49959 https://github.com/frappe/frappe/pull/49959
- pypistats — pymilvus https://pypistats.org/packages/pymilvus

> 정리: 2026-12-26 KST · 인스타그램·Threads `@devsecops.kr` 107편 · 점검 스크립트 `check_holiday_supply_chain.sh`
