#!/usr/bin/env bash
# check_docker_supply_chain.sh — Docker Hub 2026 supply-chain & OIDC check (read-only)
#
# 86편 「Docker Hub 2026」 (Security Metadata · Sandbox Kits · GitHub Actions OIDC)
# - .github/workflows에서 Docker Hub 로그인 방식(PAT/OAT 장기 토큰 vs OIDC 단기 토큰),
#   cosign verify 유무·다이제스트 검증 여부, 위험한 워크플로 설정을 점검한다.
# - 로컬 Docker 이미지 태그(:latest)와 Docker Sandboxes 자격증명 바인딩(~/.config/sbx/credentials.yaml)도 읽기만 한다.
# - 아무것도 수정하지 않는다. Docker Hub 조직 설정(public 리포 차단·네임스페이스 접근)은 출력되는 확인 절차로 직접 본다.
#
# 사용법:
#   bash check_docker_supply_chain.sh [--dir PATH] [--json]
#   bash check_docker_supply_chain.sh --self-test
#
# 종료 코드: 0 = 위험 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

DIR="."
JSON=0
SELF_TEST=0
QUIET=0

usage() {
  sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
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

  local has_docker_login=0 has_oidc=0 has_password=0 has_cosign=0 has_push=0
  if printf '%s' "$low" | grep -Eq 'docker/login-action|docker login'; then
    has_docker_login=1
  fi
  if printf '%s' "$low" | grep -q 'dockerhub_oidc_connectionid'; then
    has_oidc=1
  fi
  if printf '%s' "$low" | grep -Eq '(password|token|pat|oat)[[:space:]]*:[[:space:]]*\$?\{\{[[:space:]]*secrets\.|secrets\.dockerhub_(token|password|pat|oat)'; then
    has_password=1
  fi
  if printf '%s' "$low" | grep -Eq 'cosign[[:space:]]+(verify|verify-attestation)'; then
    has_cosign=1
  fi
  if printf '%s' "$low" | grep -Eq 'docker[[:space:]]+push|docker/build-push-action|docker/bake-action'; then
    has_push=1
  fi

  if [ "$has_docker_login" -eq 1 ]; then
    if [ "$has_password" -eq 1 ]; then
      echo "WARN|docker.long_lived_token|Docker Hub login uses a stored password/PAT/OAT secret; prefer GitHub Actions OIDC short-lived tokens"
    fi
    if [ "$has_oidc" -eq 1 ]; then
      echo "INFO|docker.oidc_login|OIDC connection env (DOCKERHUB_OIDC_CONNECTIONID) found"
      if ! printf '%s' "$low" | grep -Eq 'id-token:[[:space:]]*write'; then
        echo "WARN|docker.oidc_missing_id_token|OIDC login needs permissions: id-token: write in this workflow/job"
      fi
      if printf '%s' "$low" | grep -Eq 'docker/login-action@v[123]([^0-9.]|$)'; then
        echo "WARN|docker.login_action_version|OIDC requires docker/login-action v4.5.0 or later"
      fi
      if printf '%s' "$low" | grep -Eq 'username:[[:space:]]*\$?\{\{[[:space:]]*secrets\.'; then
        echo "WARN|docker.oidc_personal_username|OIDC username must be the Docker organization namespace, not a personal account secret"
      fi
    fi
  fi

  if [ "$has_cosign" -eq 1 ]; then
    echo "INFO|docker.cosign_verify|cosign verification step found"
    if ! printf '%s' "$low" | grep -Eq 'cosign[[:space:]]+(verify|verify-attestation)[^\n]*@sha256:'; then
      echo "WARN|docker.cosign_tag_not_digest|cosign verify target does not pin @sha256:<digest>; a mutable tag can change after verification"
    fi
  fi
  if [ "$has_push" -eq 1 ] && [ "$has_cosign" -eq 0 ]; then
    echo "WARN|docker.no_cosign_verify|workflow pushes/builds images without a cosign verify step"
  fi
  if printf '%s' "$low" | grep -Eq 'docker[[:space:]]+pull' && [ "$has_cosign" -eq 0 ]; then
    echo "WARN|docker.no_cosign_verify|workflow pulls Docker images without a cosign verify step"
  fi

  # secret printed or encoded into logs (same pattern as the 85 check)
  if printf '%s' "$low" | grep -Eq 'echo .*secrets\.|tojson\(secrets|base64' && printf '%s' "$low" | grep -q 'secrets\.'; then
    echo "WARN|workflow.secret_print|workflow may print or encode secrets into logs"
  fi

  if [ "$has_docker_login" -eq 0 ] && [ "$has_cosign" -eq 0 ] && ! printf '%s' "$low" | grep -Eq 'docker[[:space:]]+(push|pull)|docker/build-push-action'; then
    echo "INFO|workflow.no_docker|no Docker Hub login/build/pull step in this workflow"
  fi
}

# classify_images_list TEXT
# TEXT is one "repo:tag" per line (docker images --format '{{.Repository}}:{{.Tag}}')
classify_images_list() {
  local text="$1"
  local n=0 latest=0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    n=$((n + 1))
    case "$line" in
      *:latest) latest=$((latest + 1)) ;;
    esac
  done <<EOF
$text
EOF
  if [ "$n" -gt 0 ]; then
    echo "INFO|docker.images|$n local image reference(s) found (read-only)"
  fi
  if [ "$latest" -gt 0 ]; then
    echo "WARN|docker.mutable_tag|$latest local image reference(s) use :latest; pin @sha256:<digest> in CI and deployments"
  fi
}

# classify_sbx_bindings TEXT
# TEXT is ~/.config/sbx/credentials.yaml content
classify_sbx_bindings() {
  local text="$1"
  if printf '%s' "$text" | grep -Eq '^[[:space:]]*(anthropic|openai|github|google|groq|mistral|copilot|cursor|devin|droid|nebius|openrouter|xai)[[:space:]]*:'; then
    echo "WARN|sbx.credential_bindings|credential binding(s) exist for a service; review third-party kit bindings (CVE-2026-136998 fixed in Docker Sandboxes v0.55.0)"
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

assert_not_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: unexpected [%s]\n' "$name" "$needle" ;;
    *) TEST_PASS=$((TEST_PASS + 1)) ;;
  esac
}

run_self_test() {
  local out

  # 1. OIDC login + digest cosign verify (clean)
  out="$(classify_workflow_text $'on: push\npermissions:\n  contents: read\n  id-token: write\njobs:\n  build:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: docker/login-action@v4\n        with:\n          username: myorg\n        env:\n          DOCKERHUB_OIDC_CONNECTIONID: abc123\n      - run: cosign verify myorg/app@sha256:4f7c9e --certificate-identity x --certificate-oidc-issuer y\n      - uses: docker/build-push-action@v6')"
  assert_contains "oidc-login" "$out" "docker.oidc_login"
  assert_contains "oidc-cosign" "$out" "docker.cosign_verify"
  assert_not_contains "oidc-clean-warn" "$out" "WARN|"

  # 2. long-lived PAT/OAT secret
  out="$(classify_workflow_text $'steps:\n  - uses: docker/login-action@v3\n    with:\n      username: ${{ secrets.DOCKERHUB_USERNAME }}\n      password: ${{ secrets.DOCKERHUB_TOKEN }}')"
  assert_contains "pat-warn" "$out" "docker.long_lived_token"

  # 3. OIDC without id-token: write
  out="$(classify_workflow_text $'permissions:\n  contents: read\nsteps:\n  - uses: docker/login-action@v4\n    env:\n      DOCKERHUB_OIDC_CONNECTIONID: abc')"
  assert_contains "oidc-idtoken" "$out" "docker.oidc_missing_id_token"

  # 4. OIDC with old login-action major
  out="$(classify_workflow_text $'permissions:\n  id-token: write\nsteps:\n  - uses: docker/login-action@v3\n    env:\n      DOCKERHUB_OIDC_CONNECTIONID: abc')"
  assert_contains "oidc-version" "$out" "docker.login_action_version"

  # 5. OIDC with personal username secret
  out="$(classify_workflow_text $'permissions:\n  id-token: write\nsteps:\n  - uses: docker/login-action@v4\n    with:\n      username: ${{ secrets.MY_DOCKER_USER }}\n    env:\n      DOCKERHUB_OIDC_CONNECTIONID: abc')"
  assert_contains "oidc-personal" "$out" "docker.oidc_personal_username"

  # 6. push without cosign verify
  out="$(classify_workflow_text $'steps:\n  - uses: docker/build-push-action@v6\n    with:\n      push: true')"
  assert_contains "no-verify" "$out" "docker.no_cosign_verify"

  # 7. cosign verify by tag, not digest
  out="$(classify_workflow_text $'steps:\n  - run: cosign verify myorg/app:latest --key k.pub')"
  assert_contains "tag-not-digest" "$out" "docker.cosign_tag_not_digest"

  # 8. pull without verify
  out="$(classify_workflow_text $'steps:\n  - run: docker pull myorg/app@sha256:abc')"
  assert_contains "pull-no-verify" "$out" "docker.no_cosign_verify"

  # 9. generic workflow risks
  out="$(classify_workflow_text $'on: pull_request_target\npermissions: write-all\njobs:\n  x: {}')"
  assert_contains "prt" "$out" "workflow.pull_request_target"
  assert_contains "writeall" "$out" "workflow.permissions"

  # 10. secret printed
  out="$(classify_workflow_text $'jobs:\n  x:\n    steps:\n      - run: echo ${{ secrets.TOKEN }} | base64')"
  assert_contains "secret-print" "$out" "workflow.secret_print"

  # 11. clean generic workflow
  out="$(classify_workflow_text $'on: push\npermissions:\n  contents: read\njobs:\n  t:\n    steps:\n      - uses: actions/checkout@v4\n      - run: npm test')"
  assert_contains "no-docker-info" "$out" "workflow.no_docker"
  assert_not_contains "clean-warn" "$out" "WARN|"

  # 12. local images classifier
  out="$(classify_images_list $'nginx:latest\nmyorg/app:1.2.3')"
  assert_contains "images-count" "$out" "docker.images"
  assert_contains "images-latest" "$out" "docker.mutable_tag"
  out="$(classify_images_list $'myorg/app@sha256:abc\nmyorg/app:1.2.3')"
  assert_not_contains "images-pinned" "$out" "docker.mutable_tag"

  # 13. sbx credential binding classifier
  out="$(classify_sbx_bindings $'anthropic:\n  apiKey:\n    domains:\n    - api.anthropic.com\n')"
  assert_contains "sbx-bindings" "$out" "sbx.credential_bindings"
  out="$(classify_sbx_bindings $'# empty\n')"
  assert_eq "sbx-empty" "$out" ""

  # end-to-end fixture in a temp directory
  local tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t ds86)"
  mkdir -p "$tmp/.github/workflows" "$tmp/home/.config/sbx"
  printf 'on: push\npermissions:\n  contents: read\n  id-token: write\njobs:\n  build:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: docker/login-action@v4\n        with:\n          username: myorg\n        env:\n          DOCKERHUB_OIDC_CONNECTIONID: abc123\n      - run: cosign verify myorg/app@sha256:4f7c9e --certificate-identity x --certificate-oidc-issuer y\n      - uses: docker/build-push-action@v6\n        with:\n          push: true\n' > "$tmp/.github/workflows/ci.yml"
  printf 'on: push\njobs:\n  x:\n    steps:\n      - uses: docker/login-action@v3\n        with:\n          username: ${{ secrets.DOCKERHUB_USERNAME }}\n          password: ${{ secrets.DOCKERHUB_TOKEN }}\n      - run: docker push myorg/app:latest\n' > "$tmp/.github/workflows/legacy.yml"
  printf 'anthropic:\n  apiKey:\n    domains:\n    - api.anthropic.com\n' > "$tmp/home/.config/sbx/credentials.yaml"

  local sub rc
  sub="$(HOME="$tmp/home" PATH="/usr/bin:/bin" bash "$0" --dir "$tmp" --json 2>/dev/null)"
  rc=$?
  assert_eq "fixture-exit" "$rc" "1"
  assert_contains "fixture-oidc" "$sub" "docker.oidc_login"
  assert_contains "fixture-pat" "$sub" "docker.long_lived_token"
  assert_contains "fixture-sbx" "$sub" "sbx.credential_bindings"
  assert_contains "fixture-push" "$sub" "docker.no_cosign_verify"

  # JSON must be one line and valid
  assert_eq "fixture-json-lines" "$(printf '%s\n' "$sub" | wc -l | tr -d ' ')" "1"
  if printf '%s' "$sub" | python3 -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL fixture-json: invalid JSON"
  fi

  # clean fixture
  local tmp2
  tmp2="$(mktemp -d 2>/dev/null || mktemp -d -t ds86b)"
  mkdir -p "$tmp2/.github/workflows" "$tmp2/home"
  printf 'on: push\npermissions:\n  contents: read\n  id-token: write\njobs:\n  build:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: docker/login-action@v4\n        with:\n          username: myorg\n        env:\n          DOCKERHUB_OIDC_CONNECTIONID: abc123\n      - run: cosign verify myorg/app@sha256:4f7c9e --certificate-identity x --certificate-oidc-issuer y\n      - uses: docker/build-push-action@v6\n        with:\n          push: true\n' > "$tmp2/.github/workflows/ci.yml"
  HOME="$tmp2/home" PATH="/usr/bin:/bin" bash "$0" --dir "$tmp2" --json >/dev/null 2>&1
  assert_eq "clean-exit" "$?" "0"

  # docker stub with :latest -> WARN
  local tmp3
  tmp3="$(mktemp -d 2>/dev/null || mktemp -d -t ds86c)"
  mkdir -p "$tmp3/.github/workflows" "$tmp3/home" "$tmp3/bin"
  printf '#!/usr/bin/env bash\nif [ "$1" = "images" ]; then echo "nginx:latest"; echo "myorg/app:1.2.3"; fi\n' > "$tmp3/bin/docker"
  chmod +x "$tmp3/bin/docker"
  printf 'on: push\njobs:\n  t:\n    steps:\n      - run: echo hi\n' > "$tmp3/.github/workflows/ci.yml"
  sub="$(HOME="$tmp3/home" PATH="$tmp3/bin:/usr/bin:/bin" bash "$0" --dir "$tmp3" --json 2>/dev/null)"
  assert_contains "docker-latest" "$sub" "docker.mutable_tag"

  rm -rf "$tmp" "$tmp2" "$tmp3"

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

# 1) workflow checks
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

# 2) local Docker images (read-only; never pulls)
if command -v docker >/dev/null 2>&1; then
  img_list="$(docker images --format '{{.Repository}}:{{.Tag}}' 2>/dev/null || true)"
  if [ -n "$img_list" ]; then
    while IFS= read -r hit; do
      [ -n "$hit" ] || continue
      level="${hit%%|*}"
      rest="${hit#*|}"
      check="${rest%%|*}"
      detail="${rest#*|}"
      record "$level" "$check" "$detail"
    done < <(classify_images_list "$img_list")
  else
    record INFO "docker.images" "no local images returned by docker images"
  fi
else
  record INFO "docker.cli" "docker CLI not found; skipped local image tag check"
fi

# 3) cosign presence
if command -v cosign >/dev/null 2>&1; then
  record INFO "cosign.cli" "cosign found: $(cosign version 2>/dev/null | awk '/GitVersion/ {print $2; exit}' || echo present)"
else
  record INFO "cosign.cli" "cosign CLI not found; install from sigstore/cosign before pipeline verification"
fi

# 4) Docker Sandboxes kit credential bindings (read-only)
SBX_CRED="${HOME:-}/.config/sbx/credentials.yaml"
if [ -n "${HOME:-}" ] && [ -f "$SBX_CRED" ]; then
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    level="${hit%%|*}"
    rest="${hit#*|}"
    check="${rest%%|*}"
    detail="${rest#*|}"
    record "$level" "$check" "$detail"
  done < <(classify_sbx_bindings "$(cat "$SBX_CRED")")
else
  record INFO "sbx.credential_bindings" "no ~/.config/sbx/credentials.yaml (no Docker Sandboxes kit bindings on this host)"
fi

# 5) manual checks (not executed)
if [ "$JSON" -eq 0 ] && [ "$QUIET" -eq 0 ]; then
  cat <<'HINTS'

-- Docker Hub 조직 설정 확인 (브라우저, 관리자) --
1. OIDC connections: Docker Home > Identity & auth > OIDC connections
   - Team/Business/DHI/DSOS 조직만, GitHub Actions만 지원(GHEC/GHES 미지원)
   - ruleset의 sub 조건(repo·branch)을 좁게, 확인 후 기존 PAT/OAT는 GitHub secrets에서 삭제
2. Settings > Default privacy: Disable public repositories (Business, 기존 public은 그대로)
3. Docker Desktop > Namespace access: 개인 네임스페이스 push·새 리포 생성 차단 (Business)
4. Security metadata 탭의 뱃지는 표시일 뿐: 배포 전 cosign verify 결과를 기준으로 허용할 것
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
