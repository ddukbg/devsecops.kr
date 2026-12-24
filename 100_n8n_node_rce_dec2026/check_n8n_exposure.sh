#!/usr/bin/env bash
# check_n8n_exposure.sh — n8n version & NODES_EXCLUDE exposure check (read-only)
#
# 100편 「n8n 2026-12-23 격주 보안 업데이트 — 노드 3개(Code·Onfleet·Edit Image)로 호스트 코드 실행」
# - 2026-12-23 공개된 n8n 보안 업데이트 7건(High 5 · Medium 2) 중, 워크플로를 만들 수 있는 멤버가
#   Code 노드(GHSA-2mww-g3mx-q2gq) · Onfleet 노드(GHSA-74cg-w924-5fhq) · Edit Image 노드(GHSA-grmv-q83v-hvpr)로
#   n8n 프로세스 권한의 호스트 코드 실행(및 인스턴스 암호화 키 읽기)에 도달하는 3건이 핵심이다.
# - 패치: v1 1.123.112 · v2 2.50.19 · v3 stable 3.7.5 · v3 beta 3.8.1. n8n Cloud는 자동 패치.
#   n8n Cloud가 아닌 셀프 호스팅(Docker·npm)이면서 고정 버전 아래면 영향.
# - 이 스크립트는 로컬 docker-compose·Dockerfile·package.json·.env·YAML(k8s 등) 파일과 프로세스 환경변수
#   NODES_EXCLUDE를 읽기만 한다. 아무것도 실행·수정·전송하지 않고 Docker 데몬·외부 네트워크를 호출하지 않는다.
#
# 검사 항목 (WARN = 사람이 확인):
#   (1) n8n_version_vulnerable        — n8n 버전이 고정 버전 미만 (v1 < 1.123.112 · v2 < 2.50.19 · v3 < 3.7.5, 3.8.x < 3.8.1)
#   (2) nodes_exclude_missing         — n8n을 찾았는데 NODES_EXCLUDE 설정이 없음
#   (3) nodes_exclude_partial         — NODES_EXCLUDE에 code·onfleet·notion·editImage 중 빠진 노드가 있음
#   (4) nodes_exclude_defaults_replaced — NODES_EXCLUDE가 기본 차단 목록(executeCommand·localFileTrigger)을 대체함
#   INFO: n8n_version_patched · nodes_exclude_ok · nodes_exclude_defaults_kept · n8n_image_untagged ·
#         n8n_npm_spec_unpinned · n8n_version_unknown_branch · nodes_exclude_process_env · no_n8n_found · scan.files
#
# 사용법:
#   bash check_n8n_exposure.sh
#   bash check_n8n_exposure.sh --dir ./infra --dir ./n8n
#   bash check_n8n_exposure.sh --dir . --json
#   bash check_n8n_exposure.sh --self-test
#
# 종료 코드: 0 = WARN 없음(INFO만), 1 = WARN 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
DIRS=()
HAVE_DIR_ARG=0

usage() {
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); HAVE_DIR_ARG=1; [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
FOUND_N8N=0
EXCLUDE_SEEN=0
declare -A EXCLUDED=()
declare -A SEEN=()
declare -A PROCESS_EXCLUDED=()
TEST_PASS=0
TEST_FAIL=0

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '
}

record() {
  local level="$1" check="$2" detail="$3"
  local key="${level}|${check}|${detail}"
  if [ -n "${SEEN[$key]:-}" ]; then return 0; fi
  SEEN[$key]=1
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
      printf '[%-4s] %-28s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

# ------------------------------------------------------------------ helpers
# version less-than: ver_lt 2.50.18 2.50.19 -> true ; same -> false
ver_lt() {
  local a="$1" b="$2" first
  [ "$a" = "$b" ] && return 1
  first="$(printf '%s\n%s\n' "$a" "$b" | sort -V | head -n 1)"
  [ "$first" = "$a" ]
}

clean_ver() {
  printf '%s' "$1" | sed -E 's/^[vV]//; s/^[~^<>=[:space:]]+//; s/[^0-9.].*$//'
}

is_numeric_ver() {
  case "$1" in
    [0-9]*.[0-9]*) return 0 ;;
    *) return 1 ;;
  esac
}

# evaluate an n8n version against the 2026-12-23 fixed versions
eval_version() {
  local where="$1" ver="$2" major thr
  major="${ver%%.*}"
  case "$major" in
    1) thr="1.123.112" ;;
    2) thr="2.50.19" ;;
    3)
      if ver_lt "$ver" "3.8.0"; then thr="3.7.5"; else thr="3.8.1"; fi
      ;;
    *)
      record INFO n8n_version_unknown_branch "$where: n8n ${ver} — 이 스크립트 기준(1·2·3) 밖 · GHSA 권고 패치 버전을 직접 확인"
      return 0
      ;;
  esac
  if ver_lt "$ver" "$thr"; then
    record WARN n8n_version_vulnerable "$where: n8n ${ver} < ${thr} — 2026-12-23 보안 업데이트 영향 버전 (업그레이드 또는 NODES_EXCLUDE)"
  else
    record INFO n8n_version_patched "$where: n8n ${ver} (고정 ${thr} 이상)"
  fi
}

# scan one file
scan_file() {
  local f="$1" hit ln match tag ver hit2 m spec line
  local -a hits=()

  while IFS= read -r hit; do [ -n "$hit" ] && hits+=("$hit"); done < <(grep -n -o -E '(docker\.n8n\.io/n8nio/n8n|n8nio/n8n)(:[A-Za-z0-9._-]+)?' "$f" 2>/dev/null)
  for hit in "${hits[@]:-}"; do
    [ -n "$hit" ] || continue
    ln="${hit%%:*}"
    match="${hit#*:}"
    FOUND_N8N=1
    tag=""
    case "$match" in
      *:* | */*:*) tag="${match##*:}" ;;
    esac
    # image name without tag: "n8nio/n8n" has no colon after the last slash
    if [ "${match##*/}" = "${match##*/}" ] && [ -z "$tag" ]; then :; fi
    case "$match" in
      *n8nio/n8n:*) tag="${match##*n8nio/n8n:}" ;;
      *) tag="" ;;
    esac
    if [ -z "$tag" ]; then
      record INFO n8n_image_untagged "${f}:${ln}: n8n 이미지 태그 없음 또는 다이제스트 고정 — 실제 버전 확인 필요"
      continue
    fi
    case "$tag" in
      latest|next|nightly|nightly-*|edge|stable|beta|rc)
        record INFO n8n_image_untagged "${f}:${ln}: n8n 이미지 태그 '${tag}' — 실제 설치 버전 확인 필요"
        ;;
      *)
        ver="$(clean_ver "$tag")"
        if is_numeric_ver "$ver"; then
          eval_version "${f}:${ln}" "$ver"
        else
          record INFO n8n_image_untagged "${f}:${ln}: n8n 이미지 태그 '${tag}' 해석 불가 — 실제 버전 확인 필요"
        fi
        ;;
    esac
  done

  # package.json dependency "n8n": "^2.50.15"
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    ln="${hit%%:*}"
    m="${hit#*:}"
    FOUND_N8N=1
    spec="$(printf '%s' "$m" | sed -E 's/.*:[[:space:]]*"([^"]*)"$/\1/')"
    case "$spec" in
      [0-9]*|[~^v]*)
        ver="$(clean_ver "$spec")"
        if is_numeric_ver "$ver"; then
          eval_version "${f}:${ln}" "$ver"
        else
          record INFO n8n_npm_spec_unpinned "${f}:${ln}: package.json n8n spec '${spec}' — 실제 설치 버전 확인 필요"
        fi
        ;;
      *)
        record INFO n8n_npm_spec_unpinned "${f}:${ln}: package.json n8n spec '${spec}' — 실제 설치 버전 확인 필요"
        ;;
    esac
  done < <(grep -n -o -E '"n8n"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" 2>/dev/null)

  # npm-style pin: n8n@2.50.18 (Dockerfile RUN npm install -g n8n@x, compose command, scripts)
  while IFS= read -r hit2; do
    [ -n "$hit2" ] || continue
    case "$hit2" in
      *n8nio/n8n@*) continue ;;
    esac
    ln="${hit2%%:*}"
    m="${hit2#*:}"
    ver="$(clean_ver "${m#*n8n@}")"
    [ -n "$ver" ] || continue
    FOUND_N8N=1
    if is_numeric_ver "$ver"; then
      eval_version "${f}:${ln}" "$ver"
    fi
  done < <(grep -n -o -E '(^|[^A-Za-z0-9_/-])n8n@[0-9][0-9A-Za-z._-]*' "$f" 2>/dev/null | sed -E 's/(^|.*[^A-Za-z0-9_\/-])n8n@/n8n@/' | sed -E 's/^([0-9]+:).*n8n@/\1n8n@/')

  # N8N_VERSION= / N8N_VERSION:
  while IFS= read -r hit2; do
    [ -n "$hit2" ] || continue
    ln="${hit2%%:*}"
    m="${hit2#*:}"
    ver="$(printf '%s' "$m" | grep -o -E '[0-9]+(\.[0-9]+)+' | head -n 1)"
    [ -n "$ver" ] || continue
    FOUND_N8N=1
    eval_version "${f}:${ln}" "$ver"
  done < <(grep -n -o -E 'N8N_VERSION[[:space:]]*[=:][[:space:]]*.{0,3}[0-9]+(\.[0-9]+)+' "$f" 2>/dev/null)

  # NODES_EXCLUDE: record node ids near the first assignment in this file
  if grep -q 'NODES_EXCLUDE' "$f" 2>/dev/null; then
    EXCLUDE_SEEN=1
    ln="$(grep -n -m1 'NODES_EXCLUDE' "$f" | cut -d: -f1)"
    while IFS= read -r line; do
      while IFS= read -r m; do
        [ -n "$m" ] && EXCLUDED["$m"]=1
      done < <(printf '%s' "$line" | grep -o -E 'n8n-nodes-base\.[A-Za-z0-9_]+' 2>/dev/null)
    done < <(sed -n "${ln},$((ln + 8))p" "$f" 2>/dev/null)
  fi
}

# process environment NODES_EXCLUDE
scan_process_env() {
  local m
  if [ -n "${NODES_EXCLUDE:-}" ]; then
    EXCLUDE_SEEN=1
    while IFS= read -r m; do
      [ -n "$m" ] && EXCLUDED["$m"]=1 && PROCESS_EXCLUDED["$m"]=1
    done < <(printf '%s' "$NODES_EXCLUDE" | grep -o -E 'n8n-nodes-base\.[A-Za-z0-9_]+' 2>/dev/null)
    if [ "${#PROCESS_EXCLUDED[@]}" -gt 0 ]; then
      record INFO nodes_exclude_process_env "프로세스 환경변수 NODES_EXCLUDE에서 노드 ${#PROCESS_EXCLUDED[@]}개 감지"
    fi
  fi
}

verdict_exclude() {
  local missing="" node defs_ok=0
  if [ "$FOUND_N8N" -eq 0 ]; then
    record INFO no_n8n_found "스캔한 파일에서 n8n 배포 설정을 찾지 못했습니다"
    return 0
  fi
  if [ "$EXCLUDE_SEEN" -eq 0 ]; then
    record WARN nodes_exclude_missing "NODES_EXCLUDE 설정 없음 — code·onfleet·notion·editImage가 모두 사용 가능 (임시 완화: 이 4개를 NODES_EXCLUDE에 추가)"
    return 0
  fi
  for node in code onfleet notion editImage; do
    if [ -z "${EXCLUDED[n8n-nodes-base.${node}]:-}" ]; then
      missing="${missing:+$missing, }${node}"
    fi
  done
  if [ -n "$missing" ]; then
    record WARN nodes_exclude_partial "NODES_EXCLUDE에 없는 노드: ${missing} — 2026-12-23 3건 RCE 관련 노드(code·onfleet·notion·editImage)를 추가하세요"
  else
    record INFO nodes_exclude_ok "NODES_EXCLUDE에 n8n-nodes-base.code·onfleet·notion·editImage 모두 포함"
  fi
  if [ -n "${EXCLUDED[n8n-nodes-base.executeCommand]:-}" ] || [ -n "${EXCLUDED[n8n-nodes-base.localFileTrigger]:-}" ]; then
    defs_ok=1
  fi
  if [ "$defs_ok" -eq 0 ]; then
    record WARN nodes_exclude_defaults_replaced "NODES_EXCLUDE가 기본 차단 목록(executeCommand·localFileTrigger)을 대체함 — 유지하려면 배열에 함께 넣으세요 (n8n Docs)"
  else
    record INFO nodes_exclude_defaults_kept "NODES_EXCLUDE에 기본 차단 노드(executeCommand·localFileTrigger) 유지됨"
  fi
}

# ------------------------------------------------------------------ self-test
assert_eq() { local name="$1" got="$2" want="$3"; if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: got [$got] want [$want]"; fi; }
assert_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: missing [$needle]" ;; esac; }
assert_not_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: unexpected [$needle]" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac; }

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/t_v2/compose" "$tmp/t_ok" "$tmp/t_v3" "$tmp/t_pkg" "$tmp/t_env" "$tmp/t_partial" \
           "$tmp/t_dockerfile" "$tmp/t_latest" "$tmp/t_empty" "$tmp/t_k8s" "$tmp/t_npmrun" "$tmp/t_n8nver" "$tmp/t_untag"

  # v2.50.18 compose, no NODES_EXCLUDE
  cat > "$tmp/t_v2/compose/docker-compose.yml" <<'YML'
services:
  n8n:
    image: n8nio/n8n:2.50.18
    ports: ["5678:5678"]
YML

  # patched + full NODES_EXCLUDE incl. defaults (single line JSON)
  cat > "$tmp/t_ok/docker-compose.yml" <<'YML'
services:
  n8n:
    image: n8nio/n8n:2.50.19
    environment:
      - NODES_EXCLUDE=["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]
YML

  # v3 stable / beta boundaries
  cat > "$tmp/t_v3/a.yml" <<'YML'
services: { n8n: { image: n8nio/n8n:3.7.4 } }
YML
  cat > "$tmp/t_v3/b.yml" <<'YML'
services: { n8n: { image: n8nio/n8n:3.7.5 } }
YML
  cat > "$tmp/t_v3/c.yml" <<'YML'
services: { n8n: { image: n8nio/n8n:3.8.0 } }
YML
  cat > "$tmp/t_v3/d.yml" <<'YML'
services: { n8n: { image: n8nio/n8n:3.8.1 } }
YML
  cat > "$tmp/t_v3/docker-compose.yml" <<'YML'
services:
  n8n:
    environment:
      NODES_EXCLUDE: '["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]'
YML

  # package.json pin
  cat > "$tmp/t_pkg/package.json" <<'JSON'
{ "name": "wf", "dependencies": { "n8n": "^2.50.15" } }
JSON
  cat > "$tmp/t_pkg/docker-compose.yml" <<'YML'
services:
  n8n:
    environment:
      NODES_EXCLUDE: '["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]'
YML

  # .env with N8N_VERSION and full NODES_EXCLUDE
  cat > "$tmp/t_env/.env" <<'ENV'
N8N_VERSION=1.123.111
NODES_EXCLUDE=["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]
ENV
  cat > "$tmp/t_env/docker-compose.yml" <<'YML'
services:
  n8n:
    image: n8nio/n8n:1.123.111
YML

  # partial NODES_EXCLUDE, defaults replaced
  cat > "$tmp/t_partial/docker-compose.yml" <<'YML'
services:
  n8n:
    image: n8nio/n8n:1.123.112
    environment:
      NODES_EXCLUDE: ["n8n-nodes-base.code"]
YML

  # Dockerfile npm install -g n8n@1.123.110
  cat > "$tmp/t_dockerfile/Dockerfile" <<'DF'
FROM node:24-slim
RUN npm install -g n8n@1.123.110
DF

  # latest tag
  cat > "$tmp/t_latest/docker-compose.yaml" <<'YML'
services:
  n8n:
    image: docker.n8n.io/n8nio/n8n:latest
YML

  # k8s yaml 3.6.8
  cat > "$tmp/t_k8s/deploy.yaml" <<'YML'
apiVersion: apps/v1
kind: Deployment
spec:
  template:
    spec:
      containers:
        - name: n8n
          image: n8nio/n8n:3.6.8
YML

  # npm run line in yaml command: n8n@2.50.10
  cat > "$tmp/t_npmrun/compose.yml" <<'YML'
services:
  n8n:
    command: sh -c "npm install -g n8n@2.50.10 && n8n start"
YML

  # N8N_VERSION env in compose
  cat > "$tmp/t_n8nver/docker-compose.yml" <<'YML'
services:
  n8n:
    image: n8nio/n8n:${N8N_VERSION}
    environment:
      N8N_VERSION: 2.50.10
YML

  # digest pinned (untagged by our regex -> info)
  cat > "$tmp/t_untag/docker-compose.yml" <<'YML'
services:
  n8n:
    image: n8nio/n8n@sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
YML

  # 1) v2 vulnerable + nodes_exclude_missing + exit 1 + json valid-ish
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_v2" --json 2>/dev/null)"; rc=$?
  assert_eq "v2-exit-1" "$rc" "1"
  assert_contains "v2-version-warn" "$out" '"check":"n8n_version_vulnerable"'
  assert_contains "v2-detail" "$out" "n8n 2.50.18 < 2.50.19"
  assert_contains "v2-exclude-missing" "$out" '"check":"nodes_exclude_missing"'
  assert_contains "v2-json-ok" "$out" '"ok":false'

  # 2) patched + full exclude -> exit 0
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_ok" --json 2>/dev/null)"; rc=$?
  assert_eq "ok-exit-0" "$rc" "0"
  assert_contains "ok-patched" "$out" "n8n_version_patched"
  assert_contains "ok-exclude-ok" "$out" "nodes_exclude_ok"
  assert_contains "ok-defaults-kept" "$out" "nodes_exclude_defaults_kept"
  assert_contains "ok-json-ok" "$out" '"ok":true'

  # 3) v3 boundaries: 3.7.4 warn, 3.7.5 ok, 3.8.0 warn(<3.8.1), 3.8.1 ok
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_v3" --json 2>/dev/null)"; rc=$?
  assert_contains "v3-374-warn" "$out" "n8n 3.7.4 < 3.7.5"
  assert_contains "v3-380-warn" "$out" "n8n 3.8.0 < 3.8.1"
  assert_not_contains "v3-375-ok" "$out" "n8n 3.7.5 < "
  assert_not_contains "v3-381-ok" "$out" "n8n 3.8.1 < "
  assert_contains "v3-375-patched" "$out" "n8n 3.7.5 (고정 3.7.5 이상)"
  assert_contains "v3-381-patched" "$out" "n8n 3.8.1 (고정 3.8.1 이상)"
  assert_eq "v3-exit-1" "$rc" "1"

  # 4) package.json pin ^2.50.15
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_pkg" --json 2>/dev/null)"; rc=$?
  assert_eq "pkg-exit-1" "$rc" "1"
  assert_contains "pkg-warn" "$out" "n8n 2.50.15 < 2.50.19"

  # 5) .env N8N_VERSION + compose 1.123.111
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_env" --json 2>/dev/null)"; rc=$?
  assert_eq "env-exit-1" "$rc" "1"
  assert_contains "env-warn" "$out" "n8n 1.123.111 < 1.123.112"
  assert_contains "env-exclude-ok" "$out" "nodes_exclude_ok"

  # 6) partial exclude + defaults replaced
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_partial" --json 2>/dev/null)"; rc=$?
  assert_eq "partial-exit-1" "$rc" "1"
  assert_contains "partial-warn" "$out" "nodes_exclude_partial"
  assert_contains "partial-missing-list" "$out" "onfleet, notion, editImage"
  assert_contains "partial-defaults-replaced" "$out" "nodes_exclude_defaults_replaced"
  assert_not_contains "partial-no-version-warn" "$out" "n8n_version_vulnerable"

  # 7) Dockerfile npm install -g n8n@1.123.110
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_dockerfile" --json 2>/dev/null)"; rc=$?
  assert_eq "dockerfile-exit-1" "$rc" "1"
  assert_contains "dockerfile-warn" "$out" "n8n 1.123.110 < 1.123.112"

  # 8) latest tag -> INFO, no version WARN; exclude missing -> 1
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_latest" --json 2>/dev/null)"; rc=$?
  assert_contains "latest-info" "$out" "n8n_image_untagged"
  assert_not_contains "latest-no-vuln-warn" "$out" "n8n_version_vulnerable"

  # 9) empty dir -> 0, no_n8n_found
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_empty" --json 2>/dev/null)"; rc=$?
  assert_eq "empty-exit-0" "$rc" "0"
  assert_contains "empty-no-n8n" "$out" "no_n8n_found"

  # 10) k8s yaml 3.6.8
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_k8s" --json 2>/dev/null)"; rc=$?
  assert_eq "k8s-exit-1" "$rc" "1"
  assert_contains "k8s-warn" "$out" "n8n 3.6.8 < 3.7.5"

  # 11) npm style in command n8n@2.50.10
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_npmrun" --json 2>/dev/null)"; rc=$?
  assert_eq "npmrun-exit-1" "$rc" "1"
  assert_contains "npmrun-warn" "$out" "n8n 2.50.10 < 2.50.19"

  # 12) N8N_VERSION env 2.50.10 inside compose
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_n8nver" --json 2>/dev/null)"; rc=$?
  assert_eq "n8nver-exit-1" "$rc" "1"
  assert_contains "n8nver-warn" "$out" "n8n 2.50.10 < 2.50.19"

  # 13) digest pinned -> untagged info, no version warn
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_untag" --json 2>/dev/null)"; rc=$?
  assert_contains "untag-info" "$out" "n8n_image_untagged"
  assert_not_contains "untag-no-vuln" "$out" "n8n_version_vulnerable"

  # 14) process env NODES_EXCLUDE with all 4 + defaults on patched dir -> exit 0
  out="$(NODES_EXCLUDE='["n8n-nodes-base.executeCommand","n8n-nodes-base.localFileTrigger","n8n-nodes-base.code","n8n-nodes-base.onfleet","n8n-nodes-base.notion","n8n-nodes-base.editImage"]' bash "$0" --dir "$tmp/t_ok" --json 2>/dev/null)"; rc=$?
  assert_eq "procenv-exit-0" "$rc" "0"
  assert_contains "procenv-info" "$out" "nodes_exclude_process_env"
  assert_contains "procenv-defaults-kept" "$out" "nodes_exclude_defaults_kept"

  # 15) text mode smoke
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_v2" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-1" "$rc" "1"
  assert_contains "text-warn-line" "$out" "[WARN]"
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_ok" 2>/dev/null)"; rc=$?
  assert_eq "text-ok-exit-0" "$rc" "0"
  assert_contains "text-info-line" "$out" "[INFO]"

  # 16) quiet hides INFO
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_ok" --quiet 2>/dev/null)"
  assert_not_contains "quiet-no-info" "$out" "[INFO]"
  out="$(env -u NODES_EXCLUDE bash "$0" --dir "$tmp/t_v2" --quiet 2>/dev/null)"
  assert_contains "quiet-keeps-warn" "$out" "[WARN]"

  # 17) usage errors
  bash "$0" --dir "$tmp/does-not-exist" >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-missing-dir" "$rc" "2"
  bash "$0" --nope >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-bad-option" "$rc" "2"
  bash "$0" --help >/dev/null 2>&1; rc=$?
  assert_eq "exit-0-help" "$rc" "0"

  # 18) no network / no mutating commands in script body (source guard, header excluded)
  local body
  body="$(awk '/^run_self_test\(\)/{exit} {print}' "$0" | grep -v '^[[:space:]]*#' | grep -v '^[[:space:]]*$')"
  assert_not_contains "no-curl" "$body" "curl "
  assert_not_contains "no-wget" "$body" "wget "
  assert_not_contains "no-docker-cmd" "$body" "docker ps"
  assert_not_contains "no-rm-rf-tmp" "$body" "rm -rf /"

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
  DIRS=(".")
fi
for p in "${DIRS[@]}"; do
  [ -d "$p" ] || { echo "not a directory: $p" >&2; exit 2; }
done

declare -a FILES=()
for d in "${DIRS[@]}"; do
  while IFS= read -r -d '' f; do
    FILES+=("$f")
  done < <(find "$d" -maxdepth 6 \( -name .git -o -name node_modules -o -name vendor -o -name .venv -o -name dist -o -name build \) -prune -o -type f \( \
      -name 'docker-compose*.yml' -o -name 'docker-compose*.yaml' -o -name 'compose*.yml' -o -name 'compose*.yaml' \
      -o -name 'Dockerfile' -o -name 'Dockerfile.*' -o -name '*.dockerfile' \
      -o -name 'package.json' -o -name '.env' -o -name '.env.*' -o -name '*.env' \
      -o -name '*.yaml' -o -name '*.yml' \) -print0 2>/dev/null)
done

for f in "${FILES[@]:-}"; do
  [ -n "$f" ] || continue
  [ -r "$f" ] || continue
  SCANNED=$((SCANNED + 1))
  scan_file "$f"
done

scan_process_env
verdict_exclude

record INFO scan.files "스캔한 파일 ${SCANNED}개 (찾은 n8n 설정: ${FOUND_N8N})"

if [ "$JSON" -eq 1 ]; then
  ok="false"
  [ "$FINDINGS" -eq 0 ] && ok="true"
  printf '{"ok":%s,"findings_count":%d,"infos_count":%d,"scanned_files":%d,"n8n_found":%s,"findings":[%s]}\n' \
    "$ok" "$FINDINGS" "$INFOS" "$SCANNED" "$([ "$FOUND_N8N" -eq 0 ] && echo false || echo true)" "$JSON_ITEMS"
else
  if [ "$QUIET" -eq 0 ]; then
    printf -- '---\n'
  fi
  if [ "$FINDINGS" -eq 0 ]; then
    printf '결과: WARN 없음 (INFO %d · 스캔 파일 %d)\n' "$INFOS" "$SCANNED"
  else
    printf '결과: WARN %d건 · INFO %d · 스캔 파일 %d — 위 항목을 확인하세요\n' "$FINDINGS" "$INFOS" "$SCANNED"
  fi
fi

[ "$FINDINGS" -eq 0 ] && exit 0
exit 1
