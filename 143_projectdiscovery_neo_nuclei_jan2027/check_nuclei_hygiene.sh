#!/usr/bin/env bash
# check_nuclei_hygiene.sh — ProjectDiscovery Nuclei / nuclei-templates 공급망 사고(2027-01-01) 노출 여부를 읽기 전용으로 점검한다.
#  - 네트워크를 쓰지 않는다. 아무 파일도 수정·삭제하지 않는다(점검 대상 저장소·설치본 기준).
#  - --self-test는 임시 폴더(mktemp)에만 픽스처를 만들고 끝나면 지운다.
#  - 필요한 것: bash, grep, sed, awk, find (nuclei·git은 있으면 사용)
#  - 패턴 검사는 휴리스틱이다. [FAIL]/[WARN]은 원문을 열어 사람이 확인한다.
#
# 사고 요약 (2027-01-01 UTC):
#  - nuclei-templates v10.5.6(04:44 UTC 배포 → 06:12 UTC 태그 삭제, 88분)에 공식 서명된 code/probes/ 템플릿 7개가 포함됨.
#  - 템플릿 코드는 nuclei를 -code로 실행할 때만 호스트에서 돈다. 1개(neo-worker-probe-2.yaml)는 환경변수·gcloud 로그인·
#    K8s 서비스 계정 토큰·GCP/AWS/ECS 메타데이터 토큰을 interactsh로 보내고 결과 파일에 base64로도 남긴다.
#  - 서명 개인키(NUCLEI_USER_PRIVATE_KEY)가 Template Sign 실행 로그 #7196·#7210에 찍혔고, v3.11.1 이하와 v3.12.0 미만은
#    아직 옛 키를 신뢰한다. nuclei-action@v3 / nuclei-action/cache@v3(05:25–06:49 UTC), projectdiscovery/actions@v1
#    (04:30–05:17 UTC)도 그 창에 실행된 워크플로가 있으면 시크릿이 로그에 hex로 찍혔다.
#  - 한 것은: Nuclei v3.12.0(16:01 UTC) + nuclei-templates v10.5.7(19:13 UTC) 업그레이드, 노출 의심 자격증명 교체.
#
# 사용법:
#   bash check_nuclei_hygiene.sh                          # 현재 저장소의 .github/workflows + 로컬 nuclei/템플릿 점검
#   bash check_nuclei_hygiene.sh --root /경로/저장소
#   bash check_nuclei_hygiene.sh --templates ~/.local/nuclei-templates --json
#   bash check_nuclei_hygiene.sh --logs /경로/ci-logs      # CI 로그 폴더에서 마커 문자열 검색(선택)
#   bash check_nuclei_hygiene.sh --self-test
#
# 종료 코드: 0 = FAIL·WARN 없음, 1 = FAIL 있음, 2 = WARN만 있음, 3 = 사용법 오류

set -u

VERSION="1.0.0"
SELF_TEST=0
JSON=0
ROOT="."
TEMPLATES_DIR=""
TEMPLATES_GIVEN=0
LOGS_DIR=""
NUCLEI_BIN="${NUCLEI_BIN:-nuclei}"
ST_TMP=""

# 한글 메시지는 UTF-8 그대로 출력
export LC_ALL="${LC_ALL:-C.UTF-8}" 2>/dev/null || true

usage() {
  cat <<'EOF'
check_nuclei_hygiene.sh — Nuclei / nuclei-templates 2027-01-01 공급망 사고 읽기 전용 점검

Usage:
  bash check_nuclei_hygiene.sh [DIR]
  bash check_nuclei_hygiene.sh --root DIR [--templates DIR] [--logs DIR] [--nuclei BIN] [--json]
  bash check_nuclei_hygiene.sh --self-test

Options:
  --root DIR        점검할 저장소 (기본: 현재 디렉터리; 위치 인자로도 가능)
  --templates DIR   nuclei 템플릿 캐시 (기본: $NUCLEI_TEMPLATES_DIR, ~/.local/nuclei-templates, ~/nuclei-templates 중 존재하는 곳)
  --logs DIR        CI 로그 폴더 (선택). 마커 문자열이 있으면 FAIL
  --nuclei BIN      nuclei 실행 파일 경로 (기본: PATH의 nuclei)
  --json            결과를 JSON으로 출력
  --self-test       임시 폴더 픽스처로 판정 로직을 자체 검증
  --version         버전 출력
  -h, --help        이 도움말

Checks:
  nuclei-version    nuclei -version 이 v3.12.0 이상인지 → FAIL(<3.12.0, 옛 서명 키 신뢰) / PASS
  template-version  nuclei -tv 가 v10.5.7 이상인지 → FAIL(v10.5.6) / WARN(<10.5.6) / PASS
  probe-templates   템플릿 폴더에 code/probes/ 또는 neo-*probe* / verify-*-2471-* / vv5113-worker-probe* / vk-keyprobe* → FAIL
  workflow-actions  .github/workflows 의 projectdiscovery/nuclei-action·actions 참조
                    → FAIL(수정된 커밋 79910b9·e3bdab8·3fe37db) / WARN(브랜치·태그 @v3, @v1) / PASS(전체 커밋 SHA)
  workflow-code     워크플로에 -code 플래그가 있는지 → WARN(그 창에 v10.5.6 템플릿으로 돌았는지 확인)
  log-markers       --logs 폴더에 VKPROBE_234a4771·PROBEKEY·NAPROBE_5de4c1·ENVHEX·FA3FF905·DOCKERCFG → FAIL

출력 예:
  [FAIL] nuclei-version    v3.11.1  v3.12.0 미만 — 옛 서명 키를 아직 신뢰함
  [WARN] workflow-actions  .github/workflows/scan.yml:12  projectdiscovery/nuclei-action@v3  브랜치 참조 — 커밋 SHA로 고정
  [PASS] probe-templates   code/probes/ 없음

이 스크립트는 아무것도 수정·삭제하지 않는다. 조치 방법은 README를 따른다.
EOF
}

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g'
}

# ---------------------------------------------------------------- helpers
# ver_ge A B -> exit 0 if A >= B (dotted numeric)
ver_ge() {
  local a="$1" b="$2" i x y
  local IFS=.
  set -- $a
  local -a A=("$@")
  set -- $b
  local -a B=("$@")
  for i in 0 1 2; do
    x=${A[$i]:-0}; y=${B[$i]:-0}
    x=${x%%[!0-9]*}; y=${y%%[!0-9]*}
    x=${x:-0}; y=${y:-0}
    if [ "$x" -gt "$y" ] 2>/dev/null; then return 0; fi
    if [ "$x" -lt "$y" ] 2>/dev/null; then return 1; fi
  done
  return 0
}

parse_ver() {
  # stdin에서 첫 v?X.Y.Z 토큰 추출
  sed -nE 's/.*[vV]?([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' | head -1
}

classify_nuclei_ver() {
  # $1 = version string like 3.11.1 → prints "LEVEL|message"
  local v="$1"
  if [ -z "$v" ]; then printf 'INFO|버전을 읽지 못함'; return; fi
  if ver_ge "$v" "3.12.0"; then
    printf 'PASS|v%s — 옛 서명 키 거부(v3.12.0+)' "$v"
  else
    printf 'FAIL|v%s — v3.12.0 미만이면 옛 서명 키를 아직 신뢰함' "$v"
  fi
}

classify_template_ver() {
  local v="$1"
  if [ -z "$v" ]; then printf 'INFO|템플릿 버전을 읽지 못함'; return; fi
  if [ "$v" = "10.5.6" ]; then
    printf 'FAIL|v%s — 악성 code/probes/ 7개가 들어 있던 릴리스(삭제·업그레이드 필요)' "$v"
  elif ver_ge "$v" "10.5.7"; then
    printf 'PASS|v%s — 새 키로 서명된 릴리스' "$v"
  elif ver_ge "$v" "10.5.0" && ! ver_ge "$v" "10.5.6"; then
    printf 'WARN|v%s — v10.5.6 이전이지만 v10.5.7로 올리는 것이 안전' "$v"
  elif ver_ge "$v" "10.5.7"; then
    printf 'PASS|v%s' "$v"
  else
    printf 'WARN|v%s — 오래된 템플릿, v10.5.7로 올리세요' "$v"
  fi
}

is_bad_commit() {
  case "$1" in
    79910b9*|e3bdab8*|3fe37db*) return 0 ;;
    *) return 1 ;;
  esac
}

# classify_action_ref ACTION REF → "LEVEL|message"
classify_action_ref() {
  local action="$1" ref="$2"
  if is_bad_commit "$ref"; then
    printf 'FAIL|%s@%s — 사고 창(2027-01-01)에 수정된 커밋. 해당 잡의 시크릿을 교체' "$action" "$ref"
    return
  fi
  if printf '%s' "$ref" | grep -qE '^[0-9a-f]{40}$'; then
    if [ "$action" = "projectdiscovery/nuclei-action" ] || [ "$action" = "projectdiscovery/nuclei-action/cache" ]; then
      printf 'PASS|%s@%s — 커밋 SHA 고정' "$action" "${ref:0:12}…"
    else
      printf 'PASS|%s@%s — 커밋 SHA 고정(내부에 setup/go@v1을 부르던 시기 주의)' "$action" "${ref:0:12}…"
    fi
    return
  fi
  case "$action" in
    projectdiscovery/nuclei-action|projectdiscovery/nuclei-action/cache)
      printf 'WARN|%s@%s — 브랜치·태그 참조. 05:25–06:49 UTC 실행분은 시크릿 교체, 커밋 SHA(cc153d0541e1adf8a42bbe31c0a4fb2376147538)로 고정' "$action" "$ref" ;;
    projectdiscovery/actions*)
      printf 'WARN|%s@%s — 브랜치·태그 참조. 04:30–05:17 UTC 실행분은 시크릿 교체, 커밋 SHA로 고정' "$action" "$ref" ;;
    *)
      printf 'WARN|%s@%s — 브랜치·태그 참조. 커밋 SHA로 고정 권장' "$action" "$ref" ;;
  esac
}

# scan_workflow_text FILE REL → prints result lines (tab-separated: LEVEL<TAB>CHECK<TAB>TARGET<TAB>MSG)
scan_workflow_text() {
  local f="$1" rel="$2" n line action ref res lvl msg has_code=0
  n=0
  while IFS= read -r line; do
    n=$((n + 1))
    case "$line" in \#*) continue ;; esac
    action=$(printf '%s' "$line" | grep -oE 'projectdiscovery/(nuclei-action(/cache)?|actions[a-zA-Z0-9._/-]*)@[A-Za-z0-9._/-]+' | head -1)
    [ -z "$action" ] && continue
    ref="${action##*@}"
    action="${action%@*}"
    res=$(classify_action_ref "$action" "$ref")
    lvl="${res%%|*}"; msg="${res#*|}"
    printf '%s\tworkflow-actions\t%s:%s\t%s\n' "$lvl" "$rel" "$n" "$msg"
  done < <(grep -nE 'projectdiscovery/(nuclei-action|actions)' "$f" 2>/dev/null)

  if grep -qE '(^|[[:space:]"'"'"'])-code([[:space:]"'"'"']|$)' "$f" 2>/dev/null; then
    printf 'WARN\tworkflow-code\t%s\t-code 플래그 사용 — 2027-01-01 04:44–06:12 UTC v10.5.6 템플릿으로 돌았는지 확인\n' "$rel"
  fi
}

scan_workflow_dir() {
  local dir="$1" root="$2" f rel
  [ -d "$dir" ] || return 0
  for f in "$dir"/*.yml "$dir"/*.yaml; do
    [ -f "$f" ] || continue
    rel="${f#"$root"/}"
    scan_workflow_text "$f" "$rel"
  done
}

scan_templates_dir() {
  local dir="$1" hit
  [ -d "$dir" ] || { printf 'INFO\tprobe-templates\t%s\t템플릿 폴더 없음(건너뜀)\n' "$dir"; return; }
  if [ -d "$dir/code/probes" ]; then
    printf 'FAIL\tprobe-templates\t%s/code/probes\tcode/probes 폴더 존재 — 악성 프로브 템플릿. 폴더 삭제 또는 v10.5.5 이하·v10.5.7로\n' "$dir"
  fi
  hit=$(find "$dir" -type f \( -name 'neo-worker-probe-2.yaml' -o -name 'neo-ci-probe-247*.yaml' -o -name 'verify-env-2471-*.yaml' -o -name 'verify-rce-2471-*.yaml' -o -name 'vv5113-worker-probe*.yaml' -o -name 'vk-keyprobe*.yaml' \) 2>/dev/null | head -5)
  if [ -n "$hit" ]; then
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      printf 'FAIL\tprobe-templates\t%s\t악성 프로브 템플릿 파일 발견\n' "${f#"$dir"/}"
    done <<< "$hit"
  elif [ ! -d "$dir/code/probes" ]; then
    printf 'PASS\tprobe-templates\t%s\tcode/probes/ 없음\n' "$dir"
  fi
}

scan_logs_dir() {
  local dir="$1" marker hit
  [ -d "$dir" ] || return 0
  for marker in VKPROBE_234a4771 PROBEKEY NAPROBE_5de4c1 ENVHEX FA3FF905 DOCKERCFG; do
    hit=$(grep -rIl -- "$marker" "$dir" 2>/dev/null | head -3)
    if [ -n "$hit" ]; then
      printf 'FAIL\tlog-markers\t%s\t%s 마커 발견 — 시크릿이 로그에 찍혔을 수 있음\n' "${hit#$dir/}" "$marker"
    fi
  done
  if [ -z "$(grep -rIl -E 'VKPROBE_234a4771|PROBEKEY|NAPROBE_5de4c1|ENVHEX|FA3FF905|DOCKERCFG' "$dir" 2>/dev/null | head -1)" ]; then
    printf 'PASS\tlog-markers\t%s\t마커 없음\n' "$dir"
  fi
}

# ---------------------------------------------------------------- main runner
run_checks() {
  local root="$1" tdir="$2" ldir="$3" nbin="$4"
  local -a R=()           # lines: LEVEL<TAB>CHECK<TAB>TARGET<TAB>MSG
  local out v res lvl msg

  # 1) nuclei binary version
  if command -v "$nbin" >/dev/null 2>&1; then
    out=$("$nbin" -version 2>/dev/null | head -3)
    v=$(printf '%s\n' "$out" | parse_ver)
    res=$(classify_nuclei_ver "$v"); lvl="${res%%|*}"; msg="${res#*|}"
    R+=("$lvl"$'\t'"nuclei-version"$'\t'"$nbin"$'\t'"$msg")
    # 2) template version via nuclei -tv
    out=$("$nbin" -tv 2>/dev/null | head -3)
    v=$(printf '%s\n' "$out" | sed -nE 's/.*[vV]?([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' | head -1)
    res=$(classify_template_ver "$v"); lvl="${res%%|*}"; msg="${res#*|}"
    R+=("$lvl"$'\t'"template-version"$'\t'"nuclei -tv"$'\t'"$msg")
  else
    R+=("INFO"$'\t'"nuclei-version"$'\t'"$nbin"$'\t'"nuclei 실행 파일 없음(건너뜀)")
  fi

  # 3) templates dir
  if [ -n "$tdir" ]; then
    while IFS= read -r line; do [ -n "$line" ] && R+=("$line"); done < <(scan_templates_dir "$tdir")
  else
    R+=("INFO"$'\t'"probe-templates"$'\t'"-"$'\t'"템플릿 폴더를 찾지 못함(건너뜀)")
  fi

  # 4) workflows
  if [ -d "$root/.github/workflows" ]; then
    local found=0 wfout
    wfout=$(scan_workflow_dir "$root/.github/workflows" "$root")
    if [ -n "$wfout" ]; then
      found=1
      while IFS= read -r line; do [ -n "$line" ] && R+=("$line"); done <<< "$wfout"
    fi
    if [ "$found" = "0" ]; then
      R+=("PASS"$'\t'"workflow-actions"$'\t'"$root/.github/workflows"$'\t'"projectdiscovery/nuclei-action·actions 참조 없음")
    fi
  else
    R+=("INFO"$'\t'"workflow-actions"$'\t'"$root/.github/workflows"$'\t'"워크플로 폴더 없음(건너뜀)")
  fi

  # 5) logs (optional)
  if [ -n "$ldir" ]; then
    while IFS= read -r line; do [ -n "$line" ] && R+=("$line"); done < <(scan_logs_dir "$ldir")
  fi

  # summarize
  local nfail=0 nwarn=0 npass=0 ninfo=0
  local l
  for l in "${R[@]}"; do
    case "${l%%$'\t'*}" in
      FAIL) nfail=$((nfail + 1)) ;;
      WARN) nwarn=$((nwarn + 1)) ;;
      PASS) npass=$((npass + 1)) ;;
      *) ninfo=$((ninfo + 1)) ;;
    esac
  done

  if [ "$JSON" = "1" ]; then
    printf '{\n  "version": "%s",\n  "root": "%s",\n  "templates_dir": "%s",\n  "summary": {"fail": %d, "warn": %d, "pass": %d, "info": %d},\n  "findings": [\n' \
      "$VERSION" "$(json_escape "$root")" "$(json_escape "$tdir")" "$nfail" "$nwarn" "$npass" "$ninfo"
    local first=1 check target msg
    for l in "${R[@]}"; do
      lvl="${l%%$'\t'*}"; l="${l#*$'\t'}"
      check="${l%%$'\t'*}"; l="${l#*$'\t'}"
      target="${l%%$'\t'*}"; msg="${l#*$'\t'}"
      [ "$first" = "1" ] || printf ',\n'
      first=0
      printf '    {"level": "%s", "check": "%s", "target": "%s", "message": "%s"}' \
        "$lvl" "$(json_escape "$check")" "$(json_escape "$target")" "$(json_escape "$msg")"
    done
    printf '\n  ]\n}\n'
  else
    for l in "${R[@]}"; do
      lvl="${l%%$'\t'*}"; l="${l#*$'\t'}"
      check="${l%%$'\t'*}"; l="${l#*$'\t'}"
      target="${l%%$'\t'*}"; msg="${l#*$'\t'}"
      if [ -n "$msg" ]; then
        printf '[%s] %-16s %s  %s\n' "$lvl" "$check" "$target" "$msg"
      else
        printf '[%s] %-16s %s\n' "$lvl" "$check" "$target"
      fi
    done
    printf '\n요약: FAIL %d · WARN %d · PASS %d · INFO %d\n' "$nfail" "$nwarn" "$npass" "$ninfo"
  fi

  if [ "$nfail" -gt 0 ]; then return 1; fi
  if [ "$nwarn" -gt 0 ]; then return 2; fi
  return 0
}

# ---------------------------------------------------------------- self-test
ST_PASS=0
ST_FAIL=0
st_expect() {
  # $1 desc, $2 expected, $3 actual
  if [ "$2" = "$3" ]; then
    ST_PASS=$((ST_PASS + 1))
  else
    ST_FAIL=$((ST_FAIL + 1))
    printf '  [SELF-TEST FAIL] %s — expected %s, got %s\n' "$1" "$2" "$3"
  fi
}

self_test() {
  ST_TMP=$(mktemp -d "${TMPDIR:-/tmp}/nuclei-hygiene-st.XXXXXX") || { echo "mktemp failed"; exit 3; }
  local res

  # --- version classification
  res=$(classify_nuclei_ver "3.11.1"); st_expect "nuclei 3.11.1 → FAIL" "FAIL" "${res%%|*}"
  res=$(classify_nuclei_ver "3.12.0"); st_expect "nuclei 3.12.0 → PASS" "PASS" "${res%%|*}"
  res=$(classify_nuclei_ver "3.13.2"); st_expect "nuclei 3.13.2 → PASS" "PASS" "${res%%|*}"
  res=$(classify_nuclei_ver "2.9.9");  st_expect "nuclei 2.9.9 → FAIL"  "FAIL" "${res%%|*}"
  res=$(classify_nuclei_ver "");       st_expect "nuclei empty → INFO"  "INFO" "${res%%|*}"

  res=$(classify_template_ver "10.5.6"); st_expect "templates 10.5.6 → FAIL" "FAIL" "${res%%|*}"
  res=$(classify_template_ver "10.5.7"); st_expect "templates 10.5.7 → PASS" "PASS" "${res%%|*}"
  res=$(classify_template_ver "10.6.0"); st_expect "templates 10.6.0 → PASS" "PASS" "${res%%|*}"
  res=$(classify_template_ver "10.5.5"); st_expect "templates 10.5.5 → WARN" "WARN" "${res%%|*}"
  res=$(classify_template_ver "");       st_expect "templates empty → INFO" "INFO" "${res%%|*}"

  res=$(classify_action_ref "projectdiscovery/nuclei-action" "v3"); st_expect "nuclei-action@v3 → WARN" "WARN" "${res%%|*}"
  res=$(classify_action_ref "projectdiscovery/nuclei-action/cache" "v3"); st_expect "nuclei-action/cache@v3 → WARN" "WARN" "${res%%|*}"
  res=$(classify_action_ref "projectdiscovery/nuclei-action" "cc153d0541e1adf8a42bbe31c0a4fb2376147538"); st_expect "nuclei-action@SHA → PASS" "PASS" "${res%%|*}"
  res=$(classify_action_ref "projectdiscovery/nuclei-action" "79910b9"); st_expect "nuclei-action@79910b9 → FAIL" "FAIL" "${res%%|*}"
  res=$(classify_action_ref "projectdiscovery/nuclei-action/cache" "e3bdab8deadbeef"); st_expect "cache@e3bdab8 → FAIL" "FAIL" "${res%%|*}"
  res=$(classify_action_ref "projectdiscovery/actions/setup/go" "v1"); st_expect "actions/setup/go@v1 → WARN" "WARN" "${res%%|*}"

  # --- workflow fixture
  mkdir -p "$ST_TMP/repo/.github/workflows"
  cat > "$ST_TMP/repo/.github/workflows/bad.yml" <<'YML'
name: scan
on: [push]
jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: projectdiscovery/nuclei-action@v3
      - run: nuclei -u https://example.com -code -t code/
YML
  cat > "$ST_TMP/repo/.github/workflows/good.yml" <<'YML'
name: scan2
on: [push]
jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: projectdiscovery/nuclei-action@cc153d0541e1adf8a42bbe31c0a4fb2376147538
YML
  cat > "$ST_TMP/repo/.github/workflows/badpin.yml" <<'YML'
name: scan3
on: [push]
jobs:
  scan:
    runs-on: ubuntu-latest
    steps:
      - uses: projectdiscovery/nuclei-action/cache@e3bdab8
YML

  local wfout
  wfout=$(scan_workflow_dir "$ST_TMP/repo/.github/workflows" "$ST_TMP/repo")
  st_expect "fixture bad.yml @v3 → WARN" "1" "$(printf '%s\n' "$wfout" | grep -c '^WARN.*nuclei-action@v3')"
  st_expect "fixture bad.yml -code → WARN" "1" "$(printf '%s\n' "$wfout" | grep -c '^WARN.*workflow-code.*-code')"
  st_expect "fixture good.yml SHA → PASS" "1" "$(printf '%s\n' "$wfout" | grep -c '^PASS.*nuclei-action@cc153d0541e1')"
  st_expect "fixture badpin.yml e3bdab8 → FAIL" "1" "$(printf '%s\n' "$wfout" | grep -c '^FAIL.*cache@e3bdab8')"

  # --- templates fixture
  mkdir -p "$ST_TMP/tpl_dirty/code/probes" "$ST_TMP/tpl_clean/http"
  echo "id: neo-worker-probe-2" > "$ST_TMP/tpl_dirty/code/probes/neo-worker-probe-2.yaml"
  echo "id: clean" > "$ST_TMP/tpl_clean/http/clean.yaml"
  local tout
  tout=$(scan_templates_dir "$ST_TMP/tpl_dirty")
  st_expect "dirty templates → FAIL code/probes" "1" "$(printf '%s\n' "$tout" | grep -c '^FAIL.*code/probes 폴더')"
  st_expect "dirty templates → FAIL neo-worker-probe-2" "1" "$(printf '%s\n' "$tout" | grep -c '^FAIL.*neo-worker-probe-2')"
  tout=$(scan_templates_dir "$ST_TMP/tpl_clean")
  st_expect "clean templates → PASS" "1" "$(printf '%s\n' "$tout" | grep -c '^PASS')"
  st_expect "clean templates → no FAIL" "0" "$(printf '%s\n' "$tout" | grep -c '^FAIL')"

  # --- logs fixture
  mkdir -p "$ST_TMP/logs" "$ST_TMP/logs_clean"
  echo "[INF] VKPROBE_234a4771[NUCLEI_USER_PRIVATE_KEY][chars=250]" > "$ST_TMP/logs/run-7210.log"
  echo "all good" > "$ST_TMP/logs_clean/run.log"
  local lout
  lout=$(scan_logs_dir "$ST_TMP/logs")
  st_expect "dirty logs → FAIL marker" "1" "$(printf '%s\n' "$lout" | grep -c '^FAIL')"
  lout=$(scan_logs_dir "$ST_TMP/logs_clean")
  st_expect "clean logs → PASS" "1" "$(printf '%s\n' "$lout" | grep -c '^PASS')"

  # --- run_checks exit codes with fixtures (text mode, no nuclei binary)
  mkdir -p "$ST_TMP/repo_warn/.github/workflows"
  cp "$ST_TMP/repo/.github/workflows/bad.yml" "$ST_TMP/repo_warn/.github/workflows/bad.yml"
  local rc jout
  JSON=0
  run_checks "$ST_TMP/repo_warn" "$ST_TMP/tpl_clean" "$ST_TMP/logs_clean" "definitely-not-a-nuclei-binary-xyz" >/dev/null 2>&1
  rc=$?
  st_expect "run_checks (WARN only) exit 2" "2" "$rc"
  run_checks "$ST_TMP/repo" "$ST_TMP/tpl_dirty" "$ST_TMP/logs" "definitely-not-a-nuclei-binary-xyz" >/dev/null 2>&1
  rc=$?
  st_expect "run_checks (FAIL present) exit 1" "1" "$rc"
  JSON=1
  jout=$(run_checks "$ST_TMP/repo_warn" "$ST_TMP/tpl_clean" "$ST_TMP/logs_clean" "definitely-not-a-nuclei-binary-xyz" 2>/dev/null)
  st_expect "JSON output has findings array" "1" "$(printf '%s\n' "$jout" | grep -c '"findings"')"
  st_expect "JSON output summary warn=2" "1" "$(printf '%s\n' "$jout" | grep -c '"warn": 2')"
  JSON=0

  rm -rf "$ST_TMP"
  ST_TMP=""
  printf 'self-test %d/%d passed\n' "$ST_PASS" "$((ST_PASS + ST_FAIL))"
  [ "$ST_FAIL" -eq 0 ]
}

# ---------------------------------------------------------------- arg parsing
POSITIONAL=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] || { echo "--root 값 필요" >&2; exit 3; }; ROOT="$2"; shift 2 ;;
    --templates) [ $# -ge 2 ] || { echo "--templates 값 필요" >&2; exit 3; }; TEMPLATES_DIR="$2"; TEMPLATES_GIVEN=1; shift 2 ;;
    --logs) [ $# -ge 2 ] || { echo "--logs 값 필요" >&2; exit 3; }; LOGS_DIR="$2"; shift 2 ;;
    --nuclei) [ $# -ge 2 ] || { echo "--nuclei 값 필요" >&2; exit 3; }; NUCLEI_BIN="$2"; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --version) echo "check_nuclei_hygiene.sh $VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "알 수 없는 옵션: $1" >&2; usage >&2; exit 3 ;;
    *) POSITIONAL="$1"; shift ;;
  esac
done

if [ -n "$POSITIONAL" ] && [ "$ROOT" = "." ]; then
  ROOT="$POSITIONAL"
fi

if [ "$SELF_TEST" = "1" ]; then
  self_test
  exit $?
fi

if [ ! -d "$ROOT" ]; then
  echo "점검 대상 폴더가 없습니다: $ROOT" >&2
  exit 3
fi

# 템플릿 폴더 자동 탐지
if [ "$TEMPLATES_GIVEN" = "0" ] && [ -z "$TEMPLATES_DIR" ]; then
  for cand in "${NUCLEI_TEMPLATES_DIR:-}" "${HOME:-}/.local/nuclei-templates" "${HOME:-}/nuclei-templates" "${HOME:-}/.config/nuclei-templates"; do
    [ -n "$cand" ] && [ -d "$cand" ] && { TEMPLATES_DIR="$cand"; break; }
  done
fi

run_checks "$ROOT" "$TEMPLATES_DIR" "$LOGS_DIR" "$NUCLEI_BIN"
exit $?
