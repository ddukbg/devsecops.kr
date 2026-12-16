#!/usr/bin/env bash
# check_thirdparty_erp_hygiene.sh — 읽기 전용 점검 (2026-12-16)
#
# 목적: 이번 국내 침해·유출 3건(나이스정보통신 지역사랑상품권 카드정보 압축파일 잔존 ·
#       스마일게이트 비인가 내부 시스템 접근 · 본그룹/인천공항 자회사 더존비즈온 위탁 ERP 랜섬웨어)에서
#       바로 확인할 세 축을 저장소·서버 설정에서 "찾아서 나열"한다.
#       ① 대행사·위탁 ERP·결제망 분리와 이상 대량 조회·압축 파일 탐지
#       ② 비인가 내부 접근 경로 차단(계정 최소권한·MFA, 방화벽·SSH)
#       ③ 내부 서버에 남은 카드·회원 정보 압축파일
#
# 이 스크립트는 아무것도 바꾸지 않는다.
#   - 파일을 생성·수정·삭제하지 않는다 (--self-test 포함, 임시 파일도 만들지 않음)
#   - 외부로 요청을 보내지 않는다 (curl/wget/nc 없음)
#   - 프로세스를 종료시키거나 설정을 리로드하지 않는다
#
# 사용법
#   bash check_thirdparty_erp_hygiene.sh --self-test        # 고정 입력 자체 검증
#   bash check_thirdparty_erp_hygiene.sh [--dir PATH] [--json] [--quiet]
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
check_thirdparty_erp_hygiene.sh — read-only third-party / ERP / PII archive hygiene scan

  --self-test     run built-in fixed-input tests (no file access, no writes)
  --dir PATH      directory to scan (default: current directory)
  --json          machine-readable JSON output
  --quiet         only print FAIL/WARN lines
  -h, --help      this message

Exit: 0 no FAIL, 1 FAIL found, 2 usage error.
This script never writes files and never sends network requests.
EOF
}

# ── 판정 함수(순수: 표준입력 텍스트만 본다) ─────────────────────────────
# 각 함수는 "SEVERITY<TAB>CODE<TAB>MESSAGE" 한 줄씩 출력한다.

judge_env_text() {
  local name="$1" txt="$2"
  local ext="${name##*.}"
  case "$ext" in
    env|yml|yaml|conf|ini|properties|json|sh|py|js) ;;
    *) return 0 ;;
  esac
  # 웹 루트·앱 디렉터리에 비밀값이 평문으로 있는 경우
  local secret_re="(DB_PASSWORD|DB_PASS|DATABASE_PASSWORD|API_SECRET|API_KEY|SECRET_KEY|AWS_SECRET_ACCESS_KEY|PRIVATE_KEY)[[:space:]]*[:=][[:space:]]*[\"']?[A-Za-z0-9+/_.-]{12,}"
  if grep -Eqi "$secret_re" <<<"$txt"; then
    # 플레이스홀더·환경변수 참조는 제외
    if ! grep -Eqi "$secret_re" <<<"$txt" | grep -Evqi "[:=][[:space:]]*[\"']?(\$|<|changeme|example|placeholder|xxx)"; then
      printf 'WARN\tENV-PLAINTEXT-SECRET\t%s: 설정 파일에 비밀값으로 보이는 평문 문자열이 있습니다 — 시크릿 저장소로 옮기고 회전 확인\n' "$name"
    fi
  fi
  # 관리자 계정 비밀번호를 코드·설정에 박아 둔 경우
  if grep -Eqi '(ADMIN_PASSWORD|ROOT_PASSWORD|ERP_[A-Z_]*PASSWORD)[[:space:]]*[:=][[:space:]]*["'"'"']?[A-Za-z0-9!@#%^&*_.-]{6,}' <<<"$txt"; then
    printf 'FAIL\tENV-ADMIN-PASSWORD\t%s: 관리자·ERP 계정 비밀번호가 평문으로 보입니다 — 위탁·대행 계정 분리와 교체 필요\n' "$name"
  fi
  # CORS 전체 허용
  if grep -Eqi 'Access-Control-Allow-Origin["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"']?\*' <<<"$txt"; then
    printf 'WARN\tCORS-WILDCARD\t%s: Access-Control-Allow-Origin 이 * 입니다 — 위탁·관리 API는 출처를 제한\n' "$name"
  fi
}

judge_nginx_text() {
  local name="$1" txt="$2"
  local any=0
  grep -Eqi 'proxy_pass|server_name|location[[:space:]]' <<<"$txt" && any=1
  [ "$any" = "0" ] && return 0
  # 관리·정산·API 경로를 프록시하면서 요청 제한이 없는 경우
  if grep -Eqi 'location[[:space:]]+[~^=]*[[:space:]]*(/admin|/api|/erp|/vendor|/partner|/settle)' <<<"$txt"; then
    if ! grep -Eq 'limit_req(_zone)?[[:space:]]' <<<"$txt"; then
      printf 'WARN\tEDGE-NO-RATELIMIT\t%s: 관리·API·정산 경로에 limit_req 가 없습니다 — 대량 조회 임계값 확인\n' "$name"
    fi
  fi
  # 접근 로그를 끈 경우
  if grep -Eqi 'access_log[[:space:]]+off' <<<"$txt"; then
    printf 'WARN\tEDGE-ACCESSLOG-OFF\t%s: access_log off — 이상 대량 조회·압축 전송을 로그로 볼 수 없습니다\n' "$name"
  fi
  # 요청 본문 크기 제한 없음
  if ! grep -Eqi 'client_max_body_size' <<<"$txt"; then
    printf 'INFO\tEDGE-NO-BODY-LIMIT\t%s: client_max_body_size 가 지정되지 않았습니다(기본 1m)\n' "$name"
  fi
}

judge_tf_text() {
  local name="$1" txt="$2"
  # 보안그룹·방화벽에 관리 포트 전체 허용
  if grep -Eqi '0\.0\.0\.0/0' <<<"$txt"; then
    if grep -Eqi '(from_port|port|ports|port_range)[[:space:]]*[:=]?[[:space:]]*\[?["'"'"']?(22|3389|1433|1521|3306|5432|445|5985|5986|8080|8443)\b' <<<"$txt"; then
      printf 'FAIL\tNET-ADMIN-OPEN\t%s: 0.0.0.0/0 에 관리·DB 포트가 열려 있습니다 — 위탁·대행 접근 IP 로 제한\n' "$name"
    else
      printf 'INFO\tNET-WILDCARD\t%s: 0.0.0.0/0 규칙이 있습니다 — 대상 포트가 업무 범위인지 확인\n' "$name"
    fi
  fi
  # IAM 전체 권한
  if grep -Eqi '"Action"[[:space:]]*:[[:space:]]*"\*"' <<<"$txt" && grep -Eqi '"Effect"[[:space:]]*:[[:space:]]*"Allow"' <<<"$txt"; then
    printf 'WARN\tIAM-ACTION-STAR\t%s: IAM Allow 에 Action:"*" 가 있습니다 — 위탁·대행 계정은 최소권한으로 분리\n' "$name"
  fi
}

judge_ssh_text() {
  local name="$1" txt="$2"
  if grep -Eqi '^[[:space:]]*PasswordAuthentication[[:space:]]+yes' <<<"$txt"; then
    printf 'WARN\tSSH-PASSWORD-AUTH\t%s: SSH 비밀번호 인증이 켜져 있습니다 — 키 인증·MFA·접근 IP 제한 확인\n' "$name"
  fi
  if grep -Eqi '^[[:space:]]*PermitRootLogin[[:space:]]+yes' <<<"$txt"; then
    printf 'FAIL\tSSH-ROOT-LOGIN\t%s: root SSH 로그인이 허용됩니다 — 비인가 내부 접근 경로 차단\n' "$name"
  fi
}

judge_db_text() {
  local name="$1" txt="$2"
  # 감사·문장 로그를 꺼 둔 경우
  if grep -Eqi "(log_statement|audit_log|log_connections)[[:space:]]*[=:][[:space:]]*['\"]?(none|off|0)" <<<"$txt"; then
    printf 'WARN\tDB-AUDIT-OFF\t%s: DB 감사·문장 로그가 꺼져 있습니다 — 대량 조회·압축 추출 흔적을 남길 것\n' "$name"
  fi
}

judge_pii_archive_name() {
  local name="$1" base="${1##*/}"
  local ext="${base##*.}"
  local e="${ext,,}"
  case "$e" in
    zip|tar|gz|tgz|7z|rar|csv|xlsx|xls|json|txt|sql) ;;
    *) return 0 ;;
  esac
  if grep -Eqi '(card|카드|cvc|회원|member|customer|고객|주민|rrn|resident|ebji|pay|결제)' <<<"$base"; then
    printf 'FAIL\tPII-ARCHIVE-NAME\t%s: 카드·회원 정보로 보이는 파일이 디스크에 남아 있습니다 — 내용 확인 후 파기·암호화\n' "$name"
  fi
}

# ── 스캔 ────────────────────────────────────────────────────────────────
record() {
  local sev="$1" code="$2" msg="$3"
  case "$sev" in
    FAIL) FAILS=$((FAILS + 1)) ;;
    WARN) WARNS=$((WARNS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  RESULTS+=("$sev"$'\t'"$code"$'\t'"$msg")
}

consume() {
  local sev code msg
  while IFS=$'\t' read -r sev code msg; do
    [ -n "$sev" ] && record "$sev" "$code" "$msg"
  done
}

scan_file() {
  local f="$1" base="${1##*/}" sev code msg
  consume < <(judge_pii_archive_name "$f")

  # 텍스트 파일만 읽는다 (바이너리·큰 파일 제외, 최대 512KB)
  case "${base##*.}" in
    env|yml|yaml|conf|ini|properties|json|sh|py|js|tf|tfvars|nginx|cnf|toml|cfg|txt|sql|md) ;;
    *) return 0 ;;
  esac
  [ -f "$f" ] || return 0
  local sz
  sz=$(wc -c <"$f" 2>/dev/null || echo 0)
  [ "${sz:-0}" -gt 524288 ] && return 0
  local txt
  txt=$(head -c 524288 "$f" 2>/dev/null || true)
  [ -z "$txt" ] && return 0

  case "${base##*.}" in
    env|yml|yaml|conf|ini|properties|json|sh|py|js|toml|cfg) consume < <(judge_env_text "$base" "$txt") ;;
  esac
  case "$base" in
    nginx.conf|*.nginx.conf|default.conf|site.conf) consume < <(judge_nginx_text "$base" "$txt") ;;
    *.conf) grep -Eqi 'server[[:space:]]*\{' <<<"$txt" && consume < <(judge_nginx_text "$base" "$txt") ;;
  esac
  case "${base##*.}" in
    tf|tfvars) consume < <(judge_tf_text "$base" "$txt") ;;
  esac
  case "$base" in
    sshd_config|sshd_config.*) consume < <(judge_ssh_text "$base" "$txt") ;;
  esac
  case "$base" in
    postgresql.conf|my.cnf|mysqld.cnf|*.cnf) consume < <(judge_db_text "$base" "$txt") ;;
  esac
}

scan_dir() {
  local root="$1"
  [ -d "$root" ] || { echo "directory not found: $root" >&2; exit 2; }
  local f
  while IFS= read -r -d '' f; do
    scan_file "$f"
  done < <(find "$root" -maxdepth "$MAXDEPTH" -type f \( -name '.env' -o -name '.env.*' -o -name '*.env' -o -name '*.conf' -o -name '*.yml' -o -name '*.yaml' -o -name '*.ini' -o -name '*.properties' -o -name '*.json' -o -name '*.sh' -o -name '*.py' -o -name '*.js' -o -name '*.toml' -o -name '*.cfg' -o -name '*.tf' -o -name '*.tfvars' -o -name 'sshd_config*' -o -name 'postgresql.conf' -o -name 'my.cnf' -o -name '*.zip' -o -name '*.tar' -o -name '*.tgz' -o -name '*.gz' -o -name '*.7z' -o -name '*.rar' -o -name '*.csv' -o -name '*.xlsx' -o -name '*.xls' -o -name '*.sql' \) -print0 2>/dev/null)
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

  expect "env admin password" "ENV-ADMIN-PASSWORD" \
    "$(judge_env_text 'prod.env' 'ADMIN_PASSWORD=Sup3rS3cret!')"
  expect "env placeholder" "NONE" \
    "$(judge_env_text 'example.env' 'ADMIN_PASSWORD=${ADMIN_PASSWORD}')"
  expect "env plain api key" "ENV-PLAINTEXT-SECRET" \
    "$(judge_env_text 'app.yml' 'API_KEY: abcd1234efgh5678ijkl')"
  expect "env var reference" "NONE" \
    "$(judge_env_text 'app.yml' 'API_KEY: $API_KEY')"
  expect "cors wildcard" "CORS-WILDCARD" \
    "$(judge_env_text 'settings.json' 'Access-Control-Allow-Origin: *')"
  expect "nginx admin no ratelimit" "EDGE-NO-RATELIMIT" \
    "$(judge_nginx_text 'nginx.conf' 'server { location /admin { proxy_pass http://erp; } }')"
  expect "nginx admin with ratelimit" "NONE" \
    "$(judge_nginx_text 'nginx.conf' 'client_max_body_size 10m; limit_req_zone $binary_remote_addr zone=api:10m rate=5r/s; server { location /admin { limit_req zone=api; proxy_pass http://erp; } }')"
  expect "nginx access log off" "EDGE-ACCESSLOG-OFF" \
    "$(judge_nginx_text 'nginx.conf' 'access_log off; server { location / { proxy_pass http://app; } }')"
  expect "tf admin open" "NET-ADMIN-OPEN" \
    "$(judge_tf_text 'main.tf' 'cidr_blocks = ["0.0.0.0/0"]\nfrom_port = 3389\n"')"
  expect "tf web open" "NET-WILDCARD" \
    "$(judge_tf_text 'main.tf' 'cidr_blocks = ["0.0.0.0/0"]\nfrom_port = 443\n"')"
  expect "iam action star" "IAM-ACTION-STAR" \
    "$(judge_tf_text 'iam.tf' '"Effect": "Allow",\n"Action": "*"\n"')"
  expect "ssh password auth" "SSH-PASSWORD-AUTH" \
    "$(judge_ssh_text 'sshd_config' 'PasswordAuthentication yes')"
  expect "ssh root login" "SSH-ROOT-LOGIN" \
    "$(judge_ssh_text 'sshd_config' 'PermitRootLogin yes')"
  expect "ssh hardened" "NONE" \
    "$(judge_ssh_text 'sshd_config' 'PasswordAuthentication no\nPermitRootLogin no')"
  expect "db audit off" "DB-AUDIT-OFF" \
    "$(judge_db_text 'postgresql.conf' "log_statement = 'none'")"
  expect "pii archive card zip" "PII-ARCHIVE-NAME" \
    "$(judge_pii_archive_name '/srv/data/ontong_card_202612.zip')"
  expect "pii archive member csv" "PII-ARCHIVE-NAME" \
    "$(judge_pii_archive_name '/srv/data/회원명단_2026.csv')"
  expect "normal archive" "NONE" \
    "$(judge_pii_archive_name '/srv/backup/release_notes.txt')"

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
    printf '%-4s %-20s %s\n' "$sev" "$code" "$msg"
  done
  [ "$QUIET" = "1" ] || printf '\n%d FAIL · %d WARN · %d INFO  (dir: %s)\n' "$FAILS" "$WARNS" "$INFOS" "$DIR"
fi

[ "$FAILS" -eq 0 ] && exit 0 || exit 1
