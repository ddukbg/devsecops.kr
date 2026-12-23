# W3C 공개 HTML 검사기(Nu HTML Checker) 취약점으로 32시간 내부 침해 · 전 계정 비밀번호 초기화 (2026-12-19~22)

[한국어](README.md) | [English](README_en.md)

웹 표준 기구 **W3C**가 공개 HTML 검사기 **Nu HTML Checker(vnu)** 의 취약점으로 내부망까지 뚫렸습니다. 2026년 12월 19일 공격자는 무인증 요청 하나로 검사기 서버에서 명령을 실행했고, 이후 **32시간** 동안 SSH 키와 시스템 비밀번호로 내부 서버·설정관리·백업·소스코드 저장소를 옮겨 다녔습니다. 20일 W3C가 만들지 않은 **액세스 토큰 알림**으로 탐지했고 같은 날 16:40 UTC에 활동을 차단했지만, 계정 비밀번호 해시 디렉터리·내부 DB·임직원·이사회 메일함 등이 유출로 간주되어 **전 계정 비밀번호가 초기화**됐습니다.

> 핵심 한 줄: **정문이 아니라 길가에 열어둔 무료 서류 검사 창구입니다.** 제출한 규칙표(`schema`) 안에 실행 명령을 숨겼더니, 검사원이 서버 안에서 그대로 실행했습니다. 검사기는 `schema`·`preset` 파라미터로 받은 URL을 presets 파일과 비교하지 않고 가져와 컴파일했고, `data:` URL도 그대로 받았습니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| **사건** | W3C 내부 침해 — 2026-12-19 침입, 12-20 탐지·차단(16:40 UTC 이후 활동 없음), 내부 이동 **32시간** |
| **취약점** | `GHSA-h42g-x9f9-rgvr` — "Remote code execution in the checker service through request-supplied schemas" · CVSS 3.1 **9.8 Critical** (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`) · **CVE 없음** · CWE-73·94 |
| **대상** | Nu HTML Checker (`vnu`, `validator/validator`) — 웹 서비스(`nu.validator.servlet.Main`, `vnu.war`, Docker image, npm `vnu-jar`, `vnu.jar`) |
| **원인** | `schema`·`preset` 요청 파라미터가 임의 schema URL(`data:` 포함)을 받아 컴파일 → Schematron → XSLT → 번들 **Saxon 9.1** reflexive Java 확장 → `java.lang.Runtime.exec()` · `unparsed-text()` |
| **영향 차이** | jar/war/npm/Docker → **명령 실행 + 파일 읽기** · Maven `nu.validator:validator` + Saxon-HE → **파일 읽기만** · CLI 단독 → **무영향** (신뢰할 수 없는 URL을 넘기는 래퍼는 예외) |
| **패치** | **26.12.22** — 내장 프리셋만 허용, Schematron 지원 제거, Saxon 번들·의존성 제거 · npm 12-22 09:44 UTC / Maven 11:26 UTC / GitHub latest 12:53 UTC / `ghcr.io` latest 12:56 UTC |
| **유출로 간주** | W3C 계정 비밀번호(해시) 디렉터리 · 내부 DB(회원·참여자) · 임직원·이사회 메일함 · 내부 문서·지원 티켓 · 소스코드·설정·서버 간 통신 자격증명 |
| **변경 없음 / 미확인** | W3C 스펙·발행 문서 변조 없음 · W3C 시스템에서 메일 발송 정황 없음 · 정보 악용 정황 없음(조사 중) · 피해 규모·공격자 신원 미공개 |
| **점검 스크립트** | 읽기 전용 `check_vnu_exposure.sh` (`--self-test` **37/37**, `--json`, `--live`, 종료 코드 0/1/2) |
| **원문** | W3C 사고 보고서(2026-12-21) · GitHub Advisory `GHSA-h42g-x9f9-rgvr`(2026-12-22) · Corgea 기술 분석(2026-12-22) · The Hacker News(2026-12-22) · HOL(2026-12-22) |

## 1. 타임라인

| 시각 (UTC) | 무슨 일 |
| --- | --- |
| 2026-12-17 01:49 | `vnu-jar` **26.12.17** 배포 — 마지막 취약 npm 릴리스 |
| 2026-12-19 | 공격자가 `validator.w3.org/nu` 서버에서 취약점으로 명령 실행. SSH 키·시스템 비밀번호(설정·백업 시스템 자격증명 포함)로 내부 이동 시작 |
| 12-19 ~ 12-20 | **32시간** 동안 다수 서버·설정관리 시스템·소스코드 저장소 읽기 권한. 해시 비밀번호 디렉터리, 내부 DB(회원·참여자), 임직원·이사회 메일함, 내부 문서·지원 티켓, 소스·설정·서버 간 자격증명 복사. 메일에서 결제·은행·암호화폐 키워드 검색 → 금전 목적 추정 |
| 2026-12-20 | W3C가 만들지 않은 **액세스 토큰 알림**으로 탐지. 영향 서비스 중단·키·토큰 폐기·공격자 주소 차단. **16:40 UTC** 이후 공격자 활동 없음 |
| 2026-12-20 13:15 | 수정 커밋 3건(`cf8fa88594` · `d604c23c94` · `f180e4c48f`) 작성 |
| 2026-12-21 | W3C 사고 보고서 공개, 전 계정 비밀번호 초기화, HTML 검사기 + CSS·국제화·Feed·RDF·Link 검증기 중단 |
| 2026-12-22 09:44 | `vnu-jar` **26.12.22** npm 배포 (GitHub Actions trusted publishing) |
| 2026-12-22 10:54 | `GHSA-h42g-x9f9-rgvr` 공개 (CVSS 9.8, no CVE) |
| 2026-12-22 11:26 | `nu.validator:validator` 26.12.22 Maven Central 배포 |
| 2026-12-22 12:53~12:56 | GitHub `latest` 릴리스·`ghcr.io/validator/validator:latest` 이미지 재빌드 |
| 2026-12-22 19:10 | Homebrew `vnu` formula는 아직 26.12.17 |

## 2. 왜 뚫렸나 (Root Cause)

| 단계 | 무슨 일이 일어나는가 |
| --- | --- |
| **① 요청이 규칙표를 고른다** | `VerifierServletTransaction.setup()`이 `preset` 파라미터를, 비어 있으면 `schema` 파라미터를 그대로 `schemaUrls`에 넣습니다. 서비스 시작 시 불러온 presets와 비교하지 않습니다. 폼은 두 값을 `multipart/form-data`로 보내므로 쿼리스트링과 **POST 본문** 어디로든 전달됩니다. |
| **② 가져와서 그대로 컴파일한다** | 각 URL은 `resolveSchema()`를 거칩니다. presets에 없는 값이면 `entityResolver.resolveEntity(null, url)`로 가져와 `AutoSchemaReader`로 컴파일합니다. `http:`·`https:`뿐 아니라 **`data:` URL**도 받으므로 공격자는 외부에 아무것도 호스팅할 필요가 없었습니다. Schematron 문서는 jing의 Schematron 지원으로 넘어가 XSLT 스타일시트로 바뀝니다. |
| **③ XPath가 Java를 호출한다** | vnu에 번들된 **Saxon 9.1**은 reflexive Java 확장이 켜져 있어 XPath에서 Java 클래스의 정적 메서드를 직접 호출할 수 있습니다. `java.lang.Runtime.exec()`로 검사기 계정 권한의 명령을 실행하고, `unparsed-text()`로 로컬 파일을 읽습니다(Saxon이 검사기의 URI resolver를 거치지 않고 해석). |

- `Saxon-HE`(Maven `nu.validator:validator` POM 기본)는 Java 호출을 거부하지만 `unparsed-text()` 파일 읽기는 그대로 가능합니다. `Saxon-PE`·`Saxon-EE`는 둘 다 허용합니다.
- 명령줄 검사기(`vnu`, `java -jar vnu.jar`)는 `--schema`를 실행자가 직접 지정하므로 자체로는 영향이 없습니다. 다만 신뢰할 수 없는 schema URL을 CLI나 `SimpleDocumentValidator`로 넘기는 서비스·스크립트는 웹 서비스와 동일하게 영향받습니다.

## 3. 배포 형태별 영향 (26.12.22 이전)

| vnu를 돌리는 방식 | 영향 | 조치 |
| --- | --- | --- |
| 웹 서비스 — `nu.validator.servlet.Main` · `vnu.war` · npm `vnu-jar` · Docker image(`ghcr.io/validator/validator`) · `vnu.jar` | **명령 실행 + 파일 읽기** — 요청을 보낼 수 있는 누구나, 인증 없이, 검사기 실행 계정 권한 그대로 | 26.12.22+ 업그레이드 + 과거 노출 조사 |
| Maven `nu.validator:validator` + POM 기본 `Saxon-HE` | **파일 읽기만** — `unparsed-text()`로 서비스 계정이 읽을 수 있는 로컬 파일 | 업그레이드 + 서비스 계정이 읽을 수 있던 파일 범위 확인 |
| CLI 단독 — `vnu` · `java -jar vnu.jar` | **자체로는 무영향** — `--schema`는 실행자가 지정 | 신뢰할 수 없는 schema URL을 CLI·`SimpleDocumentValidator`로 넘기는 래퍼가 있는지 확인 |
| Maven 서비스 + 클래스패스에 `Saxon-PE`·`Saxon-EE` | **명령 실행까지 가능** | 위 Maven 행 조치에 더해 클래스패스 확인 |

- **버전 태그 컨테이너는 전부 구버전**입니다(최신 태그도 `24.10.17`). `latest`도 **2026-12-22 12:56 UTC 이후** 다시 빌드된 이미지여야 고정본입니다(digest 고정 권장).
- Homebrew `vnu`는 12-22 19:10 UTC 기준 아직 26.12.17입니다. GitHub 릴리스나 npm 패키지를 사용합니다.
- 고정 `latest` 이미지의 라벨: `org.opencontainers.image.revision=f695b15e900fe523120c068d5d1a1ad039d156a1`.

## 4. W3C에서 무슨 일이 일어났나

### 유출로 간주 (W3C: "읽을 수 있었던 것은 전부 노출로 간주")

- **W3C 계정 비밀번호(해시)** — 자격증명 디렉터리 복사. 평문은 아니지만 해시는 오프라인 크래킹 가능 → **전 계정 비밀번호 초기화**
- **내부 데이터베이스** — 회원·참여자 기록
- **임직원·이사회 메일함** — 여러 메일함 복사·열람. 결제·은행·암호화폐 키워드 검색 → 금전 목적 추정
- **내부 문서·지원 티켓** — 일부 회원 전용·이사회 문서 포함
- **소스코드·설정·서버 간 통신 자격증명** — 내부 저장소 소스·설정, 서버 간 안전한 통신 자격증명

### 변경 없음 · 미확인

- W3C 웹 표준 스펙·발행 문서 **변조 없음** (W3C가 직접 확인)
- W3C 시스템에서 **메일 발송 정황 없음**
- 유출 정보 **악용 정황 없음** (현재까지)
- 정확한 피해 계정·메일함·레코드 수, 공격자 신원 **미공개** — 추가 조사 후 상세 보고서 예고
- W3C는 사용자에게 비밀번호 재설정, 은행 계좌 변경·긴급 송금 요청의 전화 재확인, 실제 W3C 대화를 인용한 피싱 주의를 권고

### W3C가 내건 4가지 후속 대책

1. 인터넷 콘텐츠를 처리하는 서비스를 내부 인프라와 **격리**
2. **백업·설정관리 시스템** 경화
3. 시크릿 전용 **시크릿 매니저**로 이전 + 관리자 접근 강화
4. 이상 활동을 시간이 아닌 **분 단위**로 탐지하는 알림

## 5. 패치 26.12.22와 임시 완화

### 패치 내용 (커밋 3건)

- `cf8fa88594` — `resolveSchema()`가 시작 시 preload한 schema만 반환하고, 그 밖의 URL은 "Only built-in schemas are supported." 오류로 거부
- `d604c23c94` — 번들 jing에서 **Schematron 지원 제거** (CLI `--schema`도 Schematron을 받지 않음)
- `f180e4c48f` — **Saxon 번들·의존성 제거**

### 업그레이드 전 임시 완화

- 신뢰할 수 없는 클라이언트가 검사 서비스에 닿지 못하게 차단하거나, 앞단 리버스 프록시에서 `schema`·`preset` 값이 **presets 파일의 값과 정확히 같을 때만** 허용하고 나머지를 거부합니다. **쿼리스트링뿐 아니라 POST 본문(`multipart/form-data`)까지** 검사해야 합니다.
- 미업그레이드 상태에서 검사 서비스를 공개 인터넷에 노출하지 않습니다.

### 공개 인스턴스를 운영했다면 (GHSA 권고)

- **이 경로로 닿을 수 있었던 서버는 침해로 간주**합니다.
- 액세스 로그에서 presets에 없는 `schema`·`preset` 값(`data:` URL, `s.validator.nu`·`c.validator.nu` 밖 호스트, 비표준 `.sch`)을 찾습니다. **POST 본문은 대부분 액세스 로그에 남지 않으므로 깨끗한 로그가 침해 부재를 뜻하지 않습니다.** 프록시·WAF가 본문을 남기면 같은 검사를 multipart 필드에도 수행합니다.
- 검사기 계정이 읽을 수 있던 **모든 자격증명(SSH 키·클라우드 자격증명·환경변수 토큰)을 교체**합니다.
- 검사기는 설계상 임의 URL을 가져오므로 **내부망·메타데이터 엔드포인트·자격증명 저장소에 닿지 못하게 분리**하고, 권한 없는 계정으로 실행합니다.
- 호스트에서 검사기 Java 프로세스의 자식 프로세스(셸·curl·wget), 서비스 계정 소유의 새 파일·SSH 키도 확인합니다.

## 6. 확인된 것과 확인되지 않은 것

### 확인됨

- W3C 공식 사고 보고서(2026-12-21, Director of Systems Vivien Lacourba) — 침입·32시간 이동·유출로 간주한 범위·변조 없음·대응·후속 대책
- GitHub Advisory `GHSA-h42g-x9f9-rgvr`(2026-12-22) — CVSS 3.1 9.8 Critical, CVE 없음, affected `< 26.12.22`, patched `26.12.22`, 영향·패치·우회·공개 인스턴스 권고
- 기술 분석(Corgea 2026-12-22) — `setup()`·`resolveSchema()` 코드 흐름, `data:` URL, Schematron → Saxon 9.1 → `Runtime.exec()`, 수정 커밋 3건, 배포판별 공개 시각, IOC 표
- The Hacker News(2026-12-22) · HOL(2026-12-22) — 배포 형태별 영향 표와 사고 요약 교차 확인

### 미확인

- **공개 PoC 없음** (2026-12-22 기준). W3C 보고서는 공격자가 검사기 서버에서 명령을 실행했다고만 밝힘
- 피해 계정·메일함·레코드 수, 공격자 신원·국가·수법, 유출 정보의 실제 악용 여부 — W3C 조사 진행 중
- 사고에 연루된 공격자 인프라(IP·해시·도구명) — W3C 미공개

## 7. 실무 3분 점검

**① 실행 중인 vnu와 버전 확인**

```bash
# 웹 서비스로 돌고 있는 vnu 찾기
ps -eo pid,user,args | grep '[n]u.validator.servlet.Main'
docker ps --format '{{.Image}}' | grep validator/validator

# 로컬 jar / npm / Maven 버전 (26.12.22 이상이어야 함)
java -jar vnu.jar --version
npm ls vnu-jar 2>/dev/null
mvn -q dependency:tree -Dincludes=nu.validator:validator

# 컨테이너 이미지 빌드 시각 (2026-12-22T12:56Z 이후여야 함)
docker image inspect ghcr.io/validator/validator:latest \
  --format '{{.Created}} {{index .Config.Labels "org.opencontainers.image.revision"}}'
```

**② 액세스 로그에서 이상 `schema`·`preset` 찾기**

```bash
# data: URL이 들어간 schema/preset
grep -iE '[?&](schema|preset)=[^&" ]*data(%3A|:)' access.log

# 값은 공백으로 구분된 URL 목록 — s.validator.nu·c.validator.nu 밖 호스트가 있는지
grep -iE '[?&](schema|preset)=' access.log | grep -ivE 'https?%3A%2F%2F[s|c]\.validator\.nu|https?://[s|c]\.validator\.nu'

# 비표준 .sch 스키마 요청
grep -iE '[?&](schema|preset)=[^&" ]*\.sch' access.log | grep -iv 's.validator.nu.*assertions\.sch'

# 로그 본문에 Java 확장 흔적이 남아 있다면
grep -iE 'unparsed-text\(|java\.lang\.Runtime|java:[a-z]+\.' access.log
```

- POST 본문은 대부분 로그에 남지 않습니다. 리버스 프록시·WAF가 본문을 기록한다면 같은 검사를 multipart 필드에도 합니다.
- 검사기에 POST 본문 인가 필터를 둘 거라면 `presets` 파일의 값과 정확히 일치할 때만 통과시킵니다.

**③ 지금 할 조치**

- **26.12.22로 업그레이드**: npm `vnu-jar@26.12.22`, Maven `nu.validator:validator:26.12.22`, GitHub `latest` 릴리스, `docker pull ghcr.io/validator/validator:latest`(빌드 시각 확인). Homebrew는 아직 26.12.17이므로 쓰지 않습니다.
- 과거에 외부 요청을 받았던 서버는 침해로 간주 → 액세스 로그 점검, 검사기 계정이 읽을 수 있던 자격증명 전부 교체, 의심되면 재빌드
- 검사기를 내부망·클라우드 메타데이터에서 분리하고 비권한 계정으로 실행
- W3C 계정이 있다면 W3C 계정 복구 페이지에서 새 비밀번호 설정, 다른 곳에서 재사용한 비밀번호도 함께 변경

## 8. 읽기 전용 점검 스크립트

`check_vnu_exposure.sh` — 저장소·매니페스트·액세스 로그에서 취약 버전과 이상 요청을 **읽기 전용**으로 검사합니다(아무것도 실행·전송·수정하지 않음).

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/96_w3c_html_checker_32h_breach_dec2026/check_vnu_exposure.sh
bash check_vnu_exposure.sh --self-test                 # 37/37
bash check_vnu_exposure.sh --dir ./repo                 # 저장소·매니페스트·*.log 스캔
bash check_vnu_exposure.sh --dir ./repo --log ./access.log --json
bash check_vnu_exposure.sh --dir ./repo --live          # 실행 중 프로세스·컨테이너·latest 이미지·로컬 vnu
```

- 검사 항목: npm `vnu-jar` · Maven `nu.validator:validator` · `validator/validator` 컨테이너 태그(26.12.22 미만 경고) · `nu.validator.servlet.Main`·`vnu.war` 노출 문자열 · 액세스 로그 `schema=`/`preset=`의 `data:` URL·외부 호스트·비표준 `.sch`·Java XPath 흔적 · `--live`의 실행 중 servlet.Main·컨테이너·latest 이미지 빌드 시각·로컬 `vnu --version`
- 종료 코드: `0` WARN 없음 / `1` WARN·FAIL 발견 / `2` 사용법·경로 오류. `--json`은 `{"ok":…,"findings":…,"infos":…,"scanned":…,"items":[…]}`

## 9. 출처

- W3C, **Security incident of 19–20 December 2026** (2026-12-21) — https://www.w3.org/blog/2026/security-incident-of-19-20-december-2026/
- GitHub Advisory, **GHSA-h42g-x9f9-rgvr — Remote code execution in the checker service through request-supplied schemas** (2026-12-22) — https://github.com/validator/validator/security/advisories/GHSA-h42g-x9f9-rgvr
- Corgea, **Nu HTML Checker RCE was used to breach W3C** (2026-12-22) — https://corgea.com/research/nu-html-checker-vnu-schematron-rce-w3c-breach-december-2026
- The Hacker News, **Hacker Breaches W3C via Critical HTML Validator Flaw, Steals Account Password Hashes** (2026-12-22) — https://thehackernews.com/2026/12/hacker-breaches-w3c-via-critical-html.html
- HOL, **An attacker spent 32 hours inside W3C, and got in through the HTML validator** (2026-12-22) — https://hol.org/blog/w3c-nu-html-checker-breach
- 수정 커밋: https://github.com/validator/validator/commit/cf8fa88594121556003c3cd852aab6e014b925c1 · https://github.com/validator/validator/commit/d604c23c94a5430b094d41c2497657cb58ce3671 · https://github.com/validator/validator/commit/f180e4c48fecf49e4d19f5d87a5f93d16fc4abba
- W3C 상태 페이지: https://status.w3.org/incidents/rldclvrkyfxb
