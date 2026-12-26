# Adminer <= 6.3.3 인증 전 코드 실행 — PDO PostgreSQL · `?db=` NUL 바이트 (GHSA-ppcf-545x-q33p / PKSA-spqx-vywz-bqz9)

[한국어](README.md) | [English](README_en.md)

Adminer는 **로그인 확인보다 먼저** 방문자가 적은 DB 서버로 접속합니다(`auth.inc.php` 252행). PostgreSQL PDO 드라이버(`pdo_pgsql`)는 `?db=` 값을 연결 문자열에 따옴표로 감싸 넣는데 **NUL 바이트(`%00`)는 걸러내지 않았습니다**. PHP가 그 지점에서 문자열을 자르면 닫는 따옴표가 사라지고, 이어서 붙는 사용자 이름(`username`)이 libpq 접속 옵션으로 읽힙니다. 그 옵션 중 `sslkey=/path:k`는 OpenSSL이 그 경로의 파일을 **공유 라이브러리로 로드**하게 하고, 방문자는 같은 요청 본문(16KB 초과 시 `/proc/self/fd/N` 임시파일)으로 그 파일을 보냅니다. 계정 없이 코드가 웹 서버 계정 권한으로 실행됩니다.

> 한 줄 요약: **Adminer 6.3.4(2026-12-25)에서 고쳤지만, 2026-12-26 14:13 KST 기준 공식 Docker 이미지 `latest`·`6`·`standalone`·`fastcgi`는 아직 6.3.2입니다. 5.x 고정판은 없습니다. 야생 악용 보고는 아직 없고, 권고에 동작하는 Docker PoC가 공개돼 있습니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| GHSA / Packagist | **GHSA-ppcf-545x-q33p** (vrana/adminer, 2026-12-25 공개) · **PKSA-spqx-vywz-bqz9** (Packagist, critical) |
| CVE | **미부여** (권고 "No known CVE" · Packagist `cve: null` · NVD 키워드 검색 없음, 2026-12-26 확인) |
| 이름 | Anyone who can open the login page can run code on the server (PDO PostgreSQL, NUL byte in db) |
| 심각도 | **Critical 9.8** — `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` (7월 MSSQL 드라이버 권고 GHSA-r4x9-5m63-3vxw 벡터 재사용) · CWE-88 / CWE-158 |
| 영향 버전 | Adminer **<= 6.3.3** (Composer `vrana/adminer`, 단일 PHP 파일, 공식 Docker 이미지 6.x·5.x) |
| 패치 | **Adminer 6.3.4** (2026-12-25 10:15 UTC) — `PdoDb::dsn()`에서 NUL 거부(모든 PDO 드라이버) |
| 제보 | thecasual |
| 공식 Docker 이미지 | **2026-12-26 14:11~14:13 KST 실측**: `latest` `6` `standalone` `fastcgi` → **6.3.2** (2026-12-21 02:49 UTC 푸시, digest `sha256:4a422b3bb2b5…`) · `5` → 5.5.1 · `docker-library/official-images`도 `latest=6.3.2` 매핑 유지 |
| 같은 릴리스의 다른 수정 | GHSA-g58q-jvwr-x3pg (High, `>= 4.8.1, <= 6.3.3`, MySQL·MariaDB 덤프 가져오기 시 행 텍스트가 관리자 SQL로 실행) |
| 악용 상황 | 야생 악용 공개 보고 없음(2026-12-26 확인) · CVE 미부여로 CISA KEV 등재 불가 · **동작하는 Docker PoC가 권고에 포함(공개)** |
| 점검 스크립트 | 읽기 전용 `check_adminer_exposure.sh` (`--self-test` **56/56**, `--json`, `--quiet`, `--root`, `--dir`, `--logs`, 종료 코드 0/1/2, 네트워크·docker 실행 없음) |
| DM 키워드 | `ADMINER98` |

## 1. 무슨 일인가 — 원리

GHSA-ppcf-545x-q33p Details(원문 요약):

1. `auth.inc.php`가 **로그인 검사 전**(252행) 방문자가 지정한 서버로 접속합니다.
2. `PgsqlDb::attach()`는 DB 이름에서 따옴표와 백슬래시만 이스케이프하고 **NUL은 처리하지 않았습니다**(`pgsql.inc.php` 173~187행). 6.3.1이 `pgsql` 확장 경로에는 NUL 검사를 넣었지만(24행, `pg_connect()`가 던지기 때문), **PDO 경로에는 없었습니다**. 두 확장이 다 있으면 `?ext=pdo`로 PDO가 선택됩니다.
3. PDO는 첫 NUL까지의 문자열만 복사하고(`pdo_dbh.c` 462행), `pdo_pgsql`이 이어서 `user='...'`, `password='...'`를 붙입니다(`pgsql_driver.c` 1534행). libpq는 `dbname='a connect_timeout=30 user='`를 한 값으로 읽고, 그 뒤에 오는 사용자 이름을 **접속 옵션**으로 해석합니다.
4. `sslkey=/path:k`는 OpenSSL **엔진**을 지정합니다(`fe-secure-openssl.c` 1147행). OpenSSL은 `/`로 시작하는 이름을 공유 라이브러리로 로드하고 생성자(constructor)가 실행됩니다.
5. PHP는 16KB를 넘는 요청 본문을 열린 임시 파일로 유지하므로 `/proc/self/fd/<번호>`가 방문자가 올린 바로 그 파일입니다. 번호는 현재 이미지에서 6, php-fpm에서 5, Apache에서 11로 늘 같고, 틀린 번호는 다른 오류를 내 로그인 횟수 제한 안에서 시도해볼 수 있습니다.

**일상 비유**: 문지기에게 신분증 검사를 받기 전에, 가짜 주소로 창고 열쇠를 미리 꺼내는 셈입니다. 비밀번호 규칙은 연결 뒤에 검사하므로 아무리 강해도 소용없습니다.

### 수정 내용 (6.3.4, 2026-12-25)

```diff
--- a/adminer/include/pdo.inc.php
+++ b/adminer/include/pdo.inc.php
 		function dsn(string $dsn, string $username, string $password, array $options = array(), string $class = 'PDO'): string {
+			if (strpos($dsn, "\0") !== false) {
+				return lang('Invalid credentials.'); // PDO cuts the DSN at NUL so the closing quote would be lost
+			}
```

`PdoDb::dsn()`에서 NUL을 거부하도록 바꿔 **모든 PDO 드라이버**에 적용됩니다. 권고에 따르면 이 변경 후에는 공격이 아무것도 실행하지 않았습니다.

### 같은 릴리스의 다른 권고 — GHSA-g58q-jvwr-x3pg

6.3.4는 **SQL 가져오기(Import) 시 쿼리 분리 문제**도 고칩니다(`GHSA-g58q-jvwr-x3pg`, High, 영향 4.8.1~6.3.3, MySQL·MariaDB에서 테이블 행 텍스트가 관리자 SQL로 실행될 수 있음). 이번 편은 인증 전 RCE(GHSA-ppcf-545x-q33p)만 다룹니다.

## 2. 영향

- **웹 서버 계정으로 코드 실행**: 로그인 페이지에 닿을 수 있으면 누구나. root는 아니며, **컨테이너에서 호스트로의 탈출은 시연되지 않았습니다**(THN).
- **Adminer 변조**: 공식 Docker 이미지에서는 웹 루트(`/var/www/html`)를 그 계정이 소유하므로 Adminer 자체를 바꿔, 들어오는 모든 사용자의 DB 로그인 정보를 수집할 수 있습니다.
- **내부 DB 접근**: 그 네트워크에서 Adminer가 닿는 데이터베이스까지 접근할 수 있습니다.
- **재현 환경**: 공식 이미지 6.3.3, 6.3.2, 5.4.2, 5.0.6 · Debian 13 Apache mod_php · nginx + php-fpm (6.3.3). 공식 6.x Docker 빌드는 `pdo_pgsql`을 설치합니다.

## 3. 발동 조건과 예외

공개된 공격 체인이 성립하려면 **네 가지**가 모두 필요합니다(권고·THN).

1. **PHP에 `pdo_pgsql` 확장** — MySQL만 쓰는 팀도 PHP 런타임에 확장이 깔려 있으면 해당됩니다(드라이버 유무는 DB 종류가 아니라 PHP에 달림).
2. **웹 서버에서 공격자 호스트로의 아웃바운드 연결** — 방문자가 적은 DB 주소로 실제 연결을 시도해야 합니다.
3. **임시 디렉터리가 `noexec`가 아님** — 요청 본문 임시파일이 로드 대상.
4. **OpenSSL 3.x + engine 지원** — `sslkey=/path:k` 로 라이브러리 로드.

- **도움이 되지 않는 것들**: 강한 비밀번호(연결 뒤 검사) · **`login-ip` 플러그인**(127.0.0.1만 허용해도 코드가 실행됨, `adminer:6.3.2` 이미지에서 테스트됨).
- **예외 후보**: `adminer-*-mysql*.php` MySQL 전용 단일 파일 빌드는 PostgreSQL 드라이버를 등록하지 않아 이 경로에 해당하지 않습니다. `pdo_pgsql`이 없는 PHP 런타임도 마찬가지입니다.
- **임시 완화(권고에 "테스트 안 함"으로 표시)**: Adminer 앞단 HTTP 인증, 쿼리 문자열에 `%00`이 들어온 요청 차단.
- **공격 흔적**: 접근 로그에 `db=...%00`과 `username` 안의 `sslkey`가 함께 남습니다.
- **`?ext=pdo`**: `pgsql`과 `pdo_pgsql`을 둘 다 가진 PHP에서 방문자가 PDO 경로를 고를 수 있습니다. 6.3.1의 NUL 검사는 `pgsql` 확장 경로에만 있었습니다.

## 4. 버전·패치 현황 (2026-12-25~26 조회)

| 대상 | 상태 | 근거 |
| --- | --- | --- |
| Adminer (PHP 파일·Composer) | **패치 6.3.4** (2026-12-25 10:15 UTC) | vrana/adminer 릴리스 v6.3.4 · 커밋 `70adce68`(PostgreSQL PDO: Disallow NUL in the database name) · `8955449f`(Release 6.3.4) |
| Adminer Docker Hub `latest`·`6`·`standalone`·`6-standalone` | **미갱신 = 6.3.2** | Docker Hub tags API: last_updated 2026-12-21 02:49 UTC, digest `sha256:4a422b3bb2b5…` (2026-12-26 14:11 KST 재확인) |
| Docker Hub `fastcgi`·`6-fastcgi` | **미갱신 = 6.3.2** | 2026-12-21 02:48~49 UTC 푸시 |
| Docker Hub `5`·`5.5.1`·`5-standalone`·`5-fastcgi` | **취약 = 5.5.1** (고정 5.x 없음) | `docker-library/official-images` 매핑 · THN "no fixed 5.x release" |
| `docker-library/official-images` `library/adminer` | **`latest` → 6.3.2 매핑 유지** | 2026-12-26 14:13 KST 원문 확인 (`Tags: 6.3.2, 6, latest, …`) |
| `TimWolla/docker-adminer` 빌드 저장소 | PR #258 "Update to Adminer 6.3.4" 머지(2026-12-25 20:58 UTC) | 커밋 `950dac9a`. **머지됐지만 Docker Hub 재빌드·태그 푸시는 아직 확인되지 않음** |
| CVE | 미부여 | GHSA "No known CVE" · Packagist `cve: null` · NVD 검색 결과 없음 |
| CISA KEV | 해당 없음 | CVE 미부여. (참고: 오래된 Adminer SSRF CVE-2021-21311은 2025-09부터 KEV) |

## 5. 지금 할 일

```bash
# 1) Adminer 버전 확인 — 파일·이미지 양쪽
grep -aoE '@version [0-9]+\.[0-9]+\.[0-9]+' /var/www/html/adminer.php /var/www/html/adminer-*.php 2>/dev/null
# 공식 docker 이미지 안의 버전 (예: 컨테이너 이름 adminer)
docker exec adminer grep -aoE '@version [0-9]+\.[0-9]+\.[0-9]+' /var/www/html/index.php /var/www/html/adminer.php 2>/dev/null
docker image inspect adminer:latest --format '{{.Id}} {{.Created}}'

# 2) 6.3.4로 교체 — 다른 파일명으로 둔 사본도 찾기
find / -xdev -type f \( -iname 'adminer*.php' -o -iname 'index.php' \) 2>/dev/null | head -50
# 도커: 공식 이미지에 6.3.4 태그가 나오기 전에는 pull만으로 안 됩니다. 나오면 컨테이너 재생성(recreate)

# 3) PHP에 pdo_pgsql 확장이 있는지
php -m 2>/dev/null | grep -iE '^pdo_pgsql$|^pgsql$'
grep -RE '^[[:space:]]*extension[[:space:]]*=[[:space:]]*"?pdo_pgsql' /etc/php 2>/dev/null | grep -v mods-available

# 4) /tmp가 noexec인지 (권고 체인은 noexec가 아닐 때 성립)
findmnt -no OPTIONS /tmp 2>/dev/null || grep ' /tmp ' /proc/mounts

# 5) 접근 로그에서 공격 흔적
grep -aE 'db=[^ &"]*%00' /var/log/nginx/access.log* /var/log/apache2/access.log* 2>/dev/null | grep -a 'sslkey' | head
```

- **로그인 페이지가 외부에 열려 있었다면**: 교체만으로 끝내지 말고 ① 배포 파일을 알려진 정상본과 비교(변조 확인) ② 의심 설치 기간에 만들거나 바꾼 DB 계정 자격증명 교체.
- **당장 교체가 어렵다면**: 네트워크·리버스 프록시·HTTP 인증으로 로그인 페이지 접근을 제한. `%00` 포함 요청 차단은 권고가 **테스트하지 않았다**고 표시한 완화책입니다. `login-ip` 플러그인은 소용없었습니다.
- **MySQL만 쓰는 팀**: `php -m | grep pdo_pgsql`로 확장 여부부터 확인. 없으면 확장을 빼는 것도 방법이고, 있으면 6.3.4로 올리세요.

## 6. 점검 스크립트 — `check_adminer_exposure.sh`

읽기 전용·네트워크 없음·`docker`/`php` 실행 없음. `--root` 아래 파일만 읽습니다.

```bash
bash check_adminer_exposure.sh --root /                      # 사람용 요약
bash check_adminer_exposure.sh --root / --dir /srv/app --json
bash check_adminer_exposure.sh --root / --logs /var/log/nginx --quiet
bash check_adminer_exposure.sh --self-test                   # 56/56
```

| 코드 | 의미 |
| --- | --- |
| `ADM-VULN` (HIGH) | Adminer <= 6.3.3 파일 발견 (`@version` 헤더) |
| `ADM-FIXED` (INFO) | 6.3.4 이상 |
| `ADM-MYSQL-ONLY-BUILD` (INFO) | `adminer-*-mysql*.php` — PostgreSQL 드라이버 미등록 |
| `ADM-UNKNOWN-VERSION` (WARN) | adminer 파일인데 버전 표기 없음 |
| `PHP-PDO-PGSQL-PRESENT` (WARN) | php.ini/conf.d에 `pdo_pgsql` 활성(mods-available·주석 제외) 또는 `pdo_pgsql.so` 존재 |
| `PHP-PGSQL-ONLY` / `PHP-PDO-PGSQL-ABSENT` (INFO) | pgsql만 활성 / pdo_pgsql 미활성 |
| `TMP-EXEC` / `TMP-NOEXEC` (INFO) | /tmp 마운트 옵션 |
| `OPENSSL3-ENGINES` (INFO) | OpenSSL 3.x engines 디렉터리 존재 |
| `DOCKER-ADMINER-TAG-STALE` (HIGH) | compose/Dockerfile이 `adminer:latest`·`6`·`6.3.2`·`5` 등. 2026-12-26 기준 latest=6.3.2 |
| `DOCKER-ADMINER-TAG-FIXED` (INFO) | compose/Dockerfile이 6.3.4 이상 고정 |
| `LOG-ATTACK-SIGNATURE` (HIGH) | `--logs`에서 `db=…%00` + `sslkey` 요청 |
| `LOGS-NO-SIGNATURE` (INFO) | 로그에서 패턴 없음 |

종료 코드: `0` HIGH/WARN 없음 · `1` HIGH/WARN 발견 · `2` 잘못된 옵션/루트 없음.

## 7. 확인된 것 · 미확인

**확인 (2026-12-25~26 직접 조회)**
- GHSA-ppcf-545x-q33p: Critical 9.8, `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`, CWE-88·158, 영향 `<= 6.3.3`, 패치 6.3.4, CVE 없음, 제보 thecasual, 5단계 원리·4가지 조건·`login-ip` 무효(테스트)·임시 완화 2종(미테스트).
- 릴리스 v6.3.4 2026-12-25 10:15 UTC · 커밋 `70adce68` · CHANGELOG "PostgreSQL PDO: Disallow NUL in the database name (GHSA-ppcf-545x-q33p)".
- Packagist `PKSA-spqx-vywz-bqz9` (critical, `cve: null`) · 같은 릴리스 `GHSA-g58q-jvwr-x3pg` (high, 4.8.1~6.3.3).
- Docker Hub tags API(2026-12-26 14:11 KST): `latest`·`standalone`·`6.3.2`·`6`·`fastcgi` 모두 2026-12-21 푸시·6.3.2, `5`=5.5.1. `docker-library/official-images` 매핑도 `latest=6.3.2`.
- TimWolla/docker-adminer PR #258 머지(12-25 20:58 UTC) — 태그 재푸시는 미확인.
- The Hacker News 2026-12-25 (Swati Khandelwal): Docker Hub 1억 회 이상 pull, 발행 시점 야생 악용 보고 없음, 5.x 고정판 없음, 호스트 탈출 미시연.
- 재현 환경: 이미지 6.3.3·6.3.2·5.4.2·5.0.6, Debian 13 Apache mod_php·nginx+php-fpm(6.3.3).

**미확인**
- CVE 번호 부여 시점 · CISA KEV 등재 · 실제 야생 악용 사례.
- 공식 Docker 이미지가 6.3.4로 갱신되는 시점(2026-12-26 14:13 KST 시점 미갱신).
- 국내 노출 규모·실제 피해 사례.
- 임시 완화책 2종(HTTP 인증 앞단, `%00` 차단)의 실제 차단 효과 — 권고가 테스트하지 않음.
- 5.x 고정판 제공 여부.

## 8. 출처

- GitHub Advisory — https://github.com/vrana/adminer/security/advisories/GHSA-ppcf-545x-q33p
- Adminer v6.3.4 릴리스 — https://github.com/vrana/adminer/releases/tag/v6.3.4
- Adminer CHANGELOG — https://github.com/vrana/adminer/blob/main/CHANGELOG.md
- Packagist 권고 — https://packagist.org/packages/vrana/adminer/advisories (PKSA-spqx-vywz-bqz9)
- Docker Hub `adminer` 태그 — https://hub.docker.com/_/adminer/tags
- official-images 매핑 — https://github.com/docker-library/official-images/blob/master/library/adminer
- TimWolla/docker-adminer PR #258 — https://github.com/TimWolla/docker-adminer/pull/258
- The Hacker News (2026-12-25) — https://thehackernews.com/2026/12/adminer-fixes-critical-pre-auth-rce.html

## 9. 참고

- 이 편 자산: `slides/` (9장, 1·3번 MP4), `caption.txt`, `threads.txt`, `check_adminer_exposure.sh`, `bgm.txt`.
- 인스타그램·Threads 라이브 URL은 `threads.txt` 끝에 기록합니다.
- 뉴스픽 파트너스: `partners.newspic.kr` 검색이 `login?ref=NO_LOGIN`으로 리다이렉트되어 제휴 링크는 넣지 않았습니다.
- 이 문서는 공개 권고·릴리스 노트·Docker Hub API를 정리한 것이며 PoC를 실행하지 않았습니다.
