#!/usr/bin/env bash
# check_dev_release_isolation.sh — fake-interview coding trap / developer release isolation check (read-only)
#
# 85편 「가짜 면접 코딩 과제」 (1Password 24분 · Binance CITA Lab $6.3B)
# - 로컬 SSH 설정·개인키 노출, Git 원격, 저장소 워크플로의 태그 배포·시크릿·권한·pull_request_target 위험을 점검한다.
# - 아무것도 수정하지 않는다. 원격 GitHub 규칙(Rulesets·Environments)은 출력되는 gh 명령으로 직접 확인한다.
#
# 사용법:
#   bash check_dev_release_isolation.sh [--dir PATH] [--json]
#   bash check_dev_release_isolation.sh --self-test
#
# 종료 코드: 0 = 위험 없음(또는 INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

DIR="."
JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="${2:-}"; [ -n "$DIR" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# ------------------------------------------------------------------ globals
FINDINGS=0
WARNS=0
INFOS=0
JSON_ITEMS=""
TEST_PASS=0
TEST_FAIL=0

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '
}

record() {
  # record LEVEL CHECK DETAIL
  local level="$1" check="$2" detail="$3"
  case "$level" in
    WARN) WARNS=$((WARNS + 1)); FINDINGS=$((FINDINGS + 1)) ;;
    FAIL) WARNS=$((WARNS + 1)); FINDINGS=$((FINDINGS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    local comma=","
    [ -z "$JSON_ITEMS" ] && comma=""
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"$(json_escape "$check")\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-28s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

# ------------------------------------------------------------------ classifiers (pure, testable)
# classify_workflow_text TEXT
# prints one or more lines: "LEVEL|CHECK|DETAIL"
classify_workflow_text() {
  local text="$1"
  local low
  low="$(printf '%s' "$text" | tr '[:upper:]' '[:lower:]')"

  if printf '%s' "$low" | grep -q 'pull_request_target'; then
    echo "WARN|workflow.pull_request_target|pull_request_target can expose repository secrets to untrusted PR code"
  fi
  if printf '%s' "$low" | grep -Eq 'permissions:[[:space:]]*write-all'; then
    echo "WARN|workflow.permissions|permissions: write-all grants broad GITHUB_TOKEN access"
  fi
  # tag push trigger (push: tags: or release: published)
  if printf '%s' "$low" | grep -Eq '(tags|tags-ignore):' || printf '%s' "$low" | grep -Eq '^[[:space:]]*release:'; then
    if printf '%s' "$low" | grep -q 'secrets\.'; then
      echo "WARN|workflow.tag_secrets|tag/release-triggered workflow references secrets without a visible environment gate"
    else
      echo "INFO|workflow.tag_trigger|tag/release trigger found; confirm tag creation is restricted to release automation"
    fi
  fi
  # secrets referenced in any workflow + branch-protection-outside trigger
  if printf '%s' "$low" | grep -q 'secrets\.'; then
    if printf '%s' "$low" | grep -Eq 'environment:'; then
      echo "INFO|workflow.environment|secrets referenced with an environment gate; confirm required reviewers"
    else
      echo "INFO|workflow.secrets|secrets referenced; confirm workflow only runs on reviewed branches"
    fi
  fi
  if printf '%s' "$low" | grep -Eq 'echo .*secrets\.|tojson\(secrets|base64' && printf '%s' "$low" | grep -q 'secrets\.'; then
    echo "WARN|workflow.secret_print|workflow may print or encode secrets into logs"
  fi
  if printf '%s' "$low" | grep -Eq 'docker build|docker/build-push-action|docker push' && printf '%s' "$low" | grep -Eq 'tags|release'; then
    echo "INFO|workflow.release_build|release build/push detected; confirm the tag source is a reviewed commit"
  fi
}

# classify_private_material FILENAME TEXT
classify_private_material() {
  local fname="$1" text="$2"
  if printf '%s' "$text" | grep -q 'BEGIN .*PRIVATE KEY'; then
    echo "WARN|secret.private_key|${fname} contains a PEM private key block"
  fi
  case "$fname" in
    id_rsa|id_dsa|id_ecdsa|id_ed25519|*.pem|*.key|*.p12|*.pfx)
      echo "WARN|secret.key_file|${fname} looks like private key material in the repository"
      ;;
  esac
  if printf '%s' "$text" | grep -Eq '(ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16})'; then
    echo "WARN|secret.token_like|${fname} contains a GitHub/AWS token-like string"
  fi
}

# classify_ssh_config TEXT
classify_ssh_config() {
  local text="$1"
  if printf '%s' "$text" | grep -Eiq '^[[:space:]]*(RemoteForward|AllowTcpForwarding[[:space:]]+yes|GatewayPorts[[:space:]]+yes|ForwardAgent[[:space:]]+yes)'; then
    echo "WARN|ssh.pivot|ssh config enables remote forwarding / agent forwarding / GatewayPorts"
  fi
  if printf '%s' "$text" | grep -Eiq '^[[:space:]]*Host[[:space:]]+\*'; then
    echo "INFO|ssh.wildcard|ssh config has a wildcard Host block; review which hosts inherit forwarding options"
  fi
}

# ------------------------------------------------------------------ self-test
assert_eq() {
  local name="$1" got="$2" want="$3"
  if [ "$got" = "$want" ]; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1))
    printf 'FAIL %s: got [%s] want [%s]\n' "$name" "$got" "$want"
  fi
}

assert_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;;
    *) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: missing [%s]\n' "$name" "$needle" ;;
  esac
}

run_self_test() {
  local out

  out="$(classify_workflow_text $'on: pull_request_target\njobs:\n  x: {}')"
  assert_contains "pr-target" "$out" "workflow.pull_request_target"

  out="$(classify_workflow_text $'permissions: write-all\non: push')"
  assert_contains "write-all" "$out" "workflow.permissions"

  out="$(classify_workflow_text $'on:\n  push:\n    tags:\n      - "release/*"\njobs:\n  deploy:\n    steps:\n      - run: echo ${{ secrets.APP_KEY }}')"
  assert_contains "tag-secrets" "$out" "workflow.tag_secrets"

  out="$(classify_workflow_text $'on:\n  release:\n    types: [published]\njobs:\n  x:\n    steps:\n      - run: echo hi')"
  assert_contains "release-trigger" "$out" "workflow.tag_trigger"

  out="$(classify_workflow_text $'on: push\njobs:\n  x:\n    environment: prod\n    steps:\n      - run: echo ${{ secrets.X }}')"
  assert_contains "env-gate" "$out" "workflow.environment"
  assert_eq "env-gate-no-tag" "$(printf '%s' "$out" | grep -c 'tag_secrets')" "0"

  out="$(classify_workflow_text $'jobs:\n  x:\n    steps:\n      - run: echo ${{ secrets.X }} | base64')"
  assert_contains "secret-print" "$out" "workflow.secret_print"

  out="$(classify_workflow_text $'on: push\npermissions:\n  contents: read\njobs:\n  t:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n      - run: npm test')"
  assert_eq "clean-workflow" "$out" ""

  out="$(classify_private_material 'deploy.txt' '-----BEGIN OPENSSH PRIVATE KEY-----')"
  assert_contains "pem-block" "$out" "secret.private_key"

  out="$(classify_private_material 'id_rsa' 'not a key')"
  assert_contains "key-file" "$out" "secret.key_file"

  out="$(classify_private_material 'config.env' 'token=ghp_abcdefghijklmnopqrstuvwx123456')"
  assert_contains "token-like" "$out" "secret.token_like"

  out="$(classify_private_material 'readme.md' 'hello world')"
  assert_eq "clean-file" "$out" ""

  out="$(classify_ssh_config $'Host prod\n  RemoteForward 9000 localhost:22\n')"
  assert_contains "ssh-pivot" "$out" "ssh.pivot"

  out="$(classify_ssh_config $'Host prod\n  HostName 10.0.0.1\n  User deploy\n')"
  assert_eq "clean-ssh" "$out" ""

  out="$(classify_ssh_config $'Host *\n  ForwardAgent yes\n')"
  assert_contains "ssh-agent" "$out" "ssh.pivot"
  assert_contains "ssh-wildcard" "$out" "ssh.wildcard"

  # end-to-end fixture in a temp directory
  local tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t ds85)"
  mkdir -p "$tmp/.github/workflows"
  printf 'on:\n  push:\n    tags: ["release/*"]\npermissions: write-all\njobs:\n  deploy:\n    steps:\n      - run: echo ${{ secrets.TOKEN }}\n' > "$tmp/.github/workflows/deploy.yml"
  printf 'on: pull_request_target\njobs:\n  x:\n    steps:\n      - run: echo hi\n' > "$tmp/.github/workflows/pr.yml"
  printf '%s\n' '-----BEGIN RSA PRIVATE KEY-----' > "$tmp/id_rsa"
  printf '%s\n' 'safe' > "$tmp/README.md"

  local sub rc
  sub="$(HOME="$tmp" bash "$0" --dir "$tmp" --json 2>/dev/null)"
  rc=$?
  assert_eq "fixture-exit" "$rc" "1"
  assert_contains "fixture-pem" "$sub" "secret.private_key"
  assert_contains "fixture-tag" "$sub" "workflow.tag_secrets"
  assert_contains "fixture-prt" "$sub" "workflow.pull_request_target"

  # JSON must be one line and balanced
  assert_eq "fixture-json-lines" "$(printf '%s\n' "$sub" | wc -l | tr -d ' ')" "1"
  if printf '%s' "$sub" | python3 -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL fixture-json: invalid JSON"
  fi

  # clean fixture
  local tmp2
  tmp2="$(mktemp -d 2>/dev/null || mktemp -d -t ds85b)"
  mkdir -p "$tmp2/.github/workflows"
  printf 'on: push\npermissions:\n  contents: read\njobs:\n  t:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n' > "$tmp2/.github/workflows/ci.yml"
  printf 'hello\n' > "$tmp2/README.md"
  HOME="$tmp2" bash "$0" --dir "$tmp2" --json >/dev/null 2>&1
  assert_eq "clean-exit" "$?" "0"

  rm -rf "$tmp" "$tmp2"

  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ live checks
if [ ! -d "$DIR" ]; then
  echo "not a directory: $DIR" >&2
  exit 2
fi

# 1) local SSH config and keys (home directory; read-only)
SSH_DIR="${HOME:-}/.ssh"
if [ -n "${HOME:-}" ] && [ -d "$SSH_DIR" ]; then
  if [ -f "$SSH_DIR/config" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      case "$line" in
        WARN\|*) record WARN "ssh.config" "${line#WARN|}" ;;
      esac
    done < <(classify_ssh_config "$(cat "$SSH_DIR/config")")
  else
    record INFO "ssh.config" "no ~/.ssh/config"
  fi
  if ls "$SSH_DIR" 2>/dev/null | grep -Eq '^(id_rsa|id_dsa|id_ecdsa|id_ed25519)$'; then
    record INFO "ssh.keys" "private keys exist in ~/.ssh (normal for a developer PC; never mount into task VMs)"
  fi
  if [ -f "$SSH_DIR/config" ] && grep -Eiq '^[[:space:]]*Include[[:space:]]' "$SSH_DIR/config"; then
    record INFO "ssh.include" "ssh config uses Include; review included files for forwarding options"
  fi
else
  record INFO "ssh.config" "no ~/.ssh directory in this environment"
fi

# 2) repository checks
if git -C "$DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  remote_url="$(git -C "$DIR" config --get remote.origin.url 2>/dev/null || true)"
  case "$remote_url" in
    git@*|ssh://*) record INFO "git.remote" "origin uses SSH ($remote_url); prefer HTTPS + short-lived token for CI" ;;
    https://*) record INFO "git.remote" "origin uses HTTPS" ;;
    "") record INFO "git.remote" "no origin remote configured" ;;
    *) record INFO "git.remote" "origin: $remote_url" ;;
  esac
else
  record INFO "repo" "$DIR is not a git work tree; scanning files and workflows only"
fi

# committed private material in working files (limited)
while IFS= read -r f; do
  [ -n "$f" ] || continue
  size="$(wc -c < "$f" 2>/dev/null | tr -d ' ')"
  [ -n "$size" ] || continue
  [ "$size" -gt 400000 ] && continue
  if grep -Iq . "$f" 2>/dev/null; then
    while IFS= read -r hit; do
      [ -n "$hit" ] || continue
      record WARN "repo.secret_file" "${hit#WARN|}"
    done < <(classify_private_material "$f" "$(head -c 400000 "$f")")
  fi
done < <(find "$DIR" -maxdepth 4 -type f \
    \( -name 'id_rsa' -o -name 'id_dsa' -o -name 'id_ecdsa' -o -name 'id_ed25519' \
       -o -name '*.pem' -o -name '*.key' -o -name '*.p12' -o -name '*.pfx' \
       -o -name '.env' -o -name '.env.*' -o -name '*.env' \) \
    -not -path '*/.git/*' -not -path '*/node_modules/*' 2>/dev/null)

# workflow checks
wf_count=0
if [ -d "$DIR/.github/workflows" ]; then
  while IFS= read -r wf; do
    [ -n "$wf" ] || continue
    wf_count=$((wf_count + 1))
    rel="${wf#$DIR/}"
    while IFS= read -r hit; do
      [ -n "$hit" ] || continue
      level="${hit%%|*}"
      rest="${hit#*|}"
      check="${rest%%|*}"
      detail="${rest#*|}"
      record "$level" "$check" "$rel: $detail"
    done < <(classify_workflow_text "$(cat "$wf")")
  done < <(find "$DIR/.github/workflows" -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null | sort)
fi
if [ "$wf_count" -eq 0 ]; then
  record INFO "workflow.scan" "no .github/workflows files under $DIR"
fi

if git -C "$DIR" symbolic-ref --quiet --short HEAD >/dev/null 2>&1; then
  branch="$(git -C "$DIR" symbolic-ref --short HEAD 2>/dev/null || true)"
  record INFO "git.branch" "current branch: $branch"
fi

# 3) remote verification hints (not executed)
if [ "$JSON" -eq 0 ] && [ "$QUIET" -eq 0 ]; then
  cat <<'HINTS'

-- 원격 GitHub 규칙 확인 (읽기 전용, 직접 실행) --
gh auth status
gh api repos/{owner}/{repo}/rulesets
gh api orgs/{org}/rulesets
gh api repos/{owner}/{repo}/actions/permissions
gh api repos/{owner}/{repo}/environments
# 릴리스 태그·브랜치 보호: Settings > Rules > Rulesets에서 태그 패턴(release/*)과 PR 필수 승인 확인
# 시크릿은 Environments(required reviewers) 안에만 두고, 브랜치 보호 밖 워크플로가 읽지 못하게 할 것
HINTS
fi

if [ "$JSON" -eq 1 ]; then
  printf '{"warnings":%d,"infos":%d,"findings":[%s]}\n' "$WARNS" "$INFOS" "$JSON_ITEMS"
  rc=0
  [ "$FINDINGS" -gt 0 ] && rc=1
  exit "$rc"
fi

printf '\nsummary: warnings=%d infos=%d\n' "$WARNS" "$INFOS"
if [ "$FINDINGS" -gt 0 ]; then
  exit 1
fi
exit 0
