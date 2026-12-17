# PHP 2026-12-17 보안 릴리즈 — CRITICAL 4건 (8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1)

[한국어](README.md) | [English](README_en.md)

2026-12-17 14:22 UTC, PHP 개발팀이 지원 중인 5개 브랜치의 보안 릴리즈를 한 번에 공개했습니다. **PHP 8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1** 이고, 이번 릴리즈에서 고정된 취약점 중 **CRITICAL 4건은 모두 CVSS v4.0 9.2** 입니다.

PHP 팀은 릴리즈 전날(12-16) 공지에서 이렇게 밝혔습니다.

> The issues rated CRITICAL require either non-default configuration or uncommon setups.

CRITICAL 등급은 **기본 설정이 아니거나 흔치 않은 구성**에서만 해당한다는 뜻입니다. 아래 표의 "발동 조건"이 그 구성을 정리한 것입니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 릴리즈 | 2026-12-17 14:22 UTC 공개 (12-16 사전 공지) |
| 브랜치별 패치 | 8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1 |
| CRITICAL | 4건, 전부 CVSS v4.0 **9.2** |
| 누적 포함 | 10-21 PHP2Shell(CVE-2026-109618·109619), 11-19 18건(CVE-2026-115560·129289 등) |
| 지원 종료 | **PHP 8.2는 2026-12-31** — 이번이 마지막 업스트림 보안 릴리즈 |
| 야생 악용 | 2026-12-17 기준 공개 자료에서 확인되지 않음 |
| 국내 노출 규모 | 미공개 |

## CRITICAL 4건

| CVE | 권고 | 대상 | 발동 조건 | 피해 |
| --- | --- | --- | --- | --- |
| **CVE-2026-151113** | GHSA-6mvj-rw88-vq2q | `apache2handler`(mod_php) | PHP가 처리하는 로컬 `ErrorDocument 400`(예: `/err.php`) 상태에서 잘못된 chunked `multipart/form-data` POST. Apache가 응답을 만들 때 내부 리다이렉트로 PHP 요청이 중첩되고, 두 번째 요청 종료가 첫 요청 메모리를 해제 | 인증 없이 워커 종료 · 코드 실행 재현 |
| **CVE-2026-150630** | GHSA-q3c8-9r63-7m6r | `apache2handler`(mod_php) | `virtual()` 또는 SSI로 include한 PHP 스크립트가 중단(치명적 오류, 실행 시간 초과, `ignore_user_abort`가 꺼진 상태의 클라이언트 연결 끊김)될 때 호출 스크립트가 깨진 공유 변수·VM 스택 위에서 계속 실행 | 메모리 손상 · 프로세스 메모리 노출 · 코드 실행 재현 |
| **CVE-2026-128988** | GHSA-8w5p-3fr7-83xp | `ext-standard`(`escapeshellcmd()`, `mail()`) | 요청값이 `mail()` 5번째 인자(`additional_parameters`, 셸 기반 `sendmail_path`)나 `escapeshellcmd()` 출력 실행 경로에 닿고, 문자셋이 GBK·GB18030·Big5·Shift_JIS·EUC-TW 또는 Windows 더블바이트 ANSI 코드페이지(932·936·**949**·950)일 때 | PHP 프로세스 권한 명령 실행 |
| **CVE-2026-150691** | GHSA-72xx-jh52-448m | `ext-opcache`(JIT) | `opcache.jit` 활성(기본 꺼짐) + 여러 프로세스가 OPcache 공유 + 컴파일 도중 프로세스 종료(SIGTERM `request_terminate_timeout`, OOM 킬러, 다른 버그로 인한 크래시) | 워커 반복 크래시 · 잠재적 코드 실행 |

**PHP-FPM·PHP-CGI만 쓰는 구성**은 151113·150630의 대상이 아닙니다. 두 취약점은 Apache 모듈이 프로세스 안에서 요청 수명 주기를 다시 시작하는 경로를 사용합니다. 128988은 PHP와 셸이 **둘 다 C 또는 UTF-8 로캘**이면 시연된 발동 경로가 없습니다. 150691은 JIT가 꺼져 있으면(`opcache.jit_buffer_size=0`, 8.5부터는 `opcache.jit=disable`이 기본) 해당하지 않습니다.

## 같은 릴리즈에 들어온 나머지 수정

| CVE | 내용 | 등급 |
| --- | --- | --- |
| CVE-2026-150690 | OPcache 공유 캐시 타입 혼동으로 워커 크래시 | Moderate |
| CVE-2026-151070 | MySQLnd `gb18030` 문자셋 이스케이프 우회 → SQL 인젝션 | 확인 |
| CVE-2026-151083 | MySQLnd 인사·컬럼 정의 패킷 오버리드 | Moderate |
| CVE-2026-150387 | PHP-FPM 상태 페이지 XSS | 확인 |
| CVE-2026-150728 | 세션 파일 핸들러가 strict 모드에서 경로 존재를 노출 | 확인 |
| CVE-2026-150739 | `DateTimeZone::getTransitions()` 무한 루프 DoS | 확인 |
| CVE-2026-151055 · 151056 | SOAP WSDL 자기 참조·깊이 제한 없는 그룹 참조로 크래시 | Moderate |
| CVE-2026-151112 | PDO_Firebird BLOB 조회가 초기화되지 않은 메모리 반환 | 확인 |
| CVE-2026-150185 | ZTS 빌드에서 셸 이스케이프 멀티바이트 상태가 남아 요청이 멈춤 | 확인 |
| CVE-2024-8928 | 중단된 요청이 남긴 임시 파일이 디스크를 채움 | 확인 |

등급 표기는 GitHub 권고에 표시된 값을 그대로 옮겼고, 권고에 등급 표시가 없는 항목은 "확인"으로 적었습니다.

## 지금 할 일

1. **버전 확인** — 운영 중인 브랜치의 고정 버전 이상으로 올립니다. 컨테이너 베이스 이미지·CI 이미지·앱 서버를 모두 셉니다.
   ```bash
   php -v
   php -i | grep -i 'Server API'
   ```
2. **SAPI 확인** — `Server API`가 `apache2handler`면 Apache 모듈입니다. PHP-FPM(`fpm-fcgi`)·CGI(`cgi-fcgi`)는 151113·150630 대상이 아닙니다.
   ```bash
   apache2ctl -M | grep -i php     # Debian/Ubuntu
   httpd -M | grep -i php          # RHEL 계열
   ```
3. **즉시 완화(패치 전)** — 완전한 수정은 패치뿐이고, 아래는 발동 경로만 줄입니다.
   - `mod_php` → PHP-FPM 전환, 또는 `ErrorDocument 400 default` · `ErrorDocument 500 default`
   - `opcache.jit=disable`, `opcache.jit_buffer_size=0`
   - PHP와 셸의 `LC_CTYPE`·`LANG`·`LC_ALL`을 C 또는 UTF-8로 통일, `mail.force_extra_parameters`를 관리자가 고정, 셸을 부르지 않는 `proc_open()` 배열 인자 사용
   - 설정 변경은 워커 재시작 뒤 반영됩니다. JIT 때문에 워커가 반복해 죽는 상태라면 재시작·리로드로 남은 데이터가 지워집니다(PHP-FPM `emergency_restart_threshold`·`emergency_restart_interval`).

## 점검 스크립트 (읽기 전용)

`check_php_critical_dec2026.sh` 는 이 호스트의 PHP 버전·SAPI·OPcache JIT 설정·로캘·`mail.force_extra_parameters`·Apache `ErrorDocument` 설정을 읽기만 합니다. 파일을 수정하지 않습니다.

```bash
bash check_php_critical_dec2026.sh              # 이 호스트 점검
bash check_php_critical_dec2026.sh --json       # JSON 출력
bash check_php_critical_dec2026.sh --self-test  # 판정 규칙 39건 자체 검사
```

## 미확인 / 한계

- **야생 악용 여부**: 2026-12-17 23:40 KST 기준 php.net·GitHub 권고·2차 보도에서 악용 보도를 확인하지 못했습니다. CISA KEV 등재 여부도 확인하지 않았습니다.
- **국내 노출 규모**: 국내 호스팅·기업 서버의 PHP 버전 분포는 공개 자료가 없습니다. `mod_php` 비중, 레거시 로캘 사용 여부, JIT 활성 비율 모두 미공개입니다.
- **128988의 실제 발동 가능성**: 요청값이 `mail()` 5번째 인자나 `escapeshellcmd()` 실행 경로에 닿아야 합니다. 애플리케이션 코드에 달려 있어 스크립트로 판정할 수 없습니다.
- **JIT 150691**: 공격자가 프로세스 종료 시점을 직접 고를 수 없어 "완전한 원격 익스플로잇은 가능하다"는 권고 표현과 별개로 실무 발동 난이도는 높습니다. 권고는 명령 실행을 시연하지 못했다고 적었습니다.
- **8.6.1 ChangeLog 날짜**: php.net ChangeLog-8의 8.6.1 절은 `03 Dec 2026`으로 표기되어 있습니다. 릴리즈 공지는 12-17이고, 이 문서는 공지 날짜를 기준으로 씁니다.

## 출처

- php.net News Archive 2026 — https://www.php.net/archive/2026.php (2026-12-17 릴리즈, 2026-12-16 사전 공지)
- php.net ChangeLog 8 — https://www.php.net/ChangeLog-8.php (8.6.1 GHSA·CVE 대조)
- GitHub php/php-src Security Advisories — https://github.com/php/php-src/security/advisories (GHSA-6mvj-rw88-vq2q · q3c8-9r63-7m6r · 8w5p-3fr7-83xp · 72xx-jh52-448m)
- Aikido — https://www.aikido.dev/blog/php-security-release-17-december-2026 (PHP 8.2 EOL 2026-12-31, 누적 패치 범위)

## DM 키워드

댓글에 **`PHPSEC`** 을 남기면 이 문서와 점검 스크립트 링크를 DM으로 보냅니다.
