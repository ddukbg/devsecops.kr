#!/usr/bin/env bash
# audit_lean_artifact.sh — AI가 만든 Lean 4 산출물을 읽기 전용으로 점검한다.
#
# 확인하는 것: 툴체인·의존성 핀, .lean 파일 수와 줄 수, 증명 파일의 sorry/admit,
#              사용자 공리(axiom) 선언, native_decide, 명세 파일 크기.
# 하지 않는 것: 빌드, 네트워크 접근, 원본 디렉터리 수정, 자동 패치.
#              --tarball 을 쓰면 임시 디렉터리에 풀었다가 종료 시 지운다.
#
# 사용:
#   bash audit_lean_artifact.sh --path ./hadwiger_3d_lean
#   bash audit_lean_artifact.sh --path ./hadwiger_3d_lean --csv
#   bash audit_lean_artifact.sh --tarball ./hadwiger_3d_lean.tar.gz
#
# 종료 코드: 0 정상, 1 사용법 오류, 2 경로 없음, 3 금지 패턴 발견(--strict 시)
set -u

PATH_ARG=""
TARBALL=""
CSV=0
STRICT=0
TMPDIR_CREATED=""

usage() {
  sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
}

cleanup() {
  if [ -n "$TMPDIR_CREATED" ] && [ -d "$TMPDIR_CREATED" ]; then
    rm -rf "$TMPDIR_CREATED"
  fi
}
trap cleanup EXIT INT TERM

while [ $# -gt 0 ]; do
  case "$1" in
    --path)    PATH_ARG="${2:-}"; shift 2 ;;
    --tarball) TARBALL="${2:-}"; shift 2 ;;
    --csv)     CSV=1; shift ;;
    --strict)  STRICT=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

if [ -n "$TARBALL" ]; then
  if [ ! -f "$TARBALL" ]; then
    echo "tarball not found: $TARBALL" >&2
    exit 2
  fi
  TMPDIR_CREATED="$(mktemp -d)"
  if ! tar -xzf "$TARBALL" -C "$TMPDIR_CREATED" 2>/dev/null; then
    echo "cannot extract: $TARBALL" >&2
    exit 2
  fi
  PATH_ARG="$TMPDIR_CREATED"
  # 압축 파일 안에 최상위 폴더가 하나뿐이면 그 폴더를 프로젝트 루트로 본다.
  entries=$(ls -A "$PATH_ARG" | wc -l | tr -d ' ')
  if [ "$entries" = "1" ]; then
    only=$(ls -A "$PATH_ARG")
    if [ -d "$PATH_ARG/$only" ]; then
      PATH_ARG="$PATH_ARG/$only"
    fi
  fi
fi

if [ -z "$PATH_ARG" ] || [ ! -d "$PATH_ARG" ]; then
  echo "usage: bash $0 --path <lean-project-dir> [--csv] [--strict]" >&2
  exit 2
fi

ROOT="$PATH_ARG"

# ---- 수집 ---------------------------------------------------------------
TOOLCHAIN="(none)"
if [ -f "$ROOT/lean-toolchain" ]; then
  TOOLCHAIN=$(head -n 1 "$ROOT/lean-toolchain" | tr -d '\r')
fi

MANIFEST="missing"
if [ -f "$ROOT/lake-manifest.json" ]; then
  deps=$(grep -o '"name"' "$ROOT/lake-manifest.json" 2>/dev/null | wc -l | tr -d ' ')
  MANIFEST="present (${deps} packages)"
fi

LAKEFILE="missing"
if [ -f "$ROOT/lakefile.lean" ] || [ -f "$ROOT/lakefile.toml" ]; then
  LAKEFILE="present"
fi

LEAN_FILES=$(find "$ROOT" -type f -name '*.lean' 2>/dev/null | wc -l | tr -d ' ')
LEAN_LINES=$(find "$ROOT" -type f -name '*.lean' -exec cat {} + 2>/dev/null | wc -l | tr -d ' ')
LEAN_CODE=$(find "$ROOT" -type f -name '*.lean' -exec cat {} + 2>/dev/null \
  | grep -v -E '^[[:space:]]*(--.*)?$' | wc -l | tr -d ' ')

PROOF_FILES=$(find "$ROOT" -type f -name '*.lean' ! -name 'Challenge.lean' 2>/dev/null)
SORRY=0
ADMIT=0
if [ -n "$PROOF_FILES" ]; then
  # shellcheck disable=SC2086
  SORRY=$(echo "$PROOF_FILES" | tr '\n' '\0' | xargs -0 grep -ho -E '(^|[^A-Za-z_])sorry([^A-Za-z_]|$)' 2>/dev/null | wc -l | tr -d ' ')
  # shellcheck disable=SC2086
  ADMIT=$(echo "$PROOF_FILES" | tr '\n' '\0' | xargs -0 grep -ho -E '(^|[^A-Za-z_])admit([^A-Za-z_]|$)' 2>/dev/null | wc -l | tr -d ' ')
fi

AXIOMS=$(find "$ROOT" -type f -name '*.lean' -exec grep -h -E '^[[:space:]]*axiom[[:space:]]' {} + 2>/dev/null | wc -l | tr -d ' ')
NATIVE_DECIDE=$(find "$ROOT" -type f -name '*.lean' -exec grep -ho 'native_decide' {} + 2>/dev/null | wc -l | tr -d ' ')

SPEC="missing"
if [ -f "$ROOT/Challenge.lean" ]; then
  SPEC="$(wc -l < "$ROOT/Challenge.lean" | tr -d ' ') lines"
fi

COMPARATOR="missing"
if [ -f "$ROOT/config.json" ] || find "$ROOT" -maxdepth 2 -name 'config.json' 2>/dev/null | grep -q .; then
  COMPARATOR="config.json present"
fi

CHECK_SCRIPT="missing"
if [ -f "$ROOT/scripts/check_clean.py" ]; then
  CHECK_SCRIPT="scripts/check_clean.py"
fi

# ---- 판정 ---------------------------------------------------------------
VERDICT="clean"
[ "$SORRY" != "0" ] && VERDICT="sorry found"
[ "$ADMIT" != "0" ] && VERDICT="admit found"
[ "$AXIOMS" != "0" ] && VERDICT="custom axiom found"
[ "$NATIVE_DECIDE" != "0" ] && VERDICT="native_decide found"

if [ "$CSV" = "1" ]; then
  echo "key,value"
  echo "root,$ROOT"
  echo "toolchain,$TOOLCHAIN"
  echo "lake_manifest,$MANIFEST"
  echo "lakefile,$LAKEFILE"
  echo "lean_files,$LEAN_FILES"
  echo "lean_lines,$LEAN_LINES"
  echo "lean_code_lines,$LEAN_CODE"
  echo "sorry_proof_files,$SORRY"
  echo "admit_proof_files,$ADMIT"
  echo "axiom_declarations,$AXIOMS"
  echo "native_decide,$NATIVE_DECIDE"
  echo "spec,$SPEC"
  echo "comparator,$COMPARATOR"
  echo "check_script,$CHECK_SCRIPT"
  echo "verdict,$VERDICT"
else
  echo "Lean artifact audit (read-only)"
  echo "  root              : $ROOT"
  echo "  lean-toolchain    : $TOOLCHAIN"
  echo "  lake-manifest     : $MANIFEST"
  echo "  lakefile          : $LAKEFILE"
  echo "  .lean files       : $LEAN_FILES"
  echo "  lines (total)     : $LEAN_LINES"
  echo "  lines (non-comment): $LEAN_CODE"
  echo "  sorry (proof files): $SORRY"
  echo "  admit (proof files): $ADMIT"
  echo "  axiom declarations : $AXIOMS"
  echo "  native_decide      : $NATIVE_DECIDE"
  echo "  spec (Challenge.lean): $SPEC"
  echo "  comparator config  : $COMPARATOR"
  echo "  static check       : $CHECK_SCRIPT"
  echo "  verdict            : $VERDICT"
  echo
  echo "Next, on a machine with Lean installed (this script does not build):"
  echo "  lake exe cache get && lake build"
  echo "  python3 scripts/check_clean.py"
  echo "  lake env comparator config.json"
  echo "  printf 'import Solution\\n#print axioms <main_theorem>\\n' | lake env lean --stdin"
  echo
  echo "Note: a clean scan means the proof files contain no forbidden placeholders."
  echo "      It does not prove the statement is the intended problem, and it does not rebuild the artifact."
fi

if [ "$STRICT" = "1" ] && [ "$VERDICT" != "clean" ]; then
  exit 3
fi
exit 0
