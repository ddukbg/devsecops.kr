#!/usr/bin/env bash
# check_bank_edge_auth_hygiene.sh — 읽기 전용 점검 (2026-12-17)
#
# 목적: 2026-12-17 은행권 8곳 해킹(우리은행 외부 제휴서비스 신청 시스템 14,175건 ·
#       SC제일은행 인터넷뱅킹 부가서비스 236명)에서 공통으로 드러난 세 축을
#       저장소·서버 설정에서 "찾아서 나열"한다.
#       ① 제휴·부가서비스·모집인 조회·직원 업무지원 같은 외부 접점의 인가와 호출량 제한
#       ② AI 자동화 공격 대비: 인증 실패·대량 조회·IP·세션 로그가 남고 탐지되는지
#       ③ 이용자 번호·계좌번호 악용 모니터링(이상거래 차단, 평문 로그 금지)
#
# 이 스크립트는 아무것도 바꾸지 않는다.
#   - 파일을 생성·수정·삭제하지 않는다 (--self-test 포함, 임시 파일도 만들지 않음)
#   - 외부로 요청을 보내지 않는다 (curl/wget/nc 없음)
#   - 서비스를 재시작하거나 설정을 리로드하지 않는다
#
# 사용법
#   bash check_bank_edge_auth_hygiene.sh --self-test        # 고정 입력 자체 검증
#   bash check_bank_edge_auth_hygiene.sh [--dir PATH] [--json] [--quiet]
#
# 종료 코드
#   0  FAIL 없음 (WARN/INFO 는 있을 수 있음)
#   1  FAIL 있음 — 표시된 파일을 직접 확인
#   2  사용법 오류 / 경로 없음
set -uo pipefail

DIR="."
JSON=0
QUIET=0
MAXDEPTH=6

FAILS=0
WARNS=0
INFOS=0
RESULTS=()

usage() {
  cat <<'EOF'
check_bank_edge_auth_hygiene.sh — read-only edge auth / rate-limit / abuse-log hygiene scan

  --self-test     run built-in fixed-input tests (no file access, no writes)
  --dir PATH      directory to scan (default: current directory)
  --json          machine-readable JSON output
  --quiet         only print FAIL/WARN lines
  -h, --help      this message

Exit: 0 no FAIL, 1 FAIL found, 2 usage error.
This script never writes files and never sends network requests.
EOF
}

# ── 판정 함수(순수: 입력 텍스트만 본다) ─────────────────────────────────
# 각 함수는 "SEVERITY<TAB>CODE<TAB>MESSAGE" 한 줄씩 출력한다.

judge_secret_text() {
  local name="$1" txt="$2"
  local ext="${name##*.}"
  case "$ext" in
    env|yml|yaml|conf|ini|properties|json|sh|py|js|toml|cfg) ;;
    *) return 0 ;;
  esac
  local secret_re="(DB_PASSWORD|DB_PASS|DATABASE_PASSWORD|API_SECRET|API_KEY|SECRET_KEY|SESSION_SECRET|AWS_SECRET_ACCESS_KEY|PRIVATE_KEY)[[:space:]]*[:=][[:space:]]*[\"']?[A-Za-z0-9+/_.-]{12,}"
  if grep -Eqi "$secret_re" <<<"$txt"; then
    if ! grep -Eqi "$secret_re" <<<"$txt" | grep -Evqi "[:=][[:space:]]*[\"']?(\\\$|<|changeme|example|placeholder|xxx)"; then
      printf 'WARN\tENV-PLAINTEXT-SECRET\t%s: 설정 파일에 비밀값으로 보이는 평문 문자열이 있습니다 — 시크릿 저장소로 옮기고 전수 로테이션 확인\n' "$name"
    fi
  fi
  if grep -Eqi 'Access-Control-Allow-Origin["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"']?\*' <<<"$txt"; then
    printf 'WARN\tCORS-WILDCARD\t%s: 제휴·조회 API가 출처를 가리지 않습니다 — 호출 주체를 화이트리스트로 제한\n' "$name"
  fi
  if grep -Eqi '^[[:space:]]*(-[[:space:]]*)?(auth|authorization|authn)[[:space:]]*[:=][[:space:]]*["'"'"']?(none|off|false|disabled)' <<<"$txt"; then
    printf 'FAIL\tEDGE-AUTH-DISABLED\t%s: 외부 접점 인증이 꺼져 있습니다 — 제휴·부가서비스 경로부터 다시 켜세요\n' "$name"
  fi
}

judge_nginx_text() {
  local name="$1" txt="$2"
  local edge_re='location[[:space:]]+[~=^]*[[:space:]]*"?/[^ "{]*(partner|partner|affiliate|vendor|agency|lookup|inquiry|loan|ops|support|admin|biz|extra)'
  if grep -Eqi "$edge_re" <<<"$txt"; then
    if ! grep -Eqi 'limit_req|limit_conn' <<<"$txt"; then
      printf 'FAIL\tEDGE-NO-RATELIMIT\t%s: 제휴·조회·업무지원 경로에 limit_req/limit_conn 이 없습니다 — 자동 반복 조회를 초당 호출로 제한\n' "$name"
    fi
    if ! grep -Eqi '(allow[[:space:]]+[0-9]{1,3}(\.[0-9]{1,3}){3}|satisfy[[:space:]]+any|auth_request)' <<<"$txt"; then
      printf 'WARN\tEDGE-NO-ALLOWLIST\t%s: 외부 접점 경로에 출처 IP 제한(auth_request·allow)이 보이지 않습니다\n' "$name"
    fi
  fi
  if grep -Eqi '^[[:space:]]*access_log[[:space:]]+off' <<<"$txt"; then
    printf 'FAIL\tEDGE-ACCESSLOG-OFF\t%s: 접근 로그가 꺼져 있습니다 — 이상 조회를 사후에 볼 수 없습니다\n' "$name"
  fi
  if grep -Eqi 'proxy_pass' <<<"$txt" && ! grep -Eqi 'limit_req|limit_conn|proxy_next_upstream' <<<"$txt"; then
    printf 'INFO\tEDGE-PROXY-PLAIN\t%s: 프록시 구간에 호출량 제한이 없습니다 — 조회 API 우선 적용 검토\n' "$name"
  fi
}

judge_ingress_text() {
  local name="$1" txt="$2"
  grep -Eqi 'kind:[[:space:]]*Ingress' <<<"$txt" || return 0
  if grep -Eqi '(partner|affiliate|lookup|inquiry|loan|ops|support|admin|biz|extra)' <<<"$txt"; then
    if ! grep -Eqi 'limit-rps|limit-rpm|global-rate-limit|rate-limit' <<<"$txt"; then
      printf 'FAIL\tINGRESS-NO-RATELIMIT\t%s: 외부 접점 Ingress 에 limit-rps 주석이 없습니다 — 대량 조회를 막을 지점이 없습니다\n' "$name"
    fi
  fi
  if grep -Eqi 'auth-url|auth-signin|external-auth|basic-auth' <<<"$txt"; then
    :
  elif grep -Eqi '(partner|affiliate|lookup|inquiry|loan|ops|support|admin|biz|extra)' <<<"$txt"; then
    printf 'WARN\tINGRESS-NO-AUTH\t%s: 외부 접점 경로에 auth-url 주석이 보이지 않습니다 — 객체 단위 인가를 앱에서 확인\n' "$name"
  fi
}

judge_openapi_text() {
  local name="$1" txt="$2"
  grep -Eqi '^[[:space:]]*openapi:' <<<"$txt" || return 0
  local edge_path_re='/(partner|affiliate|vendor|agency|lookup|inquiry|loan|ops|support|admin|biz|extra)[A-Za-z0-9_{}/-]*:'
  if grep -Eqi "$edge_path_re" <<<"$txt"; then
    if ! grep -Eqi '^[[:space:]]*security:' <<<"$txt" && ! grep -Eqi 'securitySchemes' <<<"$txt"; then
      printf 'FAIL\tOPENAPI-NO-SECURITY\t%s: 외부 접점 경로가 정의된 API 문서에 인증 스킴이 없습니다 — 익명 조회로 남을 수 있습니다\n' "$name"
    fi
    if grep -Eqi '\{[A-Za-z_]*(id|no|num|account|user)[A-Za-z_]*\}' <<<"$txt" && ! grep -Eqi 'objects?|owner|tenant|subject' <<<"$txt"; then
      printf 'WARN\tOPENAPI-IDOR-HINT\t%s: 경로 파라미터로 대상을 지정합니다 — 객체 소유자 검사(BOLA/IDOR)를 서버에서 확인\n' "$name"
    fi
  fi
}

judge_tf_text() {
  local name="$1" txt="$2"
  if grep -Eqi 'cidr_blocks[[:space:]]*=[[:space:]]*\[[^]]*"0\.0\.0\.0/0"' <<<"$txt"; then
    if grep -Eqi '(from_port[[:space:]]*=[[:space:]]*(22|3389|5432|3306|1521|6379)|port[[:space:]]*=[[:space:]]*"(22|3389|5432|3306|1521|6379)")' <<<"$txt"; then
      printf 'FAIL\tNET-ADMIN-OPEN\t%s: 관리 포트가 0.0.0.0/0 에 열려 있습니다 — 운영 접점은 고정 IP·VPN 으로 제한\n' "$name"
    else
      printf 'WARN\tNET-WILDCARD\t%s: 보안 그룹 인바운드가 전체 허용입니다 — 외부 접점은 목적지·출처를 좁히세요\n' "$name"
    fi
  fi
  if grep -Eqi '(Action|actions)"?[[:space:]]*[:=][[:space:]]*"\*"' <<<"$txt"; then
    printf 'WARN\tIAM-ACTION-STAR\t%s: IAM 정책에 Action "*" 가 있습니다 — 제휴 연동 계정은 호출 API 만 허용\n' "$name"
  fi
}

judge_log_text() {
  local name="$1" txt="$2"
  # 계좌번호·이용자번호를 애플리케이션 로그에 그대로 남기는 코드
  if grep -Eqi '(log|logger|logging)\.(info|debug|warn|error)[^)]*(account_?no|accountNumber|account_number|user_?no|customer_?no)' <<<"$txt" \
     && ! grep -Eqi 'mask\(|hash\(|tokeniz|obfus|REDACTED' <<<"$txt"; then
    printf 'FAIL\tLOG-ACCOUNT-PII\t%s: 계좌·고객 번호를 로그에 남깁니다 — 마스킹하거나 식별자로 치환\n' "$name"
  fi
  # 인증 실패·조회 건수를 세지 않는 구성
  if grep -Eqi '(audit|security)[_-]?log[_-]?(enabled)?[[:space:]]*[:=][[:space:]]*(false|off|no)' <<<"$txt"; then
    printf 'WARN\tLOG-AUDIT-OFF\t%s: 감사·보안 로그가 꺼져 있습니다 — 인증 실패와 대량 조회를 셀 수 없습니다\n' "$name"
  fi
  if grep -Eqi '(fds|fraud|anomaly)[_-]?(enabled|detect|check)[[:space:]]*[:=][[:space:]]*(false|off|no)' <<<"$txt"; then
    printf 'FAIL\tABUSE-MONITOR-OFF\t%s: 이상거래·악용 탐지가 꺼져 있습니다 — 이용자 번호·계좌번호는 바꿀 수 없으니 탐지가 유일한 통제입니다\n' "$name"
  fi
}

judge_ssh_text() {
  local name="$1" txt="$2"
  grep -Eqi '^[[:space:]]*PasswordAuthentication[[:space:]]+yes' <<<"$txt" && \
    printf 'WARN\tSSH-PASSWORD-AUTH\t%s: 비밀번호 인증이 켜져 있습니다 — 업무지원·운영 서버는 키·세션 인증으로\n' "$name"
  grep -Eqi '^[[:space:]]*PermitRootLogin[[:space:]]+yes' <<<"$txt" && \
    printf 'FAIL\tSSH-ROOT-LOGIN\t%s: root 직접 로그인이 허용됩니다\n' "$name"
  return 0
}

# ── 수집 ────────────────────────────────────────────────────────────────
consume() {
  local sev code msg
  while IFS=$'\t' read -r sev code msg; do
    [ -z "${sev:-}" ] && continue
    RESULTS+=("$sev"$'\t'"$code"$'\t'"$msg")
    case "$sev" in
      FAIL) FAILS=$((FAILS + 1)) ;;
      WARN) WARNS=$((WARNS + 1)) ;;
      INFO) INFOS=$((INFOS + 1)) ;;
    esac
  done
}

scan_file() {
  local f="$1" base txt
  base="$(basename "$f")"
  txt="$(head -c 262144 "$f" 2>/dev/null || true)"
  [ -z "$txt" ] && return 0

  case "${base##*.}" in
    env|yml|yaml|conf|ini|properties|json|sh|py|js|toml|cfg) consume < <(judge_secret_text "$base" "$txt") ;;
  esac
  case "$base" in
    nginx.conf|*.nginx.conf|default.conf|site.conf|*.conf)
      grep -Eqi 'server[[:space:]]*\{' <<<"$txt" && consume < <(judge_nginx_text "$base" "$txt") ;;
  esac
  case "${base##*.}" in
    yml|yaml) consume < <(judge_ingress_text "$base" "$txt") ;;
  esac
  case "$base" in
    openapi*.yml|openapi*.yaml|swagger*.yml|swagger*.yaml|api*.yml|api*.yaml)
      consume < <(judge_openapi_text "$base" "$txt") ;;
  esac
  case "${base##*.}" in
    tf|tfvars) consume < <(judge_tf_text "$base" "$txt") ;;
  esac
  case "${base##*.}" in
    py|js|ts|java|kt|go) consume < <(judge_log_text "$base" "$txt") ;;
  esac
  case "$base" in
    sshd_config|sshd_config.*) consume < <(judge_ssh_text "$base" "$txt") ;;
  esac
}

scan_dir() {
  local root="$1"
  [ -d "$root" ] || { echo "directory not found: $root" >&2; exit 2; }
  local f
  while IFS= read -r -d '' f; do
    scan_file "$f"
  done < <(find "$root" -maxdepth "$MAXDEPTH" -type f \( \
      -name '.env' -o -name '.env.*' -o -name '*.env' -o -name '*.conf' \
      -o -name '*.yml' -o -name '*.yaml' -o -name '*.ini' -o -name '*.properties' \
      -o -name '*.json' -o -name '*.sh' -o -name '*.py' -o -name '*.js' -o -name '*.ts' \
      -o -name '*.java' -o -name '*.kt' -o -name '*.go' -o -name '*.toml' -o -name '*.cfg' \
      -o -name '*.tf' -o -name '*.tfvars' -o -name 'sshd_config*' \) -print0 2>/dev/null)
}

# ── 자체 검증 (고정 입력만 사용, 파일·네트워크 없음) ────────────────────
self_test() {
  local pass=0 fail=0 got

  expect() {
    local label="$1" want="$2" got="$3"
    if [ -z "$got" ] && [ "$want" = "NONE" ]; then
      pass=$((pass + 1)); return 0
    fi
    if [ "$want" != "NONE" ] && grep -q "$want" <<<"$got"; then
      pass=$((pass + 1)); return 0
    fi
    echo "  SELF-TEST FAIL: $label (want=$want got=$(printf '%s' "$got" | head -1))"
    fail=$((fail + 1))
  }

  expect "제휴 경로 limit_req 없음" "EDGE-NO-RATELIMIT" \
    "$(judge_nginx_text 'nginx.conf' 'server { location /partner/apply { proxy_pass http://app; } }')"
  expect "제휴 경로 제한 적용" "NONE" \
    "$(judge_nginx_text 'nginx.conf' 'limit_req_zone $binary_remote_addr zone=api:10m rate=5r/s; server { location /partner/apply { limit_req zone=api; allow 10.0.0.0/8; deny all; proxy_pass http://app; } }')"
  expect "조회 경로 allowlist 없음" "EDGE-NO-ALLOWLIST" \
    "$(judge_nginx_text 'nginx.conf' 'limit_req_zone $binary_remote_addr zone=api:10m rate=5r/s; server { location /lookup { limit_req zone=api; proxy_pass http://app; } }')"
  expect "정상 조회 경로" "NONE" \
    "$(judge_nginx_text 'nginx.conf' 'limit_req_zone $binary_remote_addr zone=api:10m rate=5r/s; server { location /lookup { limit_req zone=api; allow 10.0.0.0/8; deny all; proxy_pass http://app; } }')"
  expect "접근 로그 off" "EDGE-ACCESSLOG-OFF" \
    "$(judge_nginx_text 'nginx.conf' 'access_log off; server { location / { proxy_pass http://app; } }')"
  expect "정적 서버" "NONE" \
    "$(judge_nginx_text 'nginx.conf' 'server { root /usr/share/nginx/html; index index.html; }')"

  expect "env 평문 시크릿" "ENV-PLAINTEXT-SECRET" \
    "$(judge_secret_text 'prod.env' 'API_KEY=abcd1234efgh5678ijkl')"
  expect "env 변수 참조" "NONE" \
    "$(judge_secret_text 'app.env' 'API_KEY=${API_KEY}')"
  expect "인증 꺼짐" "EDGE-AUTH-DISABLED" \
    "$(judge_secret_text 'gateway.yml' 'auth: none')"
  expect "CORS 전체 허용" "CORS-WILDCARD" \
    "$(judge_secret_text 'app.json' 'Access-Control-Allow-Origin: *')"

  expect "Ingress limit-rps 없음" "INGRESS-NO-RATELIMIT" \
    "$(judge_ingress_text 'ing.yaml' 'kind: Ingress
metadata: {name: edge}
spec: {rules: [{http: {paths: [{path: /partner/apply}]}}]}')"
  expect "Ingress limit-rps 있음" "NONE" \
    "$(judge_ingress_text 'ing.yaml' 'kind: Ingress
metadata: {name: edge, annotations: {nginx.ingress.kubernetes.io/limit-rps: "5", nginx.ingress.kubernetes.io/auth-url: "http://auth/check"}}
spec: {rules: [{http: {paths: [{path: /partner/apply}]}}]}')"

  expect "OpenAPI 인증 없음" "OPENAPI-NO-SECURITY" \
    "$(judge_openapi_text 'openapi.yaml' 'openapi: 3.0.1
paths:
  /partner/lookup: {get: {}}')"
  expect "OpenAPI 인증 있음" "NONE" \
    "$(judge_openapi_text 'openapi.yaml' 'openapi: 3.0.1
security: [{oauth: []}]
components: {securitySchemes: {oauth: {type: oauth2}}}
paths:
  /partner/lookup: {get: {}}')"
  expect "OpenAPI 경로 파라미터" "OPENAPI-IDOR-HINT" \
    "$(judge_openapi_text 'openapi.yaml' 'openapi: 3.0.1
security: [{oauth: []}]
components: {securitySchemes: {oauth: {type: oauth2}}}
paths:
  /partner/account/{accountNo}: {get: {}}')"

  expect "관리 포트 전체 허용" "NET-ADMIN-OPEN" \
    "$(judge_tf_text 'sg.tf' 'cidr_blocks = ["0.0.0.0/0"]
from_port = 3389')"
  expect "웹 포트 전체 허용" "NET-WILDCARD" \
    "$(judge_tf_text 'sg.tf' 'cidr_blocks = ["0.0.0.0/0"]
from_port = 443')"
  expect "IAM 전체 허용" "IAM-ACTION-STAR" \
    "$(judge_tf_text 'iam.tf' '"Effect": "Allow",
"Action": "*"')"
  expect "제한된 IAM" "NONE" \
    "$(judge_tf_text 'iam.tf' '"Effect": "Allow",
"Action": "execute-api:Invoke"')"

  expect "계좌번호 로그" "LOG-ACCOUNT-PII" \
    "$(judge_log_text 'api.py' 'logger.info("lookup %s", account_no)')"
  expect "식별자 로그" "NONE" \
    "$(judge_log_text 'api.py' 'logger.info("lookup %s", mask(account_no))')"
  expect "감사 로그 off" "LOG-AUDIT-OFF" \
    "$(judge_log_text 'app.yml' 'security_log_enabled: false')"
  expect "FDS off" "ABUSE-MONITOR-OFF" \
    "$(judge_log_text 'app.yml' 'fds_enabled: false')"

  expect "SSH 비밀번호" "SSH-PASSWORD-AUTH" \
    "$(judge_ssh_text 'sshd_config' 'PasswordAuthentication yes')"
  expect "SSH root" "SSH-ROOT-LOGIN" \
    "$(judge_ssh_text 'sshd_config' 'PermitRootLogin yes')"
  expect "SSH 강화" "NONE" \
    "$(judge_ssh_text 'sshd_config' 'PasswordAuthentication no
PermitRootLogin no')"

  echo "self-test: $pass passed, $fail failed"
  [ "$fail" -eq 0 ]
}

# ── 메인 ────────────────────────────────────────────────────────────────
while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) self_test; exit $? ;;
    --dir) shift; [ $# -gt 0 ] || { usage; exit 2; }; DIR="$1" ;;
    --json) JSON=1 ;;
    --quiet) QUIET=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

scan_dir "$DIR"

if [ "$JSON" = "1" ]; then
  printf '{'
  printf '"dir":"%s",' "$(printf '%s' "$DIR" | sed 's/\\/\\\\/g; s/"/\\"/g')"
  printf '"fails":%d,"warns":%d,"infos":%d,"results":[' "$FAILS" "$WARNS" "$INFOS"
  first=1
  for r in "${RESULTS[@]}"; do
    IFS=$'\t' read -r sev code msg <<<"$r"
    [ "$first" = "1" ] || printf ','
    first=0
    printf '{"sev":"%s","code":"%s","msg":"%s"}' "$sev" "$code" "$(printf '%s' "$msg" | sed 's/\\/\\\\/g; s/"/\\"/g')"
  done
  printf ']}\n'
else
  for r in "${RESULTS[@]}"; do
    IFS=$'\t' read -r sev code msg <<<"$r"
    if [ "$QUIET" = "1" ] && [ "$sev" = "INFO" ]; then
      continue
    fi
    printf '%-4s %-22s %s\n' "$sev" "$code" "$msg"
  done
  [ "$QUIET" = "1" ] || printf '\n%d FAIL · %d WARN · %d INFO  (dir: %s)\n' "$FAILS" "$WARNS" "$INFOS" "$DIR"
fi

[ "$FAILS" -eq 0 ] && exit 0 || exit 1
