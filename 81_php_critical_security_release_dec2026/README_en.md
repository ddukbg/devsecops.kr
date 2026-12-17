# PHP security release of 2026-12-17 — four CRITICAL issues (8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1)

[한국어](README.md) | [English](README_en.md)

On 2026-12-17 at 14:22 UTC the PHP team published security releases for all five supported branches at once: **PHP 8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1**. Four of the fixed issues are **CRITICAL, each rated CVSS v4.0 9.2**.

The day before the release (12-16) the PHP team wrote:

> The issues rated CRITICAL require either non-default configuration or uncommon setups.

So the CRITICAL rating applies only to configurations that are not the default. The "Trigger" column below is that configuration.

## At a glance

| Item | Detail |
| --- | --- |
| Release | Published 2026-12-17 14:22 UTC (announced 12-16) |
| Fixed versions | 8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1 |
| CRITICAL | 4 issues, all CVSS v4.0 **9.2** |
| Included from earlier releases | PHP2Shell (CVE-2026-109618·109619, 10-21) and the 18 fixes of 11-19 (CVE-2026-115560·129289 etc.) |
| End of life | **PHP 8.2 stops receiving security fixes on 2026-12-31** — likely the last upstream security release for it |
| In-the-wild exploitation | None found in public sources as of 2026-12-17 |
| Korean exposure | Not published |

## The four CRITICAL issues

| CVE | Advisory | Component | Trigger | Impact |
| --- | --- | --- | --- | --- |
| **CVE-2026-151113** | GHSA-6mvj-rw88-vq2q | `apache2handler` (mod_php) | With a local PHP-backed `ErrorDocument 400` (for example `/err.php`), a malformed chunked `multipart/form-data` POST makes Apache internally redirect into PHP while the first request is live; the nested request's shutdown frees memory the first request still uses | Unauthenticated worker termination; command execution demonstrated |
| **CVE-2026-150630** | GHSA-q3c8-9r63-7m6r | `apache2handler` (mod_php) | A script included through `virtual()` or SSI is aborted (fatal error, execution time limit, or client disconnect with `ignore_user_abort` off) and the including script keeps running on invalid shared variables and VM stack | Memory corruption, process memory disclosure, command execution demonstrated |
| **CVE-2026-128988** | GHSA-8w5p-3fr7-83xp | `ext-standard` (`escapeshellcmd()`, `mail()`) | Request data reaches `mail()`'s fifth argument (shell-based `sendmail_path`) or the output of `escapeshellcmd()` while the charset is GBK, GB18030, Big5, Shift_JIS, EUC-TW, or a double-byte Windows ANSI code page (932, 936, **949**, 950) | Arbitrary command execution as the PHP user |
| **CVE-2026-150691** | GHSA-72xx-jh52-448m | `ext-opcache` (JIT) | JIT enabled (off by default) + several processes sharing one OPcache, and a process terminated mid-compilation (SIGTERM from `request_terminate_timeout`, OOM killer, a crash from another bug) | Repeated worker crashes; potential code execution |

Configurations running **only PHP-FPM or PHP-CGI** are not affected by 151113 or 150630 — both use the in-process Apache request lifecycle. For 128988 the demonstrated trigger needs a legacy multibyte charset on either side; systems where PHP and the shell both use a C or UTF-8 locale are not affected. 150691 requires the JIT, which is off by default (`opcache.jit_buffer_size=0`, and since 8.5 `opcache.jit=disable`).

## Other fixes in the same release

| CVE | Issue | Rating |
| --- | --- | --- |
| CVE-2026-150690 | OPcache shared cache type confusion crashes workers | Moderate |
| CVE-2026-151070 | MySQLnd `gb18030` escaping bypass → SQL injection | confirmed |
| CVE-2026-151083 | MySQLnd over-reads in greeting and column definition packets | Moderate |
| CVE-2026-150387 | PHP-FPM status page XSS | confirmed |
| CVE-2026-150728 | Session files handler leaks path existence in strict mode | confirmed |
| CVE-2026-150739 | Unbounded loop in `DateTimeZone::getTransitions()` | confirmed |
| CVE-2026-151055 · 151056 | SOAP WSDL self-reference and unbounded group references crash PHP | Moderate |
| CVE-2026-151112 | PDO_Firebird BLOB fetch returns uninitialized memory | confirmed |
| CVE-2026-150185 | Stale multibyte state in shell escaping hangs ZTS builds | confirmed |
| CVE-2024-8928 | Temporary files left by aborted requests fill the disk | confirmed |

Ratings are copied from the GitHub advisories; items without a rating shown there are marked "confirmed".

## What to do now

1. **Check the version** and move each system to the fixed version for its branch — app servers, container base images and CI images alike.
   ```bash
   php -v
   php -i | grep -i 'Server API'
   ```
2. **Check the SAPI.** `apache2handler` means the Apache module; `fpm-fcgi` and `cgi-fcgi` are outside 151113 and 150630.
   ```bash
   apache2ctl -M | grep -i php     # Debian/Ubuntu
   httpd -M | grep -i php          # RHEL family
   ```
3. **Temporary workarounds** (patching is the only complete fix; these narrow the trigger paths).
   - Move from `mod_php` to PHP-FPM, or set `ErrorDocument 400 default` and `ErrorDocument 500 default`.
   - `opcache.jit=disable`, `opcache.jit_buffer_size=0`.
   - Use a C or UTF-8 locale for `LC_CTYPE`, `LANG` and `LC_ALL` on both PHP and the shell; pin `mail.force_extra_parameters`; prefer `proc_open()` with an argument array.
   - Settings apply after workers restart. If workers are crash-looping because of the JIT, a restart or reload clears the stale data (PHP-FPM `emergency_restart_threshold` and `emergency_restart_interval` can automate it).

## Read-only check script

`check_php_critical_dec2026.sh` only reads the host: PHP version, SAPI, OPcache JIT settings, locale, `mail.force_extra_parameters`, and Apache `ErrorDocument` configuration. It changes nothing.

```bash
bash check_php_critical_dec2026.sh              # check this host
bash check_php_critical_dec2026.sh --json       # JSON output
bash check_php_critical_dec2026.sh --self-test  # 39 rule assertions
```

## Unconfirmed / limits

- **In-the-wild exploitation**: no exploitation report was found on php.net, the GitHub advisories or secondary coverage as of 2026-12-17 23:40 KST. CISA KEV status was not checked.
- **Korean exposure**: no public data on the PHP version mix of Korean hosting or enterprise servers; `mod_php` share, legacy locale use and JIT adoption are all unpublished.
- **128988 reachability**: exploitation needs request data to reach `mail()`'s fifth argument or an `escapeshellcmd()` execution path, which depends on application code and cannot be judged by a host script.
- **150691**: an attacker cannot choose the moment a process is terminated, so practical exploitation is hard even though the advisory considers a complete remote exploit feasible. The advisory states command execution was not demonstrated.
- **8.6.1 changelog date**: the 8.6.1 section of php.net ChangeLog-8 is dated `03 Dec 2026`; the release announcement is dated 12-17, and this document uses the announcement date.

## Sources

- php.net News Archive 2026 — https://www.php.net/archive/2026.php (12-17 release, 12-16 pre-announcement)
- php.net ChangeLog 8 — https://www.php.net/ChangeLog-8.php (GHSA to CVE mapping for 8.6.1)
- GitHub php/php-src Security Advisories — https://github.com/php/php-src/security/advisories (GHSA-6mvj-rw88-vq2q · q3c8-9r63-7m6r · 8w5p-3fr7-83xp · 72xx-jh52-448m)
- Aikido — https://www.aikido.dev/blog/php-security-release-17-december-2026 (PHP 8.2 EOL 2026-12-31, cumulative scope)

## DM keyword

Comment **`PHPSEC`** on the post and we will send this document and the check script link by DM.
