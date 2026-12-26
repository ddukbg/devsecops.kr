# Forgejo Actions PR 베이스 브랜치 검사 누락 — pull_request_target 워크플로로 저장소 시크릿 노출 (CVE-2026-159194 · GHSA-vvr4-4jjm-86rw)

[한국어](README.md) | [English](README_en.md)

Forgejo는 PR(Pull Request)을 만들 때 **베이스(branch)가 실제 브랜치인지 확인하지 않았습니다**. 그래서 `main-1-g<커밋해시>` 같은 Git 리비전 이름을 베이스로 지정한 두 번째 PR을 만들면, Forgejo가 `pull_request_target` 이벤트로 **공격자가 올린 워크플로 파일을 저장소 시크릿과 함께 실행**했습니다. `pull_request_target`은 원래 베이스 브랜치의 신뢰된 워크플로를 시크릿과 함께 돌리는 이벤트인데, 베이스가 브랜치가 아닌 커밋을 가리킬 수 있었기 때문에 그 전제가 깨진 것입니다. 2026년 12월 22일 **Codeberg의 Forgejo 조직**을 상대로 실제 악용됐고, Forgejo는 12월 23일 **17.0.5(안정판)와 15.0.15(LTS)**를 내놓았습니다. **16.x는 2026-10-29 지원 종료라 패치가 없어 17.0.5로 넘어가야 합니다.**

> 한 줄 요약: **Forgejo 15.0.15 미만·17.0.5 미만 + Forgejo Actions 켜짐(1.21부터 기본값 true)이면 공격 대상입니다. 12월 22일 Codeberg의 Forgejo 조직에서 실제 악용됐고, 12월 23일 17.0.5·15.0.15가 나왔습니다. 16.x는 지원 종료로 패치가 없습니다. CVSS 3.1 9.9 Critical.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| CVE / GHSA | **CVE-2026-159194** (CNA MITRE, 2026-12-24 공개) · **GHSA-vvr4-4jjm-86rw** (GitHub Advisory DB 2026-12-24, Unreviewed) |
| 이름 | Forgejo unintended Git base ref → `pull_request_target` workflow execution with repository secrets |
| 심각도 | **CVSS 3.1 9.9 Critical** (`CVSS:3.1/AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:L`) · CWE-843 · EPSS 0.917%(62백분위, GHSA 12-27 표기) |
| 영향 버전 | Forgejo `0` ~ `< 15.0.15` · `16.0.0` ~ `< 17.0.5` (16.x · 17.0.0~17.0.4 전부) |
| 패치 | **17.0.5** (stable, 2026-12-23 21:22 UTC · 지원 2027-01-28까지) · **15.0.15** (15.x LTS, 2026-12-23 21:08 UTC · 지원 2027-07-15까지) |
| 16.x | **지원 종료(2026-10-29) · 패치 없음** → 17.0.5로 이동 |
| 원인 | PR 생성 시 베이스가 named branch인지 검증하지 않음 (`IsBranchExist`가 임의 리비전 표현식을 통과) + PR 내용이 베이스 저장소에 `refs/pull/<n>/head`로 노출 |
| 발동 조건 | 취약 버전 + **Actions 켜짐**(1.21부터 기본 `true`) + 로그인 계정 + 저장소 시크릿 + runner가 job 수락 |
| 악용 상황 | **야생 악용 확인** — 2026-12-22 Codeberg의 Forgejo 조직 대상 (Codeberg 공지). CVE 기록 "exploited in the wild in December 2026". CISA KEV 미등재(2026-12-26 확인) · VulnCheck KEV 12-23 등재 |
| 공개 PoC | 확인된 공개 익스플로잇 없음 (2026-12-24~26 기준) |
| 같은 릴리스 동반 수정 | CVE-2026-159195(6.3 Medium, 심링크 임시파일 쓰기) · CVE-2026-159196(3.7 Low, 검색 누출) · CVE-2026-159197(4.2 Medium, SSH principal) |
| 점검 스크립트 | 읽기 전용 `check_forgejo_actions.sh` (`--self-test` **82/82**, `--json`, `--quiet`, 종료 코드 0/1/2, 네트워크 호출 없음) |
| DM 키워드 | `FORGEJO` |

## 1. 무슨 일인가 — 원리

Forgejo의 Actions는 `.forgejo/workflows/`에 있는 워크플로 파일을 실행합니다. 이벤트마다 워크플로를 읽는 위치가 다릅니다.

- `pull_request`: **PR head(포크)** 의 워크플로를 실행하며, 포크 PR에는 저장소 시크릿을 주지 않습니다.
- `pull_request_target`: **베이스 브랜치**의 워크플로를 실행하며, **저장소 시크릿과 쓰기 토큰**이 붙습니다. "베이스 브랜치는 쓰기 권한이 있는 사람만 바꿀 수 있다"는 전제 위에 설계된 이벤트입니다.

Forgejo 17.0.4까지는 이 전제를 지키지 않았습니다 (Forgejo 17.0.5 릴리스 노트·PR #15767 / 15.0.15 PR #15766):

> "Pull request creation did not protect against unexpected git references being used as a base branch during their creation. As the contents of pull requests are exposed in the base repository, and future pull requests could exploit their presence as a base branch, it was possible to execute an attacker-supplied workflow with a `pull_request_target` event, which provided an arbitrary workflow with access to repository secrets."

### 공격 체인 (공개된 릴리스 노트·패치 기준)

1. **PR #1** — 공격자가 포크에서 PR을 엽니다. head 커밋에는 `.forgejo/workflows/` 아래에 `pull_request_target`으로 돌면서 `${{ secrets.* }}`를 밖으로 보내는 워크플로를 넣습니다. Forgejo는 PR 내용을 베이스 저장소에 `refs/pull/<번호>/head`로 보관합니다(릴리스 노트: "contents of pull requests are exposed in the base repository").
2. **PR #2** — 두 번째 PR의 **base**에 첫 PR 커밋을 가리키는 git describe 형식 이름(예: `main-1-g<커밋해시>`)을 넣습니다. PR 생성 시 `IsBranchExist`가 `refs/heads/<이름>`을 `IsReferenceExist` → `git cat-file --batch-check`로 확인했는데, 이 명령은 브랜치 이름이 아니라 **아무 리비전 표현식**이나 통과시킵니다(Corgea 분석).
3. **실행** — PR #2가 열리면서 `pull_request_target`이 발생하고, Forgejo는 베이스로 해석된 그 커밋의 `.forgejo/workflows/*`를 읽어 **공격자의 워크플로를 저장소 시크릿과 함께 실행**합니다. 유지보수자의 승인·머지·리뷰는 필요 없습니다.

CVSS 벡터(`AV:N / AC:L / PR:L / UI:N / S:C / C:H / I:H / A:L`)가 "네트워크에서, 복잡도 낮게, 로그인 계정 하나로, 상호작용 없이" 성립한다는 걸 보여줍니다.

### 일상 비유

PR 검사실에 방문자가 설계도를 놓고 가면, 자동 로봇이 **그 설계도가 우리 직원이 등록한 것인지 확인하지 않고** 그대로 돌려버린 셈입니다. `pull_request_target`은 원래 "우리 직원이 보관한 설계도만 돌린다"는 약속인데, 방문자가 놓고 간 설계도를 베이스로 지정할 수 있었습니다.

### 수정 내용

Forgejo 17.0.5·15.0.15는 (Corgea 분석 기준, 수정 커밋 `5069c3aa` + 백포트 `5891ab58`·`1b495220`):

- `IsBranchExist`가 리비전을 해석하지 않고 `git show-ref --verify --quiet -- refs/heads/<name>`으로 **정확한 브랜치 ref만** 확인합니다.
- PR 생성 시 베이스가 브랜치가 아니면 `ErrBaseIsNotBranch`로 거부합니다(웹·API 핸들러는 400·422).
- Actions notifier도 `pull_request_target` 워크플로를 읽기 전에 다시 확인합니다 — 업그레이드 전에 이미 열려 있던 PR까지 막기 위해서입니다.

## 2. 실제 악용 — 2026-12-22 Codeberg

- **12-22 16:48 UTC** — Forgejo 메인 저장소(Codeberg)에 서명되지 않은 커밋이 들어와 README 한 줄이 `hi! if you read this, your forgejo instance was compromised :3`로 바뀌었고, 다른 포크(Forkejo)를 안내하는 두 번째 커밋도 있었습니다. Codeberg·Forgejo 모두 이 README 변조와 Actions 익스플로잇의 연결을 공개적으로 확인하지 않았습니다.
- **12-22 19:02 UTC** — Codeberg 공지: *"A Forgejo contributor found and used a security exploit against the Forgejo organisation on Codeberg. No other organisations or users on Codeberg have been affected. To mitigate the exploit, we have temporarily disabled Forgejo Actions until a fix has been deployed. We recommend that people hosting their own public Forgejo instances do the same."*
- **12-22 19:26 UTC** — Forgejo도 공지: 미패치 취약점이 모든 Forgejo 인스턴스에 영향(악용하려면 로그인·job 실행 권한 필요), 임시 조치로 `app.ini`의 `[actions]`에 `ENABLED=false`를 넣고 Actions를 끄라고 권고.
- **12-23 21:08 UTC · 21:22 UTC** — **15.0.15 · 17.0.5** 릴리스. Forgejo: *"after deploying the following versions you can safely enable Forgejo actions again."*
- **12-23 15:49 UTC** — Codeberg, 호스팅 Actions를 다시 열고 1,000건 넘는 대기 job 처리 시작(제3자 보도, CyberSIXT).
- **12-24** — MITRE가 CVE-2026-159194 공개, "as exploited in the wild in December 2026". 같은 날 GitHub Advisory DB(GHSA-vvr4-4jjm-86rw)와 벨기에 CCB 권고("Patch Immediately!")가 올라왔습니다.
- 공격자 신원을 두고 Codeberg("Forgejo 기여자")와 당사자(hloth, 본인은 기여자가 아니라며 반박, 12-29까지 비공개 예정이라 주장)가 엇갈립니다. 양측 주장 모두 **자기 보고**이며 Forgejo가 확인한 내용이 아닙니다.

> 2026-12-24 기준 확인된 악용은 **Codeberg의 Forgejo 조직 1건**입니다. 다른 인스턴스의 피해나 전체 노출 규모는 공개된 바 없습니다.

## 3. 발동 조건과 예외

| 조건 | 내용 |
| --- | --- |
| 버전 | Forgejo `< 15.0.15` 또는 `16.0.0` ~ `17.0.4`. 2026-12-17 보안 릴리스인 **17.0.4·15.0.14에도 이 수정은 없습니다**. |
| Actions | **켜져 있어야** 합니다. Forgejo **v1.21부터 기본값 `true`** (관리자 문서). `[actions] ENABLED=false`면 이 경로는 막힙니다. |
| 계정 | 악용하려면 **로그인 계정**이 필요합니다. 공개 가입(`DISABLE_REGISTRATION=false`, 기본값)을 열어 둔 인스턴스면 누구나 가입해 시도할 수 있고, 가입을 닫았으면 이미 있는 계정만 가능합니다. |
| 시크릿 | 노출되는 것은 워크플로가 접근하는 **저장소·조직 시크릿**(배포 키, 레지스트리 토큰, 클라우드 자격증명 등)과 쓰기 토큰입니다. 시크릿이 없으면 읽을 것도 없습니다. |
| runner | 누군가의 Forgejo Runner가 그 job을 받아 실행해야 합니다. |
| 해당하지 않는 것 | Actions를 끈 인스턴스, 패치 버전(15.0.15+ 또는 17.0.5+). `pull_request`(비-`_target`) 워크플로는 포크 PR에 저장소 시크릿을 주지 않습니다. |

**영향:** 저장소 시크릿 탈취, 쓰기 토큰을 이용한 저장소·릴리스·패키지 변조, 그 시크릿으로 닿는 배포·클라우드·레지스트리 침해. CCB는 데이터 유출·시스템 침해·운영 중단으로 이어질 수 있다고 경고합니다.

## 4. 버전·패치 현황 (2026-12-27 06:15 KST 조회)

| 라인 | 상태 | 고정 버전 / 비고 |
| --- | --- | --- |
| Forgejo **17.x** (stable) | 패치 | **17.0.5** (2026-12-23 21:22 UTC, 지원 2027-01-28까지). `17.0.0~17.0.4`가 영향, **17.0.4(12-17)는 미수정** |
| Forgejo **15.x** (LTS) | 패치 | **15.0.15** (2026-12-23 21:08 UTC, 지원 2027-07-15까지). `< 15.0.15`가 영향, **15.0.14(12-17)는 미수정** |
| Forgejo **16.x** | **패치 없음 · 지원 종료** | 2026-10-29 EOL. `16.0.0~16.0.7`이 영향 → **17.0.5로 바로 이동** |
| Forgejo 14.x 이하 | 지원 종료 | 영향 범위(`< 15.0.15`)에 포함 → 15.0.15 또는 17.0.5 |

### 같은 릴리스에 함께 들어간 수정 (MITRE CVE 4건, 모두 2026-12-24 발행)

| CVE | CVSS 3.1 | 내용 |
| --- | --- | --- |
| **CVE-2026-159194** | **9.9 Critical** | 이 글의 주제. PR 베이스 비-브랜치 ref → `pull_request_target` 워크플로 시크릿 실행 (CWE-843) |
| CVE-2026-159195 | 6.3 Medium | 저장소 초기화 중 임시 디렉터리 쓰기 관련 **심링크 공격** 미차단 (CWE-61) — 15.0.14·17.0.4의 RCE 수정에 이어진 추가 경로 |
| CVE-2026-159196 | 3.7 Low | bleve·Elasticsearch·Meilisearch 검색 구현이 **비공개 소유자의 공개 저장소 이슈 정보**를 노출 (고치려면 "Rebuild issue indexer" 실행 필요) |
| CVE-2026-159197 | 4.2 Medium | 신뢰 CA가 설정된 환경에서 SSH 공개키·deploy 키·principal이 같은 테이블에 있어 **다른 계정으로 SSH 접근** 가능 |

### 위협 인텔리전스

- **CVE 기록(MITRE, 2026-12-24):** "as exploited in the wild in December 2026". NVD는 2026-12-24 게시·**Deferred**(NVD 자체 분석 없음, CVSS 3.1 9.9는 CNA 값).
- **GHSA-vvr4-4jjm-86rw** (GitHub Advisory DB, 2026-12-24, Critical 9.9, Unreviewed, EPSS 0.917% · 62백분위).
- **VulnCheck KEV**: 2026-12-23 등재. **CISA KEV**: 미등재 (catalog `2026.12.23` 1,867건 · 2026-12-26 확인). **ENISA EU KEV**: 미등재(ExploitPulse 12-26 표기).
- **공개 PoC**: 확인된 공개 익스플로잇 코드 없음(2026-12-24~26, CVE 레퍼런스·Mallory·Ostorlab). 다만 PR base 필드는 평범한 PR API·웹 폼 입력이라 공개 도구 없이도 재현 가능하다는 분석이 있습니다.
- **벨기에 CCB** (2026-12-24): "Warning: Critical Vulnerability in Forgejo Exploited in the Wild, Patch Immediately!" — 최우선 패치, 모니터링 강화, **패치는 과거 침해를 되돌리지 않는다**고 명시.

## 5. 지금 할 일

```bash
# 1) 내 Forgejo 버전 확인
#    컨테이너 태그: docker ps --format '{{.Image}}' | grep -i forgejo
#    패키지:        dpkg -l forgejo 2>/dev/null || rpm -q forgejo
#    바이너리:      forgejo --version 2>/dev/null
# 2) app.ini 위치 (일반적 경로)
#    /etc/forgejo/app.ini · /var/lib/forgejo/custom/conf/app.ini · ./custom/conf/app.ini
grep -nE '^\[(actions|service)\]|ENABLED|DISABLE_REGISTRATION' /etc/forgejo/app.ini 2>/dev/null
```

1. **업그레이드가 먼저입니다.** 17.x → **17.0.5**, 15.x LTS → **15.0.15**, **16.x → 17.0.5**(16.x는 패치가 없습니다). 17.0.4·15.0.14(12-17)는 이 수정이 없습니다.
2. **오늘 못 올린다면** — `app.ini`에 아래를 넣고 Forgejo를 재시작합니다. 업그레이드 뒤에는 Actions를 다시 켜도 됩니다.
   ```ini
   [actions]
   ENABLED = false

   [service]
   DISABLE_REGISTRATION = true
   ```
   `DISABLE_REGISTRATION`은 가입만 막는 보조 조치라 `ENABLED=false`를 대신하지 못합니다. Codeberg도 12-22 사이트 전체 Actions를 껐습니다.
3. **이미 돌았을 수 있다면** — 12월에 **베이스가 실제 브랜치가 아닌 PR**과 그로 인해 실행된 Actions 기록을 확인하고, 그 저장소·조직·사용자 시크릿(배포 키, 레지스트리 토큰, 클라우드 키, CI 토큰)을 교체합니다. 패치는 과거 침해를 되돌리지 않습니다(CCB).
4. **업그레이드 후** — bleve·Elasticsearch·Meilisearch 이슈 인덱서를 쓴다면 관리자 cron에서 **"Rebuild issue indexer"**를 실행합니다(CVE-2026-159196 수정 반영).

## 6. 점검 스크립트 — `check_forgejo_actions.sh`

읽기 전용 · 네트워크 없음 · Forgejo 실행 없음. `--root` 아래의 dpkg 상태 파일, `app.ini`, `--compose` 파일, `--workflows` 디렉터리만 읽습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/112_forgejo_actions_rce_dec2026/check_forgejo_actions.sh
bash check_forgejo_actions.sh --self-test          # 82/82
bash check_forgejo_actions.sh --json               # 현재 호스트
bash check_forgejo_actions.sh --forgejo-version 17.0.4
bash check_forgejo_actions.sh --app-ini /etc/forgejo/app.ini --workflows /srv/git/repo/.forgejo/workflows
bash check_forgejo_actions.sh --root /mnt/host --quiet
```

- 종료 코드: `0` HIGH/WARN 없음 · `1` HIGH/WARN 발견 · `2` 잘못된 옵션/루트 없음
- 주요 점검 ID:

| ID | 심각도 | 내용 |
| --- | --- | --- |
| `VER-VULN` | HIGH | Forgejo `< 15.0.15` 또는 `16.0.0~17.0.4` (`--forgejo-version` · dpkg `forgejo` · `--compose` 태그로 판정) |
| `VER-EOL16` | HIGH | 16.x는 지원 종료(2026-10-29)·패치 없음 → 17.0.5로 이동 |
| `VER-FIXED` | INFO | 15.0.15+ (15.x LTS) 또는 17.0.5+ (stable) |
| `VER-UNKNOWN` | WARN | 버전을 찾지 못함 (`--forgejo-version`·`--compose`·`--root` 안내) |
| `CFG-ACTIONS-ENABLED` | INFO | Actions 켜짐(1.21부터 기본 `true` — `app.ini`에 설정이 없어도 켜짐) |
| `CFG-ACTIONS-DISABLED` | INFO | `[actions] ENABLED=false` |
| `CFG-REGISTRATION-OPEN` / `-CLOSED` | INFO | `[service] DISABLE_REGISTRATION` 값 |
| `CFG-APPINI-NOT-FOUND` | INFO | `app.ini` 미발견 — 기본값(Actions ON·가입 개방)으로 판정 |
| `EXPOSURE-OPEN-REGISTRATION` | HIGH | 취약 버전 + Actions 켜짐 + 가입 개방 → 지금 누구나 시도 가능 |
| `EXPOSURE-ACCOUNT` | WARN | 취약 버전 + Actions 켜짐 + 가입 폐쇄 → 로그인 계정만 있으면 가능 |
| `MITIGATION-ACTIONS-OFF` | INFO | 취약 버전이지만 Actions 꺼 둠(임시 완화) |
| `WF-PULL-REQUEST-TARGET` | WARN(취약 시) / INFO(패치 시) | `--workflows`에서 `pull_request_target`을 쓰는 워크플로 파일 |
| `WF-PRT-SECRETS` | WARN(취약 시) / INFO(패치 시) | 그 워크플로가 `secrets.*`를 참조 |
| `WF-NONE` | INFO | `pull_request_target` 워크플로 없음 |

> 스크립트는 판정만 합니다. 업그레이드·설정 변경·시크릿 교체는 직접 해야 합니다.

## 7. 확인 / 미확인

**확인 (2026-12-27 06:15 KST 기준)**

- CVE-2026-159194 원문: Forgejo `< 15.0.15`, `16.x < 17.0.5`, PR 비-브랜치 베이스 → `pull_request_target` 워크플로가 저장소 시크릿에 접근, 2026년 12월 야생 악용.
- CVSS 3.1 **9.9 Critical** (CNA MITRE), CWE-843. NVD 12-24 게시·Deferred.
- 영향·고정 버전: `< 15.0.15`, `16.0.0~17.0.4` → **15.0.15 / 17.0.5**, 둘 다 2026-12-23 릴리스. 17.0.4·15.0.14(12-17)는 미수정.
- 16.x는 2026-10-29 지원 종료(Forgejo security-announcements #63)이고 패치가 없음.
- Actions 기본값은 Forgejo v1.21부터 `true` (Forgejo 관리자 문서).
- 12-22 Codeberg의 Forgejo 조직 대상 악용, Codeberg 사이트 전체 Actions 일시 중단(Codeberg Mastodon). 다른 조직·사용자 영향 없음(Codeberg 주장).
- 12-24 벨기에 CCB "Patch Immediately" 권고. VulnCheck KEV 12-23 등재. CISA KEV·ENISA EU KEV 미등재(12-26 확인).
- 공개 PoC 확인 안 됨. 같은 릴리스에 CVE-2026-159195(6.3)·159196(3.7)·159197(4.2).

**미확인**

- CISA KEV 등재 여부(현재 미등재) — 이후 변경 가능.
- Codeberg 외 다른 Forgejo 인스턴스의 악용 피해·전 세계 노출 인스턴스 수(공개 수치 없음).
- Codeberg 사고에서 공격자가 실제로 읽은 시크릿 내용·범위. Forgejo·Codeberg 모두 "무엇을 바꿨는지, 시크릿을 읽었는지" 밝히지 않았습니다.
- README 변조 커밋(16:48 UTC)과 Actions 익스플로잇의 연결 — 두 프로젝트 모두 확인하지 않음.
- 공격자 신원(Codeberg의 "기여자" 주장 vs 당사자 반박) — 자기 보고이며 확인되지 않음.
- 17.0.4·15.0.14를 이미 쓰고 있었더라도 그동안 열린 PR이 오염됐는지는 인스턴스별 확인이 필요합니다.

## 8. 출처

- CVE.org — CVE-2026-159194 (CNA MITRE, 2026-12-24) · [CVE-2026-159195](https://www.cve.org/CVERecord?id=CVE-2026-159195) · [CVE-2026-159196](https://www.cve.org/CVERecord?id=CVE-2026-159196) · [CVE-2026-159197](https://www.cve.org/CVERecord?id=CVE-2026-159197)
- NVD — [CVE-2026-159194](https://nvd.nist.gov/vuln/detail/CVE-2026-159194) (2026-12-24, Deferred)
- GitHub Advisory DB — [GHSA-vvr4-4jjm-86rw](https://github.com/advisories/GHSA-vvr4-4jjm-86rw) (2026-12-24, Critical 9.9, EPSS 0.917%)
- Forgejo security-announcements — [#66 Forgejo v15.0.15 and v17.0.5](https://codeberg.org/forgejo/security-announcements/issues/66) (2026-12-23) · [#63 (16.x EOL 2026-10-29)](https://codeberg.org/forgejo/security-announcements/issues/63)
- Forgejo 릴리스 노트 — [17.0.5.md](https://codeberg.org/forgejo/forgejo/src/branch/forgejo/release-notes-published/17.0.5.md) · [15.0.15.md](https://codeberg.org/forgejo/forgejo/src/branch/forgejo/release-notes-published/15.0.15.md)
- Forgejo releases — [forgejo.org/releases](https://forgejo.org/releases/) (v17.0.5 stable 2027-01-28까지 · v15.0.15 LTS 2027-07-15까지 · 16.x discontinued)
- Forgejo Actions administrator guide — [Enabling/Disabling](https://forgejo.org/docs/latest/admin/actions/) ("As of Forgejo v1.21, Actions is enabled by default")
- Codeberg (Mastodon) — [2026-12-22 19:02 UTC 공지](https://social.anoxinon.de/@Codeberg/117831508891479730)
- Forgejo (FLOSS.social) — [2026-12-22 19:26 UTC 경고](https://floss.social/@forgejo/117831604053194879)
- CCB Belgium — [Warning: Critical Vulnerability in Forgejo Exploited in the Wild, Patch Immediately!](https://ccb.belgium.be/advisories/warning-critical-vulnerability-forgejo-exploited-wild-patch-immediately) (2026-12-24)
- 분석·보도 — Corgea, [Forgejo Actions flaw exploited on Codeberg](https://corgea.com/research/forgejo-actions-pull-request-target-base-ref-cve-2026-159194-december-2026) · HOL, [Forgejo Actions Unpatched Exploit Hits Codeberg Repo](https://hol.org/blog/forgejo-actions-unpatched-exploit) · Ostorlab, [Forgejo Actions Flaw Exposes Secrets](https://blog.ostorlab.co/forgejo-actions-flaw-secrets-cve-2026-159194.html) · Rescana, [Forgejo Pull Request Base Branch Flaw](https://www.rescana.com/post/forgejo-cve-2026-159194-pull-request-target-actions-secret-theft-upgrade-now) · Patronum, [Exploited Forgejo flaw exposes Actions secrets](https://patronum.si/blog/forgejo-pull-request-secrets-exposure-exploited) · ExploitPulse, [CVE-2026-159194 (VulnCheck KEV, CISA KEV 미등재)](https://exploitpulse.com/cve/CVE-2026-159194) · CyberSIXT, [Forgejo Actions flaw CVE-2026-159194 exploited, fix released](https://cybersixt.com/originals/forgejo-actions-vulnerability) · Radixical, [Forgejo releases its security fix and says Actions can go back on](https://radixical.com/forgejo-actions-unpatched-flaw-december-2026) · SecurityOnline, [Forgejo Zero-Day CVE-2026-159194 Exploited in the Wild](https://securityonline.info/forgejo-zero-day-cve-2026-159194-exploited/)
