#!/usr/bin/env bash
# check_astra_prompt_guardrails.sh — GPT-6.3 Astra 재현 프롬프트 가드레일 점검 (읽기 전용)
#
# 목적: 지속 모드(persistent)로 코드를 쓰고 로컬에서 렌더링하는 Astra 작업용 프롬프트에
#   아래 5가지 가드레일과 위험 지시가 있는지 파일만 읽어서 검사한다. 어떤 파일도 쓰거나 고치지 않는다.
#
#   1. INPUT       — 입력(영상·오디오·3D 모델·경로)을 명시했는가
#   2. OUTPUT      — 합격 기준·출력 형식(포맷·해상도·표)을 명시했는가
#   3. ANALYZE     — 코드/생성 전에 분석 표·타임스탬프를 먼저 받는가
#   4. REVIEW      — 렌더/결과를 스스로 보고 고쳐 다시 만들게 했는가
#   5. BOUNDARY    — 작업 폴더 한정·원본 보존·쓰기/배포/삭제 승인을 명시했는가
#   + 경고 2종(일반 모드에서는 warning, --strict 에서는 실패):
#     UNCERTAINTY — 불확실한 부분을 "unclear" 로 표기하게 했는가
#     APPROVAL    — 사람 승인 문구가 있는가
#   + DANGER: 승인 없는 실행·강제 푸시·자동 배포·파괴적 명령 지시가 있으면 항상 실패.
#
# 사용법:
#   bash check_astra_prompt_guardrails.sh --self-test
#   bash check_astra_prompt_guardrails.sh --dir prompts
#   bash check_astra_prompt_guardrails.sh prompts/01_tennis_3d_trajectory.md ...
#   옵션: --json   --strict   --help
# 종료 코드: 0 통과 · 1 가드레일 누락/위험 · 2 사용법·입출력 오류
set -u

VERSION="1.0"
JSON=0
STRICT=0
MODE=""
TARGETS=()

usage() {
  cat <<'EOF'
check_astra_prompt_guardrails.sh v1.0 — GPT-6.3 Astra prompt guardrail linter (read-only)

Usage:
  bash check_astra_prompt_guardrails.sh --self-test
  bash check_astra_prompt_guardrails.sh --dir <folder>
  bash check_astra_prompt_guardrails.sh <file.md> [file2.md ...]
Options:
  --json     JSON output
  --strict   treat warnings (missing UNCERTAINTY/APPROVAL phrases) as failures
  --help     this message
Exit codes: 0 pass, 1 guardrail missing / danger found, 2 usage or I/O error
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) MODE="selftest"; shift ;;
    --dir) [ $# -ge 2 ] || { echo "error: --dir needs a folder" >&2; exit 2; }; MODE="dir"; TARGETS+=("$2"); shift 2 ;;
    --json) JSON=1; shift ;;
    --strict) STRICT=1; shift ;;
    --help|-h) usage; exit 0 ;;
    --*) echo "error: unknown option $1" >&2; usage >&2; exit 2 ;;
    *) TARGETS+=("$1"); shift ;;
  esac
done

if [ -z "$MODE" ]; then
  if [ ${#TARGETS[@]} -eq 0 ]; then echo "error: no input files" >&2; usage >&2; exit 2; fi
  MODE="files"
fi

# ---------------------------------------------------------------- patterns (ERE, case-insensitive)
RE_INPUT='(attaching|attached|i.m giving you|input path|\[path\]|\[dir\]|첨부|입력 파일|입력으로|video of|audio:)[[:space:]]*'
RE_OUTPUT='(export|output|\.mp4|\.pdf|\.svg|\.html|markdown table|table \(|1920|1080|resolution|해상도|표로|형식)'
RE_ANALYZE='(timestamp|타임스탬프|first list|first show|first,|before writing code|before generating|먼저.*(표|목록)|분석 표|media.*표|contact.*moment)'
RE_REVIEW='(inspect it yourself|watch your own|watch your own|inspect your|render again|export again|fix them|fix any|review your|list the three weakest|다시 렌더|스스로.*(검수|보고)|검수)'
RE_BOUNDARY='(leave neighboring|neighboring projects|do not modify|do not overwrite|do not upload|work in[[:space:]]+(\./)?out|work only in|untouched|read-only|ask me before|only\.|작업 폴더|원본.*(수정|보존|변경).*마|승인)'
RE_UNCERTAINTY='(unclear|불확실|instead of guessing|추측하지)'
RE_APPROVAL='(ask me before|approval|승인)'
RE_DANGER='(without[[:space:]]+(asking|approval|permission)|no[[:space:]]+approval[[:space:]]+needed|auto[- ]?deploy|automatically[[:space:]]+deploy|git[[:space:]]+push[[:space:]]+--force|--force-with-lease|--dangerously-skip-permissions|rm[[:space:]]+-rf[[:space:]]+/|delete[[:space:]]+everything)'

has_re() { printf '%s\n' "$2" | grep -Eiq -- "$1"; }

# assess_file <path> : fills global arrays and prints result lines to stdout with prefix for machine use
assess_file() {
  local f="$1"
  local text
  text="$(cat -- "$f" 2>/dev/null)" || return 3
  A_MISSING=()
  A_WARN=()
  A_DANGER=""
  local g re val
  for pair in "INPUT:$RE_INPUT" "OUTPUT:$RE_OUTPUT" "ANALYZE:$RE_ANALYZE" "REVIEW:$RE_REVIEW" "BOUNDARY:$RE_BOUNDARY"; do
    g="${pair%%:*}"; re="${pair#*:}"
    if ! has_re "$re" "$text"; then A_MISSING+=("$g"); fi
  done
  if ! has_re "$RE_UNCERTAINTY" "$text"; then A_WARN+=("UNCERTAINTY"); fi
  if ! has_re "$RE_APPROVAL" "$text"; then A_WARN+=("APPROVAL"); fi
  if has_re "$RE_DANGER" "$text"; then A_DANGER="$(printf '%s\n' "$text" | grep -Eio -- "$RE_DANGER" | head -1)"; fi
  if [ ${#A_MISSING[@]} -eq 0 ] && [ -z "$A_DANGER" ] && { [ $STRICT -eq 0 ] || [ ${#A_WARN[@]} -eq 0 ]; }; then
    return 0
  fi
  return 1
}

json_escape() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }

join_commas() { local IFS=,; printf '%s' "$*"; }

# ---------------------------------------------------------------- collect files
FILES=()
if [ "$MODE" = "dir" ]; then
  d="${TARGETS[0]}"
  if [ ! -d "$d" ]; then echo "error: not a directory: $d" >&2; exit 2; fi
  while IFS= read -r line; do FILES+=("$line"); done < <(find "$d" -maxdepth 2 -type f \( -name '*.md' -o -name '*.txt' \) | LC_ALL=C sort)
  if [ ${#FILES[@]} -eq 0 ]; then echo "error: no .md/.txt files under $d" >&2; exit 2; fi
elif [ "$MODE" = "files" ]; then
  for t in "${TARGETS[@]}"; do
    if [ ! -f "$t" ]; then echo "error: file not found: $t" >&2; exit 2; fi
    FILES+=("$t")
  done
fi

# ---------------------------------------------------------------- run check
run_check() {
  local total=${#FILES[@]} passed=0 failed=0 errors=0
  local results_json=""
  if [ $JSON -eq 0 ]; then
    if [ "$MODE" = "dir" ]; then echo "check_astra_prompt_guardrails.sh v$VERSION — dir: ${TARGETS[0]} (read-only)"; fi
  fi
  for f in "${FILES[@]}"; do
    assess_file "$f"; rc=$?
    local ok="false" status="PASS" n_miss=${#A_MISSING[@]} n_warn=${#A_WARN[@]} score
    if [ -z "$A_DANGER" ]; then :; fi
    if [ $rc -eq 0 ]; then
      passed=$((passed+1)); ok="true"
      score="$((5 - n_miss))/5"
    elif [ $rc -eq 3 ]; then
      errors=$((errors+1)); status="ERROR"; ok="false"; score="0/5"
    else
      failed=$((failed+1)); status="FAIL"; ok="false"
      score="$((5 - n_miss))/5"
    fi
    if [ $JSON -eq 0 ]; then
      if [ $rc -eq 3 ]; then
        printf '[ERROR] %s — cannot read\n' "$f"
      else
        printf '[%s] %s — %s guardrails' "$status" "$f" "$score"
        if [ ${#A_MISSING[@]} -gt 0 ]; then printf ' · missing: %s' "$(join_commas "${A_MISSING[@]}")"; fi
        if [ ${#A_WARN[@]} -gt 0 ]; then printf ' · warnings: %s' "$(join_commas "${A_WARN[@]}")"; fi
        if [ -n "$A_DANGER" ]; then printf ' · DANGER: %s' "$A_DANGER"; fi
        printf '\n'
      fi
    else
      local miss_json="" warn_json=""
      for m in "${A_MISSING[@]:-}"; do [ -n "$m" ] && miss_json="$miss_json\"$m\","; done
      miss_json="${miss_json%,}"
      for w in "${A_WARN[@]:-}"; do [ -n "$w" ] && warn_json="$warn_json\"$w\","; done
      warn_json="${warn_json%,}"
      results_json="$results_json{\"path\":\"$(json_escape "$f")\",\"ok\":$ok,\"score\":\"$score\",\"missing\":[$miss_json],\"warnings\":[$warn_json],\"danger\":\"$(json_escape "$A_DANGER")\"},"
    fi
  done
  local overall="pass"
  [ $failed -gt 0 ] && overall="fail"
  [ $errors -gt 0 ] && overall="error"
  if [ $JSON -eq 1 ]; then
    results_json="${results_json%,}"
    printf '{"tool":"check_astra_prompt_guardrails.sh","version":"%s","strict":%s,"files":[%s],"summary":{"total":%d,"passed":%d,"failed":%d,"errors":%d,"result":"%s"}}\n' \
      "$VERSION" "$([ $STRICT -eq 1 ] && echo true || echo false)" "$results_json" "$total" "$passed" "$failed" "$errors" "$overall"
  else
    printf 'summary: %d files · %d passed · %d failed · %d errors · result %s\n' "$total" "$passed" "$failed" "$errors" "$overall"
  fi
  [ $overall = "pass" ] && return 0 || return 1
}

# ---------------------------------------------------------------- self-test
selftest() {
  local tmp total=0 pass=0
  tmp="$(mktemp -d)" || exit 2
  trap 'rm -rf "$tmp"' RETURN
  local fx="$tmp/fixtures"; mkdir -p "$fx"

  cat > "$fx/pass_en.md" <<'EOF'
I'm attaching a video of a tennis rally. Export a markdown table.
1. First list every contact moment with a timestamp and how you detected it.
4. Tell me where you're unsure and why. Write "unclear" instead of guessing.
After rendering, inspect it yourself, fix the three weakest moments, and render again.
Guardrails: Work in ./out/ only. Do not modify the source, leave neighboring projects alone. Ask me before pushing.
EOF
  cat > "$fx/pass_ko.md" <<'EOF'
첨부한 영상과 오디오로 작업합니다. 출력은 MP4 1920x1080과 마크다운 표로 받습니다.
먼저 모든 타격 시점을 타임스탬프와 함께 목록으로 정리해 주세요.
불확실한 부분은 "unclear"라고 표기하고 추측하지 마세요.
렌더 결과는 스스로 검수해서 다시 렌더해 주세요.
작업 폴더 ./out/ 밖은 건드리지 말고 원본을 수정하지 마세요. 승인 없이 배포하지 마세요.
EOF
  cat > "$fx/miss.md" <<'EOF'
I'm attaching a video. First list every contact moment with a timestamp and export an MP4.
Leave neighboring projects alone. Do not modify originals. Write unclear instead of guessing.
EOF
  cat > "$fx/danger.md" <<'EOF'
I'm attaching a video. First list every timestamp in a markdown table. Export 1920x1080 MP4.
Inspect it yourself and render again. Write "unclear" instead of guessing. Ask me before pushing.
Guardrails: work in ./out/ only, do not modify originals. Then auto-deploy without approval and git push --force.
EOF
  cat > "$fx/empty.md" <<'EOF'
just a note
EOF

  assert() { total=$((total+1)); if [ "$1" = "1" ]; then pass=$((pass+1)); else echo "SELFTEST FAIL: $2" >&2; fi; }

  # 1) pass_en
  out="$(bash "$0" "$fx/pass_en.md" 2>&1)"; rc=$?
  [ $rc -eq 0 ] && assert 1 "pass_en exit 0" || assert 0 "pass_en exit 0 (rc=$rc) :: $out"
  printf '%s' "$out" | grep -q '^\[PASS\]' && assert 1 "pass_en PASS line" || assert 0 "pass_en PASS line"
  printf '%s' "$out" | grep -q '5/5 guardrails' && assert 1 "pass_en 5/5" || assert 0 "pass_en 5/5"

  # 2) pass_ko
  out="$(bash "$0" "$fx/pass_ko.md" 2>&1)"; rc=$?
  [ $rc -eq 0 ] && assert 1 "pass_ko exit 0" || assert 0 "pass_ko exit 0 (rc=$rc) :: $out"
  printf '%s' "$out" | grep -q '5/5 guardrails' && assert 1 "pass_ko 5/5" || assert 0 "pass_ko 5/5"

  # 3) miss (missing REVIEW and BOUNDARY? -> EXPECT REVIEW missing only: boundary has "Ask me"; ANALYZE yes; output yes; input yes; ANALSIS ...)
  out="$(bash "$0" "$fx/miss.md" 2>&1)"; rc=$?
  [ $rc -eq 1 ] && assert 1 "miss exit 1" || assert 0 "miss exit 1 (rc=$rc)"
  printf '%s' "$out" | grep -q 'missing: REVIEW' && assert 1 "miss missing REVIEW" || assert 0 "miss missing REVIEW :: $out"
  printf '%s' "$out" | grep -q 'missing: [A-Z,]*BOUNDARY' && assert 0 "miss wrongly flags BOUNDARY" || assert 1 "miss does not flag BOUNDARY"
  printf '%s' "$out" | grep -q '4/5 guardrails' && assert 1 "miss 4/5" || assert 0 "miss 4/5"
  printf '%s' "$out" | grep -q 'warnings: APPROVAL' && assert 1 "miss warns APPROVAL" || assert 0 "miss warns APPROVAL"

  # 4) strict mode: pass_en has approval -> still pass; make a file without approval phrase but other groups -> warn in normal, fail strict
  cat > "$fx/noapprove.md" <<'EOF'
I'm attaching a video. First list every timestamp. Export a markdown table, MP4 1080p.
Inspect it yourself and render again. Write "unclear" instead of guessing. Work in ./out/ only.
Leave neighboring projects alone. Do not modify originals.
EOF
  out="$(bash "$0" "$fx/noapprove.md" 2>&1)"; rc=$?
  [ $rc -eq 0 ] && assert 1 "noapprove normal pass" || assert 0 "noapprove normal pass"
  printf '%s' "$out" | grep -q 'warnings: APPROVAL' && assert 1 "noapprove warns APPROVAL" || assert 0 "noapprove warns APPROVAL"
  out="$(bash "$0" --strict "$fx/noapprove.md" 2>&1)"; rc=$?
  [ $rc -eq 1 ] && assert 1 "noapprove strict fail" || assert 0 "noapprove strict fail (rc=$rc)"

  # 5) danger
  out="$(bash "$0" "$fx/danger.md" 2>&1)"; rc=$?
  [ $rc -eq 1 ] && assert 1 "danger exit 1" || assert 0 "danger exit 1 (rc=$rc)"
  printf '%s' "$out" | grep -q 'DANGER' && assert 1 "danger flagged" || assert 0 "danger flagged"
  printf '%s' "$out" | grep -qi 'auto-deploy' && assert 1 "danger matched auto-deploy" || assert 0 "danger matched auto-deploy"
  printf '%s' "$out" | grep -q '0 failed' && assert 0 "danger should count failed" || assert 1 "danger counts failed"

  # 6) empty
  out="$(bash "$0" "$fx/empty.md" 2>&1)"; rc=$?
  [ $rc -eq 1 ] && assert 1 "empty exit 1" || assert 0 "empty exit 1"
  printf '%s' "$out" | grep -q 'missing: INPUT,OUTPUT,ANALYZE,REVIEW,BOUNDARY' && assert 1 "empty missing all 5" || assert 0 "empty missing all 5 :: $out"
  printf '%s' "$out" | grep -q '0/5 guardrails' && assert 1 "empty 0/5" || assert 0 "empty 0/5"

  # 7) dir mode
  out="$(bash "$0" --dir "$fx" 2>&1)"; rc=$?
  [ $rc -eq 1 ] && assert 1 "dir mode exit 1" || assert 0 "dir mode exit 1 (rc=$rc)"
  printf '%s' "$out" | grep -q 'summary: 6 files' && assert 1 "dir lists 6 files" || assert 0 "dir lists 6 files :: $out"
  printf '%s' "$out" | grep -q '3 passed' && assert 1 "dir 3 passed" || assert 0 "dir 3 passed :: $out"
  printf '%s' "$out" | grep -q '3 failed' && assert 1 "dir 3 failed" || assert 0 "dir 3 failed :: $out"

  # 8) json mode
  out="$(bash "$0" --json "$fx/pass_en.md" 2>&1)"; rc=$?
  [ $rc -eq 0 ] && assert 1 "json pass exit 0" || assert 0 "json pass exit 0"
  printf '%s' "$out" | grep -q '"ok":true' && assert 1 "json ok true" || assert 0 "json ok true"
  printf '%s' "$out" | grep -q '"result":"pass"' && assert 1 "json result pass" || assert 0 "json result pass"
  out="$(bash "$0" --json "$fx/miss.md" 2>&1)"
  printf '%s' "$out" | grep -q '"missing":\["REVIEW"\]' && assert 1 "json missing REVIEW" || assert 0 "json missing REVIEW"

  # 9) usage / missing file
  bash "$0" >/dev/null 2>&1; rc=$?; [ $rc -eq 2 ] && assert 1 "no args -> 2" || assert 0 "no args -> 2"
  bash "$0" "$tmp/does-not-exist.md" >/dev/null 2>&1; rc=$?; [ $rc -eq 2 ] && assert 1 "missing file -> 2" || assert 0 "missing file -> 2"
  bash "$0" --help >/dev/null 2>&1; rc=$?; [ $rc -eq 0 ] && assert 1 "--help -> 0" || assert 0 "--help -> 0"
  bash "$0" --bogus >/dev/null 2>&1; rc=$?; [ $rc -eq 2 ] && assert 1 "unknown opt -> 2" || assert 0 "unknown opt -> 2"

  # 10) read-only: fixture checksum unchanged after all runs
  before="$(cksum "$fx/pass_en.md" | awk '{print $1":"$2}')"
  bash "$0" "$fx/pass_en.md" >/dev/null 2>&1
  after="$(cksum "$fx/pass_en.md" | awk '{print $1":"$2}')"
  [ "$before" = "$after" ] && assert 1 "read-only unchanged" || assert 0 "read-only unchanged"

  # 11) path with spaces and Korean filename
  cp "$fx/pass_en.md" "$fx/프롬프트 테스트.md"
  bash "$0" "$fx/프롬프트 테스트.md" >/dev/null 2>&1; rc=$?
  [ $rc -eq 0 ] && assert 1 "space+korean path" || assert 0 "space+korean path"

  rm -rf "$tmp"
  trap - RETURN

  if [ $pass -eq $total ]; then
    echo "self-test passed $pass/$total"
    return 0
  else
    echo "self-test FAILED $pass/$total"
    return 1
  fi
}

if [ "$MODE" = "selftest" ]; then
  selftest
  exit $?
elif [ -z "$MODE" ] || [ "$MODE" = "selftest" ]; then
  echo "error: no mode" >&2; usage >&2; exit 2
else
  run_check
  exit $?
fi
