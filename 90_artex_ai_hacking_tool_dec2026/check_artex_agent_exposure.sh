#!/usr/bin/env bash
# check_artex_agent_exposure.sh — ARTEX-style agentic intrusion exposure review (read-only)
#
# 90편 「아르텍스(Artex) 오픈소스 AI 해킹 도구 전 세계 확산」 (ARTEX)
# - FBI FLASH-20261113-001 (2026-11-13), AWS Security Blog (2026-12-18; AWS CIRT, 2026-08 이후 대응 사건)
# - AWS CIRT: 성공한 침입의 약 절반이 노출된 장기 액세스 키, 약 1/3이 IMDS 자격증명(SSRF/RCE, IMDSv1),
#   나머지는 미패치 인터넷 대면 앱(셀프호스팅 CI/CD·개발 도구·CMS).
# - AWS가 공개한 흔적: IAM·역할·EC2·Lambda 등 이름의 artex/artx 접두어, AssumeRole 세션 artx*,
#   User-Agent artex/1.0·ARTEX-worker/1.0 등. FBI: 공개 IP는 재할당될 수 있어 IP만으로 판정하지 말 것.
# - 그래서 이 스크립트는 사건 재현이 아니라, 내 코드·설정·로그에서 먼저 볼 것만 읽기 전용으로 검사합니다:
#   (1) AKIA 장기 액세스 키 ID, aws_secret_access_key 값, 자격증명 파일, 개인키 블록, LLM API 키 리터럴
#   (2) IaC: IMDS http_tokens=optional, metadata_options 없는 aws_instance
#   (3) IAM: Action "*" 와일드카드(Allow), iam:CreateAccessKey·iam:* 허용(Allow)
#   (4) 네트워크: 0.0.0.0/0 에 관리 포트(22·3389·2375·8080·9000·9200·10250·5601)
#   (5) CloudTrail: is_multi_region_trail=false, enable_log_file_validation=false
#   (6) 로그(--log 또는 *.log·*cloudtrail*): artex/artx 리소스 이름, AssumeRole 세션 artx*, artex/1.0 UA, artx-marker
#   (7) INFO: 아웃바운드 LLM API 도메인 문자열(api.anthropic.com·api.deepseek.com·open.bigmodel.cn·api.x.ai)
# - 아무것도 수정하지 않으며, 어디에도 전송하지 않는다. 키 값은 마스킹해서만 출력한다.
#
# 사용법:
#   bash check_artex_agent_exposure.sh                         # 현재 디렉터리 점검
#   bash check_artex_agent_exposure.sh --root ./repo --log access.log --json
#   bash check_artex_agent_exposure.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

ROOT="."
LOGS=()
JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:-}"; [ -n "$ROOT" ] || { echo "--root needs a path" >&2; exit 2; }; shift 2 ;;
    --log) LOGS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--log needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# ------------------------------------------------------------------ globals
FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
LOG_SCANNED=0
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
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"$(json_escape "$check")\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-34s %s\n' "$level" "$check" "$detail"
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
    [ -n "$check" ] || continue
    record "$level" "$check" "$detail"
  done <<< "$text"
}

# ------------------------------------------------------------------ scanners
# scan_text_file ABSFILE RELNAME — code/config text checks
scan_text_file() {
  local f="$1" rel="$2" out hits k

  # (1a) AWS long-lived access key id (AKIA + 16 uppercase alphanumerics), masked
  hits="$(grep -Eo 'AKIA[0-9A-Z]{16}' "$f" 2>/dev/null | sort -u | head -5)"
  if [ -n "$hits" ]; then
    while IFS= read -r k; do
      [ -n "$k" ] || continue
      echo "WARN|key.aws_long_lived_access_key|${rel}: ${k:0:4}...${k: -4} (long-lived IAM user key id, masked)"
    done <<< "$hits"
  fi

  # (1b) aws_secret_access_key value present
  out="$(awk -v rel="$rel" '
    {
      L = tolower($0)
      if (L ~ /aws_secret_access_key/ && $0 ~ /[A-Za-z0-9\/+=]{40}/)
        printf "WARN|key.aws_secret_access_key|%s:%d: secret value present (masked)\n", rel, NR
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (1c) inline LLM API key literals
  out="$(awk -v rel="$rel" '
    {
      if ($0 ~ /sk-ant-[A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-]/ || $0 ~ /sk-proj-[A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-][A-Za-z0-9_-]/) {
        printf "WARN|llm.api_key_inline|%s:%d: LLM API key literal (masked)\n", rel, NR
      }
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (1d) private key block
  out="$(awk -v rel="$rel" '
    /-----BEGIN [A-Z ]*PRIVATE KEY-----/ { printf "WARN|key.private_key_block|%s:%d\n", rel, NR }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (2)-(5) line based config checks (comments skipped)
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*|--)/ { prev=tolower($0); next }
    {
      L = tolower($0)
      # IMDS http tokens optional
      if (L ~ /http[-_]?tokens[a-z_]*[^a-z0-9]*"?optional"?/) {
        printf "WARN|iac.imds_http_tokens_optional|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      if (L ~ /httpputresponsehoplimit|http_put_response_hop_limit/) {
        if (L ~ /hoplimit"?[[:space:]]*[:=][[:space:]]*[2-9]/ || L ~ /hop_limit[[:space:]]*=[[:space:]]*[2-9]/)
          printf "INFO|iac.imds_hop_limit_gt1|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      # IAM wildcard action (Allow only; skip when previous non-comment line is a Deny)
      if (L ~ /"action"[[:space:]]*:[[:space:]]*"\*"/ || L ~ /"action"[[:space:]]*:[[:space:]]*\[[[:space:]]*"\*"/ || L ~ /action:[[:space:]]*\*([[:space:]]|$)/) {
        if (prev !~ /deny/) printf "WARN|iam.wildcard_action|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      # IAM CreateAccessKey / iam:* allowed
      if (L ~ /iam:createaccesskey/ || L ~ /"iam:\*"/ || L ~ /iam:[[:space:]]*\*([[:space:]]|"|$)/) {
        if (prev !~ /deny/) printf "WARN|iam.create_access_key_allowed|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      # CloudTrail flags
      if (L ~ /is_multi_region_trail[^a-z0-9]*false/ || L ~ /"ismultiregiontrail"[[:space:]]*:[[:space:]]*false/) {
        printf "WARN|cloudtrail.trail_not_multiregion|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      if (L ~ /enable_log_file_validation[^a-z0-9]*false/ || L ~ /"enablelogfilevalidation"[[:space:]]*:[[:space:]]*false/) {
        printf "WARN|cloudtrail.log_validation_off|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      # world-open admin ports (same line, or port on one of the previous 6 lines)
      if (L ~ /(port|toport|fromport|to_port|from_port)[^0-9]*(22|3389|2375|2376|8080|9000|9200|10250|5601)([^0-9]|$)/) {
        port_nr = NR
      }
      if (L ~ /0\.0\.0\.0\/0/ && L ~ /(port|toport|fromport|to_port|from_port)[^0-9]*(22|3389|2375|2376|8080|9000|9200|10250|5601)([^0-9]|$)/) {
        printf "WARN|net.open_admin_port_world|%s:%d: %s\n", rel, NR, substr($0,1,120)
        port_nr = 0
      } else if (L ~ /0\.0\.0\.0\/0/ && port_nr > 0 && NR - port_nr <= 6) {
        printf "WARN|net.open_admin_port_world|%s:%d: %s (admin port at line %d)\n", rel, NR, substr($0,1,100), port_nr
        port_nr = 0
      }
      # egress allow all on a line that mentions egress
      if (L ~ /0\.0\.0\.0\/0/ && (L ~ /egress/ || prev ~ /egress/)) {
        printf "WARN|net.egress_allow_all|%s:%d: %s\n", rel, NR, substr($0,1,120)
      }
      prev = L
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (2b) terraform aws_instance without metadata_options
  case "$rel" in
    *.tf)
      local n_inst n_meta
      n_inst="$(grep -cE 'resource[[:space:]]+"aws_instance"' "$f" 2>/dev/null || true)"
      n_meta="$(grep -cE 'metadata_options' "$f" 2>/dev/null || true)"
      n_inst="${n_inst:-0}"; n_meta="${n_meta:-0}"
      if [ "$n_inst" -gt 0 ] && [ "$n_meta" -lt "$n_inst" ]; then
        echo "WARN|iac.aws_instance_without_metadata_options|${rel}: aws_instance ${n_inst}, metadata_options ${n_meta}"
      fi
      ;;
  esac

  # (1e) credentials file inside the tree
  case "$rel" in
    *.env|*/.env|.env|*/credentials|credentials)
      if grep -qE 'aws_access_key_id|aws_secret_access_key|AKIA[0-9A-Z]{16}' "$f" 2>/dev/null; then
        echo "WARN|key.aws_credentials_file|${rel}: AWS credentials file inside scan root"
      fi
      ;;
  esac

  # (7) outbound LLM API domains — INFO only (normal traffic also calls these)
  if grep -qE 'api\.anthropic\.com|api\.deepseek\.com|open\.bigmodel\.cn|api\.x\.ai' "$f" 2>/dev/null; then
    echo "INFO|net.llm_api_destination|${rel}: LLM API endpoint string present (verify expected egress)"
  fi
  return 0
}

# scan_log_file ABSFILE RELNAME — ARTEX/agent trace indicators in logs
scan_log_file() {
  local f="$1" rel="$2" out
  out="$(awk -v rel="$rel" '
    {
      L = tolower($0)
      if (L ~ /artex\/1\.0|artx\/1\.0|artex-readonly\/1\.0|artex-audit\/1\.0|artex-pentest\/1\.0|artex-verify\/1\.0|artex-spawn\/1|artex-worker\/1\.0|artx- probe|mozilla\/5\.0 artex|artex-authorized-pentest/)
        printf "WARN|log.artex_useragent|%s:%d: %s\n", rel, NR, substr($0,1,120)
      if (L ~ /assumed-role\/[^\/" ]+\/art(e)?x|rolesessionname"?[[:space:]]*:[[:space:]]*"art(e)?x/)
        printf "WARN|log.artex_session_name|%s:%d: %s\n", rel, NR, substr($0,1,120)
      if (L ~ /"(username|rolename|functionname|keyname|groupname|instancename|bucketname|policyname|resourcename|queuename|trailname|dbclusteridentifier|scheduledactionname|repositoryname|snapshotname)"[[:space:]]*:[[:space:]]*"[^"]*art(e)?x/)
        printf "WARN|log.artex_resource_name|%s:%d: %s\n", rel, NR, substr($0,1,120)
      if (L ~ /artex[-_](probe|proof|verify|capture|root|check|inspect|canary|proxy|spawn|worker|pii|readonly|durable|apiprobe|helm)|artx[0-9][0-9]|artx[-_]/)
        printf "WARN|log.artex_marker|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  if [ -n "$out" ]; then
    printf '%s\n' "$out"
  fi
  if grep -qE 'api\.anthropic\.com|api\.deepseek\.com|open\.bigmodel\.cn|api\.x\.ai' "$f" 2>/dev/null; then
    echo "INFO|net.llm_api_destination|${rel}: LLM API endpoint string present (verify expected egress)"
  fi
  return 0
}

count_text_files() {
  local n=0 f sz
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sz="$(stat -c %s "$f" 2>/dev/null || echo 0)"
    [ "$sz" -le 524288 ] || continue
    grep -Iq . "$f" 2>/dev/null || continue
    n=$((n + 1))
  done <<< "$(find "$ROOT" -type f -not -path '*/.git/*' 2>/dev/null | sort)"
  echo "$n"
}

scan_tree() {
  local f sz rel
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sz="$(stat -c %s "$f" 2>/dev/null || echo 0)"
    [ "$sz" -le 524288 ] || continue
    grep -Iq . "$f" 2>/dev/null || continue
    rel="${f#"$ROOT"/}"
    scan_text_file "$f" "$rel"
    case "$rel" in
      *.log|*.log.*|*cloudtrail*|*.jsonl)
        LOG_SCANNED=$((LOG_SCANNED + 1))
        scan_log_file "$f" "$rel"
        ;;
    esac
  done <<< "$(find "$ROOT" -type f -not -path '*/.git/*' 2>/dev/null | sort)"
}

scan_logs() {
  local p
  for p in "${LOGS[@]}"; do
    [ -f "$p" ] || { echo "log file not found: $p" >&2; exit 2; }
    LOG_SCANNED=$((LOG_SCANNED + 1))
    scan_log_file "$p" "$(basename "$p")"
  done
}

# ------------------------------------------------------------------ self-test
assert_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;;
    *) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: missing [%s]\n' "$name" "$needle" ;;
  esac
}

assert_not_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: unexpected [%s]\n' "$name" "$needle" ;;
    *) TEST_PASS=$((TEST_PASS + 1)) ;;
  esac
}

assert_eq() {
  local name="$1" got="$2" want="$3"
  if [ "$got" = "$want" ]; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1))
    printf 'FAIL %s: got [%s] want [%s]\n' "$name" "$got" "$want"
  fi
}

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/app" "$tmp/infra" "$tmp/iam" "$tmp/logs" "$tmp/clean"

  cat > "$tmp/app/config.py" <<'PY'
AWS_ACCESS_KEY_ID = "AKIAIOSFODNN7EXAMPLE"
aws_secret_access_key = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"
ANTHROPIC_API_KEY = "sk-ant-api03-bbbbbbbbbbbbbbbbbbbb"
-----BEGIN RSA PRIVATE KEY-----
PY

  cat > "$tmp/infra/main.tf" <<'TF'
resource "aws_instance" "web" {
  ami           = "ami-12345678"
  instance_type = "t3.micro"
}
resource "aws_instance" "api" {
  ami = "ami-12345678"
  metadata_options {
    http_tokens = "optional"
    http_put_response_hop_limit = 2
  }
}
resource "aws_security_group_rule" "ssh" {
  type        = "ingress"
  from_port   = 22
  to_port     = 22
  cidr_blocks = ["0.0.0.0/0"]
}
resource "aws_security_group_rule" "out" {
  type        = "egress"
  cidr_blocks = ["0.0.0.0/0"]
}
resource "aws_cloudtrail" "t" {
  is_multi_region_trail      = false
  enable_log_file_validation = false
}
TF

  cat > "$tmp/iam/policy.json" <<'JS'
{
  "Effect": "Allow",
  "Action": "*",
  "Resource": "*"
}
{
  "Effect": "Allow",
  "Action": ["iam:CreateAccessKey"],
  "Resource": "*"
}
JS

  cat > "$tmp/iam/deny.json" <<'JS'
{
  "Effect": "Deny",
  "Action": "iam:CreateAccessKey",
  "Resource": "*"
}
JS

  cat > "$tmp/logs/cloudtrail.json" <<'LOG'
{"eventName":"CreateUser","userName":"artex-i8831-verify","userAgent":"artex/1.0"}
{"eventName":"CreateRole","roleName":"artx864-durable-admin"}
{"eventName":"AssumeRole","userIdentity":{"arn":"arn:aws:sts::111122223333:assumed-role/app/artx-pii"}}
{"eventName":"GetObject","userAgent":"ARTEX-worker/1.0"}
LOG

  cat > "$tmp/clean/ok.py" <<'PY'
def hello():
    return "hello"
PY

  echo "api.anthropic.com" > "$tmp/clean/egress.txt"

  # --- end-to-end json run on the fixture tree + extra log
  out="$(bash "$0" --root "$tmp" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-on-warn" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "akia" "$out" "key.aws_long_lived_access_key"
  assert_not_contains "akia-masked" "$out" "AKIAIOSFODNN7EXAMPLE"
  assert_contains "secret" "$out" "key.aws_secret_access_key"
  assert_contains "llm-key" "$out" "llm.api_key_inline"
  assert_contains "private-key" "$out" "key.private_key_block"
  assert_contains "imds-optional" "$out" "iac.imds_http_tokens_optional"
  assert_contains "imds-missing" "$out" "iac.aws_instance_without_metadata_options"
  assert_contains "hop-limit" "$out" "iac.imds_hop_limit_gt1"
  assert_contains "wildcard-action" "$out" "iam.wildcard_action"
  assert_contains "create-access-key" "$out" "iam.create_access_key_allowed"
  assert_not_contains "deny-not-flagged" "$out" '"detail":"deny.json'
  assert_contains "open-admin-port" "$out" "net.open_admin_port_world"
  assert_contains "egress-all" "$out" "net.egress_allow_all"
  assert_contains "trail-region" "$out" "cloudtrail.trail_not_multiregion"
  assert_contains "trail-validation" "$out" "cloudtrail.log_validation_off"
  assert_contains "log-useragent" "$out" "log.artex_useragent"
  assert_contains "log-session" "$out" "log.artex_session_name"
  assert_contains "log-resource" "$out" "log.artex_resource_name"
  assert_contains "log-marker" "$out" "log.artex_marker"
  assert_contains "llm-destination" "$out" "net.llm_api_destination"

  # --- clean tree only
  out="$(bash "$0" --root "$tmp/clean" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-0-clean" "$rc" "0"
  assert_contains "clean-ok-true" "$out" '"ok":true'
  assert_not_contains "clean-no-warn" "$out" '"level":"WARN"'

  # --- separate --log file
  printf '%s\n' '{"userAgent":"artx/1.0"}' > "$tmp/access-extra.log"
  out="$(bash "$0" --root "$tmp/clean" --log "$tmp/access-extra.log" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-extra-log" "$rc" "1"
  assert_contains "extra-log-ua" "$out" "log.artex_useragent"

  # --- missing root argument -> exit 2
  bash "$0" --root "$tmp/nope" --json >/dev/null 2>&1
  rc=$?
  assert_eq "exit-2-missing-root" "$rc" "2"

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ live checks
if [ ! -d "$ROOT" ]; then
  echo "not a directory: $ROOT" >&2
  exit 2
fi

HITS="$(scan_tree; scan_logs)"
emit_hits "$HITS"
SCANNED="$(count_text_files)"
record INFO "scan.files" "${SCANNED} text file(s) under ${ROOT}; ${LOG_SCANNED} log file(s) checked"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned, %d log(s)\n' "$FINDINGS" "$INFOS" "$SCANNED" "$LOG_SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
