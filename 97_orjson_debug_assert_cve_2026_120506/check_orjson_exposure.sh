#!/usr/bin/env bash
# check_orjson_exposure.sh — orjson compact serializer heap overflow exposure review (read-only)
#
# 97편 「orjson 디버그 전용 안전장치」 (ORJSON)
# - CVE-2026-120506 / GHSA-x24x-6cph-g679 (CNA CERT/CC, 2026-12-08): CVSS 3.1 9.8 Critical, CWE-122/787.
#   orjson.dumps() 기본 컴팩트 포맷에서 중첩 배열을 닫을 때 debug_assert!(remaining_mut() > 8)가
#   릴리즈 빌드에서 컴파일 아웃 → 닫는 ]가 힙 버퍼 경계를 넘어 기록 → 힙 버퍼 오버플로.
# - 영향: 3.10.6 ~ 3.13.0 전 플랫폼. 3.8.x 일부 PyPI 휠: 3.8.4~3.8.9 macOS·manylinux,
#   3.8.4~3.8.6 musllinux, 3.8.4·3.8.6 Windows. 업스트림 패치 없음 (2026-12-23 PyPI 최신 3.13.0).
# - 이 스크립트는 저장소·가상환경·매니페스트에서 orjson 버전 핀과 orjson.dumps() 호출 지점을
#   읽기 전용으로 검사한다. 아무것도 실행·전송·수정하지 않는다.
#
# 검사 항목:
#   (1) 설치/가상환경 orjson 버전: python3 importlib.metadata, orjson-*.dist-info, orjson/__init__.py
#       — 3.10.6~3.13.0 WARN, 3.8.4~3.8.9 WARN(일부 휠), 그 밖의 버전은 INFO(다운그레이드 금지 안내)
#   (2) 매니페스트 핀: pyproject.toml · requirements*.txt · uv.lock · poetry.lock · Pipfile.lock · setup.cfg
#   (3) 호출 지점: orjson.dumps( · from orjson import dumps · OPT_SERIALIZE_NUMPY — 검토용 WARN
#   (4) --json 구조화 출력, --quiet(INFO 숨김), --self-test 자체 시험
#
# 사용법:
#   bash check_orjson_exposure.sh
#   bash check_orjson_exposure.sh --dir ./repo
#   bash check_orjson_exposure.sh --dir ./repo --json
#   bash check_orjson_exposure.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
DIRS=()

usage() {
  sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'
}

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
  DIRS=(".")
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
    record "$level" "$check" "$detail"
  done <<< "$text"
}

# ------------------------------------------------------------------ version helpers
norm_ver() {
  local v="$1"
  v="${v#v}"; v="${v#V}"; v="${v%%-*}"; v="${v%%+*}"
  printf '%s' "$v"
}

ver_lt() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)" = "$1" ]
}

ver_le() {
  [ "$1" = "$2" ] || ver_lt "$1" "$2"
}

AFF_MIN="3.10.6"
AFF_MAX="3.13.0"
AFF38_MIN="3.8.4"
AFF38_MAX="3.8.9"

# emit one line: WARN|orjson.*|detail  (or INFO) for a candidate version
orjson_ver_eval() {
  local v="$1" rel="$2" line="$3" kind="${4:-pin}"
  v="$(norm_ver "$v")"
  case "$v" in
    ''|*[!0-9.]*) return 0 ;;
  esac
  if ver_le "$AFF_MIN" "$v" && ver_le "$v" "$AFF_MAX"; then
    printf 'WARN|orjson.vulnerable_version|%s: orjson %s (%s) — 3.10.6~3.13.0 영향권. CVE-2026-120506 CVSS 9.8, 업스트림 패치 없음 (%s)\n' "$rel" "$v" "$kind" "$line"
  elif ver_le "$AFF38_MIN" "$v" && ver_le "$v" "$AFF38_MAX"; then
    printf 'WARN|orjson.vulnerable_version_38x|%s: orjson %s (%s) — 3.8.x 일부 PyPI 휠 영향권 (macOS·manylinux 3.8.4~3.8.9, musllinux 3.8.4~3.8.6, Windows 3.8.4·3.8.6) (%s)\n' "$rel" "$v" "$kind" "$line"
  elif ver_lt "$v" "$AFF38_MIN"; then
    printf 'INFO|orjson.older_version_note|%s: orjson %s (%s) — CVE 영향 목록 이전 버전. 다운그레이드 금지 (Trail of Bits: 더 오래된 버전도 영향 가능)\n' "$rel" "$v" "$kind"
  elif ver_lt "$v" "$AFF_MIN"; then
    printf 'INFO|orjson.not_in_affected_list|%s: orjson %s (%s) — CVE 영향 목록(3.10.6~3.13.0, 3.8.4~3.8.9 일부) 밖. 다운그레이드 대안은 아님\n' "$rel" "$v" "$kind"
  else
    printf 'INFO|orjson.not_in_affected_list|%s: orjson %s (%s) — 영향 목록 밖(3.13.0 초과). 업스트림 패치 릴리스인지 릴리스 노트 확인\n' "$rel" "$v" "$kind"
  fi
}

# ------------------------------------------------------------------ manifest extraction
# prints "lno<TAB>version" for exact pins in requirement-style files
exact_pins_reqfile() {
  local f="$1" hit lno body spec ver
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    lno="${hit%%:*}"
    body="${hit#*:}"
    case "$(printf '%s' "$body" | sed 's/^[[:space:]]*//')" in
      \#*) continue ;;
    esac
    spec="$(printf '%s' "$body" | grep -oE 'orjson(\[[^]]*\])?[[:space:]]*(==|>=|<=|~=|!=|>|<)[^"'"'"',#; )]+' | head -1)"
    [ -n "$spec" ] || continue
    case "$spec" in
      *"=="*)
        ver="$(printf '%s' "$spec" | sed -E 's/.*==[[:space:]]*//')"
        case "$ver" in
          *'*'*) printf '%s\tWILD\t%s\n' "$lno" "$spec" ;;
          *) printf '%s\t%s\t%s\n' "$lno" "$ver" "$spec" ;;
        esac ;;
      *)
        printf '%s\tRANGE\t%s\n' "$lno" "$spec" ;;
    esac
  done < <(grep -nE '(^|[^A-Za-z0-9_-])orjson([^A-Za-z0-9_-]|$)' "$f" 2>/dev/null)
  # Poetry / PEP 621 style: `orjson = "^3.13"` or `orjson = "3.13.0"`
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    lno="${hit%%:*}"
    body="${hit#*:}"
    ver="$(printf '%s' "$body" | sed -nE 's/.*orjson[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' | head -1)"
    [ -n "$ver" ] || continue
    case "$ver" in
      [0-9]*) printf '%s\t%s\torjson = %s\n' "$lno" "$ver" "$ver" ;;
      *) printf '%s\tRANGE\torjson = %s\n' "$lno" "$ver" ;;
    esac
  done < <(grep -nE 'orjson[[:space:]]*=[[:space:]]*"' "$f" 2>/dev/null)
}

# prints "lno<TAB>version" for uv.lock / poetry.lock / Pipfile.lock pinned packages
lock_versions() {
  local f="$1"
  awk '
    function clean(s) { gsub(/^[ \t]+/, "", s); gsub(/[ \t]+$/, "", s); return s }
    function val_from(line,   s) {
      s = line
      sub(/^.*version[ \t]*=[ \t]*"/, "", s)
      sub(/".*$/, "", s)
      return s
    }
    BEGIN { hit = 0; start = 0 }
    /^[ \t]*name[ \t]*=[ \t]*"orjson"[ \t]*$/ { hit = 5; start = NR; next }
    /^[ \t]*name[ \t]*=[ \t]*"orjson"[ \t]*,/ && /version[ \t]*=/ {
      print start "0\t" clean(val_from($0)); next
    }
    /^[ \t]*name[ \t]*=[ \t]*"orjson"[ \t]*,/ { hit = 8; start = NR; next }
    {
      if (hit > 0 && $0 ~ /^[ \t]*version[ \t]*=[ \t]*"/) {
        print start "\t" clean(val_from($0)); hit = 0; next
      }
      if (hit > 0) hit--
    }
    /"[ \t]*orjson"[ \t]*:[ \t]*\{/ {
      if ($0 ~ /version[ \t]*:[ \t]*"/) {
        s = $0; sub(/^.*version[ \t]*:[ \t]*"/, "", s); sub(/".*$/, "", s); sub(/^=+/, "", s)
        print NR "\t" s
      } else { h2 = 12; s2 = NR }
      next
    }
    {
      if (h2 > 0 && $0 ~ /version[ \t]*:[ \t]*"/) {
        s = $0; sub(/^.*version[ \t]*:[ \t]*"/, "", s); sub(/".*$/, "", s); sub(/^=+/, "", s)
        print s2 "\t" s; h2 = 0; next
      }
      if (h2 > 0) h2--
    }
  ' "$f" 2>/dev/null
}

scan_requirement_file() {
  local f="$1" rel="$2" lno ver spec
  while IFS=$'\t' read -r lno ver spec; do
    [ -n "${lno:-}" ] || continue
    case "$ver" in
      WILD) record INFO "orjson.range_pin" "$rel:$lno: orjson $spec — 와일드카드 핀. 설치 버전을 직접 확인하세요" ;;
      RANGE) record INFO "orjson.range_pin" "$rel:$lno: orjson $spec — 범위 핀. 해석된 설치 버전을 확인하세요 (3.10.6~3.13.0 영향)" ;;
      *) local hits
         hits="$(orjson_ver_eval "$ver" "$rel:$lno" "$spec" pin)"
         [ -n "$hits" ] && emit_hits "$hits" ;;
    esac
  done < <(exact_pins_reqfile "$f")
}

scan_lock_file() {
  local f="$1" rel="$2" lno ver
  while IFS=$'\t' read -r lno ver; do
    [ -n "${lno:-}" ] || continue
    [ -n "${ver:-}" ] || continue
    local hits
    hits="$(orjson_ver_eval "$ver" "$rel:$lno ($(basename "$f"))" "lockfile" lock)"
    [ -n "$hits" ] && emit_hits "$hits"
  done < <(lock_versions "$f")
}

# ------------------------------------------------------------------ directory scanner
scan_dir() {
  local d="$1" f rel di b v lno nums cnt files_hit extra py f2
  local -a pyfiles=()

  # (1) manifests: requirement-style files
  while IFS= read -r -d '' f; do
    rel="${f#./}"
    case "/$rel/" in
      */.git/*|*/node_modules/*|*/.venv/*|*/venv/*|*/env/*|*/vendor/*|*/dist/*|*/build/*|*/.next/*|*/.cache/*) continue ;;
    esac
    scan_requirement_file "$d/$rel" "$rel"
  done < <(cd "$d" && find . -type f \( -name 'requirements*.txt' -o -name 'constraints*.txt' -o -name 'requirements*.in' -o -name 'pyproject.toml' -o -name 'setup.cfg' \) -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/.venv/*' ! -path '*/venv/*' ! -path '*/vendor/*' -print0 2>/dev/null)

  # (2) lockfiles
  while IFS= read -r -d '' f; do
    rel="${f#./}"
    case "/$rel/" in
      */.git/*|*/node_modules/*|*/vendor/*|*/.next/*|*/.cache/*) continue ;;
    esac
    scan_lock_file "$d/$rel" "$rel"
  done < <(cd "$d" && find . -type f \( -name 'uv.lock' -o -name 'poetry.lock' -o -name 'Pipfile.lock' \) -size -30M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/vendor/*' -print0 2>/dev/null)

  # (3) installed version: dist-info / egg-info / orjson/__init__.py anywhere (incl. .venv)
  while IFS= read -r -d '' di; do
    b="$(basename "$di")"
    v="${b#orjson-}"; v="${v%.dist-info}"
    rel="${di#$d/}"; rel="${rel#./}"
    local hits
    hits="$(orjson_ver_eval "$v" "dist-info $rel" "installed dist-info" installed)"
    [ -n "$hits" ] && emit_hits "$hits"
  done < <(cd "$d" && find . -type d -name 'orjson-*.dist-info' -print0 2>/dev/null)

  while IFS= read -r -d '' f; do
    rel="${f#./}"
    v="$(grep -oE '__version__[[:space:]]*=[[:space:]]*["'\''][0-9][^"'\'']*' "$d/$rel" 2>/dev/null | head -1 | sed -E 's/.*["'\'']//')"
    [ -n "$v" ] || continue
    local hits
    hits="$(orjson_ver_eval "$v" "package $rel" "__version__" installed)"
    [ -n "$hits" ] && emit_hits "$hits"
  done < <(cd "$d" && find . -type f -path '*/orjson/__init__.py' -size -2M -print0 2>/dev/null)

  # (4) call sites in *.py (skip venvs / node_modules)
  mapfile -d '' -t pyfiles < <(cd "$d" && find . -type f -name '*.py' -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/vendor/*' ! -path '*/.venv/*' ! -path '*/venv/*' ! -path '*/env/*' ! -path '*/dist/*' ! -path '*/build/*' ! -path '*/.next/*' ! -path '*/.cache/*' -print0 2>/dev/null)

  files_hit=0; extra=0
  for f in "${pyfiles[@]}"; do
    [ -n "$f" ] || continue
    rel="${f#./}"
    cnt="$(grep -cE 'orjson\.dumps[[:space:]]*\(|from[[:space:]]+orjson[[:space:]]+import[[:space:]][^#]*\bdumps\b' "$d/$rel" 2>/dev/null)"
    if [ "${cnt:-0}" -gt 0 ] 2>/dev/null; then
      nums="$(grep -nE 'orjson\.dumps[[:space:]]*\(|from[[:space:]]+orjson[[:space:]]+import[[:space:]][^#]*\bdumps\b' "$d/$rel" 2>/dev/null | cut -d: -f1 | head -5 | paste -sd ' ' -)"
      if [ "$files_hit" -lt 12 ]; then
        record WARN "orjson.dumps_call_site" "$rel: orjson.dumps() 호출 ${cnt}건 (L${nums}) — 입력이 사용자 제어인지 확인. 기본 컴팩트 포맷이 취약 경로"
      else
        extra=$((extra + 1))
      fi
      files_hit=$((files_hit + 1))
    fi
    if grep -qE 'OPT_SERIALIZE_NUMPY' "$d/$rel" 2>/dev/null; then
      lno="$(grep -nE 'OPT_SERIALIZE_NUMPY' "$d/$rel" 2>/dev/null | cut -d: -f1 | head -3 | paste -sd ' ' -)"
      record WARN "orjson.numpy_serialize_site" "$rel: OPT_SERIALIZE_NUMPY (L${lno}) — NumPy float64 경로(NumpyF64Array::write)도 CERT/CC 노트에 기재. 배열 크기·값 검증 필요"
    fi
  done

  if [ "$extra" -gt 0 ]; then
    record WARN "orjson.dumps_call_site_more" "추가 ${extra}개 파일에 orjson.dumps() 호출 — --dir로 범위를 좁혀 확인하세요"
  fi
  SCANNED=$((SCANNED + ${#pyfiles[@]}))
}

check_python_env() {
  [ "${ORJSON_CHECK_SKIP_ENV:-0}" = "1" ] && return 0
  command -v python3 >/dev/null 2>&1 || return 0
  local v hits
  v="$(python3 -c "import importlib.metadata as m; print(m.version('orjson'))" 2>/dev/null | head -1)"
  [ -n "$v" ] || return 0
  hits="$(orjson_ver_eval "$v" "python3 environment (importlib.metadata)" "python3" installed)"
  [ -n "$hits" ] && emit_hits "$hits"
}

# ------------------------------------------------------------------ self-test
assert_eq() { local name="$1" got="$2" want="$3"; if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: got [$got] want [$want]"; fi; }
assert_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: missing [$needle]" ;; esac; }
assert_not_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: unexpected [$needle]" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac; }

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/repo/.venv/lib/python3.12/site-packages/orjson-3.13.0.dist-info" "$tmp/clean"

  cat > "$tmp/repo/requirements.txt" <<'REQ'
fastapi==0.115.0
orjson==3.13.0  # json serialization
REQ

  cat > "$tmp/repo/pyproject.toml" <<'TOML'
[project]
name = "json-gateway"
dependencies = ["orjson>=3.10.6", "pydantic>=2"]

[tool.poetry.dependencies]
orjson = "^3.13.0"
TOML

  cat > "$tmp/repo/uv.lock" <<'LOCK'
version = 1
[[package]]
name = "fastapi"
version = "0.115.0"

[[package]]
name = "orjson"
version = "3.12.0"
source = { registry = "https://pypi.org/simple" }
LOCK

  cat > "$tmp/repo/poetry.lock" <<'LOCK'
[[package]]
name = "orjson"
version = "3.8.6"
description = "Fast, correct Python JSON library"
LOCK

  cat > "$tmp/repo/app.py" <<'PY'
import orjson


def to_json(payload):
    return orjson.dumps(payload)
PY

  cat > "$tmp/repo/numpy_app.py" <<'PY'
import orjson
from orjson import dumps


def rows(arr):
    return orjson.dumps(arr, option=orjson.OPT_SERIALIZE_NUMPY)
PY

  cat > "$tmp/repo/.venv/lib/python3.12/site-packages/orjson-3.13.0.dist-info/METADATA" <<'MD'
Metadata-Version: 2.1
Name: orjson
Version: 3.13.0
MD

  cat > "$tmp/repo/legacy_pkg.py" <<'PY'
__version__ = "3.10.6"
PY
  mkdir -p "$tmp/repo/orjson"
  cp "$tmp/repo/legacy_pkg.py" "$tmp/repo/orjson/__init__.py"
  rm -f "$tmp/repo/legacy_pkg.py"

  cat > "$tmp/clean/requirements.txt" <<'REQ'
fastapi==0.115.0
orjson==3.13.1
REQ

  cat > "$tmp/clean/app.py" <<'PY'
import json


def to_json(payload):
    return json.dumps(payload)
PY

  cat > "$tmp/clean/pyproject.toml" <<'TOML'
[project]
name = "clean"
dependencies = ["orjson>=4.0"]
TOML

  # --- version compare helpers
  assert_eq "verlt-1" "$(ver_lt 3.10.5 3.10.6 && echo yes || echo no)" "yes"
  assert_eq "verlt-2" "$(ver_lt 3.13.0 3.13.0 && echo yes || echo no)" "no"
  assert_eq "verlt-3" "$(ver_lt 3.8.10 3.10.6 && echo yes || echo no)" "yes"
  assert_eq "verle-1" "$(ver_le 3.13.0 3.13.0 && echo yes || echo no)" "yes"
  assert_eq "verle-2" "$(ver_le 3.13.1 3.13.0 && echo yes || echo no)" "no"

  # --- direct version eval
  out="$(orjson_ver_eval 3.10.6 r line pin)"; assert_contains "eval-min" "$out" "orjson.vulnerable_version"
  out="$(orjson_ver_eval 3.13.0 r line pin)"; assert_contains "eval-max" "$out" "orjson.vulnerable_version"
  out="$(orjson_ver_eval 3.12.0 r line lock)"; assert_contains "eval-312" "$out" "orjson.vulnerable_version"
  out="$(orjson_ver_eval 3.10.5 r line pin)"; assert_not_contains "eval-3105" "$out" "WARN"
  out="$(orjson_ver_eval 3.10.5 r line pin)"; assert_contains "eval-3105-info" "$out" "orjson.not_in_affected_list"
  out="$(orjson_ver_eval 3.13.1 r line pin)"; assert_not_contains "eval-3131" "$out" "WARN"
  out="$(orjson_ver_eval 3.14.0 r line pin)"; assert_contains "eval-3140-info" "$out" "orjson.not_in_affected_list"
  out="$(orjson_ver_eval 3.8.4 r line pin)"; assert_contains "eval-384" "$out" "orjson.vulnerable_version_38x"
  out="$(orjson_ver_eval 3.8.9 r line pin)"; assert_contains "eval-389" "$out" "orjson.vulnerable_version_38x"
  out="$(orjson_ver_eval 3.8.10 r line pin)"; assert_not_contains "eval-3810" "$out" "WARN"
  out="$(orjson_ver_eval 3.8.3 r line pin)"; assert_contains "eval-383" "$out" "orjson.older_version_note"
  out="$(orjson_ver_eval v3.13.0 r line pin)"; assert_contains "eval-v-prefix" "$out" "orjson.vulnerable_version"

  # --- manifest extractors
  out="$(exact_pins_reqfile "$tmp/repo/requirements.txt")"
  assert_contains "req-extract" "$out" $'2\t3.13.0'
  out="$(exact_pins_reqfile "$tmp/repo/pyproject.toml")"
  assert_contains "pyproject-range" "$out" "RANGE"
  assert_contains "pyproject-poetry" "$out" $'orjson = ^3.13.0'
  out="$(lock_versions "$tmp/repo/uv.lock")"
  assert_contains "uvlock-version" "$out" $'\t3.12.0'
  out="$(lock_versions "$tmp/repo/poetry.lock")"
  assert_contains "poetrylock-version" "$out" $'\t3.8.6'
  out="$(lock_versions "$tmp/repo/Pipfile.lock" 2>/dev/null || true)"
  assert_eq "missing-lock-empty" "$out" ""

  # --- end-to-end dirty
  out="$(ORJSON_CHECK_SKIP_ENV=1 bash "$0" --dir "$tmp/repo" --json 2>/dev/null)"; rc=$?
  assert_eq "exit-1-dirty" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "e2e-req-pin" "$out" "orjson.vulnerable_version"
  assert_contains "e2e-uv-312" "$out" "3.12.0"
  assert_contains "e2e-poetry-386" "$out" "orjson.vulnerable_version_38x"
  assert_contains "e2e-range-pin" "$out" "orjson.range_pin"
  assert_contains "e2e-dumps-call" "$out" "orjson.dumps_call_site"
  assert_contains "e2e-numpy" "$out" "orjson.numpy_serialize_site"
  assert_contains "e2e-distinfo" "$out" "installed dist-info"
  assert_contains "e2e-initver" "$out" "package orjson/__init__.py"
  assert_contains "e2e-count" "$out" '"findings":'

  # --- end-to-end clean
  out="$(ORJSON_CHECK_SKIP_ENV=1 bash "$0" --dir "$tmp/clean" --json 2>/dev/null)"; rc=$?
  assert_eq "exit-0-clean" "$rc" "0"
  assert_contains "json-ok-true" "$out" '"ok":true'
  assert_not_contains "clean-no-warn" "$out" '"level":"WARN"'
  assert_contains "clean-3131-info" "$out" "orjson.not_in_affected_list"
  assert_contains "clean-range-info" "$out" "orjson.range_pin"

  # --- text mode smoke (no json)
  out="$(ORJSON_CHECK_SKIP_ENV=1 bash "$0" --dir "$tmp/repo" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-1" "$rc" "1"
  assert_contains "text-warn" "$out" "[WARN]"
  out="$(ORJSON_CHECK_SKIP_ENV=1 bash "$0" --dir "$tmp/clean" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-0" "$rc" "0"
  up="$(ORJSON_CHECK_SKIP_ENV=1 bash "$0" --dir "$tmp/clean" 2>/dev/null | grep -c 'WARN')"
  assert_eq "text-clean-nowarn" "$up" "0"

  # --- usage errors
  ORJSON_CHECK_SKIP_ENV=1 bash "$0" --dir "$tmp/does-not-exist" >/dev/null 2>&1; rc=$?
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
for p in "${DIRS[@]}"; do
  if [ ! -d "$p" ] && [ ! -f "$p" ]; then
    echo "not a directory or file: $p" >&2
    exit 2
  fi
done

for p in "${DIRS[@]}"; do
  if [ -d "$p" ]; then
    scan_dir "$p"
  fi
done

check_python_env

record INFO "scan.files" "$SCANNED python file(s) scanned under: ${DIRS[*]}"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d python file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
