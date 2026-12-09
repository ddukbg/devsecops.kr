#!/usr/bin/env bash
# check_vendor_upload_hygiene.sh
# 이수시스템 채용 솔루션 해킹(2026-11) 대응 — 위탁/자체 업로드 폴더의 파일명·권한·실행 확장자 점검
# 읽기 전용. 파일을 만들거나 지우지 않는다. --self-test 는 임시 디렉터리에서만 동작한다.
#
# 사용법
#   bash check_vendor_upload_hygiene.sh [--dir /srv/uploads] [--webroot /var/www] [--csv]
#   bash check_vendor_upload_hygiene.sh --self-test
#
# 종료 코드: 0 = 발견 없음, 1 = 발견 있음, 2 = 사용법 오류/점검 불가

set -u
LC_ALL=C

TARGETS=""
WEBROOT=""
CSV=0
SELF_TEST=0
MAX_LIST=10
FINDINGS=0

usage() {
  sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) TARGETS="${2:-}"; shift 2 ;;
    --webroot) WEBROOT="${2:-}"; shift 2 ;;
    --csv) CSV=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# ---------- patterns ----------
# 주민등록번호 6-7, 휴대폰/유선(구분자 허용), 8자리 생년월일, 이름+숫자 4자리 이상
RE_RRN='[0-9]{6}-?[1-4][0-9]{6}'
RE_PHONE='01[016789]-?[0-9]{3,4}-?[0-9]{4}'
RE_DOB='(19|20)[0-9]{2}(0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])'
RE_EXEC='\.(php|php[0-9]|phtml|jsp|jspx|asp|aspx|cgi|sh|pl|py)$'

report() { # level label detail
  if [ "$CSV" -eq 1 ]; then
    printf '%s,%s,%s\n' "$1" "$2" "$3"
  else
    printf '[%-4s] %-22s %s\n' "$1" "$2" "$3"
  fi
}

scan_dir() { # dir
  local dir="$1"
  local n_pii=0 n_exec=0 n_ww=0 n_or=0 shown=0 f base

  if [ ! -d "$dir" ]; then
    report ERR "dir" "$dir: 디렉터리 없음"
    FINDINGS=$((FINDINGS + 1))
    return 1
  fi

  # 1) 파일명 개인정보
  while IFS= read -r f; do
    base=$(basename "$f")
    if printf '%s' "$base" | grep -Eq "$RE_RRN|$RE_PHONE|$RE_DOB"; then
      n_pii=$((n_pii + 1))
      if [ "$shown" -lt "$MAX_LIST" ]; then
        report WARN "filename-pii" "$base"
        shown=$((shown + 1))
      fi
    fi
  done < <(find "$dir" -type f 2>/dev/null)

  # 2) 실행 확장자
  while IFS= read -r f; do
    n_exec=$((n_exec + 1))
    [ "$n_exec" -le "$MAX_LIST" ] && report WARN "exec-ext" "${f#$dir/}"
  done < <(find "$dir" -type f 2>/dev/null | grep -Ei "$RE_EXEC")

  # 3) 권한
  n_ww=$(find "$dir" -type d -perm -o+w 2>/dev/null | wc -l | tr -d ' ')
  n_or=$(find "$dir" -type f -perm -o+r 2>/dev/null | wc -l | tr -d ' ')
  [ "$n_ww" -gt 0 ] && report WARN "world-writable-dir" "$dir: $n_ww개(dir)"
  [ "$n_or" -gt 0 ] && report INFO "world-readable-file" "$dir: $n_or개(file)"

  report INFO "summary" "$dir: filename-pii=$n_pii exec-ext=$n_exec ww-dir=$n_ww others-readable=$n_or"
  FINDINGS=$((FINDINGS + n_pii + n_exec + n_ww))
  return 0
}

check_webroot() { # dir webroot
  local dir="$1" root="$2"
  case "$dir" in
    "$root"/*)
      report WARN "upload-in-webroot" "$dir 는 $root 아래에 있습니다 — 실행 차단·직접 접근 금지 설정 확인"
      FINDINGS=$((FINDINGS + 1)) ;;
  esac
}

self_test() {
  local tmp rc=0 pass=0 fail=0
  tmp=$(mktemp -d 2>/dev/null) || { echo "self-test: mktemp 실패"; exit 2; }
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/docs" "$tmp/docs/open" "$tmp/web/uploads"

  : > "$tmp/docs/hong-900101-1234567.pdf"
  : > "$tmp/docs/lee_010-1234-5678.hwp"
  : > "$tmp/docs/19850302_resume.docx"
  : > "$tmp/docs/plain_resume.docx"
  : > "$tmp/docs/shell.php"
  : > "$tmp/docs/open/note.txt"
  chmod 0777 "$tmp/docs/open"

  cnt() { bash "$0" --dir "$1" 2>/dev/null | awk -v want="$2" '$1=="[WARN]" && $2==want' | wc -l | tr -d ' '; }

  # 1 파일명 PII 3건 적중
  [ "$(cnt "$tmp/docs" filename-pii)" -eq 3 ] \
    && { pass=$((pass + 1)); echo "PASS filename-pii count=3"; } \
    || { fail=$((fail + 1)); echo "FAIL filename-pii count ($(cnt "$tmp/docs" filename-pii))"; }

  # 2 실행 확장자 1건
  [ "$(cnt "$tmp/docs" exec-ext)" -eq 1 ] \
    && { pass=$((pass + 1)); echo "PASS exec-ext count=1"; } \
    || { fail=$((fail + 1)); echo "FAIL exec-ext count ($(cnt "$tmp/docs" exec-ext))"; }

  # 3 world-writable dir 1건
  [ "$(cnt "$tmp/docs" world-writable-dir)" -eq 1 ] \
    && { pass=$((pass + 1)); echo "PASS world-writable-dir count=1"; } \
    || { fail=$((fail + 1)); echo "FAIL world-writable-dir count"; }

  # 4 깨끗한 디렉터리는 발견 0, exit 0
  bash "$0" --dir "$tmp/web/uploads" >/dev/null 2>&1
  [ "$?" -eq 0 ] && { pass=$((pass + 1)); echo "PASS clean dir exit 0"; } \
    || { fail=$((fail + 1)); echo "FAIL clean dir exit"; }

  # 5 발견 있는 디렉터리는 exit 1
  bash "$0" --dir "$tmp/docs" >/dev/null 2>&1
  [ "$?" -eq 1 ] && { pass=$((pass + 1)); echo "PASS dirty dir exit 1"; } \
    || { fail=$((fail + 1)); echo "FAIL dirty dir exit"; }

  # 6 없는 디렉터리는 exit 1 + ERR
  [ "$(bash "$0" --dir "$tmp/nope" 2>&1 | grep -c 'ERR')" -eq 1 ] \
    && { pass=$((pass + 1)); echo "PASS missing dir reports ERR"; } \
    || { fail=$((fail + 1)); echo "FAIL missing dir"; }

  # 7 웹루트 하위 upload 경고
  [ "$(bash "$0" --dir "$tmp/web/uploads" --webroot "$tmp/web" | grep -c 'upload-in-webroot')" -eq 1 ] \
    && { pass=$((pass + 1)); echo "PASS upload-in-webroot warn"; } \
    || { fail=$((fail + 1)); echo "FAIL upload-in-webroot"; }

  # 8 CSV 모드 첫 열이 레벨
  bash "$0" --dir "$tmp/docs" --csv | sed -n '1p' | grep -Eq '^(WARN|INFO|ERR),' \
    && { pass=$((pass + 1)); echo "PASS csv header format"; } \
    || { fail=$((fail + 1)); echo "FAIL csv format"; }

  # 9 잘못된 옵션 exit 2
  bash "$0" --bogus >/dev/null 2>&1
  [ "$?" -eq 2 ] && { pass=$((pass + 1)); echo "PASS bad option exit 2"; } \
    || { fail=$((fail + 1)); echo "FAIL bad option exit"; }

  printf '\nself-test: %d passed, %d failed\n' "$pass" "$fail"
  [ "$fail" -eq 0 ] || rc=1
  exit $rc
}

[ "$SELF_TEST" -eq 1 ] && self_test

if [ -z "$TARGETS" ]; then
  echo "점검할 업로드 디렉터리를 --dir 로 지정하세요. 예: --dir /srv/uploads" >&2
  echo "여러 개는 쉼표로: --dir /srv/uploads,/data/attach" >&2
  exit 2
fi

if [ "$CSV" -eq 0 ]; then
  echo "== 위탁·업로드 폴더 점검 (읽기 전용) =="
  echo "기준: 파일명 개인정보 패턴 / 실행 확장자 / 디렉터리 쓰기 권한"
  echo
fi

OLDIFS=$IFS
IFS=','
for t in $TARGETS; do
  [ -z "$t" ] && continue
  scan_dir "$t"
  [ -n "$WEBROOT" ] && check_webroot "$t" "$WEBROOT"
done
IFS=$OLDIFS

if [ "$CSV" -eq 0 ]; then
  echo
  if [ "$FINDINGS" -eq 0 ]; then
    echo "결과: 발견 없음 (0)"
  else
    echo "결과: 확인 필요 $FINDINGS 건 — 파일명은 마스킹/이름 변경, 실행 확장자는 저장 차단, 쓰기 권한은 최소화"
  fi
fi

[ "$FINDINGS" -eq 0 ] && exit 0
exit 1
