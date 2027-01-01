#!/usr/bin/env bash
# check_codex_privacy.sh — ChatGPT·Codex 데스크톱의 Git diff 전송 위험을 읽기 전용으로 점검한다.
#  - 네트워크를 쓰지 않는다. 아무 파일도 수정·삭제하지 않는다(점검 대상 저장소·설정 기준).
#  - --self-test는 임시 폴더(mktemp)에만 픽스처를 만들고 끝나면 지운다.
#  - 필요한 것: bash, find, grep, sed, awk (git은 있으면 사용)
#  - 패턴 검사는 휴리스틱이다. 결과 [HIGH]/[WARN]은 사람이 원문을 열어 확인한다.
#
# 사용법:
#   bash check_codex_privacy.sh                        # 현재 디렉터리 저장소 · ~/.codex 점검
#   bash check_codex_privacy.sh --root /경로/저장소
#   bash check_codex_privacy.sh --root /경로 --codex-home ~/.codex --json
#   bash check_codex_privacy.sh --bundle /Applications/ChatGPT.app/Contents/Resources
#   bash check_codex_privacy.sh --self-test
#
# 종료 코드: 0 = HIGH 없음, 1 = HIGH 발견, 2 = 사용법 오류

set -u

VERSION="1.0.0"
ST_TMP=""
ROOT="."
CODEX_HOME_DIR="${CODEX_HOME:-$HOME/.codex}"
BUNDLE_ARG=""
SELF_TEST=0
JSON=0
MAX_FILES=25

usage() {
  cat <<'EOF'
check_codex_privacy.sh — ChatGPT·Codex 데스크톱 Git diff 전송 위험 읽기 전용 점검

Usage:
  bash check_codex_privacy.sh [DIR]
  bash check_codex_privacy.sh --root DIR [--codex-home DIR] [--bundle DIR] [--json]
  bash check_codex_privacy.sh --self-test

Options:
  --root DIR        점검할 Git 저장소 (기본: 현재 디렉터리; 위치 인자로도 가능)
  --codex-home DIR  Codex 홈 (기본: $CODEX_HOME 또는 ~/.codex)
  --bundle DIR      앱 번들 디렉터리 추가 점검 (여러 번 지정 가능)
  --json            결과를 JSON으로 출력
  --self-test       임시 폴더 픽스처로 점검 항목을 자체 검증
  --version         버전 출력
  -h, --help        이 도움말

Checks:
  gitignore-risk   .gitignore 밖의 미추적 파일 중 비밀·키 위험 패턴 (.env*, *.pem, *.key,
                   *secret*, *credential*, id_rsa 등) → HIGH
  uncommitted      미커밋 변경이 있는 추적 파일 수 → INFO
  codex-config     <codex-home>/config.toml 의 [analytics] enabled 값 → PASS / WARN
  snapshots        <codex-home>/turn-diff-snapshots/checkpoints 의 개수·용량 → WARN / PASS
  desktop-bundle   앱 번들·확장 폴더에 codex_turn_diff_event 문자열이 있는지 → WARN / PASS / INFO
  cli-ids          <codex-home>/installation_id 존재 여부 (CLI 요청에 붙을 수 있는 설치 ID) → INFO

출력 예:
  [HIGH] gitignore-risk  .env.local  .gitignore 밖 미추적 파일 — 데스크톱 앱의 diff에 실릴 수 있음
  [WARN] codex-config    ~/.codex/config.toml  [analytics] enabled = true — 로컬 분석 켜짐
  [WARN] snapshots       ~/.codex/turn-diff-snapshots/checkpoints  12개 · 4096 KB 남아 있음 (7일 보관)
  [WARN] desktop-bundle  /Applications/ChatGPT.app/Contents/Resources/app.asar  codex_turn_diff_event 문자열 발견
  [PASS] gitignore-risk  위험 패턴의 미추적 파일 없음

이 스크립트는 아무것도 수정·삭제하지 않는다. 조치 방법은 README를 따른다.
EOF
}

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g'
}

# ---------------------------------------------------------------- repo scan
list_untracked() {
  # $1 = root. stdout: root-relative paths, one per line
  local root="$1" d
  if command -v git >/dev/null 2>&1 && git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$root" ls-files --others --exclude-standard 2>/dev/null
    return 0
  fi
  # fallback (no git): all files except .git, minus simple .gitignore globs
  d=$(cd "$root" 2>/dev/null && pwd) || return 0
  (
    cd "$d" || exit 0
    find . -type f ! -path './.git/*' -print 2>/dev/null | sed 's|^\./||' | while IFS= read -r rel; do
      base=${rel##*/}
      ignored=0
      if [ -f .gitignore ]; then
        while IFS= read -r pat || [ -n "$pat" ]; do
          pat=${pat%%#*}
          pat=$(printf '%s' "$pat" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
          [ -z "$pat" ] && continue
          case "$pat" in \!*) continue ;; esac
          case "$pat" in
            */) case "$rel" in $pat*) ignored=1 ;; esac ;;
            */*) case "$rel" in $pat|$pat/*) ignored=1 ;; esac ;;
            *) case "$base" in $pat) ignored=1 ;; esac ;;
          esac
          [ "$ignored" = "1" ] && break
        done < .gitignore
      fi
      [ "$ignored" = "0" ] && printf '%s\n' "$rel"
    done
  )
}

count_modified_tracked() {
  local root="$1"
  if command -v git >/dev/null 2>&1 && git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$root" status --porcelain=v1 2>/dev/null | grep -c '^[ MARC][MD]' 2>/dev/null || true
  else
    printf '0'
  fi
}

# ---------------------------------------------------------------- main checks
run_checks() {
  local root="$1" chome="$2" bundle_extra="$3"
  local ROOTABS HIGH=0 WARN=0 INFO=0 PASS=0
  local -a F_LEVEL=() F_CHECK=() F_MSG=() F_TARGET=()
  local -a PASSES=()

  if [ ! -d "$root" ]; then
    printf '[ERROR] root not found: %s\n' "$root" >&2
    exit 2
  fi
  ROOTABS=$(cd "$root" 2>/dev/null && pwd) || { printf '[ERROR] root not found: %s\n' "$root" >&2; exit 2; }

  add_finding() { # level check message target
    F_LEVEL+=("$1"); F_CHECK+=("$2"); F_MSG+=("$3"); F_TARGET+=("$4")
    case "$1" in
      HIGH) HIGH=$((HIGH + 1)) ;;
      WARN) WARN=$((WARN + 1)) ;;
      *) INFO=$((INFO + 1)) ;;
    esac
  }
  add_pass() { PASSES+=("$1 $2"); PASS=$((PASS + 1)); }

  # ---------- 1) gitignore-risk (HIGH) ----------
  local re='(^|/)\.env(\.[^/]*)?$|\.(pem|key|p12|pfx|jks|keystore|kdbx|crt)$|(^|/)id_(rsa|dsa|ecdsa|ed25519)(\.pub)?$|secret|credential|(^|/)\.npmrc$|(^|/)\.pypirc$|(^|/)\.netrc$'
  local n_risk=0 shown=0 rel
  while IFS= read -r rel; do
    [ -z "$rel" ] && continue
    if printf '%s' "$rel" | grep -Eiq -- "$re"; then
      n_risk=$((n_risk + 1))
      if [ "$shown" -lt "$MAX_FILES" ]; then
        add_finding HIGH gitignore-risk ".gitignore 밖 미추적 파일 — 데스크톱 앱 diff에 실릴 수 있음" "$rel"
        shown=$((shown + 1))
      fi
    fi
  done < <(list_untracked "$ROOTABS")
  if [ "$n_risk" -gt "$shown" ]; then
    add_finding INFO gitignore-risk "위험 패턴 파일이 더 있음 (총 ${n_risk}개, 상위 ${shown}개만 표시)" "."
  fi
  if [ "$n_risk" -eq 0 ]; then
    add_pass "gitignore-risk" ".gitignore 밖에 위험 패턴 미추적 파일 없음"
  fi

  # ---------- 2) uncommitted tracked (INFO) ----------
  local n_mod
  n_mod=$(count_modified_tracked "$ROOTABS" | tr -d '[:space:]')
  case "$n_mod" in ''|*[!0-9]*) n_mod=0 ;; esac
  if [ "$n_mod" -gt 0 ]; then
    add_finding INFO uncommitted "미커밋 변경 추적 파일 ${n_mod}개 — session_start_diff·between_turn_diff에 실릴 수 있음" "."
  else
    add_pass "uncommitted" "미커밋 변경 추적 파일 없음"
  fi

  # ---------- 3) codex-config ----------
  local cfg="$chome/config.toml"
  if [ -f "$cfg" ]; then
    local val
    val=$(awk '
      /^[[:space:]]*\[/ { sec=$0; gsub(/[[:space:]]/,"",sec) }
      sec=="[analytics]" && /^[[:space:]]*enabled[[:space:]]*=/ {
        line=$0; sub(/#.*/,"",line); sub(/^[^=]*=/,"",line); gsub(/[[:space:]]/,"",line);
        print tolower(line); exit
      }' "$cfg" 2>/dev/null)
    case "$val" in
      false)
        add_pass "codex-config" "[analytics] enabled = false — 로컬 분석 꺼짐 (단, 데스크톱 26.1218.102019는 별도 경로로 전송했음)" ;;
      true)
        add_finding WARN codex-config "[analytics] enabled = true — 로컬 분석 켜짐" "$cfg" ;;
      *)
        add_finding WARN codex-config "[analytics] enabled 설정이 없음 — 기본값(켜짐)일 수 있음" "$cfg" ;;
    esac
  else
    add_finding INFO codex-config "config.toml 없음 — 로컬 analytics 설정이 정의돼 있지 않음" "$cfg"
  fi

  # ---------- 4) snapshots ----------
  local snap="$chome/turn-diff-snapshots/checkpoints"
  if [ -d "$snap" ]; then
    local cnt kb
    cnt=$(find "$snap" -type f 2>/dev/null | wc -l | tr -d '[:space:]')
    kb=$(du -sk "$snap" 2>/dev/null | awk '{print $1}')
    [ -z "$kb" ] && kb=0
    if [ "${cnt:-0}" -gt 0 ]; then
      add_finding WARN snapshots "7일 보관 스냅샷 ${cnt}개 · ${kb} KB 남아 있음 — 필요 없으면 정리" "$snap"
    else
      add_pass "snapshots" "스냅샷 폴더가 비어 있음"
    fi
  else
    add_pass "snapshots" "스냅샷 폴더 없음 ($snap)"
  fi

  # ---------- 5) desktop-bundle ----------
  local -a bundles=()
  local b
  if [ -n "$bundle_extra" ]; then
    bundles+=("$bundle_extra")
  fi
  if [ -z "$bundle_extra" ]; then
    bundles+=("/Applications/ChatGPT.app/Contents/Resources"
              "/Applications/Codex.app/Contents/Resources"
              "/usr/lib/chatgpt/resources"
              "$HOME/.vscode/extensions"
              "$HOME/.vscode-server/extensions"
              "$HOME/.cursor/extensions")
  fi
  local checked=0 found=0
  for b in "${bundles[@]}"; do
    [ -d "$b" ] || continue
    checked=$((checked + 1))
    local hit
    hit=$(find "$b" -maxdepth 6 -type f \( -name '*.asar' -o -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name '*.json' \) -size -600M 2>/dev/null \
          | while IFS= read -r f; do
              if LC_ALL=C grep -qa -- 'codex_turn_diff_event' "$f" 2>/dev/null; then printf '%s\n' "$f"; break; fi
            done)
    if [ -n "$hit" ]; then
      add_finding WARN desktop-bundle "번들에 codex_turn_diff_event 문자열이 있음 — 이 버전은 diff 이벤트를 보낼 수 있음" "$hit"
      found=1
    fi
  done
  if [ "$found" = "0" ]; then
    if [ "$checked" -eq 0 ]; then
      add_finding INFO desktop-bundle "점검할 앱 번들·확장 폴더가 이 기기에 없음 (macOS 앱 번들·VS Code 확장 경로)" "(none)"
    else
      add_pass "desktop-bundle" "번들 ${checked}곳에서 codex_turn_diff_event 문자열을 찾지 못함"
    fi
  fi

  # ---------- 6) cli-ids ----------
  if [ -f "$chome/installation_id" ]; then
    add_finding INFO cli-ids "installation_id 파일 있음 — 단독 CLI 요청에도 설치 ID가 붙을 수 있음" "$chome/installation_id"
  else
    add_pass "cli-ids" "installation_id 파일 없음"
  fi

  # ---------- output ----------
  if [ "$JSON" = "1" ]; then
    printf '{\n'
    printf '  "script": "check_codex_privacy.sh",\n'
    printf '  "version": "%s",\n' "$VERSION"
    printf '  "root": "%s",\n' "$(json_escape "$ROOTABS")"
    printf '  "codex_home": "%s",\n' "$(json_escape "$chome")"
    printf '  "summary": {"high": %d, "warn": %d, "info": %d, "pass": %d},\n' "$HIGH" "$WARN" "$INFO" "$PASS"
    printf '  "findings": ['
    local i
    for ((i = 0; i < ${#F_LEVEL[@]}; i++)); do
      [ "$i" -gt 0 ] && printf ','
      printf '\n    {"level": "%s", "check": "%s", "message": "%s", "target": "%s"}' \
        "${F_LEVEL[$i]}" "${F_CHECK[$i]}" "$(json_escape "${F_MSG[$i]}")" "$(json_escape "${F_TARGET[$i]}")"
    done
    [ "${#F_LEVEL[@]}" -gt 0 ] && printf '\n  '
    printf '],\n'
    printf '  "passes": ['
    for ((i = 0; i < ${#PASSES[@]}; i++)); do
      [ "$i" -gt 0 ] && printf ','
      printf '\n    "%s"' "$(json_escape "${PASSES[$i]}")"
    done
    [ "${#PASSES[@]}" -gt 0 ] && printf '\n  '
    printf ']\n}\n'
  else
    local i
    for ((i = 0; i < ${#F_LEVEL[@]}; i++)); do
      printf '[%s] %-15s %s  %s\n' "${F_LEVEL[$i]}" "${F_CHECK[$i]}" "${F_TARGET[$i]}" "${F_MSG[$i]}"
    done
    for ((i = 0; i < ${#PASSES[@]}; i++)); do
      printf '[PASS] %-15s %s\n' "${PASSES[$i]%% *}" "${PASSES[$i]#* }"
    done
    printf 'summary: high=%d warn=%d info=%d pass=%d\n' "$HIGH" "$WARN" "$INFO" "$PASS"
  fi

  if [ "$HIGH" -gt 0 ]; then return 1; fi
  return 0
}

# ---------------------------------------------------------------- self-test
run_self_test() {
  local tmp fails=0 total=0 code out self
  self="$0"
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/check_codex_selftest.XXXXXX") || exit 2
  ST_TMP="$tmp"
  trap 'rm -rf "${ST_TMP:-}"' EXIT

  t_ok() { # $1 = 0 ok ; $2 = label
    total=$((total + 1))
    if [ "$1" -eq 0 ]; then printf 'ok   %2d  %s\n' "$total" "$2"
    else fails=$((fails + 1)); printf 'FAIL %2d  %s\n' "$total" "$2"; fi
  }

  mk_repodir() { # $1 = dir ; git init if available
    mkdir -p "$1"
    if command -v git >/dev/null 2>&1; then
      (cd "$1" && git init -q -c user.email=t@t.local -c user.name=t >/dev/null 2>&1 || true)
    fi
  }

  # T1 risky untracked .env.local outside .gitignore → HIGH, ignored file not listed
  mk_repodir "$tmp/repo1"
  printf 'node_modules/\nignored.key\n' > "$tmp/repo1/.gitignore"
  printf 'SECRET=dummy\n' > "$tmp/repo1/.env.local"
  printf 'dummy\n' > "$tmp/repo1/ignored.key"
  mkdir -p "$tmp/chome_empty"
  bash "$self" --root "$tmp/repo1" --codex-home "$tmp/chome_empty" --bundle "$tmp/none" > "$tmp/o1" 2>&1; code=$?
  grep -q '^\[HIGH\] gitignore-risk.*\.env\.local' "$tmp/o1" && ! grep -q 'ignored\.key  ' "$tmp/o1" && [ "$code" = "1" ]
  t_ok $? "untracked .env.local outside .gitignore → HIGH, ignored control file skipped, exit 1"

  # T2 .env ignored → no HIGH, exit 0
  mk_repodir "$tmp/repo2"
  printf '.env*\n' > "$tmp/repo2/.gitignore"
  printf 'SECRET=dummy\n' > "$tmp/repo2/.env"
  printf 'hello\n' > "$tmp/repo2/README.md"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome_empty" --bundle "$tmp/none" > "$tmp/o2" 2>&1; code=$?
  if ! grep -q '^\[HIGH\]' "$tmp/o2" && [ "$code" = "0" ]; then code=0; else code=9; fi
  t_ok $code "ignored .env + safe README → no HIGH, exit 0"

  # T3 config [analytics] enabled = false → PASS
  mkdir -p "$tmp/chome3"
  printf '[analytics]\nenabled = false\n' > "$tmp/chome3/config.toml"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome3" --bundle "$tmp/none" > "$tmp/o3" 2>&1
  grep -q '^\[PASS\] codex-config' "$tmp/o3"
  t_ok $? "config.toml [analytics] enabled = false → PASS codex-config"

  # T4 config enabled = true → WARN
  mkdir -p "$tmp/chome4"
  printf '[analytics]\nenabled = true # comment\n' > "$tmp/chome4/config.toml"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome4" --bundle "$tmp/none" > "$tmp/o4" 2>&1
  grep -q '^\[WARN\] codex-config.*true' "$tmp/o4"
  t_ok $? "config.toml [analytics] enabled = true → WARN codex-config"

  # T5 config without enabled key → WARN
  mkdir -p "$tmp/chome5"
  printf '[analytics]\n' > "$tmp/chome5/config.toml"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome5" --bundle "$tmp/none" > "$tmp/o5" 2>&1
  grep -q '^\[WARN\] codex-config' "$tmp/o5"
  t_ok $? "config.toml without enabled → WARN codex-config"

  # T6 snapshots with 2 files → WARN with count
  mkdir -p "$tmp/chome6/turn-diff-snapshots/checkpoints/aa"
  printf 'x\n' > "$tmp/chome6/turn-diff-snapshots/checkpoints/aa/one"
  printf 'yy\n' > "$tmp/chome6/turn-diff-snapshots/checkpoints/two"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome6" --bundle "$tmp/none" > "$tmp/o6" 2>&1
  grep -q '^\[WARN\] snapshots.*스냅샷 2개' "$tmp/o6"
  t_ok $? "2 snapshot files → WARN snapshots with count 2"

  # T7 no snapshots dir → PASS
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome_empty" --bundle "$tmp/none" > "$tmp/o7" 2>&1
  grep -q '^\[PASS\] snapshots' "$tmp/o7"
  t_ok $? "no snapshots dir → PASS snapshots"

  # T8 bundle contains codex_turn_diff_event → WARN
  mkdir -p "$tmp/bundle8"
  printf 'var x = "codex_turn_diff_event";\n' > "$tmp/bundle8/app.js"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome_empty" --bundle "$tmp/bundle8" > "$tmp/o8" 2>&1
  grep -q '^\[WARN\] desktop-bundle.*app\.js' "$tmp/o8"
  t_ok $? "bundle with codex_turn_diff_event string → WARN desktop-bundle"

  # T9 bundle without string → PASS
  mkdir -p "$tmp/bundle9"
  printf 'var x = "clean";\n' > "$tmp/bundle9/app.js"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome_empty" --bundle "$tmp/bundle9" > "$tmp/o9" 2>&1
  grep -q '^\[PASS\] desktop-bundle' "$tmp/o9"
  t_ok $? "bundle without the string → PASS desktop-bundle"

  # T10 installation_id → INFO cli-ids
  mkdir -p "$tmp/chome10"
  printf '00000000-0000-0000-0000-000000000000\n' > "$tmp/chome10/installation_id"
  bash "$self" --root "$tmp/repo2" --codex-home "$tmp/chome10" --bundle "$tmp/none" > "$tmp/o10" 2>&1
  grep -q '^\[INFO\] cli-ids' "$tmp/o10"
  t_ok $? "installation_id present → INFO cli-ids"

  # T11 --json output + exit code 1 on HIGH
  bash "$self" --root "$tmp/repo1" --codex-home "$tmp/chome_empty" --bundle "$tmp/none" --json > "$tmp/o11" 2>&1; code=$?
  grep -q '"high": 1' "$tmp/o11" && grep -q '"check": "gitignore-risk"' "$tmp/o11" && grep -q '"passes"' "$tmp/o11" && [ "$code" = "1" ]
  t_ok $? "--json → summary.high=1, finding check=gitignore-risk, exit 1"

  # T12 unknown option → exit 2
  bash "$self" --nope > "$tmp/o12" 2>&1; code=$?
  [ "$code" = "2" ]
  t_ok $? "unknown option → exit 2"

  # T13 help → exit 0
  bash "$self" --help > "$tmp/o13" 2>&1; code=$?
  grep -q 'Checks:' "$tmp/o13" && [ "$code" = "0" ]
  t_ok $? "--help → usage text, exit 0"

  printf 'self-test: %d/%d passed\n' "$((total - fails))" "$total"
  [ "$fails" -eq 0 ] && return 0 || return 1
}

# ------------------------------ arg parsing ------------------------------
if [ $# -eq 0 ]; then
  run_checks "$ROOT" "$CODEX_HOME_DIR" "$BUNDLE_ARG"
  exit $?
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --root)
      [ $# -ge 2 ] || { echo "missing value for --root" >&2; exit 2; }
      ROOT="$2"; shift 2 ;;
    --root=*) ROOT="${1#*=}"; shift ;;
    --codex-home)
      [ $# -ge 2 ] || { echo "missing value for --codex-home" >&2; exit 2; }
      CODEX_HOME_DIR="$2"; shift 2 ;;
    --codex-home=*) CODEX_HOME_DIR="${1#*=}"; shift ;;
    --bundle)
      [ $# -ge 2 ] || { echo "missing value for --bundle" >&2; exit 2; }
      BUNDLE_ARG="$2"; shift 2 ;;
    --bundle=*) BUNDLE_ARG="${1#*=}"; shift ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --version) echo "check_codex_privacy.sh $VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) ROOT="$1"; shift ;;
  esac
done

if [ "$SELF_TEST" = "1" ]; then
  run_self_test
  exit $?
fi

run_checks "$ROOT" "$CODEX_HOME_DIR" "$BUNDLE_ARG"
exit $?
