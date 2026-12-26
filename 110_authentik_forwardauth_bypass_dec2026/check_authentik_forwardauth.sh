#!/usr/bin/env bash
# check_authentik_forwardauth.sh — CVE-2026-160086 / GHSA-55mc-jpww-xm3p
# authentik nginx forward-auth path normalization bypass (CWE-436)
#
# Read-only. Reads files under --root / --dir / --logs only. Makes NO network
# calls, runs NO docker/nginx binary, changes NO files.
#
# Checks (mapped to the advisory, verified 2026-12-26 KST)
#   A. authentik version (affected: < 2026.5.9 · 2026.8.0 - 2026.8.6; fixed: 2026.5.9, 2026.8.7, 2026.11.x)
#       AK-VULN                    affected authentik version found (compose/.env/Dockerfile/Chart/__init__.py)
#       AK-FIXED                   fixed authentik version found
#       AK-VERSION-FLOATING        image tag is latest / minor-only (2026.8) — exact patch level unknown
#       AK-ABSENT                  no authentik deployment marker found under --root/--dir
#   B. nginx forward-auth integration
#       NGINX-FORWARD-AUTH         nginx auth_request /outpost.goauthentik.io/auth/nginx found
#       NGINX-ORIGINAL-URL-URI     X-Original-URL built from $request_uri (the vulnerable pattern)
#       NGINX-ORIGINAL-URL-NORM    X-Original-URL built from $uri/$document_uri (normalized)
#       NGINX-ORIGINAL-URL-MISSING forward-auth config without an X-Original-URL header line
#       NGINX-PROXY-PASS-URI       proxy_pass has a URI part (broader reach when bypassed)
#       AK-SKIP-PATH-REGEX         skip_path_regex used in an authentik config/blueprint
#       FORWARDAUTH-EXPOSED        HIGH: vulnerable authentik + nginx forward-auth config together
#       FORWARDAUTH-VERSION-UNKNOWN forward-auth config found but no authentik version found
#   C. Access logs (--logs)
#       LOG-ATTACK-SIGNATURE       request /outpost.goauthentik.io/.. or ..%2f or //.. (crafted traversal)
#       LOGS-NO-SIGNATURE          no crafted path in the logs scanned
#
# Exit codes: 0 = no HIGH/WARN finding, 1 = finding (HIGH/WARN), 2 = bad option / bad root
#
# Usage
#   bash check_authentik_forwardauth.sh --root /
#   bash check_authentik_forwardauth.sh --root / --dir /srv/authentik --json
#   bash check_authentik_forwardauth.sh --logs /var/log/nginx --quiet
#   bash check_authentik_forwardauth.sh --self-test
#
# References (verified 2026-12-26 19:43~19:55 KST)
#   GHSA   https://github.com/goauthentik/authentik/security/advisories/GHSA-55mc-jpww-xm3p (2026-11-25)
#   CVE    https://www.cve.org/CVERecord?id=CVE-2026-160086 (CNA VulnCheck, 2026-12-26 · CVSS 4.0 9.3 · 3.1 9.1)
#   EUVD   EUVD-2026-167330
#   Releases https://github.com/goauthentik/authentik/releases/tag/version/2026.8.7 · version/2026.5.9 (2026-11-25)
#   Write-up https://johnjean.io/advisories/authentik-nginx-forward-auth-bypass/ (2026-11-27)

set -u

SCRIPT_VERSION="1.0.0"
FIXED_2026_5="2026.5.9"
FIXED_2026_8="2026.8.7"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="/"
OPT_LOGS=""
EXTRA_DIRS=()

FINDINGS=()
EXIT_CODE=0
FILES_SCANNED=0
VERSION_SEEN=0
VULN_SEEN=0
FORWARD_AUTH_SEEN=0
VERSION_SOURCES=()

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

has_finding() { # id
  local f
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    [ "${f%%|*}" = "$1" ] && return 0
  done
  return 1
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

classify_version() { # x.y.z -> VULN | FIXED
  local v="$1"
  if [ "$(vercmp "$v" "$FIXED_2026_5")" -lt 0 ]; then echo VULN; return 0; fi
  if [ "$(vercmp "$v" "2026.8.0")" -lt 0 ]; then echo FIXED; return 0; fi
  if [ "$(vercmp "$v" "$FIXED_2026_8")" -lt 0 ]; then echo VULN; return 0; fi
  echo FIXED
}

is_version_like() { # string -> 0 if 20xx.y or 20xx.y.z
  printf '%s' "$1" | grep -qE '^20[0-9]{2}\.[0-9]{1,2}\.[0-9]+$'
}

# ---------------------------------------------------------------- A. versions
record_version() { # version label(file:line)
  local v="$1" where="$2" cls line
  is_version_like "$v" || return 0
  VERSION_SEEN=1
  VERSION_SOURCES+=("$where · $v")
  cls=$(classify_version "$v")
  if [ "$cls" = "VULN" ]; then
    VULN_SEEN=1
    add_finding "AK-VULN" "HIGH" "authentik $v 취약" "$where · < 2026.5.9 또는 2026.8.0~2026.8.6 · 2026.5.9/2026.8.7로 올리기"
  else
    add_finding "AK-FIXED" "INFO" "authentik $v 고정 버전" "$where"
  fi
}

scan_version_file() { # file
  local f="$1" base ln line tag v rel
  base=$(basename "$f")
  rel="${f#"$OPT_ROOT"}"
  [ -r "$f" ] || return 0
  FILES_SCANNED=$((FILES_SCANNED + 1))

  # .env / compose / Dockerfile: AUTHENTIK_TAG / AUTHENTIK_VERSION
  while IFS=: read -r ln line; do
    [ -n "${ln:-}" ] || continue
    v=$(printf '%s\n' "$line" | sed -nE 's/^[[:space:]]*(export[[:space:]]+)?AUTHENTIK_(TAG|VERSION)[[:space:]]*=[[:space:]]*["'"'"']?([^"'"'"'[:space:]#]+).*/\3/p')
    if [ -n "$v" ]; then
      if printf '%s' "$v" | grep -qE '^20[0-9]{2}\.[0-9]{1,2}$'; then
        add_finding "AK-VERSION-FLOATING" "WARN" "AUTHENTIK_TAG가 마이너 고정" "$rel:$ln · $v (패치 번호 미표기)"
      else
        record_version "$v" "$rel:$ln AUTHENTIK_TAG"
      fi
    fi
  done < <(grep -nE '^[[:space:]]*(export[[:space:]]+)?AUTHENTIK_(TAG|VERSION)[[:space:]]*=' "$f" 2>/dev/null)

  # goauthentik image lines: image: ghcr.io/goauthentik/server:2026.8.6 / FROM ... / outpost proxy
  while IFS=: read -r ln line; do
    [ -n "${ln:-}" ] || continue
    tag=$(printf '%s\n' "$line" | sed -nE 's/.*goauthentik\/(server|proxy|ldap|radius)[:@]([A-Za-z0-9._-]+).*/\2/p' | head -1)
    [ -n "$tag" ] || continue
    case "$tag" in
      latest|*'${'*|*'$'*)
        add_finding "AK-VERSION-FLOATING" "WARN" "authentik 이미지 태그가 이동식" "$rel:$ln · $tag" ;;
      *)
        if printf '%s' "$tag" | grep -qE '^20[0-9]{2}\.[0-9]{1,2}$'; then
          add_finding "AK-VERSION-FLOATING" "WARN" "authentik 이미지 태그가 마이너 고정" "$rel:$ln · $tag (패치 번호 미표기)"
        elif is_version_like "$tag"; then
          record_version "$tag" "$rel:$ln goauthentik image"
        fi ;;
    esac
  done < <(grep -nE 'goauthentik/(server|proxy|ldap|radius)(:|@)' "$f" 2>/dev/null)

  # helm Chart.yaml (authentik chart)
  if [ "$base" = "Chart.yaml" ]; then
    if grep -qE '^name:[[:space:]]*["'"'"']?authentik' "$f" 2>/dev/null; then
      while IFS=: read -r ln line; do
        [ -n "${ln:-}" ] || continue
        v=$(printf '%s\n' "$line" | sed -nE 's/^[[:space:]]*(appVersion|version)[[:space:]]*:[[:space:]]*["'"'"']?([^"'"'"'[:space:]]+).*/\2/p')
        [ -n "$v" ] && record_version "$v" "$rel:$ln Chart.yaml"
      done < <(grep -nE '^[[:space:]]*(appVersion|version)[[:space:]]*:' "$f" 2>/dev/null)
    fi
  fi

  # helm values with goauthentik images: tag: "2026.8.6"
  case "$base" in
    values*.yaml|values*.yml)
      if grep -q 'goauthentik/' "$f" 2>/dev/null; then
        while IFS=: read -r ln line; do
          [ -n "${ln:-}" ] || continue
          v=$(printf '%s\n' "$line" | sed -nE 's/^[[:space:]]*tag[[:space:]]*:[[:space:]]*["'"'"']?([^"'"'"'[:space:]]+).*/\1/p')
          [ -n "$v" ] && record_version "$v" "$rel:$ln values tag"
        done < <(grep -nE '^[[:space:]]*tag[[:space:]]*:' "$f" 2>/dev/null)
      fi ;;
  esac

  # python package __init__.py: __version__ = "2026.8.6"
  if [ "$base" = "__init__.py" ]; then
    while IFS=: read -r ln line; do
      [ -n "${ln:-}" ] || continue
      v=$(printf '%s\n' "$line" | sed -nE 's/.*__version__[[:space:]]*=[[:space:]]*["'"'"']([^"'"'"']+).*/\1/p')
      [ -n "$v" ] && record_version "$v" "$rel:$ln __version__"
    done < <(grep -nE '__version__[[:space:]]*=' "$f" 2>/dev/null)
  fi
}

collect_version_files() {
  local d
  local -a roots=()
  for d in "${EXTRA_DIRS[@]:-}" "$OPT_ROOT/etc/authentik" "$OPT_ROOT/opt" "$OPT_ROOT/srv" "$OPT_ROOT/app" \
           "$OPT_ROOT/root" "$OPT_ROOT/home" "$OPT_ROOT/etc/docker" "$OPT_ROOT/usr/local/share"; do
    [ -n "$d" ] || continue
    [ -d "$d" ] || continue
    roots+=("$d")
  done
  for d in "${roots[@]:-}"; do
    find "$d" -maxdepth 5 -type f \
      \( -name '.env' -o -name '.env.*' -o -name '*.env' \
         -o -iname 'docker-compose*.yml' -o -iname 'docker-compose*.yaml' \
         -o -iname 'compose*.yml' -o -iname 'compose*.yaml' \
         -o -iname 'Dockerfile*' -o -name 'Chart.yaml' \
         -o -iname 'values*.yaml' -o -iname 'values*.yml' \) 2>/dev/null
    find "$d" -maxdepth 6 -type f -path '*authentik*/__init__.py' 2>/dev/null
  done | sort -u
}

check_versions() {
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    scan_version_file "$f"
  done < <(collect_version_files)

  if [ "$VERSION_SEEN" -eq 0 ]; then
    local fl
    fl=$(find "${EXTRA_DIRS[@]:-}" "$OPT_ROOT/opt" "$OPT_ROOT/srv" "$OPT_ROOT/app" -maxdepth 4 -type f -name Dockerfile* 2>/dev/null | head -1)
    if [ -n "$fl" ]; then
      add_finding "AK-ABSENT" "INFO" "authentik 버전 표지 없음" "--root/--dir에서 goauthentik 이미지·AUTHENTIK_TAG·Chart.yaml 미발견"
    else
      add_finding "AK-ABSENT" "INFO" "authentik 배포 표지 없음" "--root/--dir에서 goauthentik 이미지·AUTHENTIK_TAG·Chart.yaml 미발견"
    fi
  fi
}

# ---------------------------------------------------------------- B. nginx forward-auth
collect_nginx_files() {
  local d
  local -a roots=()
  for d in "${EXTRA_DIRS[@]:-}" "$OPT_ROOT/etc/nginx" "$OPT_ROOT/etc/nginx-proxy-manager" \
           "$OPT_ROOT/etc/authentik" "$OPT_ROOT/opt" "$OPT_ROOT/srv" "$OPT_ROOT/app" \
           "$OPT_ROOT/home" "$OPT_ROOT/root" "$OPT_ROOT/usr/local/etc/nginx"; do
    [ -n "$d" ] || continue
    [ -d "$d" ] || continue
    roots+=("$d")
  done
  for d in "${roots[@]:-}"; do
    find "$d" -maxdepth 6 -type f \( -name '*.conf' -o -name '*.template' -o -name '*.tmpl' -o -name '*.inc' \) 2>/dev/null
    find "$d" -maxdepth 6 -type f \( -iname 'blueprint*.yaml' -o -iname 'blueprint*.yml' \) 2>/dev/null
  done | sort -u
}

scan_nginx_file() {
  local f="$1" rel
  rel="${f#"$OPT_ROOT"}"
  [ -r "$f" ] || return 0
  FILES_SCANNED=$((FILES_SCANNED + 1))

  # skip_path_regex is an authentik-side config (blueprint / env), not nginx
  if grep -q 'skip_path_regex' "$f" 2>/dev/null; then
    add_finding "AK-SKIP-PATH-REGEX" "INFO" "skip_path_regex 사용" "$rel · 고정판은 dot-segment 경로를 먼저 거부"
  fi

  grep -q 'outpost\.goauthentik\.io' "$f" 2>/dev/null || return 0
  if ! { grep -qE 'auth_request[[:space:]]+/outpost\.goauthentik\.io/auth/nginx' "$f" 2>/dev/null \
        && grep -qE 'auth_request' "$f" 2>/dev/null; }; then
    return 0
  fi

  FORWARD_AUTH_SEEN=1
  add_finding "NGINX-FORWARD-AUTH" "INFO" "nginx forward-auth 설정 발견" "$rel · auth_request /outpost.goauthentik.io/auth/nginx"

  # X-Original-URL header source
  if grep -qiE '^[^#]*X-Original-URL' "$f" 2>/dev/null; then
    if grep -iE '^[^#]*X-Original-URL' "$f" 2>/dev/null | grep -q '\$request_uri'; then
      local ln
      ln=$(grep -niE '^[^#]*X-Original-URL' "$f" | grep '$request_uri' | head -1 | cut -d: -f1)
      add_finding "NGINX-ORIGINAL-URL-URI" "INFO" "X-Original-URL에 \$request_uri 원문" "$rel:${ln:-?} · 우회 조건(취약 버전과 같이 쓰이면 문제)"
    elif grep -iE '^[^#]*X-Original-URL' "$f" 2>/dev/null | grep -qE '\$(uri|document_uri)'; then
      local ln2
      ln2=$(grep -niE '^[^#]*X-Original-URL' "$f" | grep -E '\$(uri|document_uri)' | head -1 | cut -d: -f1)
      add_finding "NGINX-ORIGINAL-URL-NORM" "INFO" "X-Original-URL이 정규화된 \$uri" "$rel:${ln2:-?} · 이 설정은 우회 패턴에 해당하지 않음"
    else
      add_finding "NGINX-ORIGINAL-URL-HEADER" "INFO" "X-Original-URL 헤더 라인 있음" "$rel"
    fi
  else
    add_finding "NGINX-ORIGINAL-URL-MISSING" "INFO" "X-Original-URL 헤더 라인 없음" "$rel · forward-auth 파일에 헤더 설정 미발견"
  fi

  if grep -qE '^[[:space:]]*proxy_pass[[:space:]]+https?://[^/;[:space:]]+/[^;]*;' "$f" 2>/dev/null; then
    local ln3
    ln3=$(grep -nE '^[[:space:]]*proxy_pass[[:space:]]+https?://[^/;[:space:]]+/[^;]*;' "$f" | head -1 | cut -d: -f1)
    add_finding "NGINX-PROXY-PASS-URI" "INFO" "proxy_pass에 URI 부분 있음" "$rel:${ln3:-?} · 우회 시 모든 백엔드가 정규화 경로를 받음"
  fi
}

check_forward_auth() {
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    scan_nginx_file "$f"
  done < <(collect_nginx_files)

  if [ "$FORWARD_AUTH_SEEN" -eq 0 ]; then
    add_finding "NGINX-FORWARD-AUTH-ABSENT" "INFO" "nginx forward-auth 설정 미발견" "--root/--dir에서 /outpost.goauthentik.io/auth/nginx auth_request 없음"
  fi

  if [ "$VULN_SEEN" -eq 1 ] && [ "$FORWARD_AUTH_SEEN" -eq 1 ]; then
    add_finding "FORWARDAUTH-EXPOSED" "HIGH" "취약 Authentik + nginx forward-auth 조합" "AK-VULN 버전과 auth_request 설정이 함께 발견됨 · 2026.5.9/2026.8.7로 업그레이드"
  fi
  if [ "$VERSION_SEEN" -eq 0 ] && [ "$FORWARD_AUTH_SEEN" -eq 1 ]; then
    add_finding "FORWARDAUTH-VERSION-UNKNOWN" "WARN" "forward-auth 설정은 있는데 버전 미확인" "authentik 버전을 직접 확인하거나 --dir로 배포 폴더를 지정"
  fi
}

# ---------------------------------------------------------------- C. logs
LOGPAT='/outpost\.goauthentik\.io/(\.\.|%2[eE]%2[eE]|\.%2[eE]|%2[eE]\.|\.\.%2[fF]|\.\.%5[cC]|//\.\.)'

check_logs() {
  local f hits hits200 total=0 total200=0
  [ -n "$OPT_LOGS" ] || return 0
  [ -d "$OPT_LOGS" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    hits=$(grep -aEic -- "$LOGPAT" "$f" 2>/dev/null || true)
    [ "${hits:-0}" -gt 0 ] || continue
    hits200=$(grep -aEi -- "$LOGPAT" "$f" 2>/dev/null | grep -aEc 'HTTP/[0-9.]+" 200 ' || true)
    total=$((total + hits))
    total200=$((total200 + ${hits200:-0}))
    add_finding "LOG-ATTACK-SIGNATURE" "HIGH" "우회 시도 의심 요청(.. 경로)" "$f · ${hits}건 (200 응답 ${hits200:-0}건)"
  done < <(find "$OPT_LOGS" -maxdepth 2 -type f 2>/dev/null | head -50)
  if [ "$total" -eq 0 ]; then
    add_finding "LOGS-NO-SIGNATURE" "INFO" "로그에서 우회 패턴 미발견" "$OPT_LOGS · /outpost.goauthentik.io/.. 요청 없음"
  else
    # 요약용 누적값을 detail에 남기지 않고 총계를 INFO로도 남긴다
    add_finding "LOG-ATTACK-TOTAL" "INFO" "우회 패턴 합계" "${total}건 · 200 응답 ${total200}건"
  fi
}

run_checks() {
  check_versions
  check_forward_auth
  check_logs
}

# ---------------------------------------------------------------- output
print_human() {
  local f id sev title detail
  echo "== authentik nginx forward-auth check — CVE-2026-160086 / GHSA-55mc-jpww-xm3p (v$SCRIPT_VERSION) =="
  echo "root=$OPT_ROOT · scanned_files=$FILES_SCANNED"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev title detail <<< "$f"
    printf '[%-4s] %-28s %s — %s\n' "$sev" "$id" "$title" "$detail"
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
  printf '{"tool":"check_authentik_forwardauth.sh","version":"%s","advisory":"GHSA-55mc-jpww-xm3p","cve":"CVE-2026-160086","euvd":"EUVD-2026-167330","affected":"<2026.5.9 | 2026.8.0-2026.8.6","fixed":"2026.5.9 | 2026.8.7 | 2026.11.x","network":false,"exit_code":%s,"counts":{"HIGH":%s,"WARN":%s,"INFO":%s},"findings":[' \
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
  local tmp st_pass=0 st_fail=0 rc out st_rc=0 r x l
  tmp=$(mktemp -d) || return 1

  st_ok() { # name rc
    if [ "$2" -eq 0 ]; then st_pass=$((st_pass + 1)); else st_fail=$((st_fail + 1)); echo "FAIL: $1" >&2; fi
  }
  test_rc() { # name want got
    if [ "$3" -eq "$2" ]; then st_ok "$1" 0; else st_ok "$1 (want $2 got $3)" 1; fi
  }
  mk_compose() { # file tag
    mkdir -p "$(dirname "$1")"
    printf 'services:\n  server:\n    image: ghcr.io/goauthentik/server:%s\n  worker:\n    image: ghcr.io/goauthentik/server:%s\n' "$2" "$2" > "$1"
  }
  mk_nginx() { # file original-url-value [proxy_pass-line]
    mkdir -p "$(dirname "$1")"
    {
      printf 'server {\n  location / {\n    auth_request /outpost.goauthentik.io/auth/nginx;\n    proxy_set_header X-Original-URL $scheme://$ak_http_host%s;\n' "$2"
      [ -n "${3:-}" ] && printf '    %s\n' "$3"
      printf '    proxy_pass http://app;\n  }\n}\n'
    } > "$1"
  }

  # T1: vulnerable 2026.8.6 + nginx forward-auth ($request_uri) + proxy_pass URI -> rc1 and core ids
  r="$tmp/t1"; mk_compose "$r/srv/authentik/docker-compose.yml" "2026.8.6"
  mk_nginx "$r/etc/nginx/sites-enabled/app.conf" '$request_uri' 'proxy_pass http://app/;'
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t1 rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-VULN'; st_ok "t1 AK-VULN" "$?"
  printf '%s\n' "$out" | grep -qx 'NGINX-FORWARD-AUTH'; st_ok "t1 NGINX-FORWARD-AUTH" "$?"
  printf '%s\n' "$out" | grep -qx 'NGINX-ORIGINAL-URL-URI'; st_ok "t1 ORIGINAL-URL-URI" "$?"
  printf '%s\n' "$out" | grep -qx 'FORWARDAUTH-EXPOSED'; st_ok "t1 FORWARDAUTH-EXPOSED" "$?"
  printf '%s\n' "$out" | grep -qx 'NGINX-PROXY-PASS-URI'; st_ok "t1 PROXY-PASS-URI" "$?"

  # T2: fixed 2026.8.7 + same nginx config -> rc0, AK-FIXED, no AK-VULN/EXPOSED
  r="$tmp/t2"; mk_compose "$r/srv/authentik/docker-compose.yml" "2026.8.7"
  mk_nginx "$r/etc/nginx/app.conf" '$request_uri'
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t2 rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-FIXED'; st_ok "t2 AK-FIXED" "$?"
  printf '%s\n' "$out" | grep -q '^AK-VULN$'; [ $? -ne 0 ]; st_ok "t2 no AK-VULN" "$?"
  printf '%s\n' "$out" | grep -q '^FORWARDAUTH-EXPOSED$'; [ $? -ne 0 ]; st_ok "t2 no EXPOSED" "$?"
  printf '%s\n' "$out" | grep -qx 'NGINX-ORIGINAL-URL-URI'; st_ok "t2 still notes URI pattern" "$?"

  # T3: version boundaries
  for spec in "2026.5.8:VULN" "2026.5.9:FIXED" "2026.5.10:FIXED" "2026.8.0:VULN" "2026.8.6:VULN" "2026.8.7:FIXED" "2026.11.0:FIXED" "2025.12.3:VULN"; do
    v="${spec%%:*}"; want="${spec##*:}"
    r="$tmp/t3_$v"; mk_compose "$r/srv/a/docker-compose.yml" "$v"
    rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
    if [ "$want" = "VULN" ]; then
      test_rc "t3 $v rc1" 1 "$rc"
      printf '%s\n' "$out" | grep -qx 'AK-VULN'; st_ok "t3 $v AK-VULN" "$?"
    else
      test_rc "t3 $v rc0" 0 "$rc"
      printf '%s\n' "$out" | grep -qx 'AK-FIXED'; st_ok "t3 $v AK-FIXED" "$?"
    fi
  done

  # T4: proxy image (outpost) and Dockerfile FROM
  r="$tmp/t4"; mkdir -p "$r/srv/o"
  printf 'services:\n  outpost:\n    image: ghcr.io/goauthentik/proxy:2026.8.5\n' > "$r/srv/o/compose.yaml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t4 proxy img rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-VULN'; st_ok "t4 proxy AK-VULN" "$?"
  r="$tmp/t4b"; mkdir -p "$r/app"
  printf 'FROM ghcr.io/goauthentik/server:2026.11.1\n' > "$r/app/Dockerfile"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t4b FROM fixed rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-FIXED'; st_ok "t4b FROM AK-FIXED" "$?"

  # T5: .env AUTHENTIK_TAG
  r="$tmp/t5"; mkdir -p "$r/srv/authentik"
  printf 'AUTHENTIK_TAG=2026.8.3\n' > "$r/srv/authentik/.env"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t5 env tag rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-VULN'; st_ok "t5 env AK-VULN" "$?"

  # T6: Chart.yaml appVersion
  r="$tmp/t6"; mkdir -p "$r/opt/authentik/charts"
  printf 'apiVersion: v2\nname: authentik\nversion: 2026.8.0\nappVersion: "2026.8.6"\n' > "$r/opt/authentik/charts/Chart.yaml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t6 chart rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-VULN'; st_ok "t6 chart AK-VULN" "$?"

  # T7: values.yaml tag with goauthentik image
  r="$tmp/t7"; mkdir -p "$r/opt/authentik"
  printf 'server:\n  image:\n    repository: ghcr.io/goauthentik/server\n    tag: "2026.8.7"\n' > "$r/opt/authentik/values.yaml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t7 values fixed rc0" 0 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-FIXED'; st_ok "t7 values AK-FIXED" "$?"

  # T8: floating tags
  r="$tmp/t8"; mkdir -p "$r/srv/a"
  printf 'services:\n  server:\n    image: ghcr.io/goauthentik/server:latest\n' > "$r/srv/a/compose.yml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t8 latest rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'AK-VERSION-FLOATING'; st_ok "t8 floating id" "$?"
  r="$tmp/t8b"; mkdir -p "$r/srv/a"
  printf 'services:\n  server:\n    image: ghcr.io/goauthentik/server:2026.8\n' > "$r/srv/a/compose.yml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'AK-VERSION-FLOATING'; st_ok "t8b minor floating id" "$?"

  # T9: forward-auth config without a version -> WARN rc1
  r="$tmp/t9"; mk_nginx "$r/etc/nginx/app.conf" '$request_uri'
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  test_rc "t9 unknown version rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'FORWARDAUTH-VERSION-UNKNOWN'; st_ok "t9 FORWARDAUTH-VERSION-UNKNOWN" "$?"

  # T10: $uri instead of $request_uri -> normalized id, no URI id
  r="$tmp/t10"; mk_nginx "$r/etc/nginx/app.conf" '$uri'
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'NGINX-ORIGINAL-URL-NORM'; st_ok "t10 NORM id" "$?"
  printf '%s\n' "$out" | grep -q '^NGINX-ORIGINAL-URL-URI$'; [ $? -ne 0 ]; st_ok "t10 no URI id" "$?"

  # T11: auth_request to a different endpoint (oauth2-proxy) is not authentik forward-auth
  r="$tmp/t11"; mkdir -p "$r/etc/nginx"
  printf 'server {\n  location / {\n    auth_request /oauth2/auth;\n    proxy_set_header X-Original-URL $request_uri;\n  }\n}\n' > "$r/etc/nginx/app.conf"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'NGINX-FORWARD-AUTH-ABSENT'; st_ok "t11 other endpoint ignored" "$?"

  # T12: skip_path_regex blueprint config
  r="$tmp/t12"; mkdir -p "$r/etc/authentik"
  printf 'providers:\n  - name: app\n    skip_path_regex: "^/public/"\n' > "$r/etc/authentik/blueprint.yaml"
  rc=0; out=$(bash "$0" --root "$r" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'AK-SKIP-PATH-REGEX'; st_ok "t12 skip_path_regex" "$?"

  # T13: logs
  r="$tmp/t13"; mkdir -p "$r"; l="$tmp/t13-logs"; mkdir -p "$l"
  printf '10.0.0.5 - - [26/Dec/2026:19:00:00 +0900] "GET /outpost.goauthentik.io/..%%2fsecret/ HTTP/1.1" 200 812 "-" "ua/8.5"\n' > "$l/access.log"
  rc=0; out=$(bash "$0" --root "$r" --logs "$l" --quiet 2>/dev/null) || rc=$?
  test_rc "t13 logs rc1" 1 "$rc"
  printf '%s\n' "$out" | grep -qx 'LOG-ATTACK-SIGNATURE'; st_ok "t13 signature id" "$?"
  out=$(bash "$0" --root "$r" --logs "$l" 2>/dev/null)
  printf '%s\n' "$out" | grep -q '200 응답 1건'; st_ok "t13 200 count" "$?"
  printf '10.0.0.5 - - [26/Dec/2026:19:00:00 +0900] "GET /outpost.goauthentik.io/..%%5csecret/ HTTP/1.1" 302 0\n' > "$l/access.log"
  rc=0; out=$(bash "$0" --root "$r" --logs "$l" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'LOG-ATTACK-SIGNATURE'; st_ok "t13 encoded backslash" "$?"
  printf '10.0.0.5 - - [26/Dec/2026:19:00:00 +0900] "GET /outpost.goauthentik.io/auth/nginx HTTP/1.1" 200 1\n10.0.0.5 - - [26/Dec/2026:19:00:01 +0900] "GET /app/ HTTP/1.1" 200 10\n' > "$l/access.log"
  rc=0; out=$(bash "$0" --root "$r" --logs "$l" --quiet 2>/dev/null) || rc=$?
  printf '%s\n' "$out" | grep -qx 'LOGS-NO-SIGNATURE'; st_ok "t13 normal log clean" "$?"
  printf '%s\n' "$out" | grep -q '^LOG-ATTACK-SIGNATURE$'; [ $? -ne 0 ]; st_ok "t13 normal not flagged" "$?"

  # T14: json shape
  r="$tmp/t1"
  out=$(bash "$0" --root "$r" --json 2>/dev/null)
  printf '%s' "$out" | grep -q '"network":false'; st_ok "json network false" "$?"
  printf '%s' "$out" | grep -q '"cve":"CVE-2026-160086"'; st_ok "json cve" "$?"
  printf '%s' "$out" | grep -q '"advisory":"GHSA-55mc-jpww-xm3p"'; st_ok "json advisory" "$?"
  printf '%s' "$out" | grep -q '"id":"AK-VULN"'; st_ok "json finding" "$?"
  printf '%s' "$out" | grep -q '"exit_code":1'; st_ok "json exit_code" "$?"
  printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["counts"]["HIGH"]>=2 and len(d["findings"])>=4' 2>/dev/null; st_ok "json parses" "$?"

  # T15: bad option / missing root / help
  rc=0; bash "$0" --nope >/dev/null 2>&1 || rc=$?; test_rc "bad option rc2" 2 "$rc"
  rc=0; bash "$0" --root "$tmp/does-not-exist" >/dev/null 2>&1 || rc=$?; test_rc "missing root rc2" 2 "$rc"
  rc=0; bash "$0" --help >/dev/null 2>&1 || rc=$?; test_rc "help rc0" 0 "$rc"

  # T16: static safety + helpers
  ! grep -Ev 'st_ok|^[[:space:]]*#' "$0" | grep -Eq '(^|[^a-z_-])(curl|wget|nc|ncat|ssh|scp|telnet)([^a-z_]|$)'; st_ok "no network binaries" "$?"
  ! grep -Ev '^[[:space:]]*#' "$0" | grep -Eq '(^|[;&|][[:space:]]*)(docker|nginx)[[:space:]]'; st_ok "no docker/nginx exec" "$?"
  grep -q 'set -u' "$0"; st_ok "set -u" "$?"
  [ "$(vercmp 2026.8.7 2026.8.6)" = "1" ]; st_ok "vercmp newer" "$?"
  [ "$(vercmp 2026.5.8 2026.5.9)" = "-1" ]; st_ok "vercmp older" "$?"
  [ "$(vercmp 2026.11.0 2026.8.7)" = "1" ]; st_ok "vercmp minor" "$?"
  [ "$(classify_version 2026.5.8)" = "VULN" ]; st_ok "classify 2026.5.8" "$?"
  [ "$(classify_version 2026.5.9)" = "FIXED" ]; st_ok "classify 2026.5.9" "$?"
  [ "$(classify_version 2026.8.0)" = "VULN" ]; st_ok "classify 2026.8.0" "$?"
  [ "$(classify_version 2026.8.7)" = "FIXED" ]; st_ok "classify 2026.8.7" "$?"
  [ "$(classify_version 2026.11.1)" = "FIXED" ]; st_ok "classify 2026.11.1" "$?"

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
      --help|-h) sed -n '2,45p' "$0" 2>/dev/null || echo "usage: $0 [--root DIR] [--dir DIR] [--logs DIR] [--json] [--quiet] [--self-test]"; exit 0 ;;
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
