# Adminer <= 6.3.3 pre-auth code execution — PDO PostgreSQL, NUL byte in `?db=` (GHSA-ppcf-545x-q33p / PKSA-spqx-vywz-bqz9)

[한국어](README.md) | [English](README_en.md)

Adminer **connects to the database server named by the visitor before any login check** (`auth.inc.php` line 252). The PostgreSQL PDO driver (`pdo_pgsql`) put the `?db=` value inside quotes in the connection string but **accepted a NUL byte (`%00`)**. PHP cuts the string there, the closing quote is lost, and the user name that follows is read as libpq connection options. One option, `sslkey=/path:k`, makes OpenSSL load that file as a **shared library**, and the visitor sends the file in the same request (a request body over 16 KB stays in an open temp file, `/proc/self/fd/N`). Result: code runs as the web server user without an account.

> One line: **Fixed in Adminer 6.3.4 (2026-12-25), but as of 2026-12-26 14:13 KST the official Docker image `latest`, `6`, `standalone` and `fastcgi` still point to 6.3.2. There is no fixed 5.x release. No in-the-wild exploitation has been reported; a working Docker PoC is public in the advisory.**

## At a glance

| Item | Detail |
| --- | --- |
| GHSA / Packagist | **GHSA-ppcf-545x-q33p** (vrana/adminer, published 2026-12-25) · **PKSA-spqx-vywz-bqz9** (Packagist, critical) |
| CVE | **None assigned** ("No known CVE", Packagist `cve: null`, no NVD hit, checked 2026-12-26) |
| Title | Anyone who can open the login page can run code on the server (PDO PostgreSQL, NUL byte in db) |
| Severity | **Critical 9.8** — `CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` (reuses the July MSSQL driver vector GHSA-r4x9-5m63-3vxw) · CWE-88 / CWE-158 |
| Affected | Adminer **<= 6.3.3** (Composer `vrana/adminer`, single PHP file, official Docker images 6.x and 5.x) |
| Patch | **Adminer 6.3.4** (2026-12-25 10:15 UTC) — `PdoDb::dsn()` refuses NUL for every PDO driver |
| Reported by | thecasual |
| Official Docker image | **Measured 2026-12-26 14:11–14:13 KST**: `latest` `6` `standalone` `fastcgi` → **6.3.2** (pushed 2026-12-21 02:49 UTC, digest `sha256:4a422b3bb2b5…`) · `5` → 5.5.1 · `docker-library/official-images` still maps `latest` to 6.3.2 |
| Also fixed in 6.3.4 | GHSA-g58q-jvwr-x3pg (High, `>= 4.8.1, <= 6.3.3`, MySQL/MariaDB dump import could run table-row text as administrator SQL) |
| Exploitation | No public in-the-wild report (checked 2026-12-26) · no CVE so not eligible for CISA KEV yet · **working Docker PoC included in the advisory** |
| Check script | Read-only `check_adminer_exposure.sh` (`--self-test` **56/56**, `--json`, `--quiet`, `--root`, `--dir`, `--logs`, exit 0/1/2, no network, never runs docker/php) |
| DM keyword | `ADMINER98` |

## 1. How it works (from the advisory)

1. `auth.inc.php` connects before any login check (line 252) to a server the visitor names.
2. `PgsqlDb::attach()` escapes quotes and backslashes in the database name, not NUL (`pgsql.inc.php` 173–187). 6.3.1 added a NUL check to the plain `pgsql` variant (line 24) because `pg_connect()` throws; the PDO variant kept none. `?ext=pdo` selects PDO when PHP has both.
3. PDO copies the string up to the first NUL (`pdo_dbh.c` 462) and `pdo_pgsql` appends `user='...'`, `password='...'` (`pgsql_driver.c` 1534). libpq reads `dbname='a connect_timeout=30 user='` as one value and treats what follows (the user name) as options.
4. `sslkey=/path:k` names an OpenSSL engine (`fe-secure-openssl.c` 1147). OpenSSL loads a name starting with `/` as a shared library and its constructor runs.
5. PHP keeps a request body over 16 KB in an open temporary file, so `/proc/self/fd/<number>` is the visitor's own upload. The number was 6 in the current image, 5 under php-fpm and 11 under Apache, and is stable; a wrong guess gives a different error and can be tried within the login limit.

*Everyday analogy: pulling a warehouse key with a fake address before the gatekeeper ever checks your ID. The password rule does not help because it is checked after the connection.*

### The fix (6.3.4, 2026-12-25)

```diff
--- a/adminer/include/pdo.inc.php
+++ b/adminer/include/pdo.inc.php
 		function dsn(string $dsn, string $username, string $password, array $options = array(), string $class = 'PDO'): string {
+			if (strpos($dsn, "\0") !== false) {
+				return lang('Invalid credentials.'); // PDO cuts the DSN at NUL so the closing quote would be lost
+			}
```

The check moved into shared `PdoDb::dsn()`, covering every PDO driver. Per the advisory, with this change the attack runs nothing.

## 2. Impact

- **Code execution as the web server's user** for anyone who can reach the login page. Not root; **container-to-host escape was not demonstrated** (THN).
- **Adminer tampering**: in the official Docker image that user owns the web root, so an attacker can change Adminer itself and collect the database logins of everyone who uses it.
- **Reach databases on its network**.
- **Demonstrated on**: Docker images 6.3.3, 6.3.2, 5.4.2 and 5.0.6; Debian 13 with Apache mod_php and with nginx + php-fpm (6.3.3). Both official 6.x Docker builds install `pdo_pgsql`.

## 3. Conditions and exceptions

All four must hold for the published chain:

1. **`pdo_pgsql` in PHP** — MySQL-only teams are still exposed if the extension is loaded, because the driver depends on PHP, not on the database in use.
2. **Outbound connection from the web server** to a host the attacker controls.
3. **Temporary directory not mounted `noexec`**.
4. **OpenSSL 3.x with engines**.

- **Does not help**: strong passwords (checked after connecting) · the **`login-ip` plugin** (code still ran with only 127.0.0.1 allowed, tested on `adminer:6.3.2`).
- **Likely not affected**: `adminer-*-mysql*.php` single-DB builds (do not register the PostgreSQL driver); PHP runtimes without `pdo_pgsql`.
- **Interim mitigations (marked "not tested" in the advisory)**: HTTP authentication in front of Adminer; rejecting requests with `%00` in the query string.
- **Attack signature in access logs**: `db=...%00` together with `sslkey` in `username`.

## 4. Patch status (checked 2026-12-25–26)

| Target | Status | Evidence |
| --- | --- | --- |
| Adminer PHP file / Composer | **Fixed in 6.3.4** (2026-12-25 10:15 UTC) | Release v6.3.4 · commits `70adce68`, `8955449f` |
| Docker Hub `latest` `6` `standalone` `6-standalone` | **Not rebuilt: 6.3.2** | tags API last_updated 2026-12-21 02:49 UTC, digest `sha256:4a422b3bb2b5…` (rechecked 2026-12-26 14:11 KST) |
| Docker Hub `fastcgi` `6-fastcgi` | **6.3.2** | pushed 2026-12-21 02:48–49 UTC |
| Docker Hub `5` `5.5.1` `5-standalone` `5-fastcgi` | **5.5.1 (affected, no fixed 5.x)** | official-images mapping · THN |
| `docker-library/official-images` `library/adminer` | **still `latest` → 6.3.2** | raw file checked 2026-12-26 14:13 KST |
| `TimWolla/docker-adminer` source repo | PR #258 "Update to Adminer 6.3.4" merged 2026-12-25 20:58 UTC | commit `950dac9a`; **no rebuilt Docker Hub tags yet** |
| CVE | not assigned | GHSA · Packagist `cve: null` · NVD |
| CISA KEV | not listed | no CVE (older Adminer SSRF CVE-2021-21311 has been in KEV since Sep 2025) |

## 5. What to do now

```bash
# 1) Version of Adminer (files and image)
grep -aoE '@version [0-9]+\.[0-9]+\.[0-9]+' /var/www/html/adminer.php /var/www/html/adminer-*.php 2>/dev/null
docker exec adminer grep -aoE '@version [0-9]+\.[0-9]+\.[0-9]+' /var/www/html/index.php /var/www/html/adminer.php 2>/dev/null

# 2) Replace with 6.3.4 — look for copies under other file names too
find / -xdev -type f \( -iname 'adminer*.php' -o -iname 'index.php' \) 2>/dev/null | head -50
# Docker: pulling does not fix it while latest=6.3.2; recreate the container once a 6.3.4 tag exists

# 3) Is pdo_pgsql loaded in PHP?
php -m 2>/dev/null | grep -iE '^pdo_pgsql$|^pgsql$'

# 4) Is /tmp noexec?
findmnt -no OPTIONS /tmp 2>/dev/null || grep ' /tmp ' /proc/mounts

# 5) Search access logs for the attack pattern
grep -aE 'db=[^ &"]*%00' /var/log/nginx/access.log* /var/log/apache2/access.log* 2>/dev/null | grep -a 'sslkey' | head
```

- If the login page was exposed: patching is the first step. Compare deployed files with a known-good copy and rotate database credentials created or changed during a possibly tampered install.
- Until a patch is in place: restrict the login page at the network/web server level (HTTP auth in front; `%00` blocking is untested). `login-ip` does not stop it.
- MySQL-only teams: check `php -m | grep pdo_pgsql`; removing the extension is also a way to narrow exposure.

## 6. Check script — `check_adminer_exposure.sh`

Read-only, no network, never executes `docker` or `php`.

```bash
bash check_adminer_exposure.sh --root /
bash check_adminer_exposure.sh --root / --dir /srv/app --json
bash check_adminer_exposure.sh --root / --logs /var/log/nginx --quiet
bash check_adminer_exposure.sh --self-test   # 56/56
```

Exit codes: `0` no HIGH/WARN · `1` HIGH/WARN found · `2` bad option or missing root.

## 7. Confirmed vs unconfirmed

**Confirmed**: GHSA-ppcf-545x-q33p (Critical 9.8, CWE-88/158, `<= 6.3.3`, patch 6.3.4, no CVE, reporter thecasual, four conditions, `login-ip` ineffective, two untested workarounds) · release v6.3.4 and commit `70adce68` · Packagist PKSA-spqx-vywz-bqz9 (`cve: null`) · GHSA-g58q-jvwr-x3pg in the same release · Docker Hub tags and official-images mapping (2026-12-26) · TimWolla docker-adminer PR #258 merged without a rebuilt tag yet · THN 2026-12-25 (100M+ pulls, no known exploitation, no fixed 5.x, no host escape demonstrated).

**Unconfirmed**: CVE assignment · CISA KEV · in-the-wild exploitation · when the official image will be rebuilt for 6.3.4 · domestic (Korea) exposure · real-world effectiveness of the untested workarounds · any fixed 5.x release.

## 8. Sources

- https://github.com/vrana/adminer/security/advisories/GHSA-ppcf-545x-q33p
- https://github.com/vrana/adminer/releases/tag/v6.3.4
- https://packagist.org/packages/vrana/adminer/advisories
- https://hub.docker.com/_/adminer/tags
- https://github.com/docker-library/official-images/blob/master/library/adminer
- https://github.com/TimWolla/docker-adminer/pull/258
- https://thehackernews.com/2026/12/adminer-fixes-critical-pre-auth-rce.html

## 9. Notes

- Assets: `slides/` (9 slides, 1 and 3 are MP4), `caption.txt`, `threads.txt`, `check_adminer_exposure.sh`, `bgm.txt`.
- NewsPic Partners search redirected to `login?ref=NO_LOGIN`, so no affiliate link is included.
- This document summarises public advisories and does not run the PoC.
