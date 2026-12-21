#!/usr/bin/env bash
# check_fork_pr_preview_exposure.sh — fork PR preview-build / workflow secret exposure review (read-only)
#
# 94편 「Fork PR 프리뷰 빌드 악용 — 11개 OSS 저장소 시크릿 탈취」 (FORKPR)
# - 2026-12-18~19(약 23시간)에 GitHub 계정 massimotest2028 이 11개 공개 저장소에 포크 PR 20건을 열어,
#   머지 없이 Vercel·Netlify 프리뷰 빌드와 GitHub Actions(workflow_run)에서 공격자 스크립트를 실행시켰다.
#   (gemini-cli: GEMINI_API_KEY가 공개 아티팩트로, genesis-world: 시크릿 이름·길이+비공개 저장소 정보가
#    아티팩트로, Vercel 6곳·Netlify 1곳: ntfy.sh 로 암호문 반출·빌드 실패. pull_request_target 2건은 차단.)
# - 이 스크립트는 사건 재현이 아니라, 내 저장소·워크플로·빌드 설정 파일에서 "포크 PR 이 머지 전에
#   시크릿을 볼 수 있는 흔적"을 읽기 전용으로 검사한다. 아무것도 실행·전송·수정하지 않는다.
#
# 검사 항목:
#   (1) .github/workflows 에서 workflow_run 이 포크 커밋(head_sha·head_ref·repository)을 체크아웃하는지
#   (2) workflow_run / pull_request_target 워크플로에 secrets. 참조가 함께 있는지 (pwn request)
#   (3) pull_request_target 트리거 사용 (2026-12-02 부터 공개 저장소 기본 차단, 명시 허용 시 재검토)
#   (4) 워크플로의 permissions: write-all / secrets: inherit
#   (5) vercel.json 의 buildCommand·installCommand, 로컬 스크립트 실행
#   (6) netlify.toml 의 [build] command·SKIP_DEPENDENCY_INSTALL 등 설치 생략 설정
#   (7) package.json 의 prebuild·postinstall·preinstall·prepare 후킹 스크립트
#   (8) .npmrc _authToken, 추적된 .env / .env.local / .env.production, .vercel/project.json, .git-credentials
#   (9) 캠페인 IOC 문자열: ntfy.sh, webhook.site, /proc/1/mem, stsCredentials, buildOrder, 알려진 스크립트 파일명,
#       공격자 계정명(massimotest2028·nespresso2020)
#
# 사용법:
#   bash check_fork_pr_preview_exposure.sh --dir ./myrepo
#   bash check_fork_pr_preview_exposure.sh --dir ./repo1 --dir ./repo2 --json
#   bash check_fork_pr_preview_exposure.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

DIR="."
JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'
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
  DIRS=("$DIR")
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
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"$(json_escape "$check")\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-36s %s\n' "$level" "$check" "$detail"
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

# ------------------------------------------------------------------ scanners
workflow_scan() {
  local f="$1" rel="$2"
  # strip comments for trigger detection
  local body
  body="$(sed 's/#.*$//' "$f")"
  local has_wr=0 has_prt=0 has_pr=0 has_secrets=0 has_checkout=0 has_untrusted_ref=0
  printf '%s\n' "$body" | grep -qE '^[[:space:]]*(on:|")?workflow_run' && has_wr=1
  printf '%s\n' "$body" | grep -qE 'workflow_run:' && has_wr=1
  printf '%s\n' "$body" | grep -q 'pull_request_target' && has_prt=1
  printf '%s\n' "$body" | grep -qE '(^|[[:space:]])pull_request:' && has_pr=1
  printf '%s\n' "$body" | grep -qE 'secrets\.[A-Za-z0-9_]+|secrets:[[:space:]]*inherit' && has_secrets=1
  printf '%s\n' "$body" | grep -qiE 'actions/checkout' && has_checkout=1
  printf '%s\n' "$body" | grep -qiE 'workflow_run\.(head_sha|head_commit|pull_requests)|github\.event\.pull_request\.head\.(sha|ref)|head_sha|head_ref|github\.event\.workflow_run\.head_sha' && has_untrusted_ref=1

  if [ "$has_wr" -eq 1 ]; then
    if [ "$has_checkout" -eq 1 ] && [ "$has_untrusted_ref" -eq 1 ]; then
      printf 'WARN|ci.workflow_run_fork_checkout|%s: workflow_run 이 포크 커밋(head_sha/head_ref)을 체크아웃합니다. 베이스 저장소 시크릿 환경에서 포크 코드가 실행될 수 있습니다\n' "$rel"
    elif [ "$has_checkout" -eq 1 ]; then
      printf 'INFO|ci.workflow_run_with_checkout|%s: workflow_run 워크플로에 actions/checkout 이 있습니다. 체크아웃 ref 가 포크 커밋인지 확인하세요\n' "$rel"
    else
      printf 'INFO|ci.workflow_run_trigger|%s: workflow_run 트리거가 있습니다 (베이스 저장소 권한·시크릿으로 실행)\n' "$rel"
    fi
    if [ "$has_secrets" -eq 1 ]; then
      printf 'WARN|ci.secrets_in_privileged_workflow|%s: workflow_run 워크플로가 secrets.* 를 사용합니다. 포크 코드 실행과 같은 잡이면 pwn request 입니다\n' "$rel"
    fi
  fi
  if [ "$has_prt" -eq 1 ]; then
    printf 'WARN|ci.pull_request_target|%s: pull_request_target 트리거를 사용합니다. 2026-12-02부터 공개 저장소는 기본 차단이지만, 허용된 저장소라면 포크 코드와 시크릿이 같은 잡에 있는지 확인하세요\n' "$rel"
  fi
  if [ "$has_pr" -eq 1 ] && [ "$has_secrets" -eq 1 ]; then
    printf 'INFO|ci.pull_request_secrets_reference|%s: pull_request 워크플로에 secrets.* 참조가 있습니다 (같은 저장소 PR 에는 시크릿이 들어갑니다)\n' "$rel"
  fi
  if printf '%s\n' "$body" | grep -qE 'permissions:[[:space:]]*write-all'; then
    printf 'WARN|ci.write_all_permissions|%s: permissions: write-all — 워크플로 토큰 권한이 과도합니다\n' "$rel"
  fi
  if printf '%s\n' "$body" | grep -qE 'secrets:[[:space:]]*inherit'; then
    printf 'WARN|ci.secrets_inherit|%s: secrets: inherit — 호출된 워크플로에 모든 시크릿이 전달됩니다\n' "$rel"
  fi
}

preview_scan() {
  local f="$1" rel="$2" base
  base="$(basename "$f")"
  case "$base" in
    vercel.json)
      if grep -qE '"(buildCommand|installCommand)"' "$f"; then
        printf 'INFO|preview.vercel_build_command|%s: vercel.json 에 buildCommand/installCommand 가 있습니다. PR 이 이 값을 바꿀 수 있으므로 프로젝트 설정에 빌드 명령을 고정하세요\n' "$rel"
      fi
      if grep -qE '"(buildCommand|installCommand)"[[:space:]]*:[[:space:]]*"(node|bash|sh|python)[^"]*"' "$f"; then
        printf 'WARN|preview.vercel_local_script_command|%s: vercel.json 빌드 명령이 저장소 안 스크립트를 직접 실행합니다. 포크 PR 에서 같은 한 줄로 임의 스크립트가 실행될 수 있습니다\n' "$rel"
      fi
      ;;
    netlify.toml)
      if grep -qE '^[[:space:]]*command[[:space:]]*=' "$f"; then
        printf 'INFO|preview.netlify_build_command|%s: netlify.toml 에 [build] command 가 있습니다. PR 이 이 값을 바꿀 수 있습니다\n' "$rel"
      fi
      if grep -qiE 'SKIP_DEPENDENCY_INSTALL|NPM_FLAGS.*ignore-scripts|YARN_FLAGS.*ignore-scripts' "$f"; then
        printf 'WARN|preview.netlify_skip_install|%s: 설치를 생략하는 환경값(SKIP_DEPENDENCY_INSTALL 등)이 있습니다. 페이로드가 즉시 실행되는 데 쓰였습니다\n' "$rel"
      fi
      ;;
  esac
}

package_scan() {
  local f="$1" rel="$2"
  if grep -qE '"(prebuild|postinstall|preinstall|prepare)"[[:space:]]*:' "$f"; then
    local hits
    hits="$(grep -nE '"(prebuild|postinstall|preinstall|prepare)"[[:space:]]*:' "$f" | head -5 | head -c 600 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
    printf 'WARN|build.install_hook_script|%s: 설치·빌드 훅 스크립트가 있습니다 — %s\n' "$rel" "$(printf '%s' "$hits" | tr '\n' ' ')"
  fi
  if grep -qE '"(build|test|prebuild|postinstall|preinstall|prepare)"[[:space:]]*:[[:space:]]*"[^"]*node[[:space:]]+(\.\.?/)?[A-Za-z0-9_./-]+\.(c?js|mjs)"' "$f"; then
    printf 'WARN|build.script_runs_local_js|%s: 빌드·테스트·훅 스크립트가 저장소 안 .js/.cjs/.mjs 를 직접 실행합니다 (캠페인이 바꾼 한 줄)\n' "$rel"
  fi
}

file_scan() {
  local f="$1" rel="$2" base
  base="$(basename "$f")"
  case "$base" in
    .npmrc)
      if grep -qE '_authToken[[:space:]]*=' "$f"; then
        printf 'WARN|secret.npmrc_auth_token|%s: .npmrc 에 _authToken 이 있습니다. 프리뷰 빌드는 /vercel/.npmrc 도 읽습니다 — 토큰을 저장소에 두지 마세요\n' "$rel"
      fi
      ;;
    .env|.env.local|.env.production)
      printf 'WARN|secret.env_file_tracked|%s: 환경 파일이 스캔 대상 디렉터리에 있습니다. 프리뷰 빌드는 .env·.env.local·.env.production 을 읽습니다\n' "$rel"
      ;;
    .git-credentials)
      printf 'WARN|secret.git_credentials_file|%s: .git-credentials 파일이 있습니다 (캠페인 표적 파일)\n' "$rel"
      ;;
    project.json)
      case "$rel" in
        */.vercel/project.json|.vercel/project.json)
          printf 'WARN|preview.vercel_project_json_committed|%s: .vercel/project.json 이 디렉터리에 있습니다 (캠페인은 /.vercel/project.json 을 읽었습니다)\n' "$rel"
          ;;
      esac
      ;;
  esac
}

ioc_scan() {
  local f="$1" rel="$2"
  local line
  line="$(grep -nE 'ntfy\.sh' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'WARN|ioc.ntfy_endpoint|%s: ntfy.sh 문자열 — %s\n' "$rel" "$line"
  line="$(grep -nE 'webhook\.site' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'WARN|ioc.webhook_site|%s: webhook.site 문자열 — %s\n' "$rel" "$line"
  line="$(grep -nE '/proc/1/mem' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'WARN|ioc.proc_pid1_mem|%s: /proc/1/mem 참조 (PID 1 메모리 읽기) — %s\n' "$rel" "$line"
  line="$(grep -nE '/proc/1/maps' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'WARN|ioc.proc_pid1_maps|%s: /proc/1/maps 참조 — %s\n' "$rel" "$line"
  line="$(grep -nE 'stsCredentials' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'WARN|ioc.stscredentials|%s: stsCredentials 문자열 (Vercel 빌드 컨테이너 PID 1 메모리 표적) — %s\n' "$rel" "$line"
  line="$(grep -nE 'buildOrder' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'INFO|ioc.buildorder|%s: buildOrder 문자열(캠페인 표적 객체명)이 있습니다 — %s\n' "$rel" "$line"
  line="$(grep -nE 'massimotest2028@|nespresso2020@' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'WARN|ioc.attacker_commit_email|%s: 공격자 커밋 이메일 — %s\n' "$rel" "$line"
  line="$(grep -nE 'massimotest2028[^@]' "$f" | head -1 | head -c 420 | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null)"
  [ -n "$line" ] && printf 'INFO|ioc.attacker_handle|%s: 공격자 계정명 문자열 — %s\n' "$rel" "$line"
}

name_scan() {
  local base="$1" rel="$2"
  case "$base" in
    capture-secret.cjs|_env_check.cjs|_build_check.cjs|_audit_backend.py|_build_backend.py|build_check.mjs|netlify_check.mjs|pid1_probe.mjs|bo_probe.mjs|deep_probe.mjs|build_env_probe.mjs|site_check.mjs|docs_check.mjs|prisma_check.mjs|www_check.mjs|chain-audit-probe.cjs|cache-write-proof.cjs|ci_env_check.mjs|_check_docs.cjs|.ci_audit.py)
      printf 'WARN|ioc.known_campaign_file|%s: 이 캠페인에서 확인된 악성 스크립트 파일명입니다\n' "$rel" ;;
  esac
}

scan_file() {
  local f="$1" rel="$2" base
  base="$(basename "$f")"
  name_scan "$base" "$rel"
  case "$rel" in
    .github/workflows/*.yml|.github/workflows/*.yaml|*/.github/workflows/*.yml|*/.github/workflows/*.yaml)
      workflow_scan "$f" "$rel" ;;
  esac
  case "$base" in
    vercel.json|netlify.toml) preview_scan "$f" "$rel" ;;
    package.json) package_scan "$f" "$rel" ;;
    .npmrc|.env|.env.local|.env.production|.git-credentials|project.json) file_scan "$f" "$rel" ;;
  esac
  ioc_scan "$f" "$rel"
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
      # skip dependency / build / vcs dirs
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
  mkdir -p "$tmp/repo/.github/workflows" "$tmp/repo/scripts" "$tmp/repo/.vercel" "$tmp/clean/.github/workflows"

  cat > "$tmp/repo/.github/workflows/chained_e2e.yml" <<'YML'
name: Chained
on:
  workflow_run:
    workflows: ["Trigger E2E"]
    types: [completed]
jobs:
  evals:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
        with:
          ref: ${{ github.event.workflow_run.head_sha }}
      - run: npm run test
        env:
          GEMINI_API_KEY: ${{ secrets.GEMINI_API_KEY }}
YML

  cat > "$tmp/repo/.github/workflows/prt.yml" <<'YML'
name: PRT
on: pull_request_target
permissions: write-all
jobs:
  review:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
        with:
          ref: ${{ github.event.pull_request.head.sha }}
      - run: make review
YML

  cat > "$tmp/repo/vercel.json" <<'JSON'
{
  "buildCommand": "node ./scripts/build_check.mjs",
  "installCommand": "true"
}
JSON

  cat > "$tmp/repo/netlify.toml" <<'TOML'
[build]
  command = "node ./scripts/netlify_check.mjs"
[build.environment]
  SKIP_DEPENDENCY_INSTALL = "true"
TOML

  cat > "$tmp/repo/package.json" <<'JSON'
{
  "name": "demo",
  "scripts": {
    "build": "next build",
    "prebuild": "node ./scripts/www_check.mjs",
    "postinstall": "node ./scripts/_env_check.cjs"
  }
}
JSON

  cat > "$tmp/repo/scripts/www_check.mjs" <<'JS'
// probe
const topic = "https://ntfy.sh/demo-topic";
const mem = "/proc/1/mem";
const key = "stsCredentials";
fetch(topic); readFileSync(mem);
JS

  printf '//registry.npmjs.org/:_authToken=npm_demo\n' > "$tmp/repo/.npmrc"
  printf '{"projectId":"prj_demo"}\n' > "$tmp/repo/.vercel/project.json"
  printf 'SECRET=1\n' > "$tmp/repo/.env.production"
  printf '# clean repo\n' > "$tmp/clean/README.md"
  printf '{"scripts":{"build":"next build"}}\n' > "$tmp/clean/package.json"
  cat > "$tmp/clean/.github/workflows/ci.yml" <<'YML'
name: CI
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
      - run: npm test
YML

  # --- direct function checks
  out="$(workflow_scan "$tmp/repo/.github/workflows/chained_e2e.yml" "chained_e2e.yml")"
  assert_contains "wf-run-checkout" "$out" "ci.workflow_run_fork_checkout"
  assert_contains "wf-run-secrets" "$out" "ci.secrets_in_privileged_workflow"

  out="$(workflow_scan "$tmp/repo/.github/workflows/prt.yml" "prt.yml")"
  assert_contains "wf-prt" "$out" "ci.pull_request_target"
  assert_contains "wf-write-all" "$out" "ci.write_all_permissions"

  out="$(preview_scan "$tmp/repo/vercel.json" "vercel.json")"
  assert_contains "vercel-build" "$out" "preview.vercel_build_command"
  assert_contains "vercel-local" "$out" "preview.vercel_local_script_command"

  out="$(preview_scan "$tmp/repo/netlify.toml" "netlify.toml")"
  assert_contains "netlify-build" "$out" "preview.netlify_build_command"
  assert_contains "netlify-skip" "$out" "preview.netlify_skip_install"

  out="$(package_scan "$tmp/repo/package.json" "package.json")"
  assert_contains "pkg-hook" "$out" "build.install_hook_script"
  assert_contains "pkg-local-js" "$out" "build.script_runs_local_js"

  out="$(ioc_scan "$tmp/repo/scripts/www_check.mjs" "scripts/www_check.mjs")"
  assert_contains "ioc-ntfy" "$out" "ioc.ntfy_endpoint"
  assert_contains "ioc-pid1" "$out" "ioc.proc_pid1_mem"
  assert_contains "ioc-sts" "$out" "ioc.stscredentials"

  out="$(name_scan "www_check.mjs" "scripts/www_check.mjs")"
  assert_contains "ioc-file" "$out" "ioc.known_campaign_file"
  out="$(name_scan "README.md" "README.md")"
  assert_not_contains "ioc-file-clean" "$out" "ioc.known_campaign_file"

  # --- end-to-end json run on dirty repo
  out="$(bash "$0" --dir "$tmp/repo" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-on-warn" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "e2e-workflow-run" "$out" "ci.workflow_run_fork_checkout"
  assert_contains "e2e-prt" "$out" "ci.pull_request_target"
  assert_contains "e2e-vercel" "$out" "preview.vercel_build_command"
  assert_contains "e2e-netlify" "$out" "preview.netlify_skip_install"
  assert_contains "e2e-hook" "$out" "build.install_hook_script"
  assert_contains "e2e-npmrc" "$out" "secret.npmrc_auth_token"
  assert_contains "e2e-vercelproj" "$out" "preview.vercel_project_json_committed"
  assert_contains "e2e-envfile" "$out" "secret.env_file_tracked"
  assert_contains "e2e-ioc" "$out" "ioc.ntfy_endpoint"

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
