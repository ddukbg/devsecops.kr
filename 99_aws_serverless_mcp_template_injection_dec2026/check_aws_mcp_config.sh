#!/usr/bin/env bash
# check_aws_mcp_config.sh — AWS Serverless MCP Server config & version exposure check (read-only)
#
# 99편 「AWS Serverless MCP Server 웹 앱 배포 도구 템플릿 주입 — CVE-2026-155803 / GHSA-55vw-9v3p-3p7g」
# - awslabs.aws-serverless-mcp-server < 0.2.5, 서버를 --allow-write로 켜고 실행하면 웹 앱 배포 도구(deploy_webapp)가
#   배포 요청 값을 검증·인용 없이 SAM 템플릿에 렌더한다. 에이전트가 처리한 외부 콘텐츠를 통제하는 자가
#   사용자 AWS 계정에 IAM 역할 등 리소스를 만들거나 CloudFront Function을 바꿀 수 있다 (GHSA-55vw-9v3p-3p7g, 2026-12-21).
# - 패치 0.2.5. 업그레이드는 이미 배포된 리소스를 바꾸지 않으므로 CloudFormation 스택도 따로 점검한다.
# - 이 스크립트는 로컬 MCP 설정 파일과 pip/uvx 캐시·의존성 잠금 파일을 읽기만 한다.
#   아무것도 실행·전송·수정하지 않는다. AWS API도 호출하지 않는다.
#
# 검사 항목 (WARN = 사람이 확인):
#   (1) mcp_allow_write          — MCP 설정에 aws-serverless-mcp-server + --allow-write
#   (2) mcp_auto_approve         — 같은 설정에 비어 있지 않은 autoApprove (도구 호출 자동 승인)
#   (3) config_version_below     — 설정 args에 박힌 버전이 < 0.2.5
#   (4) installed_below_patched  — pip/uvx 캐시의 설치 dist-info 버전이 < 0.2.5
#   (5) pin_below_patched        — requirements·pyproject·uv.lock 핀 버전이 < 0.2.5
#   INFO: mcp_read_only · uses_latest_tag · installed_patched · no_install_found · scan.files
#
# 사용법:
#   bash check_aws_mcp_config.sh
#   bash check_aws_mcp_config.sh --dir ./my-project --dir ~/.cursor
#   bash check_aws_mcp_config.sh --cache ~/.cache/uv --json
#   bash check_aws_mcp_config.sh --home /tmp/fakehome
#   bash check_aws_mcp_config.sh --self-test
#
# 종료 코드: 0 = WARN 없음(INFO만), 1 = WARN 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
DIRS=()
CACHES=()
HOME_OVERRIDE=""
HAVE_DIR_ARG=0
HAVE_CACHE_ARG=0

PATTERN_MIN="0.2.5"

usage() {
  sed -n '2,36p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); HAVE_DIR_ARG=1; [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --cache) CACHES+=("${2:-}"); HAVE_CACHE_ARG=1; [ -n "${2:-}" ] || { echo "--cache needs a path" >&2; exit 2; }; shift 2 ;;
    --home) HOME_OVERRIDE="${2:-}"; [ -n "${2:-}" ] || { echo "--home needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ -n "$HOME_OVERRIDE" ]; then
  export HOME="$HOME_OVERRIDE"
fi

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
      printf '[%-4s] %-24s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

# ------------------------------------------------------------------ helpers
# version less-than: ver_lt 0.2.4 0.2.5 -> true
ver_lt() {
  local a="$1" b="$2" first
  [ "$a" = "$b" ] && return 1
  first="$(printf '%s\n%s\n' "$a" "$b" | sort -V | head -n 1)"
  [ "$first" = "$a" ]
}

# is a candidate MCP config file name
is_mcp_config_name() {
  local base
  base="$(basename "$1")"
  case "$base" in
    mcp.json|mcp_config.json|mcp_settings.json|.mcp.json|claude_desktop_config.json|cline_mcp_settings.json|*mcp*.json) return 0 ;;
    settings.json) return 0 ;;
    *.toml) return 0 ;;
  esac
  return 1
}

# version out of a dist-info directory name, e.g. awslabs_aws_serverless_mcp_server-0.2.4.dist-info -> 0.2.4
distinfo_version() {
  local base
  base="$(basename "$1")"
  printf '%s' "$base" | sed -nE 's/.*-[[:space:]]*([0-9][0-9A-Za-z.]*)\.dist-info$/\1/p'
}

scan_config_file() {
  local f="$1"
  [ -f "$f" ] || return 0
  grep -qiE 'aws-serverless-mcp-server|aws_serverless_mcp_server' "$f" 2>/dev/null || return 0
  SCANNED=$((SCANNED + 1))

  local rel="$f"
  case "$rel" in "$HOME"/*) rel="~${rel#"$HOME"}" ;; esac

  # (1) --allow-write next to the server entry
  if grep -qE -- '--allow-write' "$f" 2>/dev/null; then
    record WARN "mcp_allow_write" "$rel: aws-serverless-mcp-server 설정에 --allow-write가 있음 — 버전이 < 0.2.5면 지금 바로 템플릿 주입 영향"
  else
    record INFO "mcp_read_only" "$rel: aws-serverless-mcp-server 설정에 --allow-write 없음 (read-only 기본값이면 변경 도구가 꺼짐)"
  fi

  # (2) autoApprove with at least one entry
  if grep -qE '"autoApprove"[[:space:]]*:[[:space:]]*\[[[:space:]]*"' "$f" 2>/dev/null; then
    record WARN "mcp_auto_approve" "$rel: autoApprove 목록이 비어 있지 않음 — 도구 호출이 사용자 확인 없이 실행될 수 있음"
  fi

  # (3) explicit version pinned in args (pkg@x.y.z or pkg==x.y.z)
  local v
  v="$(grep -oE 'aws-serverless-mcp-server(@|==|>=|~=)[[:space:]]*[0-9]+\.[0-9]+\.[0-9]+' "$f" 2>/dev/null | head -n 1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || true)"
  if [ -n "$v" ]; then
    if ver_lt "$v" "$PATTERN_MIN"; then
      record WARN "config_version_below" "$rel: 설정에 박힌 버전 ${v} < ${PATTERN_MIN}"
    else
      record INFO "config_version_ok" "$rel: 설정에 박힌 버전 ${v} (>= ${PATTERN_MIN})"
    fi
  elif grep -qE 'aws-serverless-mcp-server@latest' "$f" 2>/dev/null; then
    record INFO "uses_latest_tag" "$rel: @latest 사용 — 실제 설치된 버전이 ${PATTERN_MIN} 이상인지 확인 필요"
  fi
}

scan_pin_file() {
  local f="$1"
  [ -f "$f" ] || return 0
  local base
  base="$(basename "$f")"
  local hit=""
  case "$base" in
    requirements*.txt|pyproject.toml|poetry.lock|Pipfile.lock|environment.yml|environment.yaml)
      hit="$(grep -nE 'aws-serverless-mcp-server|aws_serverless_mcp_server' "$f" 2>/dev/null | head -n 3 || true)" ;;
    *) return 0 ;;
  esac
  [ -n "$hit" ] || return 0
  SCANNED=$((SCANNED + 1))

  local rel="$f"
  case "$rel" in "$HOME"/*) rel="~${rel#"$HOME"}" ;; esac

  # lines that carry a version number
  local versions
  versions="$(printf '%s\n' "$hit" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | sort -u || true)"
  [ -n "$versions" ] || return 0
  local v bad=""
  for v in $versions; do
    if ver_lt "$v" "$PATTERN_MIN"; then bad="$v"; break; fi
  done
  if [ -n "$bad" ]; then
    record WARN "pin_below_patched" "$rel: 의존성 핀 버전 ${bad} < ${PATTERN_MIN}"
  fi
}

scan_uv_lock() {
  local f="$1"
  [ -f "$f" ] || return 0
  # uv.lock block: name = "awslabs-aws-serverless-mcp-server" then version = "x.y.z"
  local block v
  block="$(awk '
    /^name = "awslabs[.-]aws[.-]serverless[.-]mcp[.-]server"/ {found=1; next}
    found && /^version = "/ {gsub(/version = "/, ""); gsub(/"/, ""); print; exit}
  ' "$f" 2>/dev/null || true)"
  v="$(printf '%s' "$block" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true)"
  if [ -n "$v" ] && ver_lt "$v" "$PATTERN_MIN"; then
    local rel="$f"
    case "$rel" in "$HOME"/*) rel="~${rel#"$HOME"}" ;; esac
    record WARN "pin_below_patched" "$rel: uv.lock 잠금 버전 ${v} < ${PATTERN_MIN}"
  fi
}

scan_dirs() {
  local d f
  for d in "${DIRS[@]}"; do
    [ -d "$d" ] || continue
    while IFS= read -r -d '' f; do
      if is_mcp_config_name "$f"; then
        scan_config_file "$f"
      fi
      scan_pin_file "$f"
      case "$(basename "$f")" in uv.lock) scan_uv_lock "$f" ;; esac
    done < <(find "$d" -maxdepth 4 -type f \( -name '*.json' -o -name '*.toml' -o -name 'requirements*.txt' -o -name 'uv.lock' -o -name 'poetry.lock' -o -name 'Pipfile.lock' -o -name 'environment.yml' -o -name 'environment.yaml' \) \
               ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/.venv/*' ! -path '*/venv/*' ! -path '*/dist/*' ! -path '*/build/*' -print0 2>/dev/null)
  done
}

scan_caches() {
  local c d
  for c in "${CACHES[@]}"; do
    [ -d "$c" ] || continue
    while IFS= read -r -d '' d; do
      local v rel
      v="$(distinfo_version "$d")"
      [ -n "$v" ] || continue
      rel="${d#"$HOME"}"
      case "$d" in "$HOME"/*) rel="~${rel}" ;; esac
      if ver_lt "$v" "$PATTERN_MIN"; then
        record WARN "installed_below_patched" "$rel: 설치된 awslabs.aws-serverless-mcp-server ${v} < ${PATTERN_MIN}"
      else
        record INFO "installed_patched" "$rel: 설치된 awslabs.aws-serverless-mcp-server ${v} (>= ${PATTERN_MIN})"
      fi
    done < <(find "$c" -maxdepth 7 -type d -iname '*aws*serverless*mcp*dist-info' -print0 2>/dev/null)
  done
}

# ------------------------------------------------------------------ self-test
assert_eq() { local name="$1" got="$2" want="$3"; if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: got [$got] want [$want]"; fi; }
assert_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: missing [$needle]" ;; esac; }
assert_not_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: unexpected [$needle]" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac; }

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/exposed/.cursor" "$tmp/exposed/uvcache/archive/awslabs_aws_serverless_mcp_server-0.2.4.dist-info" \
           "$tmp/exposed/proj" "$tmp/safe/.cursor" "$tmp/safe/uvcache/archive/awslabs_aws_serverless_mcp_server-0.2.5.dist-info" \
           "$tmp/safe/proj" "$tmp/empty"

  cat > "$tmp/exposed/.cursor/mcp.json" <<'JSON'
{
  "mcpServers": {
    "awslabs.aws-serverless-mcp-server": {
      "command": "uvx",
      "args": [
        "awslabs.aws-serverless-mcp-server@latest",
        "--allow-write",
        "--allow-sensitive-data-access"
      ],
      "env": {"AWS_PROFILE": "your-aws-profile", "AWS_REGION": "us-east-1"},
      "disabled": false,
      "autoApprove": ["deploy_webapp"]
    }
  }
}
JSON

  cat > "$tmp/exposed/proj/requirements.txt" <<'TXT'
boto3>=1.37.27
awslabs.aws-serverless-mcp-server==0.2.3
TXT

  cat > "$tmp/exposed/proj/uv.lock" <<'LOCK'
[[package]]
name = "awslabs-aws-serverless-mcp-server"
version = "0.2.2"
source = { registry = "https://pypi.org/simple" }
LOCK

  cat > "$tmp/safe/.cursor/mcp.json" <<'JSON'
{
  "mcpServers": {
    "awslabs.aws-serverless-mcp-server": {
      "command": "uvx",
      "args": ["awslabs.aws-serverless-mcp-server@0.2.5"],
      "env": {"AWS_PROFILE": "your-aws-profile"},
      "disabled": false,
      "autoApprove": []
    }
  }
}
JSON

  cat > "$tmp/safe/proj/.mcp.json" <<'JSON'
{"mcpServers": {"other-server": {"command": "npx", "args": ["some-other-mcp"]}}}
JSON

  # --- helper unit checks
  assert_eq "ver_lt-024-025" "$(ver_lt 0.2.4 0.2.5 && echo y || echo n)" "y"
  assert_eq "ver_lt-025-025" "$(ver_lt 0.2.5 0.2.5 && echo y || echo n)" "n"
  assert_eq "ver_lt-0210-025" "$(ver_lt 0.2.10 0.2.5 && echo y || echo n)" "n"
  assert_eq "ver_lt-0121-025" "$(ver_lt 0.1.21 0.2.5 && echo y || echo n)" "y"
  assert_eq "ver_lt-100-025" "$(ver_lt 1.0.0 0.2.5 && echo y || echo n)" "n"
  assert_eq "ver_lt-020-025" "$(ver_lt 0.2.0 0.2.5 && echo y || echo n)" "y"
  assert_eq "name-mcp" "$(is_mcp_config_name /x/mcp.json && echo y || echo n)" "y"
  assert_eq "name-mcp_config" "$(is_mcp_config_name /x/mcp_config.json && echo y || echo n)" "y"
  assert_eq "name-claude" "$(is_mcp_config_name /x/claude_desktop_config.json && echo y || echo n)" "y"
  assert_eq "name-dotmcp" "$(is_mcp_config_name /x/.mcp.json && echo y || echo n)" "y"
  assert_eq "name-pkg" "$(is_mcp_config_name /x/package.json && echo y || echo n)" "n"
  assert_eq "name-readme" "$(is_mcp_config_name /x/README.md && echo y || echo n)" "n"
  assert_eq "distinfo-024" "$(distinfo_version /x/awslabs_aws_serverless_mcp_server-0.2.4.dist-info)" "0.2.4"
  assert_eq "distinfo-025" "$(distinfo_version /x/awslabs_aws_serverless_mcp_server-0.2.5.dist-info)" "0.2.5"

  # --- exposed home end-to-end (JSON)
  out="$(bash "$0" --home "$tmp/exposed" --dir "$tmp/exposed" --cache "$tmp/exposed/uvcache" --json 2>/dev/null)"; rc=$?
  assert_eq "exposed-exit-1" "$rc" "1"
  assert_contains "exposed-json-ok-false" "$out" '"ok":false'
  assert_contains "exposed-allow-write" "$out" "mcp_allow_write"
  assert_contains "exposed-auto-approve" "$out" "mcp_auto_approve"
  assert_contains "exposed-installed-below" "$out" "installed_below_patched"
  assert_contains "exposed-pin-below" "$out" "pin_below_patched"
  assert_contains "exposed-uses-latest" "$out" "uses_latest_tag"
  assert_contains "exposed-uvlock-022" "$out" "0.2.2"
  assert_contains "exposed-023" "$out" "0.2.3"
  assert_contains "exposed-024" "$out" "0.2.4"

  # --- safe home end-to-end (JSON)
  out="$(bash "$0" --home "$tmp/safe" --dir "$tmp/safe" --cache "$tmp/safe/uvcache" --json 2>/dev/null)"; rc=$?
  assert_eq "safe-exit-0" "$rc" "0"
  assert_contains "safe-json-ok-true" "$out" '"ok":true'
  assert_not_contains "safe-no-warn" "$out" '"level":"WARN"'
  assert_contains "safe-read-only-info" "$out" "mcp_read_only"
  assert_contains "safe-installed-patched" "$out" "installed_patched"
  assert_contains "safe-config-ok" "$out" "config_version_ok"

  # --- empty home: no findings
  out="$(bash "$0" --home "$tmp/empty" --dir "$tmp/empty" --cache "$tmp/empty" --json 2>/dev/null)"; rc=$?
  assert_eq "empty-exit-0" "$rc" "0"
  assert_contains "empty-json-ok-true" "$out" '"ok":true'

  # --- text mode smoke
  out="$(bash "$0" --home "$tmp/exposed" --dir "$tmp/exposed" --cache "$tmp/exposed/uvcache" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-1" "$rc" "1"
  assert_contains "text-warn" "$out" "[WARN]"
  out="$(bash "$0" --home "$tmp/safe" --dir "$tmp/safe" --cache "$tmp/safe/uvcache" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-0" "$rc" "0"

  # --- quiet hides INFO
  out="$(bash "$0" --home "$tmp/safe" --dir "$tmp/safe" --cache "$tmp/safe/uvcache" --quiet 2>/dev/null)"
  assert_not_contains "quiet-no-info" "$out" "[INFO]"

  # --- usage errors
  bash "$0" --dir "$tmp/does-not-exist" --home "$tmp/empty" --cache "$tmp/empty" >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-missing-dir" "$rc" "2"
  bash "$0" --nope >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-bad-option" "$rc" "2"
  bash "$0" --help >/dev/null 2>&1; rc=$?
  assert_eq "exit-0-help" "$rc" "0"

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ main
if [ "$HAVE_DIR_ARG" -eq 0 ]; then
  DIRS=("$HOME/.cursor" "$HOME/.kiro" "$HOME/.aws/amazonq" "$HOME/.codeium" "$HOME/.cline" "$HOME/.gemini" "$HOME/.config/Claude" "$HOME/Library/Application Support/Claude" ".")
fi
if [ "$HAVE_CACHE_ARG" -eq 0 ]; then
  CACHES=("$HOME/.cache/uv" "$HOME/.local/share/uv" "$HOME/.local/lib" "$HOME/.cache/pip")
fi

# explicit args must exist
if [ "$HAVE_DIR_ARG" -eq 1 ]; then
  for p in "${DIRS[@]}"; do [ -d "$p" ] || { echo "not a directory: $p" >&2; exit 2; }; done
fi
if [ "$HAVE_CACHE_ARG" -eq 1 ]; then
  for p in "${CACHES[@]}"; do [ -d "$p" ] || { echo "not a directory: $p" >&2; exit 2; }; done
fi

scan_dirs
scan_caches

record INFO "scan.files" "$SCANNED file(s) scanned, ${#DIRS[@]} dir(s) and ${#CACHES[@]} cache dir(s)"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
