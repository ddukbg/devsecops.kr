#!/usr/bin/env bash
# check_proxy_auth_bypass.sh — Traefik 3.7 / Nginx-UI proxy auth bypass review (read-only)
#
# 95편 「Traefik 3.7 · Nginx-UI 프록시 인증 우회 6종」 (PROXY6)
# - Traefik 3.7: CVE-2026-88877 (auth + from-to-www-redirect Ingress -> 자식 라우터 인증 우회,
#   v3.7.0~v3.7.11 -> v3.7.12), CVE-2026-121966 (ForwardAuth 커넥션 풀 공유 NTLM/Negotiate 신원 유출,
#   v2<=2.11.59, v3<=3.7.15 -> 2.11.60 / 3.7.16, 후속 GHSA-xv5x -> 2.11.61 / 3.7.17),
#   CVE-2026-85594 (service.middlewares Service 어노테이션 crossProviderNamespaces 우회,
#   v3.7.1~v3.7.10 -> v3.7.11). 최신 3.7.23 / 3.8.3 / 2.11.67 (2026-12-17).
# - Nginx-UI: CVE-2026-156548 (X-Node-ID 헤더로 OTP·패스키 step-up 우회, < 2.9.0 -> 2.9.0),
#   GHSA-7r99-wr7v-mw9r (write 서비스 토큰이 nginx -t로 root 코드 실행, < 3.0.9 -> 3.0.9, 2.x 고정본 없음),
#   GHSA-8f3g-q7q2-4w6r (노드 릴레이가 자식 노드 auto_backup storage_config 반환, 3.0.0~3.0.8 -> 3.0.9).
#   최신 3.2.0.
# - 이 스크립트는 사건 재현이 아니라, 내 매니페스트·Helm values·compose·설정 파일에서
#   "취약 버전 이미지와 위험 어노테이션·토큰 스코프 문자열"을 읽기 전용으로 검사한다.
#   아무것도 실행·전송·수정하지 않는다.
#
# 검사 항목:
#   (1) Traefik 이미지·태그 버전 (traefik:vX, repository: traefik + tag:) 판정
#   (2) 같은 Ingress에 인증 어노테이션과 nginx.ingress.kubernetes.io/from-to-www-redirect 가 함께 있는지
#   (3) Service 어노테이션 traefik.ingress.kubernetes.io/service.middlewares 사용 여부
#   (4) providers.kubernetesIngress.crossProviderNamespaces 설정 여부
#   (5) forwardAuth + authResponseHeaders 조합 (NTLM·Negotiate 신원 전달 위험)
#   (6) Nginx-UI 이미지 버전 (uozi/nginx-ui, 0xJacky/nginx-ui 등) 판정
#   (7) 서비스 토큰 스코프 문자열 mcp:write / api:write / api:read
#   (8) auto_backup storage_config, X-Node-ID, load_module 문자열
#
# 사용법:
#   bash check_proxy_auth_bypass.sh --dir ./k8s --dir ./deploy
#   bash check_proxy_auth_bypass.sh --dir ./repo --json
#   bash check_proxy_auth_bypass.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,38p' "$0" | sed 's/^# \{0,1\}//'
}

DIRS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "${#DIRS[@]}" -eq 0 ]; then
  DIRS=(".")
fi

# ------------------------------------------------------------------ globals
FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
TEST_PASS=0
TEST_FAIL=0

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '
}

record() {
  local level="$1" check="$2" detail="$3"
  case "$level" in
    WARN|FAIL) FINDINGS=$((FINDINGS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    local comma=","
    [ -z "$JSON_ITEMS" ] && comma=""
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"${check}\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-38s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

emit_hits() {
  local text="$1" hit level rest check detail
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    level="${hit%%|*}"
    rest="${hit#*|}"
    check="${rest%%|*}"
    detail="${rest#*|}"
    record "$level" "$check" "$detail"
  done <<< "$text"
}

# ------------------------------------------------------------------ version helpers
# normalize: strip leading 'v' and any pre-release suffix
norm_ver() {
  local v="$1"
  v="${v#v}"
  v="${v#V}"
  v="${v%%-*}"
  printf '%s' "$v"
}

# ver_lt A B -> true when A < B (sort -V)
ver_lt() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)" = "$1" ]
}

# ------------------------------------------------------------------ scanners (Traefik)
traefik_ver_eval() {
  local v="$1" rel="$2" line="$3"
  local major minor
  major="${v%%.*}"
  minor="$(printf '%s' "$v" | cut -d. -f2)"
  case "$major" in
    3)
      if [ "$minor" -le 6 ] 2>/dev/null; then
        printf 'WARN|traefik.eol_v3_0_3_6|%s: Traefik v%s — v3.0~3.6는 EOL이고 CVE-2026-121966(ForwardAuth NTLM/Negotiate 신원 유출) 영향. 3.7.23+ / 3.8.3+로 업그레이드 (%s)\n' "$rel" "$v" "$line"
      fi
      if ! ver_lt "$v" "3.7.0" && ver_lt "$v" "3.7.12"; then
        printf 'WARN|traefik.cve_2026_88877|%s: Traefik v%s — CVE-2026-88877(auth + from-to-www-redirect Ingress 인증 우회, CVSS 4.0 9.3). v3.7.12+ 필요 (%s)\n' "$rel" "$v" "$line"
      fi
      if ! ver_lt "$v" "3.7.1" && ver_lt "$v" "3.7.11"; then
        printf 'WARN|traefik.cve_2026_85594|%s: Traefik v%s — CVE-2026-85594(service.middlewares가 crossProviderNamespaces 우회, 7.0). v3.7.11+ 필요 (%s)\n' "$rel" "$v" "$line"
      fi
      if ver_lt "$v" "3.7.16"; then
        printf 'WARN|traefik.cve_2026_121966|%s: Traefik v%s — CVE-2026-121966(ForwardAuth 커넥션 풀 공유 NTLM/Negotiate 신원 유출, 7.0). v3.7.16+ 필요 (%s)\n' "$rel" "$v" "$line"
      elif ver_lt "$v" "3.7.17"; then
        printf 'WARN|traefik.ghsa_xv5x_242w|%s: Traefik v%s — 후속 GHSA-xv5x-242w-7hf7(NTLM/Negotiate 헤더로 연결 고정 메모리 고갈). v3.7.17+ 필요 (%s)\n' "$rel" "$v" "$line"
      elif ver_lt "$v" "3.7.23"; then
        printf 'INFO|traefik.update_available|%s: Traefik v%s — 최신 3.7.23(12-17)은 ingress-nginx auth-url X-Original-URL 위조(GHSA-h7j7)까지 수정 (%s)\n' "$rel" "$v" "$line"
      fi
      ;;
    2)
      if ver_lt "$v" "2.11.60"; then
        printf 'WARN|traefik.cve_2026_121966|%s: Traefik v%s — CVE-2026-121966(ForwardAuth 커넥션 풀 공유 NTLM/Negotiate 신원 유출, 7.0). v2.11.60+ 필요 (%s)\n' "$rel" "$v" "$line"
      elif ver_lt "$v" "2.11.61"; then
        printf 'WARN|traefik.ghsa_xv5x_242w|%s: Traefik v%s — 후속 GHSA-xv5x-242w-7hf7. v2.11.61+ 필요 (%s)\n' "$rel" "$v" "$line"
      elif ver_lt "$v" "2.11.67"; then
        printf 'INFO|traefik.update_available|%s: Traefik v%s — 최신 v2 2.11.67(12-17) 확인 (%s)\n' "$rel" "$v" "$line"
      fi
      ;;
    *)
      printf 'WARN|traefik.unsupported_version|%s: Traefik v%s — 지원되지 않는 버전대(EOL). 3.7.23+ / 3.8.3+ (%s)\n' "$rel" "$v" "$line"
      ;;
  esac
}

traefik_version_scan() {
  local f="$1" rel="$2" v line
  local seen=""
  while IFS= read -r v; do
    [ -n "$v" ] || continue
    case " $seen " in *" $v "*) continue ;; esac
    seen="$seen $v"
    line="$(grep -nE "traefik:[vV]?${v//./\\.}" "$f" | head -1 | head -c 200 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
    traefik_ver_eval "$v" "$rel" "$line"
  done < <(grep -oiE 'traefik:v?[0-9]+\.[0-9]+(\.[0-9]+)?' "$f" 2>/dev/null | sed -E 's/^[Tt]raefik://; s/^[vV]//' | sort -u)

  # Helm chart values: repository: traefik + tag: "v3.7.10"
  if grep -qE '^[[:space:]]*repository:[[:space:]]*["'"'"']?([a-z0-9./_-]*/)?traefik["'"'"']?[[:space:]]*$' "$f" 2>/dev/null; then
    while IFS= read -r v; do
      [ -n "$v" ] || continue
      case " $seen " in *" $v "*) continue ;; esac
      seen="$seen $v"
      line="$(grep -nE "^[[:space:]]*tag:[[:space:]]*[\"']?[vV]?${v//./\\.}" "$f" | head -1 | head -c 200 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
      traefik_ver_eval "$v" "$rel" "helm $line"
    done < <(grep -oE '^[[:space:]]*tag:[[:space:]]*["'"'"']?[vV]?[0-9]+\.[0-9]+(\.[0-9]+)?' "$f" 2>/dev/null | sed -E 's/.*tag:[[:space:]]*["'"'"']?[vV]?//' | sort -u)
  fi
}

traefik_config_scan() {
  local f="$1" rel="$2"
  local has_redirect=0 has_auth=0
  grep -qE 'from-to-www-redirect' "$f" 2>/dev/null && has_redirect=1
  grep -qE 'nginx\.ingress\.kubernetes\.io/auth-(type|url|secret)|nginx\.ingress\.kubernetes\.io/whitelist-source-range|traefik\.ingress\.kubernetes\.io/router\.middlewares' "$f" 2>/dev/null && has_auth=1
  if [ "$has_redirect" -eq 1 ] && [ "$has_auth" -eq 1 ]; then
    printf 'WARN|traefik.ingress_auth_plus_redirect|%s: 같은 Ingress에 인증·허용 목록 어노테이션과 from-to-www-redirect가 함께 있습니다. CVE-2026-88877 발동 조건. 3.7.12+ 전에는 리다이렉트 어노테이션을 제거하세요\n' "$rel"
  fi
  if grep -qE 'traefik\.ingress\.kubernetes\.io/service\.middlewares' "$f" 2>/dev/null; then
    printf 'WARN|traefik.service_middlewares_annotation|%s: Service 어노테이션 traefik.ingress.kubernetes.io/service.middlewares 사용. CVE-2026-85594 경로(3.7.11+ 확인, Service 어노테이션 수정 권한을 Kyverno·admission으로 제한)\n' "$rel"
  fi
  if grep -qE 'crossProviderNamespaces' "$f" 2>/dev/null; then
    printf 'INFO|traefik.cross_provider_namespaces|%s: providers.kubernetesIngress.crossProviderNamespaces 설정이 있습니다. Service 어노테이션까지 막히는지 3.7.11+에서 확인하세요\n' "$rel"
  fi
  if grep -qiE 'forwardAuth' "$f" 2>/dev/null && grep -qE 'authResponseHeaders' "$f" 2>/dev/null; then
    printf 'WARN|traefik.forwardauth_identity_headers|%s: forwardAuth + authResponseHeaders 조합. 인증 서버가 NTLM·Negotiate(IIS Windows 인증)면 CVE-2026-121966 영향. 3.7.17+ / 2.11.61+ 및 토큰 기반 인증 검토\n' "$rel"
  elif grep -qiE 'forwardAuth' "$f" 2>/dev/null; then
    printf 'INFO|traefik.forwardauth_present|%s: forwardAuth 미들웨어가 있습니다. 인증 서버가 NTLM·Negotiate면 CVE-2026-121966 — 3.7.17+ / 2.11.61+ 확인\n' "$rel"
  fi
}

# ------------------------------------------------------------------ scanners (Nginx-UI)
nginxui_ver_eval() {
  local v="$1" rel="$2" line="$3"
  local major
  major="${v%%.*}"
  case "$major" in
    3)
      if ver_lt "$v" "3.0.2"; then
        printf 'WARN|nginxui.ghsa_9mj5_incomplete_fix|%s: Nginx-UI v%s — CVE-2026-156548 수정(2.9.0)이 3.0.0~3.0.1 플러그인 라우트에서 미완성(GHSA-9mj5-fhr8-59xw) + GHSA-7r99/8f3g. 3.0.9+ 필요 (%s)\n' "$rel" "$v" "$line"
      elif ver_lt "$v" "3.0.9"; then
        printf 'WARN|nginxui.ghsa_7r99_8f3g|%s: Nginx-UI v%s — GHSA-7r99-wr7v-mw9r(write 서비스 토큰 -> nginx -t root 코드 실행, 7.2) · GHSA-8f3g-q7q2-4w6r(노드 릴레이 storage_config 노출, 4.3). 3.0.9+ 필요 (%s)\n' "$rel" "$v" "$line"
      elif ver_lt "$v" "3.2.0"; then
        printf 'INFO|nginxui.update_available|%s: Nginx-UI v%s — 최신 3.2.0(12-17) 확인 (%s)\n' "$rel" "$v" "$line"
      fi
      ;;
    2)
      if ver_lt "$v" "2.9.0"; then
        printf 'WARN|nginxui.cve_2026_156548|%s: Nginx-UI v%s — CVE-2026-156548(X-Node-ID 헤더로 OTP·패스키 step-up 우회, CVSS 4.0 8.7). v2.9.0+ 필요, 2.x는 EOL이라 3.2.0 권장 (%s)\n' "$rel" "$v" "$line"
      else
        printf 'INFO|nginxui.v2_eol|%s: Nginx-UI v%s — 2.x는 EOL(2.9.0에서 CVE-2026-156548 수정, 7r99·8f3g 고정본 없음). 3.2.0 권장 (%s)\n' "$rel" "$v" "$line"
      fi
      ;;
    *)
      printf 'WARN|nginxui.unsupported_version|%s: Nginx-UI v%s — 지원되지 않는 버전대. 3.2.0 권장 (%s)\n' "$rel" "$v" "$line"
      ;;
  esac
}

nginxui_version_scan() {
  local f="$1" rel="$2" v line
  local seen=""
  while IFS= read -r v; do
    [ -n "$v" ] || continue
    case " $seen " in *" $v "*) continue ;; esac
    seen="$seen $v"
    line="$(grep -niE '(uozi|0xjacky)?/?nginx-?ui:[vV]?[0-9]+\.[0-9]+' "$f" | head -1 | head -c 200 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
    nginxui_ver_eval "$v" "$rel" "$line"
  done < <(grep -oiE '(uozi/nginx-ui|0xjacky/nginx-ui|nginx-ui|nginxui):v?[0-9]+\.[0-9]+(\.[0-9]+)?' "$f" 2>/dev/null | sed -E 's/^.*:v?//' | sort -u)
}

nginxui_config_scan() {
  local f="$1" rel="$2"
  if grep -qE '(mcp|api):write' "$f" 2>/dev/null; then
    printf 'WARN|nginxui.write_service_token|%s: 서비스 토큰 write 스코프(mcp:write / api:write) 문자열. 3.0.9 미만이면 GHSA-7r99로 nginx -t가 root로 임의 .so 로드 — 회수하세요\n' "$rel"
  fi
  if grep -qE 'api:read' "$f" 2>/dev/null; then
    printf 'INFO|nginxui.read_service_token|%s: api:read 서비스 토큰 문자열. 자식 노드가 있으면 GHSA-8f3g(storage_config 노출) 확인\n' "$rel"
  fi
  if grep -qE 'storage_config' "$f" 2>/dev/null; then
    printf 'WARN|nginxui.auto_backup_storage_config|%s: auto_backup storage_config 문자열. GHSA-8f3g-q7q2-4w6r(노드 릴레이가 api:read 토큰에도 반환) — 컨트롤러 3.0.9+ 확인, 자격증명 로테이션\n' "$rel"
  fi
  if grep -qE 'X-Node-ID' "$f" 2>/dev/null; then
    printf 'INFO|nginxui.x_node_id_reference|%s: X-Node-ID 헤더 문자열. 앞단 프록시에서 이 헤더를 통과시키지 말고 3.0.9+ 확인 (CVE-2026-156548)\n' "$rel"
  fi
  if grep -qE 'load_module' "$f" 2>/dev/null; then
    printf 'INFO|nginxui.load_module_present|%s: load_module 지시자 문자열. 3.0.9 미만이면 write 서비스 토큰 경유 root .so 로드(GHSA-7r99) 가능\n' "$rel"
  fi
}

scan_file() {
  local f="$1" rel="$2"
  traefik_version_scan "$f" "$rel"
  traefik_config_scan "$f" "$rel"
  nginxui_version_scan "$f" "$rel"
  nginxui_config_scan "$f" "$rel"
}

scan_all() {
  local d f rel
  for d in "${DIRS[@]}"; do
    if [ -f "$d" ]; then
      scan_file "$d" "$d"
      continue
    fi
    while IFS= read -r -d '' f; do
      rel="${f#./}"
      case "/$rel/" in
        */.git/*|*/node_modules/*|*/vendor/*|*/.next/*|*/dist/*|*/build/*|*/.cache/*) continue ;;
      esac
      scan_file "$d/$rel" "$rel"
    done < <(cd "$d" && find . -type f -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/vendor/*' ! -path '*/.next/*' ! -path '*/dist/*' -print0 2>/dev/null)
  done
}

count_text_files() {
  local d c=0
  for d in "${DIRS[@]}"; do
    if [ -f "$d" ]; then c=$((c + 1)); continue; fi
    c=$((c + $(cd "$d" && find . -type f -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/vendor/*' ! -path '*/.next/*' ! -path '*/dist/*' | wc -l)))
  done
  echo "$c"
}

# ------------------------------------------------------------------ self-test
assert_eq() { local name="$1" got="$2" want="$3"; if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: got [$got] want [$want]"; fi; }
assert_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: missing [$needle]" ;; esac; }
assert_not_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: unexpected [$needle]" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac; }

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/repo/k8s" "$tmp/repo/helm" "$tmp/repo/deploy" "$tmp/clean/k8s" "$tmp/clean/deploy"

  cat > "$tmp/repo/k8s/traefik-deploy.yaml" <<'YML'
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: traefik
  namespace: ingress
spec:
  template:
    spec:
      containers:
        - name: traefik
          image: traefik:v3.7.10
YML

  cat > "$tmp/repo/k8s/ingress.yaml" <<'YML'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: admin
  annotations:
    nginx.ingress.kubernetes.io/auth-type: basic
    nginx.ingress.kubernetes.io/auth-secret: admin-auth
    nginx.ingress.kubernetes.io/from-to-www-redirect: "true"
spec:
  rules:
    - host: admin.example.com
YML

  cat > "$tmp/repo/k8s/service.yaml" <<'YML'
apiVersion: v1
kind: Service
metadata:
  name: attacker-backend
  annotations:
    traefik.ingress.kubernetes.io/service.middlewares: operator-secret@file
spec:
  ports:
    - port: 80
YML

  cat > "$tmp/repo/helm/values.yaml" <<'YML'
providers:
  kubernetesIngress:
    crossProviderNamespaces:
      - ops
    forwardAuth:
      address: http://auth.example.test/verify
      authResponseHeaders:
        - X-User
YML

  cat > "$tmp/repo/deploy/compose.yaml" <<'YML'
services:
  nginx-ui:
    image: uozi/nginx-ui:v3.0.8
    ports:
      - "9000:9000"
YML

  cat > "$tmp/repo/deploy/tokens.json" <<'JSON'
{"name":"ci","scopes":["mcp:write"]}
JSON

  cat > "$tmp/repo/deploy/auto_backup.json" <<'JSON'
{"name":"poc","s3_endpoint":"http://s3.example.test:9000","storage_config":{"endpoint":"sftp.example.test","password":"p"}}
JSON

  cat > "$tmp/repo/deploy/legacy-notes.md" <<'MD'
old install: uozi/nginx-ui:v2.8.4
request header: X-Node-ID: 1
load_module /tmp/x.so;
MD

  cat > "$tmp/clean/k8s/traefik-deploy.yaml" <<'YML'
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: traefik
spec:
  template:
    spec:
      containers:
        - name: traefik
          image: traefik:v3.7.23
YML

  cat > "$tmp/clean/k8s/ingress.yaml" <<'YML'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: admin
  annotations:
    nginx.ingress.kubernetes.io/auth-type: basic
spec:
  rules:
    - host: admin.example.com
YML

  cat > "$tmp/clean/deploy/compose.yaml" <<'YML'
services:
  nginx-ui:
    image: uozi/nginx-ui:v3.2.0
YML
  printf '# clean repo\n' > "$tmp/clean/README.md"

  # --- direct function checks
  out="$(traefik_ver_eval 3.7.10 k8s/traefik-deploy.yaml "image: traefik:v3.7.10")"
  assert_contains "tr-88877" "$out" "traefik.cve_2026_88877"
  assert_contains "tr-85594" "$out" "traefik.cve_2026_85594"
  assert_contains "tr-121966" "$out" "traefik.cve_2026_121966"

  out="$(traefik_ver_eval 3.7.16 k8s/traefik-deploy.yaml "image: traefik:v3.7.16")"
  assert_contains "tr-3.7.16-followup" "$out" "traefik.ghsa_xv5x_242w"
  assert_not_contains "tr-3.7.16-no-88877" "$out" "traefik.cve_2026_88877"
  assert_not_contains "tr-3.7.16-no-121966" "$out" "traefik.cve_2026_121966"

  out="$(traefik_ver_eval 3.7.17 k8s/traefik-deploy.yaml "image: traefik:v3.7.17")"
  assert_contains "tr-3.7.17-info" "$out" "traefik.update_available"
  assert_not_contains "tr-3.7.17-no-warn" "$out" "WARN"

  out="$(traefik_ver_eval 3.7.23 k8s/traefik-deploy.yaml "image: traefik:v3.7.23")"
  assert_not_contains "tr-3.7.23-clean" "$out" "WARN"
  assert_not_contains "tr-3.7.23-no-info" "$out" "INFO"

  out="$(traefik_ver_eval 2.11.59 k8s/traefik-deploy.yaml "image: traefik:v2.11.59")"
  assert_contains "tr-v2-121966" "$out" "traefik.cve_2026_121966"
  out="$(traefik_ver_eval 2.11.60 k8s/traefik-deploy.yaml "image: traefik:v2.11.60")"
  assert_contains "tr-v2-followup" "$out" "traefik.ghsa_xv5x_242w"
  out="$(traefik_ver_eval 3.5.20 k8s/traefik-deploy.yaml "image: traefik:v3.5.20")"
  assert_contains "tr-eol" "$out" "traefik.eol_v3_0_3_6"

  out="$(nginxui_ver_eval 3.0.8 deploy/compose.yaml "image: uozi/nginx-ui:v3.0.8")"
  assert_contains "nui-7r99" "$out" "nginxui.ghsa_7r99_8f3g"
  out="$(nginxui_ver_eval 3.0.1 deploy/compose.yaml "image: uozi/nginx-ui:v3.0.1")"
  assert_contains "nui-9mj5" "$out" "nginxui.ghsa_9mj5_incomplete_fix"
  out="$(nginxui_ver_eval 3.2.0 deploy/compose.yaml "image: uozi/nginx-ui:v3.2.0")"
  assert_not_contains "nui-3.2.0-clean" "$out" "WARN"
  out="$(nginxui_ver_eval 2.8.4 deploy/legacy-notes.md "image: uozi/nginx-ui:v2.8.4")"
  assert_contains "nui-156548" "$out" "nginxui.cve_2026_156548"
  out="$(nginxui_ver_eval 2.9.0 deploy/legacy-notes.md "image: uozi/nginx-ui:v2.9.0")"
  assert_contains "nui-v2-eol" "$out" "nginxui.v2_eol"

  out="$(traefik_config_scan "$tmp/repo/k8s/ingress.yaml" "k8s/ingress.yaml")"
  assert_contains "cfg-auth-redirect" "$out" "traefik.ingress_auth_plus_redirect"
  out="$(traefik_config_scan "$tmp/repo/k8s/service.yaml" "k8s/service.yaml")"
  assert_contains "cfg-svc-middleware" "$out" "traefik.service_middlewares_annotation"
  out="$(traefik_config_scan "$tmp/repo/helm/values.yaml" "helm/values.yaml")"
  assert_contains "cfg-crossproviders" "$out" "traefik.cross_provider_namespaces"
  assert_contains "cfg-forwardauth" "$out" "traefik.forwardauth_identity_headers"
  out="$(traefik_config_scan "$tmp/clean/k8s/ingress.yaml" "k8s/ingress.yaml")"
  assert_not_contains "cfg-clean" "$out" "WARN"

  out="$(nginxui_config_scan "$tmp/repo/deploy/tokens.json" "deploy/tokens.json")"
  assert_contains "cfg-write-token" "$out" "nginxui.write_service_token"
  out="$(nginxui_config_scan "$tmp/repo/deploy/auto_backup.json" "deploy/auto_backup.json")"
  assert_contains "cfg-storage-config" "$out" "nginxui.auto_backup_storage_config"
  out="$(nginxui_config_scan "$tmp/repo/deploy/legacy-notes.md" "deploy/legacy-notes.md")"
  assert_contains "cfg-xnode" "$out" "nginxui.x_node_id_reference"
  assert_contains "cfg-loadmodule" "$out" "nginxui.load_module_present"
  out="$(nginxui_config_scan "$tmp/clean/deploy/compose.yaml" "deploy/compose.yaml")"
  assert_not_contains "cfg-nui-clean" "$out" "WARN"

  out="$(traefik_version_scan "$tmp/repo/k8s/traefik-deploy.yaml" "k8s/traefik-deploy.yaml")"
  assert_contains "ver-scan-traefik" "$out" "traefik.cve_2026_88877"
  out="$(nginxui_version_scan "$tmp/repo/deploy/compose.yaml" "deploy/compose.yaml")"
  assert_contains "ver-scan-nginxui" "$out" "nginxui.ghsa_7r99_8f3g"

  # --- end-to-end json run on dirty repo
  out="$(bash "$0" --dir "$tmp/repo" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-on-warn" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "e2e-88877" "$out" "traefik.cve_2026_88877"
  assert_contains "e2e-85594" "$out" "traefik.cve_2026_85594"
  assert_contains "e2e-121966" "$out" "traefik.cve_2026_121966"
  assert_contains "e2e-auth-redirect" "$out" "traefik.ingress_auth_plus_redirect"
  assert_contains "e2e-svc-middleware" "$out" "traefik.service_middlewares_annotation"
  assert_contains "e2e-forwardauth" "$out" "traefik.forwardauth_identity_headers"
  assert_contains "e2e-nui-7r99" "$out" "nginxui.ghsa_7r99_8f3g"
  assert_contains "e2e-nui-156548" "$out" "nginxui.cve_2026_156548"
  assert_contains "e2e-write-token" "$out" "nginxui.write_service_token"
  assert_contains "e2e-storage-config" "$out" "nginxui.auto_backup_storage_config"

  # --- clean run
  out="$(bash "$0" --dir "$tmp/clean" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-0-clean" "$rc" "0"
  assert_contains "json-ok-true" "$out" '"ok":true'
  assert_not_contains "clean-no-warn" "$out" '"level":"WARN"'

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ live checks
for p in "${DIRS[@]}"; do
  if [ ! -d "$p" ] && [ ! -f "$p" ]; then
    echo "not a directory or file: $p" >&2
    exit 2
  fi
done

HITS="$(scan_all)"
emit_hits "$HITS"
SCANNED="$(count_text_files)"
record INFO "scan.files" "$SCANNED file(s) scanned under: ${DIRS[*]}"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
