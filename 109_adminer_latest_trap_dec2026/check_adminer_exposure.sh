#!/usr/bin/env bash
# check_adminer_exposure.sh — GHSA-ppcf-545x-q33p / PKSA-spqx-vywz-bqz9
# Adminer <= 6.3.3 pre-auth code execution via PDO PostgreSQL + NUL byte in ?db=
#
# Read-only. Reads files under --root / --dir / --logs only. Makes NO network
# calls, runs NO docker/php binary, changes NO files.
#
# Checks (mapped to the advisory, verified 2026-12-26 KST)
#   A. Adminer files and version (affected: <= 6.3.3, fixed: 6.3.4)
#       ADM-VULN               Adminer <= 6.3.3 file found
#       ADM-FIXED              6.3.4 or later file found
#       ADM-MYSQL-ONLY-BUILD   adminer-*-mysql*.php single-DB build (no PostgreSQL driver registered)
#       ADM-UNKNOWN-VERSION    adminer-like PHP file found but no @version line
#       ADM-ABSENT             no adminer file found under --root/--dir
#   B. PHP runtime (the attack needs pdo_pgsql; MySQL-only teams can still have it)
#       PHP-PDO-PGSQL-PRESENT  pdo_pgsql enabled in php.ini / conf.d (or pdo_pgsql.so present)
#       PHP-PGSQL-ONLY         only plain pgsql enabled (NUL check added in 6.3.1 to that variant)
#       PHP-PDO-PGSQL-ABSENT   php config found, pdo_pgsql not enabled
#       PHP-NO-CONFIG          no php.ini / conf.d found under --root
#   C. Host conditions (needed for the published chain)
#       TMP-EXEC               /tmp (or its mount) is not mounted noexec
#       TMP-NOEXEC             /tmp is mounted noexec
#       OPENSSL3-ENGINES       OpenSSL 3.x engines directory present (sslkey=... loads a library)
#       HOST-UNKNOWN           mount / OpenSSL dirs not readable under --root
#   D. Deployment hints
#       DOCKER-ADMINER-TAG-STALE  compose/Dockerfile uses adminer:latest|6|6.3.2|5|... (still 6.3.2 on Docker Hub)
#       DOCKER-ADMINER-TAG-FIXED  compose/Dockerfile pins 6.3.4 or later
#   E. Access logs (--logs)
#       LOG-ATTACK-SIGNATURE   request with db=...%00 and sslkey in the user name (advisory IOC)
#
# Exit codes: 0 = no HIGH/WARN finding, 1 = finding (HIGH/WARN), 2 = bad option / bad root
#
# Usage
#   bash check_adminer_exposure.sh --root /
#   bash check_adminer_exposure.sh --root / --dir /srv/app --json
#   bash check_adminer_exposure.sh --logs /var/log/nginx --quiet
#   bash check_adminer_exposure.sh --self-test
#
# References (verified 2026-12-26 14:11~14:13 KST)
#   GHSA   https://github.com/vrana/adminer/security/advisories/GHSA-ppcf-545x-q33p
#   Packagist https://packagist.org/packages/vrana/adminer/advisories (PKSA-spqx-vywz-bqz9)
#   Release https://github.com/vrana/adminer/releases/tag/v6.3.4 (2026-12-25 10:15 UTC)
#   Docker Hub tags https://hub.docker.com/_/adminer/tags  (latest = 6.3.2, pushed 2026-12-21)
#   Official images https://github.com/docker-library/official-images/blob/master/library/adminer

set -u

SCRIPT_VERSION="1.0.0"
FIXED_VERSION="6.3.4"
FIXED_MINOR="3"      # fixed within 6.x: >= 6.3.4
DOCKERHUB_NOTE="Docker Hub 2026-12-26 14:11 KST 기준 latest=6.3.2 (12-21 푸시)"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="/"
OPT_LOGS=""
EXTRA_DIRS=()

FINDINGS=()
EXIT_CODE=0
FILES_SCANNED=0

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\r' | tr '\n' ' '
}

add_finding() { # id severity title detail
  local f="$1|$2|$3|$4" e
  for e in "${FINDINGS[@]:-}"; do [ "$e" = "$f" ] && return 0; done
  FINDINGS+=("$f")
  case "$2" in
    HIGH|WARN) if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=1; fi ;;
  esac
}

count_sev() { # HIGH|WARN|INFO
  local f n=0 sev
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    sev="${f#*|}"; sev="${sev%%|*}"
    [ "$sev" = "$1" ] && n=$((n + 1))
  done
  printf '%s' "$n"
}

die_usage() {
  echo "usage: $0 [--root DIR] [--dir DIR] [--logs DIR] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

vercmp() { # a b -> -1 | 0 | 1
  local a="$1" b="$2" i x y
  local -a A B
  IFS='.' read -r -a A <<< "$a"
  IFS='.' read -r -a B <<< "$b"
  for i in 0 1 2 3; do
    x="${A[$i]:-0}"; y="${B[$i]:-0}"
    x="${x%%[!0-9]*}"; y="${y%%[!0-9]*}"
    x="${x:-0}"; y="${y:-0}"
    if [ "$((10#$x))" -gt "$((10#$y))" ]; then echo 1; return 0; fi
    if [ "$((10#$x))" -lt "$((10#$y))" ]; then echo -1; return 0; fi
  done
  echo 0
}

# Print candidate files: adminer*.php plus index.php that look like Adminer
collect_adminer_files() {
  local d f
  local -a roots=()
  roots+=("$OPT_ROOT/var/www" "$OPT_ROOT/srv" "$OPT_ROOT/opt" "$OPT_ROOT/app" "$OPT_ROOT/www"
          "$OPT_ROOT/usr/share/adminer" "$OPT_ROOT/usr/share/nginx" "$OPT_ROOT/home")
  for d in "${EXTRA_DIRS[@]:-}"; do [ -n "$d" ] && roots+=("$d"); done

  for d in "${roots[@]}"; do
    [ -d "$d" ] || continue
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      case "$(basename "$f")" in
        index.php|index.htm)
          if grep -qI 'Adminer' "$f" 2>/dev/null && grep -qI '@version' "$f" 2>/dev/null; then
            printf '%s\n' "$f"
          fi ;;
        *)
          printf '%s\n' "$f" ;;
      esac
    done < <(find "$d" -maxdepth 6 -type f \( -iname 'adminer*.php' -o -iname 'index.php' \) 2>/dev/null)
    # single file passed with --dir
    [ -f "$d" ] && printf '%s\n' "$d"
  done
}

adminer_version_of() { # file -> x.y.z or empty
  local v
  v=$(grep -aoE '@version[[:space:]]+[0-9]+\.[0-9]+(\.[0-9]+)?' "$1" 2>/dev/null | head -1 | sed -E 's/.*@version[[:space:]]+//')
  if [ -z "$v" ]; then
    v=$(grep -aoE 'Adminer[[:space:]]+[0-9]+\.[0-9]+(\.[0-9]+)?' "$1" 2>/dev/null | head -1 | awk '{print $2}')
  fi
  printf '%s' "$v"
}

# ---------------------------------------------------------------- A. Adminer files
PDO_PGSQL_PRESENT=0
ADM_VULN_FOUND=0
check_adminer_files() {
  local f base v n=0
  local -a files=()
  while IFS= read -r f; do [ -n "$f" ] && files+=("$f"); done < <(collect_adminer_files | sort -u)

  for f in "${files[@]:-}"; do
    [ -n "$f" ] || continue
    FILES_SCANNED=$((FILES_SCANNED + 1))
    base=$(basename "$f")
    v=$(adminer_version_of "$f")
    if [ -z "$v" ]; then
      case "$base" in
        adminer*.php) add_finding "ADM-UNKNOWN-VERSION" "WARN" "Adminer 파일 버전 미확인" "$f" ;;
      esac
      continue
    fi
    add_finding "ADM-FILE-FOUND" "INFO" "Adminer 파일" "$f · @version $v"
    case "$base" in
      *-mysql*)
        add_finding "ADM-MYSQL-ONLY-BUILD" "INFO" "MySQL 전용 빌드(PostgreSQL 드라이버 미등록)" "$f · $v"
        continue ;;
    esac
    n=$((n + 1))
    if [ "$(vercmp "$v" "$FIXED_VERSION")" -lt 0 ]; then
      add_finding "ADM-VULN" "HIGH" "Adminer $v 취약(≤ 6.3.3)" "$f · 6.3.4로 교체 필요"
      ADM_VULN_FOUND=1
    else
      add_finding "ADM-FIXED" "INFO" "Adminer $v 고정 버전" "$f"
    fi
  done
  if [ "$n" -eq 0 ] && [ "$FILES_SCANNED" -eq 0 ]; then
    add_finding "ADM-ABSENT" "INFO" "Adminer 파일 없음" "--root/--dir에서 adminer*.php 미발견"
  fi
}

# ---------------------------------------------------------------- B. PHP runtime
check_php() {
  local ini seen=0 hit="" pgsql_only="" f line sofiles
  local -a inis=()
  if [ -d "$OPT_ROOT/etc/php" ]; then
    while IFS= read -r f; do inis+=("$f"); done < <(find "$OPT_ROOT/etc/php" -maxdepth 4 \( -type f -o -type l \) -name '*.ini' 2>/dev/null | grep -v '/mods-available/')
  fi
  [ -f "$OPT_ROOT/etc/php.ini" ] && inis+=("$OPT_ROOT/etc/php.ini")
  if [ -d "$OPT_ROOT/usr/local/etc/php" ]; then
    while IFS= read -r f; do inis+=("$f"); done < <(find "$OPT_ROOT/usr/local/etc/php" -maxdepth 3 \( -type f -o -type l \) -name '*.ini' 2>/dev/null)
  fi
  for f in "${EXTRA_DIRS[@]:-}"; do
    [ -f "$f" ] && case "$f" in *.ini) inis+=("$f") ;; esac
  done

  for f in "${inis[@]:-}"; do
    [ -r "$f" ] || continue
    seen=1
    while IFS= read -r line; do
      line="${line%%;*}"
      case "$line" in
        *pdo_pgsql*) hit="$f" ;;
      esac
    done < <(grep -E '^[[:space:]]*extension[[:space:]]*=[[:space:]]*"?pdo_pgsql' "$f" 2>/dev/null)
    grep -qE '^[[:space:]]*extension[[:space:]]*=[[:space:]]*"?pgsql' "$f" 2>/dev/null && pgsql_only="$f"
  done

  if [ -z "$hit" ]; then
    sofiles=$(find "$OPT_ROOT/usr/lib/php" "$OPT_ROOT/usr/lib64/php" -maxdepth 4 -name 'pdo_pgsql.so' 2>/dev/null | head -3)
    [ -n "$sofiles" ] && hit="$sofiles (pdo_pgsql.so 파일 존재)"
  fi

  if [ -n "$hit" ]; then
    PDO_PGSQL_PRESENT=1
    add_finding "PHP-PDO-PGSQL-PRESENT" "WARN" "pdo_pgsql 확장 활성" "$hit"
  elif [ "$seen" -eq 0 ]; then
    add_finding "PHP-NO-CONFIG" "INFO" "PHP 설정 파일 미발견" "--root 아래 php.ini·conf.d 없음"
  elif [ -n "$pgsql_only" ]; then
    add_finding "PHP-PGSQL-ONLY" "INFO" "pdo_pgsql 없음(pgsql만 활성)" "$pgsql_only · 6.3.1+의 pgsql 경로 NUL 검사 대상"
  else
    add_finding "PHP-PDO-PGSQL-ABSENT" "INFO" "pdo_pgsql 미활성" "이 PHP 설정에서는 PDO PostgreSQL 경로 없음"
  fi
}

# ---------------------------------------------------------------- C. Host conditions
check_host() {
  local mounts="$OPT_ROOT/proc/mounts" line mp opts best_mp="" best_opts="" found=0
  if [ "$OPT_ROOT" = "/" ] && [ ! -r "$mounts" ]; then mounts="/proc/mounts"; fi
  if [ -r "$mounts" ]; then
    while read -r _d mp _fs opts _rest; do
      [ -n "${mp:-}" ] || continue
      case "/tmp" in
        "$mp"|"$mp"/*)
          if [ "${#mp}" -ge "${#best_mp}" ]; then best_mp="$mp"; best_opts="$opts"; fi
          found=1 ;;
      esac
    done < "$mounts"
  fi
  if [ "$found" -eq 0 ]; then
    add_finding "HOST-UNKNOWN" "INFO" "마운트 정보 없음" "$mounts 읽기 불가 · /tmp noexec 여부 미확인"
  else
    case ",$best_opts," in
      *,noexec,*) add_finding "TMP-NOEXEC" "INFO" "/tmp noexec 마운트" "$best_mp ($best_opts)" ;;
      *) add_finding "TMP-EXEC" "INFO" "/tmp 실행 허용" "$best_mp ($best_opts) · 업로드 파일이 라이브러리로 로드될 수 있음" ;;
    esac
  fi

  local eng="" d
  for d in engines-3 x86_64-linux-gnu/engines-3 aarch64-linux-gnu/engines-3 ssl/engines-3; do
    if [ -d "$OPT_ROOT/usr/lib/$d" ] || [ -d "$OPT_ROOT/usr/lib64/$d" ]; then eng="$d"; break; fi
  done
  if [ -n "$eng" ]; then
    add_finding "OPENSSL3-ENGINES" "INFO" "OpenSSL 3.x engines 디렉터리 있음" "usr/lib/$eng · sslkey=/path:k 로 라이브러리 로드 가능"
  fi
  if [ -z "$eng" ] && [ ! -d "$OPT_ROOT/usr/lib/x86_64-linux-gnu" ] && [ ! -d "$OPT_ROOT/usr/lib64" ] && [ ! -d "$OPT_ROOT/usr/lib" ]; then
    add_finding "HOST-UNKNOWN" "INFO" "OpenSSL 엔진 확인 불가" "--root 아래 /usr/lib 없음"
  fi
}

# ---------------------------------------------------------------- D. Deployment hints
check_deploy() {
  local d f line tag rc
  local -a roots=()
  for d in "${EXTRA_DIRS[@]:-}" "$OPT_ROOT/srv" "$OPT_ROOT/opt" "$OPT_ROOT/app" "$OPT_ROOT/home" "$OPT_ROOT/root" "$OPT_ROOT/deploy" "$OPT_ROOT/etc/docker"; do
    [ -n "$d" ] && [ -d "$d" ] && roots+=("$d")
  done
  for d in "${roots[@]:-}"; do
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      while IFS=: read -r ln text; do
        [ -n "$ln" ] || continue
        printf '%s\n' "$text" | grep -qE '^[[:space:]]*image:[[:space:]]*["'"'"']?(library/)?adminer(:[A-Za-z0-9._-]+)?["'"'"']?([[:space:]]|$)' || \
        printf '%s\n' "$text" | grep -qE '^[[:space:]]*FROM[[:space:]]+(library/)?adminer(:[A-Za-z0-9._-]+)?([[:space:]]|$)' || continue
        tag="latest"
        case "$text" in
          *adminer:*)
            tag=$(printf '%s\n' "$text" | sed -E 's/.*adminer:([A-Za-z0-9._-]+).*/\1/' | sed -E 's/["'"'"'].*$//')
            ;;
        esac
        [ -n "$tag" ] || tag="latest"
        case "$tag" in
          6.3.4*|6.[4-9]*|6.[1-9][0-9]*|[7-9].*)
            add_finding "DOCKER-ADMINER-TAG-FIXED" "INFO" "Docker 이미지 고정 태그" "$f:$ln · adminer:$tag" ;;
          *)
            add_finding "DOCKER-ADMINER-TAG-STALE" "HIGH" "Docker adminer:$tag 취약(재빌드 전)" "$f:$ln · $DOCKERHUB_NOTE" ;;
        esac
      done < <(grep -nE '^[[:space:]]*(image:[[:space:]]*["'"'"']?(library/)?adminer(:[A-Za-z0-9._-]+)?["'"'"']?([[:space:]]|$)|FROM[[:space:]]+(library/)?adminer(:[A-Za-z0-9._-]+)?([[:space:]]|$))' "$f" 2>/dev/null)
    done < <(find "$d" -maxdepth 4 -type f \( -iname 'docker-compose*.yml' -o -iname 'docker-compose*.yaml' -o -iname 'compose.yml' -o -iname 'compose.yaml' -o -iname 'Dockerfile*' \) 2>/dev/null)
  done
}

# ---------------------------------------------------------------- E. Access logs
check_logs() {
  local f hits total=0
  [ -n "$OPT_LOGS" ] || return 0
  [ -d "$OPT_LOGS" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    hits=$(grep -aEc 'db=[^ &"]*%00' "$f" 2>/dev/null || true)
    [ "${hits:-0}" -gt 0 ] || continue
    if grep -aq 'sslkey' "$f" 2>/dev/null; then
      total=$((total + hits))
      add_finding "LOG-ATTACK-SIGNATURE" "HIGH" "공격 흔적 의심(db=…%00 + sslkey)" "$f · ${hits}건"
    fi
  done < <(find "$OPT_LOGS" -maxdepth 2 -type f 2>/dev/null | head -50)
  if [ "$total" -eq 0 ]; then
    add_finding "LOGS-NO-SIGNATURE" "INFO" "로그에서 공격 패턴 미발견" "$OPT_LOGS · db=…%00 + sslkey 없음"
  fi
}

run_checks() {
  check_adminer_files
  check_php
  check_host
  check_deploy
  check_logs
}

# ---------------------------------------------------------------- output
print_human() {
  local f id sev title detail
  echo "== adminer exposure check — GHSA-ppcf-545x-q33p (v$SCRIPT_VERSION) =="
  echo "root=$OPT_ROOT · scanned_files=$FILES_SCANNED"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev title detail <<< "$f"
    printf '[%-4s] %-26s %s — %s\n' "$sev" "$id" "$title" "$detail"
  done
  echo "summary: HIGH $(count_sev HIGH) · WARN $(count_sev WARN) · INFO $(count_sev INFO) · exit=$EXIT_CODE"
}

print_quiet() {
  local f id
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    id="${f%%|*}"
    printf '%s\n' "$id"
  done
}

print_json() {
  local f id sev title detail first=1
  printf '{"tool":"check_adminer_exposure.sh","version":"%s","advisory":"GHSA-ppcf-545x-q33p","pkas":"PKSA-spqx-vywz-bqz9","cve":null,"affected":"<=6.3.3","fixed":"6.3.4","network":false,"exit_code":%s,"counts":{"HIGH":%s,"WARN":%s,"INFO":%s},"findings":[' \
    "$SCRIPT_VERSION" "$EXIT_CODE" "$(count_sev HIGH)" "$(count_sev WARN)" "$(count_sev INFO)"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev title detail <<< "$f"
    [ "$first" -eq 0 ] && printf ','
    first=0
    printf '{"id":"%s","severity":"%s","title":"%s","detail":"%s"}' \
      "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$title")" "$(json_escape "$detail")"
  done
  printf ']}\n'
}

# ---------------------------------------------------------------- self-test
selftest() {
  local tmp st_pass=0 st_fail=0 rc out st_rc=0
  tmp=$(mktemp -d) || return 1

  st_ok() { # name rc
    if [ "$2" -eq 0 ]; then st_pass=$((st_pass + 1)); else st_fail=$((st_fail + 1)); echo "FAIL: $1" >&2; fi
  }
  test_rc() { # name want got
    if [ "$3" -eq "$2" ]; then st_ok "$1" 0; else st_ok "$1 (want $2 got $3)" 1; fi
  }
  mk_adminer() { # file version
    printf '<?php\n/** Adminer - Compact database management\n* @version %s\n*/\n' "$2" > "$1"
  }
  mk_php_ini() { # file content
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "$2" > "$1"
  }
  mk_mounts() { # root options-for-tmp
    mkdir -p "$1/proc"
    printf '/dev/sda1 / ext4 rw,relatime 0 0\n/dev/sda2 /tmp ext4 %s 0 0\n' "$2" > "$1/proc/mounts"
  }

  # T1: vulnerable adminer + pdo_pgsql + exec tmp + engines + compose latest -> rc1 and core ids
  r="$tmp/t1"; mkdir -p "$r/var/www/html" "$r/usr/lib/x86_64-linux-gnu/engines-3" "$r/srv/app"
  mk_adminer "$r/var/www/html/adminer.php" "6.3.3"
  mk_php_ini "$r/etc/php/8.4/fpm/conf.d/20-pdo_pgsql.ini" "extension=pdo_pgsql.so"
  mk_mounts "$r" "rw,relatime"
  printf 'services:\n  db:\n    image: adminer:latest\n' > "$r/srv/app/docker-compose.yml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t1 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-VULN'; st_ok "t1 ADM-VULN" "$?"
  printf '%s\n' "$out" | grep -qx 'PHP-PDO-PGSQL-PRESENT'; st_ok "t1 PDO-PGSQL" "$?"
  printf '%s\n' "$out" | grep -qx 'TMP-EXEC'; st_ok "t1 TMP-EXEC" "$?"
  printf '%s\n' "$out" | grep -qx 'OPENSSL3-ENGINES'; st_ok "t1 OPENSSL3" "$?"
  printf '%s\n' "$out" | grep -qx 'DOCKER-ADMINER-TAG-STALE'; st_ok "t1 DOCKER STALE" "$?"
  printf '%s\n' "$out" | grep -qx 'ADM-FILE-FOUND'; st_ok "t1 ADM-FILE-FOUND" "$?"

  # T2: fixed 6.3.4 + no pdo_pgsql + noexec tmp -> rc0
  r="$tmp/t2"; mkdir -p "$r/var/www/html"
  mk_adminer "$r/var/www/html/adminer.php" "6.3.4"
  mk_php_ini "$r/etc/php/8.4/fpm/conf.d/10-pgsql.ini" "extension=pgsql.so"
  mk_mounts "$r" "rw,relatime,noexec"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t2 rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-FIXED'; st_ok "t2 ADM-FIXED" "$?"
  printf '%s\n' "$out" | grep -qx 'PHP-PGSQL-ONLY'; st_ok "t2 PHP-PGSQL-ONLY" "$?"
  printf '%s\n' "$out" | grep -qx 'TMP-NOEXEC'; st_ok "t2 TMP-NOEXEC" "$?"
  printf '%s\n' "$out" | grep -q '^ADM-VULN$'; [ $? -ne 0 ]; st_ok "t2 no ADM-VULN" "$?"

  # T3: mysql-only single-DB build 6.3.3 -> not ADM-VULN
  r="$tmp/t3"; mkdir -p "$r/var/www/html"
  mk_adminer "$r/var/www/html/adminer-6.3.3-mysql.php" "6.3.3"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -q '^ADM-MYSQL-ONLY-BUILD$'; st_ok "t3 mysql-only id" "$?"
  printf '%s\n' "$out" | grep -q '^ADM-VULN$'; [ $? -ne 0 ]; st_ok "t3 no ADM-VULN" "$?"

  # T4: 6.3.0 vulnerable boundary; 6.3.4 fixed boundary; 6.2.9 vulnerable
  r="$tmp/t4"; mkdir -p "$r/var/www"
  mk_adminer "$r/var/www/adminer.php" "6.3.0"
  rc=0; bash "$0" --root "$r" --quiet >/dev/null 2>&1 || rc=$?; test_rc "t4 6.3.0 rc1" 1 "$rc"
  r="$tmp/t4b"; mkdir -p "$r/var/www"; mk_adminer "$r/var/www/adminer.php" "6.2.9"
  rc=0; bash "$0" --root "$r" --quiet >/dev/null 2>&1 || rc=$?; test_rc "t4b 6.2.9 rc1" 1 "$rc"
  r="$tmp/t4c"; mkdir -p "$r/var/www"; mk_adminer "$r/var/www/adminer.php" "6.4.0"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?; test_rc "t4c 6.4.0 rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-FIXED'; st_ok "t4c fixed id" "$?"

  # T5: adminer file without version -> ADM-UNKNOWN-VERSION WARN rc1
  r="$tmp/t5"; mkdir -p "$r/var/www"
  printf '<?php // adminer copy\necho 1;\n' > "$r/var/www/adminer.php"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t5 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-UNKNOWN-VERSION'; st_ok "t5 unknown id" "$?"

  # T6: index.php that is Adminer (docker image layout)
  r="$tmp/t6"; mkdir -p "$r/var/www/html"
  mk_adminer "$r/var/www/html/index.php" "6.3.2"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t6 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-VULN'; st_ok "t6 index.php ADM-VULN" "$?"

  # T7: unrelated index.php is ignored
  r="$tmp/t7"; mkdir -p "$r/var/www/html"
  printf '<?php echo "hello";\n' > "$r/var/www/html/index.php"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t7 rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-ABSENT'; st_ok "t7 absent id" "$?"

  # T8: pdo_pgsql only in mods-available (not enabled) -> absent
  r="$tmp/t8"; mkdir -p "$r/etc/php/8.4/fpm/conf.d" "$r/etc/php/8.4/mods-available"
  printf 'extension=pdo_pgsql.so\n' > "$r/etc/php/8.4/mods-available/pdo_pgsql.ini"
  printf '; none\n' > "$r/etc/php/8.4/fpm/conf.d/10-opcache.ini"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'PHP-PDO-PGSQL-ABSENT'; st_ok "t8 mods-available ignored" "$?"
  printf '%s\n' "$out" | grep -q '^PHP-PDO-PGSQL-PRESENT$'; [ $? -ne 0 ]; st_ok "t8 no PRESENT" "$?"

  # T9: commented extension is ignored
  r="$tmp/t9"; mkdir -p "$r/etc/php/8.4/fpm/conf.d"
  printf ';extension=pdo_pgsql.so\n' > "$r/etc/php/8.4/fpm/conf.d/20-pdo_pgsql.ini"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -q '^PHP-PDO-PGSQL-PRESENT$'; [ $? -ne 0 ]; st_ok "t9 commented ignored" "$?"

  # T10: extension_dir pdo_pgsql.so file only
  r="$tmp/t10"; mkdir -p "$r/usr/lib/php/20240924"
  touch "$r/usr/lib/php/20240924/pdo_pgsql.so"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'PHP-PDO-PGSQL-PRESENT'; st_ok "t10 so file present" "$?"

  # T11: --dir adds a directory scanned for adminer
  r="$tmp/t11"; mkdir -p "$r"; x="$tmp/t11-extra"; mkdir -p "$x/web"
  mk_adminer "$x/web/adminer-6.3.3.php" "6.3.3"
  rc=0; out=$(bash "$0" --root "$r" --dir "$x" --quiet 2>/dev/null) || rc=$?
  test_rc "t11 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'ADM-VULN'; st_ok "t11 dir scan vuln" "$?"

  # T12: --dir single php.ini (pdo_pgsql) counts
  r="$tmp/t12"; mkdir -p "$r"; mk_php_ini "$tmp/t12-custom.ini" "extension=pdo_pgsql"
  rc=0; out=$(bash "$0" --root "$r" --dir "$tmp/t12-custom.ini" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'PHP-PDO-PGSQL-PRESENT'; st_ok "t12 ini via dir" "$?"

  # T13: compose pinned 6.3.4 -> DOCKER-ADMINER-TAG-FIXED and rc0
  r="$tmp/t13"; mkdir -p "$r/srv/app"
  printf 'services:\n  adminer:\n    image: adminer:6.3.4\n' > "$r/srv/app/compose.yaml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'DOCKER-ADMINER-TAG-FIXED'; st_ok "t13 tag fixed" "$?"

  # T14: compose adminer with no tag (implicit latest) -> STALE
  r="$tmp/t14"; mkdir -p "$r/srv/app"
  printf 'services:\n  a:\n    image: "adminer"\n' > "$r/srv/app/docker-compose.yaml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t14 implicit latest rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'DOCKER-ADMINER-TAG-STALE'; st_ok "t14 stale id" "$?"

  # T15: Dockerfile FROM adminer:5 -> STALE ; FROM adminer:6.3.4 -> FIXED
  r="$tmp/t15"; mkdir -p "$r/app"
  printf 'FROM adminer:5\n' > "$r/app/Dockerfile"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'DOCKER-ADMINER-TAG-STALE'; st_ok "t15 FROM 5 stale" "$?"
  printf 'FROM adminer:6.3.4\n' > "$r/app/Dockerfile"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'DOCKER-ADMINER-TAG-FIXED'; st_ok "t15 FROM 6.3.4 fixed" "$?"

  # T16: non-adminer image is not flagged
  r="$tmp/t16"; mkdir -p "$r/srv/app"
  printf 'services:\n  db:\n    image: postgres:17\n    image: nginx:1.29\n' > "$r/srv/app/docker-compose.yml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -q 'DOCKER-ADMINER-TAG'; [ $? -ne 0 ]; st_ok "t16 no docker adminer ids" "$?"

  # T17: logs with attack signature -> HIGH ; clean logs -> INFO
  r="$tmp/t17"; mkdir -p "$r"; l="$tmp/t17-logs"; mkdir -p "$l"
  printf '10.0.0.5 - - [26/Dec/2026:09:00:00 +0900] "POST /adminer.php?pgsql=1.2.3.4&username=sslmode%%3Drequire%%20sslkey%%3D/proc/self/fd/6:k&db=a%%00 HTTP/1.1" 200 10\n' > "$l/access.log"
  rc=0; out=$(bash "$0" --root "$r" --logs "$l" --quiet 2>/dev/null) || rc=$?
  test_rc "t17 logs rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'LOG-ATTACK-SIGNATURE'; st_ok "t17 signature id" "$?"
  printf '10.0.0.5 - - [26/Dec/2026:09:00:00 +0900] "GET /adminer.php HTTP/1.1" 200 10\n' > "$l/access.log"
  rc=0; out=$(bash "$0" --root "$r" --logs "$l" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'LOGS-NO-SIGNATURE'; st_ok "t17 clean log id" "$?"

  # T18: json shape
  r="$tmp/t1"
  out=$(bash "$0" --root "$r" --json 2>/dev/null)
  printf '%s' "$out" | grep -q '"network":false'; st_ok "json network false" "$?"
  printf '%s' "$out" | grep -q '"cve":null'; st_ok "json cve null" "$?"
  printf '%s' "$out" | grep -q '"advisory":"GHSA-ppcf-545x-q33p"'; st_ok "json advisory" "$?"
  printf '%s' "$out" | grep -q '"id":"ADM-VULN"'; st_ok "json finding" "$?"
  printf '%s' "$out" | grep -q '"exit_code":1'; st_ok "json exit_code" "$?"
  printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["counts"]["HIGH"]>=1 and len(d["findings"])>=3' 2>/dev/null; st_ok "json parses" "$?"

  # T19: bad option / missing root / help
  rc=0; bash "$0" --nope >/dev/null 2>&1 || rc=$?; test_rc "bad option rc2" 2 "$rc"
  rc=0; bash "$0" --root "$tmp/does-not-exist" >/dev/null 2>&1 || rc=$?; test_rc "missing root rc2" 2 "$rc"
  rc=0; bash "$0" --help >/dev/null 2>&1 || rc=$?; test_rc "help rc0" 0 "$rc"

  # T20: static safety — no network binaries executed, set -u, vercmp helper
  ! grep -Ev 'st_ok|^[[:space:]]*#' "$0" | grep -Eq '(^|[^a-z_-])(curl|wget|nc|ncat|ssh|scp|telnet)([^a-z_]|$)'; st_ok "no network binaries" "$?"
  ! grep -Ev '^[[:space:]]*#' "$0" | grep -Eq '(^|[;&|][[:space:]]*)(docker|php)[[:space:]]'; st_ok "no docker/php exec" "$?"
  grep -q 'set -u' "$0"; st_ok "set -u" "$?"
  [ "$(vercmp 6.3.4 6.3.4)" = "0" ]; st_ok "vercmp eq" "$?"
  [ "$(vercmp 6.3.3 6.3.4)" = "-1" ]; st_ok "vercmp older" "$?"
  [ "$(vercmp 6.3.10 6.3.4)" = "1" ]; st_ok "vercmp numeric" "$?"
  [ "$(vercmp 6.10.0 6.3.4)" = "1" ]; st_ok "vercmp minor" "$?"

  echo "SELFTEST: ${st_pass}/${st_pass} passed, ${st_fail} failed"
  rm -rf "$tmp"
  [ "$st_fail" -eq 0 ] || st_rc=1
  return "$st_rc"
}

main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --root) [ $# -ge 2 ] || die_usage; OPT_ROOT="$2"; shift 2 ;;
      --dir) [ $# -ge 2 ] || die_usage; EXTRA_DIRS+=("$2"); shift 2 ;;
      --logs) [ $# -ge 2 ] || die_usage; OPT_LOGS="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '2,40p' "$0" 2>/dev/null || echo "usage: $0 [--root DIR] [--dir DIR] [--logs DIR] [--json] [--quiet] [--self-test]"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi

  if [ ! -d "$OPT_ROOT" ]; then echo "root not found: $OPT_ROOT" >&2; exit 2; fi
  local d
  for d in "${EXTRA_DIRS[@]:-}"; do
    [ -n "$d" ] && [ ! -e "$d" ] && { echo "dir not found: $d" >&2; exit 2; }
  done

  run_checks
  local rc=$EXIT_CODE
  if [ "$MODE_JSON" -eq 1 ]; then print_json
  elif [ "$MODE_QUIET" -eq 1 ]; then print_quiet
  else print_human
  fi
  exit "$rc"
}

main "$@"
