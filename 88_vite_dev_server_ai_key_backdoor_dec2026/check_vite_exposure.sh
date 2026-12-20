#!/usr/bin/env bash
# check_vite_exposure.sh — read-only Vite dev-server exposure check (CVE-2026-140097)
#
# 88편 「Vite dev 서버 노출 → AI 코딩 자격증명 탈취」 (VITEKEY)
# - Vite dev 서버를 --host / server.host / 0.0.0.0 로 네트워크에 열고
#   고정 버전(6.4.6, 7.3.8, 8.1.7, 8.2.6+, 8.3.7+)보다 낮으면, 로그인 없이
#   GET 요청 한 번으로 코드가 실행되고 AI 코딩 도구 자격증명·클라우드 키·SSH 키가 수집된다.
# - 이 스크립트는 프로젝트 설정과 이 호스트의 흔적만 읽기 전용으로 본다:
#   (1) package.json / 락파일 Vite 버전(8.2.5는 npm 미배포 → 8.2.6+)
#   (2) scripts 의 --host, vite.config.* 의 host, Dockerfile·compose·devcontainer 포트
#   (3) Rolldown 버전(Vite 8.2/8.3 수정이 1.2.17에 의존)
#   (4) 백도어가 노리는 자격증명 파일의 존재 여부(내용은 읽지 않음)
#   (5) /etc/sudoers.d/99-*, docker 그룹, 최근 authorized_keys, /tmp/.ls1a
#   (6) 선택한 접근·프록시 로그의 주입·/_sw_rpc 흔적 (--log FILE)
# - 아무것도 수정하지 않고, 파일 내용·키 값은 출력하지 않는다.
#
# 사용법:
#   bash check_vite_exposure.sh [--dir .] [--log access.log] [--json]
#   bash check_vite_exposure.sh --dir ./web --home /home/dev --log /var/log/proxy.log
#   bash check_vite_exposure.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

DIR="."
HOME_DIR="${HOME:-}"
LOG_FILE=""
JSON=0
SELF_TEST=0
QUIET=0
FLAG_VITE_82_83=0

usage() {
  sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="${2:-}"; [ -n "$DIR" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --home) HOME_DIR="${2:-}"; [ -n "$HOME_DIR" ] || { echo "--home needs a path" >&2; exit 2; }; shift 2 ;;
    --no-home) HOME_DIR=""; shift ;;
    --log) LOG_FILE="${2:-}"; [ -n "$LOG_FILE" ] || { echo "--log needs a path" >&2; exit 2; }; shift 2 ;;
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
    WARN|FAIL) WARNS=$((WARNS + 1)); FINDINGS=$((FINDINGS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    local comma=","
    [ -z "$JSON_ITEMS" ] && comma=""
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"$(json_escape "$check")\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-30s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

emit_hits() {
  # emit_hits TEXT — each line "LEVEL|CHECK|DETAIL"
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

# ------------------------------------------------------------------ classifiers (pure, testable)
vnum() { # major minor patch -> integer
  echo $(( $1 * 10000 + $2 * 100 + $3 ))
}

is_affected_vite() { # major minor patch
  local v
  v="$(vnum "$1" "$2" "$3")"
  if [ "$v" -ge 40000 ] && [ "$v" -le 60405 ]; then return 0; fi   # 4.0.0 - 6.4.5
  if [ "$v" -ge 70000 ] && [ "$v" -le 70307 ]; then return 0; fi   # 7.0.0 - 7.3.7
  if [ "$v" -ge 80000 ] && [ "$v" -le 80106 ]; then return 0; fi   # 8.0.0 - 8.1.6
  if [ "$v" -ge 80200 ] && [ "$v" -le 80204 ]; then return 0; fi   # 8.2.0 - 8.2.4
  if [ "$v" -ge 80300 ] && [ "$v" -le 80306 ]; then return 0; fi   # 8.3.0 - 8.3.6
  return 1
}

is_vite_82_83() {
  # is_vite_82_83 SPEC -> 0 when the base version is on the 8.2 or 8.3 line
  [[ "$1" =~ ^[^0-9]*8\.(2|3)(\.|$) ]]
}

classify_vite_spec() {
  # classify_vite_spec SPEC → "LEVEL|CHECK|DETAIL"
  local spec="$1" low maj min pat
  low="$(printf '%s' "$spec" | tr 'A-Z' 'a-z')"
  case "$low" in
    ""|"*"|latest|next|canary|beta|alpha|rc|file:*|link:*|workspace:*|git*|http*) 
      echo "INFO|vite.version|spec '$spec' — cannot tell a fixed release from the spec alone"; return ;;
  esac
  case "$low" in
    *-alpha*|*-beta*|*-rc*|*-canary*|*-next*)
      echo "INFO|vite.version|spec '$spec' — prerelease spec, check the resolved lockfile version"; return ;;
  esac
  if [[ "$low" =~ ([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
    maj="${BASH_REMATCH[1]}"; min="${BASH_REMATCH[2]}"; pat="${BASH_REMATCH[3]}"
  elif [[ "$low" =~ ([0-9]+)\.([0-9]+) ]]; then
    maj="${BASH_REMATCH[1]}"; min="${BASH_REMATCH[2]}"; pat="0"
  else
    echo "INFO|vite.version|spec '$spec' — unparsed version spec"; return
  fi
  if [ "$maj" -lt 4 ]; then
    echo "INFO|vite.version|vite ${maj}.${min}.${pat} is older than the listed 4.0.0 range"; return
  fi
  if [ "$maj" -eq 8 ] && [ "$min" -eq 2 ] && [ "$pat" -eq 5 ]; then
    echo "WARN|vite.version|vite 8.2.5 is listed in the advisory but was never published to npm — use 8.2.6+"; return
  fi
  if is_affected_vite "$maj" "$min" "$pat"; then
    echo "FAIL|vite.version|vite ${maj}.${min}.${pat} is affected by CVE-2026-140097 — upgrade to 6.4.6 / 7.3.8 / 8.1.7 / 8.2.6 / 8.3.7"
  else
    echo "INFO|vite.version|vite ${maj}.${min}.${pat} is not inside the affected ranges"
  fi
}

classify_vite_plus() {
  local spec="$1" maj min pat
  if [[ "$spec" =~ ([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
    maj="${BASH_REMATCH[1]}"; min="${BASH_REMATCH[2]}"; pat="${BASH_REMATCH[3]}"
  elif [[ "$spec" =~ ([0-9]+)\.([0-9]+) ]]; then
    maj="${BASH_REMATCH[1]}"; min="${BASH_REMATCH[2]}"; pat="0"
  else
    echo "INFO|viteplus.version|spec '$spec' — unparsed version spec"; return
  fi
  if [ "$(vnum "$maj" "$min" "$pat")" -le 10500 ]; then
    echo "FAIL|viteplus.version|vite-plus ${maj}.${min}.${pat} is affected CVE-2026-140097 (<=1.5.0) — fixed in 1.5.1"
  else
    echo "INFO|viteplus.version|vite-plus ${maj}.${min}.${pat} is not inside the affected range (<=1.5.0)"
  fi
}

classify_rolldown() {
  # classify_rolldown VERSION [vite_84_flag]   (Vite 8.2/8.3 fixes rely on Rolldown 1.2.17; 8.1.7 on 1.1.7)
  local spec="$1" flag="${2:-0}" maj min pat
  [[ "$spec" =~ ([0-9]+)\.([0-9]+)\.([0-9]+) ]] || { echo "INFO|rolldown.version|rolldown spec '$spec' unparsed"; return; }
  maj="${BASH_REMATCH[1]}"; min="${BASH_REMATCH[2]}"; pat="${BASH_REMATCH[3]}"
  if [ "$flag" -eq 1 ] && [ "$(vnum "$maj" "$min" "$pat")" -lt 10217 ]; then
    echo "WARN|rolldown.version|rolldown ${maj}.${min}.${pat} is older than 1.2.17 — Vite 8.2/8.3 fixes depend on it (8.1.7 uses 1.1.7)"
  else
    echo "INFO|rolldown.version|rolldown ${maj}.${min}.${pat}"
  fi
}

classify_host_flag() {
  # classify_host_flag TEXT — a command or script line
  local s="$1"
  if [[ "$s" =~ --host[=\ ]+(127\.0\.0\.1|localhost|\[::1\]) ]]; then
    echo "INFO|exposure.host_flag|--host is limited to loopback"; return
  fi
  if [[ "$s" =~ --host([=\ ]|$) ]]; then
    echo "WARN|exposure.host_flag|a script runs vite with --host — reachable from the network (use 127.0.0.1 or a VPN)"; return
  fi
}

classify_config_host() {
  # classify_config_host TEXT — vite.config.* contents
  local t="$1"
  if printf '%s' "$t" | grep -Eq "host[[:space:]]*:[[:space:]]*(true|['\"]0\.0\.0\.0['\"]|['\"]::['\"]|process\.env)"; then
    echo "WARN|exposure.config_host|vite config sets server.host to true / 0.0.0.0 / :: / env — the dev server listens on the network"
  elif printf '%s' "$t" | grep -Eq "host[[:space:]]*:[[:space:]]*['\"](127\.0\.0\.1|localhost)['\"]"; then
    echo "INFO|exposure.config_host|vite config host is limited to loopback"
  fi
}

classify_log() {
  # classify_log FILE — greps access/proxy log for CVE-2026-140097 indicators (read-only)
  local f="$1"
  if grep -Eq "__vite-(browser-external|optional-peer-dep):(%60|\`)" "$f" 2>/dev/null; then
    echo "FAIL|log.vite_injection|log contains __vite-browser-external / __vite-optional-peer-dep injection requests"
  fi
  if grep -Eq "POST [^ ]*/_sw_rpc" "$f" 2>/dev/null; then
    echo "FAIL|log.sw_rpc|log contains POST */_sw_rpc — the in-memory _sw_rpc implant was called"
  fi
  if grep -Eq "(\.env\?raw\?\?|\.env\?\.svg\?\.wasm\?init|\?inline=1\.wasm\?init|\.env::\\\$DATA)" "$f" 2>/dev/null; then
    echo "WARN|log.fs_bypass|log contains older Vite server.fs read-bypass probes"
  fi
  return 0
}

# ------------------------------------------------------------------ self-test
assert_eq() {
  local name="$1" got="$2" want="$3"
  if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: got [%s] want [%s]\n' "$name" "$got" "$want"; fi
}
assert_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: missing [%s]\n' "$name" "$needle" ;; esac
}
assert_not_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: unexpected [%s]\n' "$name" "$needle" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac
}

run_self_test() {
  local out

  # 1. vite version specs
  out="$(classify_vite_spec "8.3.6")";    assert_contains "v836" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "8.3.7")";    assert_contains "v837" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "^8.3.0")";   assert_contains "v830-caret" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "~8.2.4")";   assert_contains "v824-tilde" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "8.2.5")";    assert_contains "v825-unpub" "$out" "WARN|vite.version"
  out="$(classify_vite_spec "8.2.6")";    assert_contains "v826" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "8.1.6")";    assert_contains "v816" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "8.1.7")";    assert_contains "v817" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "7.3.7")";    assert_contains "v737" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "7.3.8")";    assert_contains "v738" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "6.4.5")";    assert_contains "v645" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "6.4.6")";    assert_contains "v646" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "4.0.0")";    assert_contains "v400" "$out" "FAIL|vite.version"
  out="$(classify_vite_spec "3.5.0")";    assert_contains "v350-old" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "latest")";   assert_contains "latest" "$out" "INFO|vite.version"
  out="$(classify_vite_spec "8.4.0-beta.2")"; assert_contains "beta" "$out" "INFO|vite.version"

  # 8.2 / 8.3 line detection (Rolldown 1.2.17 dependency)
  is_vite_82_83 "8.2.6"; assert_eq "flag-82" "$?" "0"
  is_vite_82_83 "^8.3.0"; assert_eq "flag-83" "$?" "0"
  is_vite_82_83 "7.3.8"; assert_eq "flag-73" "$?" "1"
  is_vite_82_83 "8.1.7"; assert_eq "flag-81" "$?" "1"

  # 2. vite-plus
  out="$(classify_vite_plus "1.5.0")"; assert_contains "vp150" "$out" "FAIL|viteplus.version"
  out="$(classify_vite_plus "1.5.1")"; assert_contains "vp151" "$out" "INFO|viteplus.version"
  out="$(classify_vite_plus "^1.4.9")"; assert_contains "vp149" "$out" "FAIL|viteplus.version"

  # 3. rolldown
  out="$(classify_rolldown "1.2.16" 1)"; assert_contains "rd-old" "$out" "WARN|rolldown.version"
  out="$(classify_rolldown "1.2.17" 1)"; assert_contains "rd-new" "$out" "INFO|rolldown.version"
  out="$(classify_rolldown "1.1.7" 0)";  assert_not_contains "rd-817" "$out" "WARN|"

  # 4. --host flags
  out="$(classify_host_flag "vite --host")";             assert_contains "host-bare" "$out" "WARN|exposure.host_flag"
  out="$(classify_host_flag "vite --host 0.0.0.0")";      assert_contains "host-any" "$out" "WARN|exposure.host_flag"
  out="$(classify_host_flag "vite --host=127.0.0.1")";    assert_contains "host-lo" "$out" "INFO|exposure.host_flag"
  out="$(classify_host_flag "vite --host localhost")";    assert_contains "host-lh" "$out" "INFO|exposure.host_flag"
  out="$(classify_host_flag "vite --port 5173")";         assert_eq "host-none" "$out" ""

  # 5. vite.config host
  out="$(classify_config_host "server: { host: true }")";           assert_contains "cfg-true" "$out" "WARN|exposure.config_host"
  out="$(classify_config_host "server: { host: '0.0.0.0' }")";      assert_contains "cfg-any" "$out" "WARN|exposure.config_host"
  out="$(classify_config_host "server: { host: '127.0.0.1' }")";    assert_contains "cfg-lo" "$out" "INFO|exposure.config_host"
  out="$(classify_config_host "export default defineConfig({})")";  assert_eq "cfg-none" "$out" ""

  # 6. log indicators
  local tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t ds88)"
  printf 'GET /@id/__vite-browser-external:%%60);}});import.meta.glob( HTTP/1.1 500\n' > "$tmp/a.log"
  out="$(classify_log "$tmp/a.log")"; assert_contains "log-inject" "$out" "FAIL|log.vite_injection"
  printf '1.2.3.4 - - "POST /_sw_rpc HTTP/1.1" 200 41\n' > "$tmp/b.log"
  out="$(classify_log "$tmp/b.log")"; assert_contains "log-rpc" "$out" "FAIL|log.sw_rpc"
  printf 'GET /.env?raw?? HTTP/1.1 404\n' > "$tmp/c.log"
  out="$(classify_log "$tmp/c.log")"; assert_contains "log-bypass" "$out" "WARN|log.fs_bypass"
  printf 'GET /@vite/client HTTP/1.1 200\nGET /src/main.ts HTTP/1.1 200\n' > "$tmp/d.log"
  out="$(classify_log "$tmp/d.log")"; assert_eq "log-clean" "$out" ""

  # 7. end-to-end: vulnerable project
  local proj
  proj="$tmp/proj"
  mkdir -p "$proj"
  cat > "$proj/package.json" <<'JSON'
{
  "name": "demo",
  "scripts": {"dev": "vite --host", "build": "vite build"},
  "devDependencies": {"vite": "^8.3.0"}
}
JSON
  printf 'export default { server: { host: true } }\n' > "$proj/vite.config.ts"
  printf 'FROM node:22\nWORKDIR /app\nEXPOSE 5173\nCMD ["npm","run","dev"]\n' > "$proj/Dockerfile"
  printf 'services:\n  web:\n    build: .\n    ports:\n      - "5173:5173"\n' > "$proj/docker-compose.yml"
  printf '{\n  "lockfileVersion": 3,\n  "packages": {\n    "node_modules/vite": {\n      "version": "8.3.6",\n      "resolved": "https://registry.npmjs.org/vite/-/vite-8.3.6.tgz"\n    },\n    "node_modules/rolldown": {\n      "version": "1.2.15"\n    }\n  }\n}\n' > "$proj/package-lock.json"
  printf 'GET /@id/__vite-browser-external:`);}}); HTTP/1.1 500\nPOST /_sw_rpc HTTP/1.1 200\n' > "$tmp/access.log"
  mkdir -p "$tmp/home"
  : > "$tmp/home/.claude.json"
  local sub rc
  sub="$(bash "$0" --dir "$proj" --home "$tmp/home" --log "$tmp/access.log" --json 2>/dev/null)"
  rc=$?
  assert_eq "fixture-vuln-exit" "$rc" "1"
  assert_contains "fixture-vite" "$sub" "vite.version"
  assert_contains "fixture-config" "$sub" "exposure.config_host"
  assert_contains "fixture-flag" "$sub" "exposure.host_flag"
  assert_contains "fixture-docker" "$sub" "exposure.dockerfile"
  assert_contains "fixture-compose" "$sub" "exposure.compose"
  assert_contains "fixture-lock" "$sub" "lock.vite"
  assert_contains "fixture-rolldown" "$sub" "rolldown.version"
  assert_contains "fixture-log-inject" "$sub" "log.vite_injection"
  assert_contains "fixture-log-rpc" "$sub" "log.sw_rpc"
  assert_contains "fixture-cred" "$sub" "cred.targets"
  assert_eq "fixture-json-lines" "$(printf '%s\n' "$sub" | wc -l | tr -d ' ')" "1"
  if printf '%s' "$sub" | python3 -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL fixture-json: invalid JSON"
  fi

  # 8. end-to-end: fixed project
  local ok
  ok="$tmp/ok"
  mkdir -p "$ok"
  cat > "$ok/package.json" <<'JSON'
{
  "name": "ok",
  "scripts": {"dev": "vite --host 127.0.0.1", "build": "vite build"},
  "devDependencies": {"vite": "8.3.7"}
}
JSON
  printf 'export default { server: { host: "127.0.0.1" } }\n' > "$ok/vite.config.ts"
  printf '{\n  "packages": {\n    "node_modules/vite": {\n      "version": "8.3.7"\n    }\n  }\n}\n' > "$ok/package-lock.json"
  printf 'GET /@vite/client HTTP/1.1 200\n' > "$tmp/clean.log"
  bash "$0" --dir "$ok" --home "$tmp/home" --log "$tmp/clean.log" --json >/dev/null 2>&1
  assert_eq "fixture-fixed-exit" "$?" "0"

  # 9. pnpm / yarn lock parsing
  local py
  py="$tmp/py"; mkdir -p "$py"
  printf 'lockfileVersion: 9.0\npackages:\n  vite@8.2.4:\n    resolution: {integrity: sha512}\n  vite@7.3.8:\n    resolution: {integrity: sha512}\n' > "$py/pnpm-lock.yaml"
  sub="$(scan_lock_versions "$py")"
  assert_contains "pnpm-824" "$sub" "vite 8.2.4"
  assert_contains "pnpm-738" "$sub" "vite 7.3.8"
  local yr
  yr="$tmp/yr"; mkdir -p "$yr"
  printf '# yarn lockfile v1\n\n"vite@^8.1.0":\n  version "8.1.6"\n  resolved "https://x"\n' > "$yr/yarn.lock"
  sub="$(scan_lock_versions "$yr")"
  assert_contains "yarn-816" "$sub" "vite 8.1.6"

  rm -rf "$tmp"

  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

# ------------------------------------------------------------------ lockfile scan
scan_lock_versions() {
  # scan_lock_versions DIR → lines "vite X.Y.Z" / "rolldown X.Y.Z"
  local d="$1" f
  for f in "$d/package-lock.json" "$d/npm-shrinkwrap.json"; do
    [ -r "$f" ] || continue
    awk '
      /"node_modules\/vite":/ { pkg="vite"; inb=1; next }
      /"node_modules\/rolldown":/ { pkg="rolldown"; inb=1; next }
      /"node_modules\// { if (inb) inb=0 }
      inb && /"version":/ {
        match($0, /"[0-9]+\.[0-9]+\.[0-9]+"/);
        if (RSTART > 0) { print pkg " " substr($0, RSTART + 1, RLENGTH - 2); inb=0 }
      }
    ' "$f"
  done
  if [ -r "$d/pnpm-lock.yaml" ]; then
    grep -oE "(vite|rolldown)@[0-9]+\.[0-9]+\.[0-9]+" "$d/pnpm-lock.yaml" 2>/dev/null | sed -E 's/@/ /'
  fi
  if [ -r "$d/yarn.lock" ]; then
    awk '
      /^"?vite@/ { pkg="vite"; inb=1; next }
      /^"?rolldown@/ { pkg="rolldown"; inb=1; next }
      /^[^[:space:]#]/ && !/^(vite|rolldown)@/ { inb=0 }
      inb && /version/ {
        match($0, /[0-9]+\.[0-9]+\.[0-9]+/);
        if (RSTART > 0) { print pkg " " substr($0, RSTART, RLENGTH); inb=0 }
      }
    ' "$d/yarn.lock"
  fi
  if [ -r "$d/bun.lock" ]; then
    grep -oE "(vite|rolldown)@[0-9]+\.[0-9]+\.[0-9]+" "$d/bun.lock" 2>/dev/null | sed -E 's/@/ /'
  fi
  if [ -r "$d/node_modules/vite/package.json" ]; then
    awk '/"version"/ { match($0, /[0-9]+\.[0-9]+\.[0-9]+/); if (RSTART > 0) { print "vite " substr($0, RSTART, RLENGTH); exit } }' "$d/node_modules/vite/package.json"
  fi
  if [ -r "$d/node_modules/rolldown/package.json" ]; then
    awk '/"version"/ { match($0, /[0-9]+\.[0-9]+\.[0-9]+/); if (RSTART > 0) { print "rolldown " substr($0, RSTART, RLENGTH); exit } }' "$d/node_modules/rolldown/package.json"
  fi
}

# ------------------------------------------------------------------ main checks
run_checks() {
  local d="$DIR"

  if [ ! -d "$d" ]; then
    echo "directory not found: $d" >&2
    exit 2
  fi

  # 1) package.json — vite / vite-plus
  local pj="$d/package.json"
  local pj_found=0
  if [ -r "$pj" ]; then
    pj_found=1
    local spec
    spec="$(awk '
      /"(dependencies|devDependencies|peerDependencies|optionalDependencies)"[[:space:]]*:/ { sec=1; next }
      sec && /^[[:space:]]*}/ { sec=0 }
      sec && /"vite"[[:space:]]*:/ {
        line=$0; sub(/.*"vite"[[:space:]]*:[[:space:]]*"/, "", line); sub(/".*/, "", line); print line; exit
      }' "$pj")"
    if [ -n "$spec" ]; then
      is_vite_82_83 "$spec" && FLAG_VITE_82_83=1
      emit_hits "$(classify_vite_spec "$spec")"
    else
      record INFO "vite.version" "no vite dependency found in package.json"
    fi
    local vpspec
    vpspec="$(awk '
      /"(dependencies|devDependencies|peerDependencies|optionalDependencies)"[[:space:]]*:/ { sec=1; next }
      sec && /^[[:space:]]*}/ { sec=0 }
      sec && /"vite-plus"[[:space:]]*:/ {
        line=$0; sub(/.*"vite-plus"[[:space:]]*:[[:space:]]*"/, "", line); sub(/".*/, "", line); print line; exit
      }' "$pj")"
    if [ -n "$vpspec" ]; then
      emit_hits "$(classify_vite_plus "$vpspec")"
    fi

    # 2) package.json scripts with --host
    local scripts
    scripts="$(awk '
      /"scripts"[[:space:]]*:/ { s=1; next }
      s && /^[[:space:]]*}/ { s=0 }
      s && /"/ { print }
    ' "$pj")"
    if [ -n "$scripts" ]; then
      local line hit_any=0
      while IFS= read -r line; do
        [ -n "$line" ] || continue
        case "$line" in
          *vite*|*"dev"*|*start*)
            local h
            h="$(classify_host_flag "$line")"
            if [ -n "$h" ]; then emit_hits "$h"; hit_any=1; fi
            ;;
        esac
      done <<< "$scripts"
      if [ "$hit_any" -eq 0 ]; then
        record INFO "exposure.host_flag" "no --host flag found in package.json scripts"
      fi
    fi
  else
    record INFO "vite.version" "no package.json in $d"
  fi

  # 3) vite.config.* server.host
  local cfg cfg_found=0
  for cfg in "$d"/vite.config.js "$d"/vite.config.ts "$d"/vite.config.mjs "$d"/vite.config.cjs "$d"/vite.config.mts "$d"/vite.config.cts; do
    [ -r "$cfg" ] || continue
    cfg_found=1
    emit_hits "$(classify_config_host "$(cat "$cfg")")"
  done
  if [ "$cfg_found" -eq 0 ]; then
    record INFO "exposure.config_host" "no vite.config.* in $d"
  fi

  # 4) Dockerfile / compose / devcontainer ports
  local df
  for df in "$d"/Dockerfile "$d"/Dockerfile.* "$d"/*.Dockerfile; do
    [ -r "$df" ] || continue
    if grep -Eq "^[[:space:]]*EXPOSE[[:space:]].*\b(5173)\b" "$df" 2>/dev/null; then
      record WARN "exposure.dockerfile" "$(basename "$df") exposes port 5173 — any published port reaches the Vite dev server"
    fi
  done
  local cf
  for cf in "$d"/docker-compose.yml "$d"/docker-compose.yaml "$d"/compose.yml "$d"/compose.yaml; do
    [ -r "$cf" ] || continue
    if grep -Eq "^[[:space:]]*-[[:space:]]*[\"']?(0\.0\.0\.0:)?5173(:|\"|'|$)" "$cf" 2>/dev/null; then
      record WARN "exposure.compose" "$(basename "$cf") publishes port 5173 — a port mapping reaches the Vite dev server"
    fi
  done
  local dc
  for dc in "$d"/.devcontainer/devcontainer.json "$d"/.devcontainer.json; do
    [ -r "$dc" ] || continue
    if grep -Eq "5173" "$dc" 2>/dev/null && grep -Eq "forwardPorts" "$dc" 2>/dev/null; then
      record WARN "exposure.devcontainer" "$(basename "$dc") forwards port 5173 — a dev container port can be published"
    fi
  done

  # 5) lockfiles — vite / rolldown resolved versions (two passes so the 8.2/8.3 flag is known)
  local vers pkg ver seen=""
  vers="$(scan_lock_versions "$d" | awk '!seen[$0]++')"
  local any_fail=0 any_vite=0 maj min pat
  if [ -n "$vers" ]; then
    while IFS=' ' read -r pkg ver; do
      [ -n "$pkg" ] || continue
      [ "$pkg" = "vite" ] || continue
      any_vite=1
      is_vite_82_83 "$ver" && FLAG_VITE_82_83=1
      IFS=. read -r maj min pat <<< "$ver"
      pat="${pat%%[^0-9]*}"
      if is_affected_vite "${maj:-0}" "${min:-0}" "${pat:-0}"; then
        record FAIL "lock.vite" "lockfile resolves vite ${ver} — affected by CVE-2026-140097 (upgrade to 6.4.6 / 7.3.8 / 8.1.7 / 8.2.6 / 8.3.7)"
        any_fail=1
      elif [ "${maj:-0}" -eq 8 ] && [ "${min:-0}" -eq 2 ] && [ "${pat:-0}" -eq 5 ]; then
        record WARN "lock.vite" "lockfile resolves vite 8.2.5 — listed in the advisory but never published to npm, use 8.2.6+"
      fi
    done <<< "$vers"
    while IFS=' ' read -r pkg ver; do
      [ "$pkg" = "rolldown" ] || continue
      emit_hits "$(classify_rolldown "$ver" "$FLAG_VITE_82_83")"
    done <<< "$vers"
    if [ "$any_vite" -eq 1 ] && [ "$any_fail" -eq 0 ]; then
      record INFO "lock.vite" "resolved vite version(s) in lockfile are outside the affected ranges: $(printf '%s\n' "$vers" | awk '$1=="vite"{printf "%s ", $2}')"
    fi
    if [ "$any_vite" -eq 0 ]; then
      record INFO "lock.vite" "no resolved vite version found in lockfiles"
    fi
  else
    record INFO "lock.vite" "no lockfile / installed vite found in $d"
  fi

  # 6) credential stores the kit reads — existence only, never contents
  if [ -n "$HOME_DIR" ]; then
    local cred_list="" c count=0
    for c in \
      "$HOME_DIR/.claude/.credentials.json" \
      "$HOME_DIR/.claude.json" \
      "$HOME_DIR/.codex/auth.json" \
      "$HOME_DIR/.config/gh/hosts.yml" \
      "$HOME_DIR/.aws/credentials" \
      "$HOME_DIR/.kube/config" \
      "$HOME_DIR/.ssh/id_ed25519" \
      "$HOME_DIR/.ssh/id_rsa" \
      "$HOME_DIR/.gemini" \
      "$HOME_DIR/.config/Antigravity"; do
      if [ -e "$c" ]; then count=$((count + 1)); cred_list="${cred_list}${c#$HOME_DIR/}, "; fi
    done
    for c in "$d/.env" "$d/.env.local" "$d/.env.production"; do
      [ -e "$c" ] && { count=$((count + 1)); cred_list="${cred_list}$(basename "$c"), "; }
    done
    if [ "$count" -gt 0 ]; then
      record INFO "cred.targets" "$count credential store(s) that the kit looks for exist on this host (names only): ${cred_list%, }"
    else
      record INFO "cred.targets" "none of the known AI CLI / cloud credential files were found"
    fi
  fi

  # 7) host artifacts of the _sw_rpc kit
  local sfile
  for sfile in /etc/sudoers.d/99-*; do
    [ -e "$sfile" ] && record FAIL "implant.sudoers" "$sfile exists — the kit writes NOPASSWD:ALL here via a privileged container"
  done
  if [ -n "$HOME_DIR" ] && [ -f "$HOME_DIR/.ssh/authorized_keys" ]; then
    local mtime age
    mtime="$(stat -c %Y "$HOME_DIR/.ssh/authorized_keys" 2>/dev/null || echo 0)"
    age=$(( ( $(date +%s) - mtime ) / 86400 ))
    if [ "$mtime" -gt 0 ] && [ "$age" -le 45 ]; then
      record WARN "ssh.authorized_keys_recent" "$HOME_DIR/.ssh/authorized_keys changed ${age} day(s) ago — compare its keys against the operator key in the README"
    fi
  fi
  if [ -e /tmp/.ls1a ]; then
    record WARN "implant.stager" "/tmp/.ls1a exists — a stager path reported for the LILITH_VITE_V3 implant family"
  fi
  if id -nG 2>/dev/null | tr ' ' '\n' | grep -qx docker; then
    record WARN "host.docker_group" "current user is in the docker group — the kit turns a Docker socket into NOPASSWD sudoers"
  fi

  # 8) optional access / proxy log scan
  if [ -n "$LOG_FILE" ]; then
    if [ -r "$LOG_FILE" ]; then
      emit_hits "$(classify_log "$LOG_FILE")"
    else
      record WARN "log.missing" "log file is not readable: $LOG_FILE"
    fi
  fi
}

# ------------------------------------------------------------------ entry
if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

run_checks

if [ "$JSON" -eq 1 ]; then
  printf '{"warnings":%d,"infos":%d,"findings":[%s]}\n' "$WARNS" "$INFOS" "$JSON_ITEMS"
  rc=0
  [ "$FINDINGS" -gt 0 ] && rc=1
  exit "$rc"
fi

if [ "$QUIET" -eq 0 ]; then
  cat <<'HINTS'

-- 이어서 사람이 확인할 것 (스크립트가 하지 않음) --
1. 버전·노출: npx vite --version, --host / server.host / Dockerfile / compose / 프록시 설정
2. 이미 열려 있었다면: kill -9 로 dev 서버 종료(임플란트는 SIGINT·SIGTERM 무시), 패치본으로만 기동
3. 자격증명 교체: Claude Code 로그아웃·재로그인 + Anthropic 키 폐기, codex logout + OpenAI 세션·키 폐기,
   Google(안티그래비티·Gemini CLI·gcloud) 계정 권한 제거, AWS·GCP·SSH 키·.env·릴레이 키 전부 교체
4. 호스트 흔적: authorized_keys 의 낯선 키(/etc/sudoers.d/99-*), docker 그룹, --privileged 컨테이너
5. 무해 프로브(로컬에서만): raw-deflate 'return "alive"' 를 http://127.0.0.1:5173/_sw_rpc 로 POST →
   감염됐다면 RCE_B64:YWxpdmU=, 아니면 Vite 기본 페이지나 404
HINTS
fi

printf '\nsummary: warnings=%d infos=%d\n' "$WARNS" "$INFOS"
if [ "$FINDINGS" -gt 0 ]; then
  exit 1
fi
exit 0
