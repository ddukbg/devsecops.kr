# Ansible Galaxy 제로데이 침해 — 아무도 설치하지 않았는데, 에러 로그로 AWS 키와 GitHub 토큰이 새나갔다 (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> 2026-12-30 06:34 KST 발행 · 인스타그램 [@devsecops.kr](https://www.instagram.com/p/DhjDZUPo-WV/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/DhjD0xwE2ln) → [2/3](https://www.threads.com/@devsecops.kr/post/DhjD8rYkw9S) → [3/3](https://www.threads.com/@devsecops.kr/post/DhjEFDNk5Fn) · DM 키워드 `GALAXY`

Ansible 공식 레지스트리 **Ansible Galaxy**(galaxy.ansible.com)의 제로데이 취약점이 실제로 악용됐습니다. 2026년 **12월 7일 09:02~09:18 UTC(약 16분)** 공격자가 컬렉션 **6개·14개 버전**을 업로드했고, 아무도 그 컬렉션을 설치하거나 플레이북을 실행하지 않았는데도 Galaxy 서버에서 공격자 코드가 돌았습니다. 공개 **Import 로그**에 Galaxy의 AWS 액세스 키 쌍, 운영 DB 비밀번호, **Galaxy API 토큰 31개**, **GitHub 사용자 토큰 62개**, 관리자 4명의 비밀번호 해시, GitHub OAuth 클라이언트 시크릿, Django 시크릿 키, Redis 비밀번호가 그대로 남았습니다.

> 한 줄 요약: **업로드된 문서 조각(doc fragment)을 읽던 `ansible-doc`이 그 안의 파이썬 코드를 실행했고, 운영 자격증명을 쥔 import 작업자가 그 코드를 돌린 뒤, 실패한 에러 출력이 공개 Import 로그로 복사됐습니다. 외부 C2 서버는 없었습니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 대상 | Ansible Galaxy (galaxy.ansible.com) — Ansible 공식 컬렉션 레지스트리 |
| 공격 시각 | **2026-12-07 09:02~09:18 UTC** (Galaxy 자체 Import 기록, Lava Security) — 공개 미러 기록 기준 **09:11~09:22 UTC** (StepSecurity). 출처에 따라 약 2~4분 차이 |
| 규모 | 컬렉션 **6개·14개 버전**: `exfilpoc`(8개 버전), `exfilprobe`, `exfilprobe2`(2개), `exfilprobe3`, `exfilprobe4`, `exfilprobe5` |
| 발동 조건 | **Galaxy에 컬렉션을 업로드할 수 있는 계정**(퍼블리셔)이면 누구나. 설치·플레이북 실행 불필요 |
| 노출된 것 (공개 Import 로그) | Galaxy API 토큰 **31개** · GitHub 사용자 토큰 **62개** · 운영 DB 비밀번호 · AWS 액세스 키 쌍 · GitHub OAuth 앱 클라이언트 시크릿 · Django 시크릿 키 · Redis 비밀번호 · 관리자 **4명** 비밀번호 해시 |
| 공격자 코드가 센 DB 규모 | 사용자 계정 **38,215** · API 토큰 **6,686** · 연동 GitHub 계정 **20,432** (이메일·조직 멤버십 조회 권한 요청) |
| 실패한 시도 | 새 AWS 키 생성 · 다른 역할(assume role) 시도는 **거부**됨 (Lava) |
| 공격자 교신 채널 | **외부 C2 서버·악성 도메인 없음.** 유출 통로는 Galaxy 자기 웹 화면(Import 로그) |
| 발견·공개 | 12/26 Lava가 첫 컬렉션 발견 → Red Hat 제보 → 같은 날 약 **16:25 UTC** Galaxy 오프라인 → **12/27 19:24 UTC** Red Hat 커밋 `8dc9a6b`(`run_ansible_doc = False`) → **12/28 14:20 UTC** Ansible 커뮤니티 공식 침해 인정·자격증명 로테이션·전체 세션 만료 |
| 지금 할 일 | GitHub OAuth의 "Ansible Galaxy" 앱 해지 · 게시용 Galaxy API 토큰 교체 · 셀프호스티드 `galaxy_ng`/Automation Hub `run_ansible_doc = False` · 12/7 이후 다운로드분 해시 대조 |
| DM 키워드 | `GALAXY` |

## 무슨 일이 있었나

### 1) 12월 7일 16분, 14개 버전 업로드

- 공격자는 12월 7일 **09:02~09:18 UTC**(Lava의 Galaxy 자체 Import 기록 기준)에 컬렉션 6개를 14개 버전으로 업로드했습니다. StepSecurity는 공개 미러 기록으로 같은 업로드를 **09:11~09:22 UTC**(약 11분)로 봤습니다.

| 컬렉션 | 버전 수 | 시각 (UTC) | 한 일 |
| --- | ---: | --- | --- |
| `exfilpoc` | 8 | 09:02~09:18 | 작업자 환경변수·`~/.aws`·K8s 토큰 읽기, Galaxy DB에 로그인해 사용자 GitHub OAuth 토큰·관리자 해시 조회 |
| `exfilprobe` | 1 | 09:09 | 클라우드·Kubernetes 자격증명 탐색 |
| `exfilprobe2` | 2 | 09:11~09:12 | 작업자 자격증명으로 닿는 범위 시험 (첫 버전은 실패) |
| `exfilprobe3` | 1 | 09:13 | Galaxy 인프라 내부로 더 접근 시도 |
| `exfilprobe4` | 1 | 09:14 | Galaxy 설정·시크릿 파일 검색 |
| `exfilprobe5` | 1 | 09:15 | 작업자의 개발 설정 파일 읽기 |

- 컬렉션은 사실상 비어 있는 모듈 하나 + 문서 조각(doc fragment) 하나로 구성됐고, doc fragment에 페이로드가 들어 있었습니다. 검색 지표: `pwnfrag.py`, 모듈 `pwn`, Import 로그 문자열 `pwnfrag-db9-done`.
- 공격자는 계정 하나의 네임스페이스에서 올렸습니다. 그 네임스페이스는 6월부터 평범한 컬렉션을 올려 온 계정이어서, **소유자가 공격자인지 탈취된 계정인지는 아직 미확인**입니다(StepSecurity는 네임스페이스 이름을 밝히지 않음).

### 2) 왜 뚫렸나 — 세 가지가 동시에 어긋났습니다

1. **`ansible-doc`이 문서 조각 안의 파이썬 코드를 그냥 실행했습니다.** 컬렉션을 업로드하면 Galaxy는 문서를 만들려고 `ansible-doc`을 돌리는데, `ansible-doc`은 doc fragment·filter/test 플러그인 같은 파이썬 파일을 import합니다. 그 파일 최상단의 코드가 import worker 안에서 바로 실행됩니다.
2. **import worker가 운영 자격증명을 쥔 채, 격리 없이 돌았습니다.** 이 작업자는 Galaxy가 쓰는 자체 자격증명 — PostgreSQL DB 비밀번호, 스토리지 접근 권한, Kubernetes 서비스 계정 토큰 — 을 가지고 있었습니다.
3. **Galaxy가 실패한 에러 출력(stderr)을 공개 Import 로그에 그대로 복사했습니다.** 페이로드는 결과를 에러 출력에 찍고 일부러 실패하도록 만들어졌고, 업로더는 공개 Import 로그 화면에서 결과를 읽었습니다.

→ 그래서 **외부 C2 서버도, 차단할 악성 도메인(IoC)도 없습니다.** StepSecurity의 표현: "There is no network indicator to block." 나가는 트래픽만 보는 방화벽·네트워크 탐지로는 잡히지 않습니다.

### 3) 무엇이 새었나

- **공개 Import 로그에 그대로 남은 값**: Galaxy API 토큰 **31개**, GitHub 사용자 토큰 **62개**, 운영 DB 비밀번호, AWS 액세스 키 쌍, Galaxy의 GitHub OAuth 앱 클라이언트 시크릿, Galaxy Django 시크릿 키, Redis 비밀번호, 관리자 **4명** 비밀번호 해시 (Lava).
  - Lava의 'Supply Chain Impact' 절은 "The logs exposed API tokens for 12 Galaxy administrators"라고도 표현합니다. 토큰 개수 집계(31개)와 관리자 해시(4명) 외에, 관리자 계정에 딸린 API 토큰이 12개라는 뜻으로 읽히는 서술이라 두 표현을 함께 적어 둡니다(아래 `sources.md` 참고).
- **공격자 코드가 센 DB 규모**: 계정 **38,215개**, API 토큰 **6,686개**, 연동 GitHub 계정 **20,432개**. Galaxy 설정이 GitHub에 이메일 주소와 조직 멤버십 읽기 권한을 요청했기 때문에, GitHub 토큰이 이 정보에 접근할 수 있었을 수 있습니다(Lava).
- 새 AWS 키 생성·다른 역할(assume role) 시도는 **거부**됐습니다.
- StepSecurity는 12월 7일~26일 사이 Galaxy에 게시된 **1,026개 컬렉션 버전(318개 컬렉션)**을 공개 미러·유지관리자 소스·두 번째 미러·Harden-Runner로 대조해 **사용자가 설치할 컬렉션의 악성 변경은 발견하지 못했다**고 밝혔습니다. 다만 "전면 안전(all-clear)은 아니다"고 명시했습니다.
- `ansible` PyPI 패키지는 이 기간 영향 없음(마지막 릴리스 15.1.0·14.7.0은 12월 1일 업로드). `ansible-core`는 Galaxy로 빌드되지 않습니다.
- Ansible 15.2.0·community.general 14.2.0 릴리스는 Galaxy 복구까지 보류됐습니다.

## 누가 확인해야 하나

- **12월 7일~26일 사이 `galaxy.ansible.com`(또는 미러·캐시·사내 프록시)에서 컬렉션·롤을 내려받은 모든 환경.** 12월 7일 이전에 설치하고 그 뒤 다시 받지 않은 사본은 위험이 낮습니다.
- **GitHub으로 Galaxy에 로그인한 적이 있는 계정.** Galaxy는 로그인 때 GitHub가 발급한 OAuth 토큰을 저장했고 공격자가 그 토큰을 조회했습니다. `galaxy_ng` 공개 코드는 추가 GitHub 권한을 요청하지 않으므로 공개 프로필 읽기 수준일 가능성이 높지만, Red Hat 운영 설정은 비공개이므로 **권한 해지는 무조건** 하십시오.
- **Galaxy API 토큰으로 컬렉션을 게시한 적이 있는 사람.**
- **`galaxy_ng` 또는 Red Hat Private Automation Hub를 셀프호스티드로 운영 중인 팀**(컬렉션 업로드를 허용하는 경우).

## 지금 할 일

1. **GitHub OAuth 앱 해지** — GitHub → Settings → Applications → Authorized OAuth Apps에서 **"Ansible Galaxy"** 앱 삭제. 게시용 Galaxy API 토큰도 교체.
2. **셀프호스티드 importer 설정** — `galaxy_ng`·Private Automation Hub는 importer 설정에 **`run_ansible_doc = False`** 를 넣으세요(StepSecurity: `/etc/galaxy-importer/galaxy-importer.cfg`). Red Hat이 수정판을 낼 때까지 유지하고, **12월 7일 이후 import 기록에서 doc fragment·filter plugin이 있는 컬렉션**을 점검하세요. import worker가 쥔 자격증명도 교체합니다.
3. **업로드 처리 워커 격리** — 업로드된 코드를 운영 자격증명(DB·스토리지·K8s 토큰) 없이 격리된 작업자에서 실행하고, **에러 출력(stderr)을 공개 로그로 복사하지 않게** 설정하세요.
4. **12월 7일 이후 다운로드분 확인** — 원본 `.tar.gz`가 있으면 SHA-256을 승인 당시 체크섬과 비교하고, 설치 파일만 있으면 Galaxy 바깥의 신뢰할 수 있는 사본(유지관리자 git 태그·GitHub 릴리스)과 비교하세요. 의심스러우면 그 자동화가 닿았던 모든 호스트와 자격증명(클라우드·SSH·vault·네트워크 장비)을 침해 범위로 보고 교체합니다.
5. **증거 보존** — CI 캐시, Artifactory·Nexus 원격 캐시, Private Automation Hub 캐시를 아직 지우거나 재동기화하지 마세요.
6. **Galaxy가 돌아와도** Red Hat이 영향 버전을 발표하기 전까지 새로 내려받지 말고, 이미 가진 사본을 쓰세요. 커뮤니티 컬렉션은 서명이 없어(`signatures: []`) 서명 검증이 도움이 되지 않습니다.

## 읽기 전용 점검 스크립트

`check_galaxy_oauth_and_importer.sh` — **읽기 전용, 네트워크 없음, 변경 없음.**

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/127_ansible_galaxy_breach_dec2026/check_galaxy_oauth_and_importer.sh
bash check_galaxy_oauth_and_importer.sh --self-test   # 내장 테스트
bash check_galaxy_oauth_and_importer.sh               # 이 컴퓨터 점검
```

점검 내용:

- `/etc/galaxy-importer/galaxy-importer.cfg`, `./galaxy-importer.cfg`, `$GALAXY_IMPORTER_CFG`에서 **`run_ansible_doc` 설정** 읽기 — 없거나 `true`면 경고, `false`면 통과
- `--search DIR`(기본 현재 폴더) 아래 배포 설정(`clowd-app.yaml` 등)에서 `run_ansible_doc` 확인
- `~/.ansible/collections`, `/usr/share/ansible/collections`(또는 `$ANSIBLE_COLLECTION_DIRS`)의 `GALAXY.yml`에서 Galaxy에서 받은 컬렉션 목록·버전·`download_url` 표시
- `--logs DIR`(선택) 아래 파일에서 침해 지표(`pwnfrag.py`, `pwnfrag-db9-done`, `exfilpoc`, `exfilprobe`) 검색
- `ANSIBLE_GALAXY_TOKEN`·`GALAXY_API_TOKEN` 등 토큰 환경변수의 **이름만** 표시(값은 출력하지 않음)
- 종료 코드: `0` 이상 없음 / `1` 조치 필요(설정 미비·지표 발견) / `2` 점검할 대상 없음·사용법 오류

## 미확인·주의

- **Red Hat의 공식 근본 원인 보고서는 아직 나오지 않았습니다.** 위 원인 분석은 Lava·StepSecurity가 공개 증거(공개된 컬렉션·Import 로그·`galaxy_ng` 소스·커밋 `8dc9a6b`)로 재구성한 것입니다.
- **Hosted Automation Hub(console.redhat.com)에서 실제로 악용됐는지는 미확인.** 같은 importer를 쓰고, Red Hat이 바꾼 파일도 그 배포 설정입니다.
- **업로드에 쓰인 네임스페이스 소유자가 공격자인지, 탈취된 계정인지 미확인.**
- **Lava의 "AI 도구가 쓰였을 가능성"은 추정**입니다(코드 실패 뒤 빠르게 수정본이 올라온 속도 때문). 확정 사실이 아닙니다.
- 공격자가 확보한 자격증명으로 무엇을 더 했는지는 Red Hat 조사만이 답할 수 있습니다.
- Lava의 시각(09:02~09:18 UTC)과 StepSecurity의 시각(09:11~09:22 UTC)은 서로 다른 기록(Galaxy 자체 Import 기록 vs 공개 미러)에서 나온 값입니다.

## DM으로 보내는 것 (`GALAXY`)

- 쉬운 요약(이 문서) + 읽기 전용 점검 스크립트 `check_galaxy_oauth_and_importer.sh` + 기술 정리
- GitHub 폴더: `127_ansible_galaxy_breach_dec2026`

## 출처

- Lava Security — [Ansible Registry Breach: Full Technical Details](https://lava.security/blog/ansible-galaxy-zero-day-breach) (Shaul Rachmani, Michael Katchinskiy, 2026-12-29)
- StepSecurity — [Ansible Galaxy Compromise: What We Verified Across 1,026 Collection Versions, and How to Check Your Exposure](https://www.stepsecurity.io/blog/ansible-galaxy-compromise-what-we-verified-how-to-check-exposure) (Venkata Gopi Yamparala, 2026-12-28)
- GitHub — [ansible/galaxy_ng 커밋 8dc9a6b](https://github.com/ansible/galaxy_ng/commit/8dc9a6bbf5febf8fc697b0b33d579ae2dc91f655) "update importer cfg (#1080)", 2026-12-27 19:24:31 UTC — `openshift/clowder/clowd-app.yaml`에 `run_ansible_doc = False` 한 줄
- 상세 대조·표기 차이는 [sources.md](sources.md)
