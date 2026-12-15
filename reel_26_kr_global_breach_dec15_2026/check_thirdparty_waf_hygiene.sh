#!/usr/bin/env bash
# check_thirdparty_waf_hygiene.sh — 읽기 전용 점검 (2026-12-15)
#
# 목적: 이번 주 사고(아트박스 WAF 우회 · APEXX·uCloud·GMP 서드파티 경유 ·
#       NemesIIS IIS 웹셸)의 세 축을 저장소/서버 설정에서 "찾아서 나열"한다.
#
# 이 스크립트는 아무것도 바꾸지 않는다.
#   - 파일을 생성·수정·삭제하지 않는다 (--self-test 포함, 임시 파일도 만들지 않음)
#   - 외부로 요청을 보내지 않는다 (curl/wget/nc 없음)
#   - 프로세스를 종료시키거나 설정을 리로드하지 않는다
#
# 사용법
#   bash check_thirdparty_waf_hygiene.sh --self-test        # 고정 입력 자체 검증
#   bash check_thirdparty_waf_hygiene.sh [--dir PATH] [--json] [--quiet]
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

usage() {
  cat <<'EOF'
check_thirdparty_waf_hygiene.sh — read-only third-party / WAF / IIS hygiene scan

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

judge_iis_text() {
  local txt="$1"
  if grep -Eq '<machineKey[^>]*validationKey="[^"]{16,}"' <<<"$txt"; then
    if ! grep -Eq 'validationKey="\s*(AutoGenerate|AutoGenerate,IsolateApps)\s*"' <<<"$txt"; then
      printf 'FAIL\tIIS-STATIC-MACHINEKEY\tweb.config 에 고정 validationKey 가 있습니다(세션 키 교체·보관 확인)\n'
    fi
  fi
  if grep -Eqi '<compilation[^>]*debug="true"' <<<"$txt"; then
    printf 'WARN\tIIS-DEBUG-TRUE\tweb.config 에서 debug="true" 입니다\n'
  fi
  if grep -Eqi '<customErrors[^>]*mode="Off"' <<<"$txt"; then
    printf 'WARN\tIIS-ERRORS-OFF\tcustomErrors mode="Off" — 오류 상세가 외부로 나갑니다\n'
  fi
  if grep -Eqi '<add[^>]*verb="\*"' <<<"$txt" && grep -Eqi 'allowOverride|<location' <<<"$txt"; then
    printf 'INFO\tIIS-ANY-VERB\t모든 동사 허용 규칙이 있습니다(핸들러 매핑 확인)\n'
  fi
}

judge_edge_text() {
  local txt="$1"
  local limited=0 waf=0 any=0
  grep -Eq 'limit_req(_zone)?\s' <<<"$txt" && limited=1
  grep -Eq 'limit_conn(_zone)?\s' <<<"$txt" && limited=1
  grep -Eqi 'SecRuleEngine\s+(On|DetectionOnly|Off)' <<<"$txt" && { waf=1; any=1; }
  grep -Eqi 'modsecurity|coraza' <<<"$txt" && any=1
  grep -Eqi 'proxy_pass|server_name|location\s|routes:|routers:|backend' <<<"$txt" && any=1

  if grep -Eqi 'SecRuleEngine\s+Off' <<<"$txt"; then
    printf 'WARN\tEDGE-WAF-OFF\tSecRuleEngine Off — WAF 규칙이 적용되지 않습니다\n'
  elif grep -Eqi 'SecRuleEngine\s+DetectionOnly' <<<"$txt"; then
    printf 'INFO\tEDGE-WAF-DETECT\tSecRuleEngine DetectionOnly — 차단이 아니라 기록만 됩니다\n'
  elif grep -Eqi 'SecRuleEngine\s+On' <<<"$txt"; then
    printf 'INFO\tEDGE-WAF-ON\tSecRuleEngine On\n'
  fi

  if [ "$limited" -eq 0 ] && [ "$any" -eq 1 ]; then
    printf 'WARN\tEDGE-NO-RATE-LIMIT\tlimit_req/limit_conn 이 없습니다 — 비정상 대량 조회를 세지 못합니다\n'
  fi
  if [ "$waf" -eq 0 ] && [ "$limited" -eq 1 ]; then
    printf 'INFO\tEDGE-RATE-ONLY\t레이트리밋만 있고 WAF 규칙은 보이지 않습니다\n'
  fi
}

judge_secrets_text() {
  local txt="$1"
  # 값이 환경변수 참조·템플릿·마스킹이면 제외
  grep -nEo '(API_KEY|APIKEY|SECRET_KEY|CLIENT_SECRET|ACCESS_TOKEN|PASSWORD)[[:space:]]*[:=][[:space:]]*["'"'"']?[A-Za-z0-9/_+.-]{12,}' <<<"$txt" \
    | grep -vE '\$\{|\$[A-Z_]+|os\.environ|process\.env|\{\{|<[A-Z_]+>|\*\*\*|xxxx|example|placeholder' \
    | while IFS= read -r hit; do
        printf 'FAIL\tSECRET-PLAINTEXT\t평문 자격증명 의심: %s\n' "${hit:0:120}"
      done
  grep -nEo 'AKIA[0-9A-Z]{16}' <<<"$txt" | while IFS= read -r hit; do
    printf 'FAIL\tSECRET-AWS-KEY\tAKIA 형태 액세스 키: %s\n' "${hit:0:60}"
  done
  grep -nEo 'gh[pousr]_[A-Za-z0-9]{36,}' <<<"$txt" | while IFS= read -r hit; do
    printf 'FAIL\tSECRET-GH-TOKEN\tGitHub 토큰 형태: %s\n' "${hit:0:40}"
  done
}

judge_webshell_name() {
  local name="$1"
  case "$name" in
    *.aspx|*.ashx|*.asmx|*.q7x|*.asp)
      printf 'FAIL\tIIS-WEBROOT-ACTIVE\t웹 루트에 실행 파일: %s (웹셸 여부·업로드 경로 확인)\n' "$name" ;;
  esac
}

# ── 출력 ────────────────────────────────────────────────────────────────
emit() {
  local sev="$1" code="$2" msg="$3" where="${4:-}"
  case "$sev" in
    FAIL) FAILS=$((FAILS + 1)) ;;
    WARN) WARNS=$((WARNS + 1)) ;;
    *)    INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    printf '{"severity":"%s","code":"%s","file":"%s","message":"%s"}\n' \
      "$sev" "$code" "${where//\"/\'}" "${msg//\"/\'}"
    return
  fi
  if [ "$QUIET" -eq 1 ] && [ "$sev" = "INFO" ]; then return; fi
  if [ -n "$where" ]; then
    printf '[%s] %-22s %s\n        %s\n' "$sev" "$code" "$msg" "$where"
  else
    printf '[%s] %-22s %s\n' "$sev" "$code" "$msg"
  fi
}

run_block() {  # run_block FILE JUDGE
  local f="$1" judge="$2" out
  [ -r "$f" ] || return 0
  out="$("$judge" "$(head -c 262144 "$f" 2>/dev/null)")"
  [ -z "$out" ] && return 0
  while IFS=$'\t' read -r sev code msg; do
    [ -z "${sev:-}" ] && continue
    emit "$sev" "$code" "$msg" "$f"
  done <<<"$out"
}

# ── 자체 검증 ───────────────────────────────────────────────────────────
selftest() {
  local pass=0 total=0

  expect() { # expect DESC EXPECTED ACTUAL
    total=$((total + 1))
    if [ "$2" = "$3" ]; then
      pass=$((pass + 1))
    else
      printf 'self-test FAIL: %s (expected "%s", got "%s")\n' "$1" "$2" "$3" >&2
    fi
  }

  # 1) 고정 machineKey → FAIL
  out="$(judge_iis_text '<configuration><system.web><machineKey validationKey="A1B2C3D4E5F60718293A4B5C6D7E8F9012345678" decryptionKey="auto" /></system.web></configuration>')"
  expect "static machineKey" "FAIL" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 2) AutoGenerate → 위 FAIL 없음
  out="$(judge_iis_text '<machineKey validationKey="AutoGenerate,IsolateApps" />')"
  expect "auto-generated machineKey clean" "" "$(grep -c 'IIS-STATIC' <<<"$out" | sed 's/^0$//')"

  # 3) debug=true → WARN
  out="$(judge_iis_text '<compilation debug="true" targetFramework="4.8" />')"
  expect "debug true warn" "WARN" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 4) customErrors Off → WARN
  out="$(judge_iis_text '<customErrors mode="Off" />')"
  expect "errors off warn" "WARN" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 5) 레이트리밋 있는 nginx → WARN 없음
  out="$(judge_edge_text 'limit_req_zone $binary_remote_addr zone=api:10m rate=20r/s;
server { location /api/ { limit_req zone=api burst=40 nodelay; proxy_pass http://app; } }')"
  expect "nginx with rate limit" "" "$(grep -c 'EDGE-NO-RATE-LIMIT' <<<"$out" | sed 's/^0$//')"

  # 6) 레이트리밋 없는 프록시 → WARN
  out="$(judge_edge_text 'server { server_name shop.example.com; location / { proxy_pass http://app; } }')"
  expect "proxy without rate limit" "WARN" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 7) SecRuleEngine Off → WARN
  out="$(judge_edge_text 'SecRuleEngine Off')"
  expect "waf off warn" "WARN" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 8) SecRuleEngine DetectionOnly → INFO
  out="$(judge_edge_text 'SecRuleEngine DetectionOnly')"
  expect "waf detect only info" "INFO" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 9) 평문 시크릿 → FAIL
  out="$(judge_secrets_text 'API_KEY=9f2c1d7e4b6a8c0e5f3d')"
  expect "plaintext api key" "FAIL" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 10) 환경변수 참조 → FAIL 없음
  out="$(judge_secrets_text 'API_KEY=${THIRD_PARTY_KEY}')"
  expect "env reference clean" "" "$(grep -c 'SECRET-PLAINTEXT' <<<"$out" | sed 's/^0$//')"

  # 11) AWS 키 → FAIL
  out="$(judge_secrets_text 'aws_access_key_id = AKIAIOSFODNN7EXAMPLE')"
  expect "aws key" "FAIL" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 12) GitHub 토큰 → FAIL
  out="$(judge_secrets_text 'token: ghp_0123456789abcdefghijABCDEFGHIJ012345')"
  expect "github token" "FAIL" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 13) 웹 루트 실행 파일 → FAIL
  out="$(judge_webshell_name 'cmd.aspx')"
  expect "aspx in web root" "FAIL" "$(awk -F'\t' '{print $1}' <<<"$out" | head -1)"

  # 14) 일반 파일 → 출력 없음
  out="$(judge_webshell_name 'appsettings.json')"
  expect "json not flagged" "" "$out"

  # 15) 주석 처리된 예시 → FAIL 없음
  out="$(judge_secrets_text '# PASSWORD=exampleplaceholder')"
  expect "comment placeholder clean" "" "$(grep -c 'SECRET-' <<<"$out" | sed 's/^0$//')"

  if [ "$pass" -eq "$total" ]; then
    printf 'self-test: %d/%d PASS\n' "$pass" "$total"
    return 0
  fi
  printf 'self-test: %d/%d PASS — 실패\n' "$pass" "$total"
  return 1
}

# ── 스캔 ────────────────────────────────────────────────────────────────
scan() {
  [ -d "$DIR" ] || { printf 'no such directory: %s\n' "$DIR" >&2; exit 2; }
  local count=0

  # 1) IIS / ASP.NET 설정
  while IFS= read -r f; do
    run_block "$f" judge_iis_text
    count=$((count + 1))
  done < <(find "$DIR" -maxdepth "$MAXDEPTH" -type f \
             \( -iname 'web.config' -o -iname 'machine.config' \) \
             -printf '%p\n' 2>/dev/null | grep -v '/\.git/' | head -200)

  # 2) 경계 필터 설정
  while IFS= read -r f; do
    run_block "$f" judge_edge_text
    count=$((count + 1))
  done < <(find "$DIR" -maxdepth "$MAXDEPTH" -type f \
             \( -name '*.conf' -o -name 'nginx.conf' -o -name 'traefik.yml' \
                -o -name 'traefik.yaml' -o -name 'docker-compose.yml' \
                -o -name 'docker-compose.yaml' -o -name '*.caddyfile' \
                -o -name 'Caddyfile' -o -name 'ingress*.yaml' -o -name 'envoy.yaml' \) \
             -printf '%p\n' 2>/dev/null | grep -v -E '/\.git/|/node_modules/' | head -400)

  # 3) 서드파티 자격증명 평문
  while IFS= read -r f; do
    run_block "$f" judge_secrets_text
    count=$((count + 1))
  done < <(find "$DIR" -maxdepth "$MAXDEPTH" -type f \
             \( -name '.env' -o -name '.env.*' -o -name '*.env' -o -name '*.properties' \
                -o -name '*.ini' -o -name 'config.*' -o -name '*.yml' -o -name '*.yaml' \
                -o -name '*.json' -o -name '*.tf' -o -name '*.tfvars' -o -name '*.sh' \) \
             -size -2M -printf '%p\n' 2>/dev/null \
             | grep -v -E '/\.git/|/node_modules/|/vendor/|/dist/' \
             | grep -v -E "(^|/)check_thirdparty_waf_hygiene\.sh$" | head -600)

  # 4) 웹 루트 실행 파일
  while IFS= read -r f; do
    out="$(judge_webshell_name "$(basename "$f")")"
    [ -z "$out" ] && continue
    while IFS=$'\t' read -r sev code msg; do
      [ -z "${sev:-}" ] && continue
      emit "$sev" "$code" "$msg" "$f"
    done <<<"$out"
    count=$((count + 1))
  done < <(find "$DIR" -maxdepth 4 -type f \
             \( -name '*.aspx' -o -name '*.ashx' -o -name '*.asmx' -o -name '*.q7x' -o -name '*.asp' \) \
             -printf '%p\n' 2>/dev/null | grep -v '/\.git/' | head -200)

  if [ "$JSON" -eq 0 ]; then
    printf '\n-- scanned %d file(s) under %s · FAIL %d / WARN %d / INFO %d\n' \
      "$count" "$DIR" "$FAILS" "$WARNS" "$INFOS"
    printf -- '-- 이 도구는 목록 도구입니다. FAIL 은 "직접 확인", PASS 는 "안전" 을 뜻하지 않습니다.\n'
  fi

  [ "$FAILS" -gt 0 ] && return 1
  return 0
}

# ── main ────────────────────────────────────────────────────────────────
[ "$#" -eq 0 ] && { scan; exit $?; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --self-test) shift; selftest; exit $? ;;
    --dir) [ "$#" -ge 2 ] || { usage >&2; exit 2; }; DIR="$2"; shift 2 ;;
    --json) JSON=1; shift ;;
    --quiet) QUIET=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

scan
exit $?
