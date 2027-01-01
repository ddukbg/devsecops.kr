#!/usr/bin/env bash
# check_public_repo_pii.sh — GitHub 저장소(로컬 클론)에 실수로 올라간 데이터 파일·개인정보 패턴·
# .gitignore 규칙 누락·시크릿 키를 읽기 전용으로 점검한다.
#  - 네트워크를 쓰지 않는다. 파일을 쓰거나 지우지 않는다(스캔 대상 저장소 기준).
#  - 필요한 것: bash, find, grep, sed, awk (--history 는 git 선택)
#  - 패턴 검사는 휴리스틱이다. [HIGH]/[WARN] 결과는 사람이 원문을 열어 확인한다.
#
# 사용법:
#   bash check_public_repo_pii.sh                # 현재 디렉터리 스캔
#   bash check_public_repo_pii.sh /경로/저장소
#   bash check_public_repo_pii.sh --root /경로 --history   # 커밋 이력에 남은 데이터 파일까지
#   bash check_public_repo_pii.sh --self-test    # 임시 픽스처로 자체 검증
#
# 종료 코드: 0 = HIGH 없음, 1 = HIGH 발견, 2 = 사용법 오류

set -u

VERSION="1.0.0"
ROOT="."
DO_HISTORY=0
SELF_TEST=0
MAX_LIST=25

usage() {
  cat <<'EOF'
check_public_repo_pii.sh — GitHub 저장소 개인정보·시크릿 노출 읽기 전용 점검

Usage:
  bash check_public_repo_pii.sh [DIR]
  bash check_public_repo_pii.sh --root DIR [--history]
  bash check_public_repo_pii.sh --self-test

Options:
  --root DIR   스캔할 저장소 디렉터리 (기본: 현재 디렉터리; 위치 인자로도 가능)
  --history    git 커밋 이력(과거 커밋 포함)에 남은 데이터 파일도 확인
  --self-test  임시 폴더에서 픽스처를 만들어 점검 항목을 자체 검증
  --version    버전 출력
  -h, --help   이 도움말

Checks:
  data-file    *.csv *.xlsx *.xls *.tsv *.sql *.sqlite *.db *.jsonl *.parquet *.bak *.dump, *dump*
  pii-pattern  학번·이메일·휴대전화·주민등록번호 형식 (텍스트 파일 앞 512KB)
  gitignore    발견된 데이터 확장자에 대한 .gitignore 규칙 누락
  secret-scan  AWS 키·GitHub 토큰·OpenAI 키·PRIVATE KEY 블록
  git-history  (--history) 과거 커밋에만 남은 데이터 파일

출력 예:
  [HIGH] data-file    data/students.csv
  [HIGH] pii-pattern  student-id  2022-12345
  [WARN] gitignore    missing rule: *.csv
  [PASS] secret-scan  no key pattern found

이 스크립트는 아무것도 삭제·수정하지 않는다. 이력 정리는 README의 절차를 따른다.
EOF
}

is_data_file() {
  local p
  p=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  case "$p" in
    *.csv|*.xlsx|*.xls|*.tsv|*.sql|*.sqlite|*.db|*.jsonl|*.parquet|*.bak|*.dump) return 0 ;;
    *dump*|*dump.*) return 0 ;;
  esac
  return 1
}

data_ext() {
  local p
  p=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  case "$p" in
    *.csv) echo "csv" ;;
    *.xlsx) echo "xlsx" ;;
    *.xls) echo "xls" ;;
    *.tsv) echo "tsv" ;;
    *.sql) echo "sql" ;;
    *.sqlite) echo "sqlite" ;;
    *.db) echo "db" ;;
    *.jsonl) echo "jsonl" ;;
    *.parquet) echo "parquet" ;;
    *.bak) echo "bak" ;;
    *.dump) echo "dump" ;;
    *dump*) echo "dump" ;;
    *) echo "" ;;
  esac
}

trim_token() {
  printf '%s' "$1" | sed -E 's/^[^0-9A-Za-z]+//; s/[^0-9A-Za-z@._+%-]+$//'
}

list_text_files() {
  # 0-delimited ABSOLUTE paths of candidate text files (<=512KB), excluding VCS/deps dirs
  local d
  d=$(cd "$1" 2>/dev/null && pwd) || return 0
  find "$d" \
    \( -path "$d/.git" -o -path "$d/node_modules" -o -path "$d/.venv" -o -path "$d/venv" -o -path "$d/dist" -o -path "$d/build" \) -prune -o \
    -type f -size -512k -print0 2>/dev/null
}

run_checks() {
  local root="$1"
  local HIGH=0 WARN=0 PASS=0
  local tmpf n i f rel ext tok out cnt
  local -a hits=()
  local -a exts_found=()

  if [ ! -d "$root" ]; then
    printf '[ERROR] root not found: %s\n' "$root" >&2
    exit 2
  fi

  ROOTABS=$(cd "$root" 2>/dev/null && pwd) || { printf '[ERROR] root not found: %s\n' "$root" >&2; exit 2; }

  tmpf=$(mktemp "${TMPDIR:-/tmp}/check_pii_XXXXXX") || exit 2
  # shellcheck disable=SC2064
  trap "rm -f '$tmpf'" RETURN 2>/dev/null || true

  # ---------- 1) data files ----------
  hits=()
  ( cd "$root" && find . \
      \( -path './.git' -o -path './node_modules' -o -path './.venv' -o -path './venv' -o -path './dist' -o -path './build' \) -prune -o \
      -type f -print 2>/dev/null ) > "$tmpf"
  while IFS= read -r f; do
    rel=${f#./}
    if is_data_file "$rel"; then
      hits+=("$rel")
      ext=$(data_ext "$rel")
      [ -n "$ext" ] && exts_found+=("$ext")
    fi
  done < "$tmpf"
  if [ "${#hits[@]}" -eq 0 ]; then
    printf '[PASS] data-file    no data files found\n'
    PASS=$((PASS + 1))
  else
    for ((i = 0; i < ${#hits[@]} && i < MAX_LIST; i++)); do
      printf '[HIGH] data-file    %s\n' "${hits[$i]}"
      HIGH=$((HIGH + 1))
    done
    if [ "${#hits[@]}" -gt "$MAX_LIST" ]; then
      printf '[HIGH] data-file    ... and %d more\n' "$((${#hits[@]} - MAX_LIST))"
      HIGH=$((HIGH + ${#hits[@]} - MAX_LIST))
    fi
  fi

  # ---------- 2) PII patterns ----------
  local -a pii_labels pii_res
  pii_labels=("student-id" "email" "phone" "rrn")
  pii_res=(
    '(^|[^0-9])(19|20)[0-9]{2}[- ][0-9]{4,6}([^0-9]|$)'
    '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+'
    '(^|[^0-9])01[016789][- .]?[0-9]{3,4}[- .]?[0-9]{4}([^0-9]|$)'
    '(^|[^0-9])[0-9]{6}-[1-8][0-9]{6}([^0-9]|$)'
  )
  for ((i = 0; i < ${#pii_labels[@]}; i++)); do
    local lab="${pii_labels[$i]}" re="${pii_res[$i]}"
    : > "$tmpf"
    list_text_files "$root" | xargs -0 grep -IEl -m1 -- "$re" 2>/dev/null > "$tmpf" || true
    cnt=$(wc -l < "$tmpf" | tr -d ' ')
    [ -z "$cnt" ] && cnt=0
    if [ "$cnt" -eq 0 ]; then
      continue
    fi
    local shown=0
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      [ "$shown" -ge "$MAX_LIST" ] && break
      rel=${f#"$ROOTABS"/}
      tok=$(grep -IEo -m1 -- "$re" "$f" 2>/dev/null | head -n 1 | { IFS= read -r line || true; trim_token "$line"; })
      printf '[HIGH] pii-pattern  %s  %s  (%s)\n' "$lab" "${tok:-<match>}" "$rel"
      shown=$((shown + 1))
      HIGH=$((HIGH + 1))
    done < "$tmpf"
    if [ "$cnt" -gt "$MAX_LIST" ]; then
      printf '[HIGH] pii-pattern  %s  ... and %d more file(s)\n' "$lab" "$((cnt - MAX_LIST))"
      HIGH=$((HIGH + cnt - MAX_LIST))
    fi
  done

  # ---------- 3) .gitignore rules for found data extensions ----------
  if [ "${#exts_found[@]}" -gt 0 ]; then
    local gi=""
    [ -f "$root/.gitignore" ] && gi=$(cat "$root/.gitignore" 2>/dev/null || true)
    # unique extensions
    local uniq
    uniq=$(printf '%s\n' "${exts_found[@]}" | sort -u)
    while IFS= read -r ext; do
      [ -z "$ext" ] && continue
      if printf '%s\n' "$gi" | grep -Eq "(^|[^A-Za-z0-9])(\*\.|\.)?${ext}([^A-Za-z0-9]|$)|dump/?([[:space:]]|$)|^/?${ext}/?([[:space:]]|$)"; then
        :
      else
        if [ "$ext" = "dump" ]; then
          printf '[WARN] gitignore    missing rule: dump/\n'
        else
          printf '[WARN] gitignore    missing rule: *.%s\n' "$ext"
        fi
        WARN=$((WARN + 1))
      fi
    done <<< "$uniq"
    if [ "$WARN" -eq 0 ]; then
      printf '[PASS] gitignore    data rules present\n'
      PASS=$((PASS + 1))
    fi
  fi

  # ---------- 4) secret scan ----------
  local -a sec_labels sec_res
  sec_labels=("aws-key" "github-token" "openai-key" "private-key")
  sec_res=(
    'AKIA[0-9A-Z]{16}'
    '(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{20,}'
    'sk-[A-Za-z0-9_-]{20,}'
    '-----BEGIN (RSA |EC |OPENSSH |DSA |PGP )?PRIVATE KEY-----'
  )
  local sec_hits=0
  for ((i = 0; i < ${#sec_labels[@]}; i++)); do
    local lab="${sec_labels[$i]}" re="${sec_res[$i]}"
    : > "$tmpf"
    list_text_files "$root" | xargs -0 grep -IEl -m1 -- "$re" 2>/dev/null > "$tmpf" || true
    cnt=$(wc -l < "$tmpf" | tr -d ' ')
    [ -z "$cnt" ] && cnt=0
    [ "$cnt" -eq 0 ] && continue
    local shown=0
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      [ "$shown" -ge "$MAX_LIST" ] && break
      rel=${f#"$ROOTABS"/}
      tok=$(grep -IEo -m1 -- "$re" "$f" 2>/dev/null | head -n 1 | { IFS= read -r line || true; printf '%s' "${line:0:12}..."; })
      printf '[HIGH] secret-scan %s  %s  (%s)\n' "$lab" "$tok" "$rel"
      shown=$((shown + 1))
      sec_hits=$((sec_hits + 1))
      HIGH=$((HIGH + 1))
    done < "$tmpf"
    if [ "$cnt" -gt "$MAX_LIST" ]; then
      printf '[HIGH] secret-scan %s  ... and %d more file(s)\n' "$lab" "$((cnt - MAX_LIST))"
      HIGH=$((HIGH + cnt - MAX_LIST))
    fi
  done
  if [ "$sec_hits" -eq 0 ]; then
    printf '[PASS] secret-scan  no key pattern found\n'
    PASS=$((PASS + 1))
  fi

  # ---------- 5) git history (optional) ----------
  if [ "$DO_HISTORY" = "1" ]; then
    if command -v git >/dev/null 2>&1 && git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then
      : > "$tmpf"
      git -C "$root" rev-list --objects --all 2>/dev/null \
        | awk 'NF > 1 { $1 = ""; sub(/^ /, ""); print }' \
        | while IFS= read -r p; do
            if is_data_file "$p"; then printf '%s\n' "$p"; fi
          done | sort -u > "$tmpf"
      cnt=$(wc -l < "$tmpf" | tr -d ' ')
      [ -z "$cnt" ] && cnt=0
      if [ "$cnt" -eq 0 ]; then
        printf '[PASS] git-history  no data files in commit history\n'
        PASS=$((PASS + 1))
      else
        local shown=0
        while IFS= read -r p; do
          [ -z "$p" ] && continue
          [ "$shown" -ge "$MAX_LIST" ] && break
          printf '[HIGH] git-history  %s  (still in commit history)\n' "$p"
          shown=$((shown + 1))
          HIGH=$((HIGH + 1))
        done < "$tmpf"
        if [ "$cnt" -gt "$MAX_LIST" ]; then
          printf '[HIGH] git-history  ... and %d more\n' "$((cnt - MAX_LIST))"
          HIGH=$((HIGH + cnt - MAX_LIST))
        fi
      fi
    else
      printf '[INFO] git-history  skipped (not a git repository)\n'
    fi
  fi

  rm -f "$tmpf"
  printf 'summary: high=%d warn=%d pass=%d\n' "$HIGH" "$WARN" "$PASS"
  if [ "$HIGH" -gt 0 ]; then return 1; fi
  return 0
}

run_self_test() {
  local tmp fails=0 total=0 code out
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/check_pii_selftest.XXXXXX") || exit 2
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT
  local self="$0"

  t_ok() { total=$((total + 1)); if [ "$1" = "0" ]; then printf '[PASS] self-test %02d: %s\n' "$total" "$2"; else printf '[FAIL] self-test %02d: %s\n' "$total" "$2"; fails=$((fails + 1)); fi; }

  # T1 clean repo
  mkdir -p "$tmp/clean"
  printf 'hello world\n' > "$tmp/clean/README.md"
  bash "$self" --root "$tmp/clean" > "$tmp/o1" 2>&1; code=$?
  grep -q '^\[PASS\] data-file' "$tmp/o1" && grep -q '^\[PASS\] secret-scan' "$tmp/o1" && [ "$code" = "0" ]
  t_ok $? "clean repo → exit 0, data-file/secret-scan PASS"

  # T2 leaked csv with PII
  mkdir -p "$tmp/leak/data"
  printf 'name,id,email,phone,rrn\n홍길동,2022-12345,hong@example.com,010-1234-5678,900101-1234567\n' > "$tmp/leak/data/students.csv"
  printf 'ok\n' > "$tmp/leak/README.md"
  bash "$self" --root "$tmp/leak" > "$tmp/o2" 2>&1; code=$?
  grep -q '^\[HIGH\] data-file    data/students.csv' "$tmp/o2" \
    && grep -q '^\[HIGH\] pii-pattern  student-id  2022-12345' "$tmp/o2" \
    && grep -q '^\[HIGH\] pii-pattern  email' "$tmp/o2" \
    && grep -q '^\[HIGH\] pii-pattern  phone' "$tmp/o2" \
    && grep -q '^\[HIGH\] pii-pattern  rrn' "$tmp/o2" \
    && grep -q '^\[WARN\] gitignore    missing rule: \*.csv' "$tmp/o2" \
    && grep -q '^\[PASS\] secret-scan' "$tmp/o2" \
    && [ "$code" = "1" ]
  t_ok $? "leaked csv → HIGH data-file + 4 PII patterns + WARN gitignore, exit 1"

  # T3 gitignore covered
  cp -r "$tmp/leak" "$tmp/covered"
  printf '*.csv\n*.env\ndump/\n' > "$tmp/covered/.gitignore"
  bash "$self" --root "$tmp/covered" > "$tmp/o3" 2>&1; code=$?
  if ! grep -q 'missing rule: \*.csv' "$tmp/o3" && grep -q '^\[PASS\] gitignore' "$tmp/o3"; then code=0; else code=9; fi
  t_ok $code "gitignore with *.csv rule → no csv WARN"

  # T4 secret pattern
  mkdir -p "$tmp/secret"
  printf 'aws_key = AKIAIOSFODNN7EXAMPLE\n' > "$tmp/secret/config.txt"
  bash "$self" --root "$tmp/secret" > "$tmp/o4" 2>&1; code=$?
  grep -q '^\[HIGH\] secret-scan aws-key' "$tmp/o4" && [ "$code" = "1" ]
  t_ok $? "AWS access key in text → HIGH secret-scan aws-key"

  # T5 no false positive on ordinary README numbers
  mkdir -p "$tmp/benign"
  printf '2025-01-24 ~ 2026-12-17, 1,974 students, 23 months\nversion 1.2.3\n' > "$tmp/benign/README.md"
  bash "$self" --root "$tmp/benign" > "$tmp/o5" 2>&1; code=$?
  if ! grep -q '^\[HIGH\]' "$tmp/o5" && [ "$code" = "0" ]; then :; else code=9; fi
  t_ok $code "dates and counts in README → no false HIGH"

  # T6 git history (optional, needs git)
  if command -v git >/dev/null 2>&1; then
    mkdir -p "$tmp/hist"
    (
      cd "$tmp/hist" || exit 0
      git init -q . 2>/dev/null
      printf 'id\n2022-12345\n' > grades.csv
      git -c user.email=t@example.com -c user.name=t add grades.csv >/dev/null 2>&1
      git -c user.email=t@example.com -c user.name=t commit -qm one >/dev/null 2>&1
      git -c user.email=t@example.com -c user.name=t rm -q grades.csv >/dev/null 2>&1
      git -c user.email=t@example.com -c user.name=t commit -qm two >/dev/null 2>&1
    )
    bash "$self" --root "$tmp/hist" --history > "$tmp/o6" 2>&1; code=$?
    grep -q '^\[HIGH\] git-history  grades.csv' "$tmp/o6" && [ "$code" = "1" ]
    t_ok $? "--history: deleted csv still listed from commit history"
  fi

  printf 'self-test: %d/%d passed\n' "$((total - fails))" "$total"
  [ "$fails" -eq 0 ] && return 0 || return 1
}

# ------------------------------ arg parsing ------------------------------
if [ $# -eq 0 ]; then
  run_checks "$ROOT"
  exit $?
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --root)
      [ $# -ge 2 ] || { echo "missing value for --root" >&2; exit 2; }
      ROOT="$2"; shift 2 ;;
    --root=*) ROOT="${1#*=}"; shift ;;
    --history) DO_HISTORY=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --version) echo "check_public_repo_pii.sh $VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) ROOT="$1"; shift ;;
  esac
done

if [ "$SELF_TEST" = "1" ]; then
  run_self_test
  exit $?
fi

run_checks "$ROOT"
exit $?
